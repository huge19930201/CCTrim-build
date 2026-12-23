// CCTrim - 链接模块 4 项 + 控制中心背景 3 项
// 按 com.sini921.ccborder 1.1.2-44 原版反汇编与设置项对齐：
//   链接模块的布局       : connectivityModuleLayout + connectModSizeOption
//   链接模块的排序       : elabledConnectivityModuleOrder + buttonOrder
//   链接模块的颜色       : enabledConnectivityModuleColor + 6 个颜色 key
//   禁用按钮圆背景       : disabledConnectivityButtonBackground + connectivityButtonBackgroundMode
//   自定义背景模糊       : blurBackgroundEffect + blurBackgroundRadius
//   启用图片为背景       : wantsBackground + BackgroundImageLight/Dark + fillMode
// 所有功能默认关闭，且每个 hook 内部按开关实时判断，关闭后恢复系统原生行为。
#import <substrate.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import "CCTrimDiag.h"

#pragma mark - Prefs

static BOOL cctrimConnLayout = NO;
static NSInteger cctrimConnLayoutOption = 0;
static BOOL cctrimConnOrder = NO;
static BOOL cctrimConnColor = NO;
static BOOL cctrimConnDisableBg = NO;
static NSInteger cctrimConnBgMode = 0;
static BOOL cctrimBlurEffect = NO;
static double cctrimBlurRadius = 10.0;
static BOOL cctrimWantsBackground = NO;
static NSInteger cctrimFillMode = 0;
static NSArray *cctrimButtonOrder = nil;
static NSDictionary *cctrimButtonColors = nil;

static NSDictionary *CCTrimPrefsDict(CFStringRef key) {
    CFTypeRef raw = CFPreferencesCopyAppValue(key, CFSTR("com.cctrim.prefs"));
    if (!raw) return nil;
    NSDictionary *dict = [(__bridge id)raw isKindOfClass:[NSDictionary class]] ? (__bridge NSDictionary *)raw : nil;
    CFRelease(raw);
    return dict;
}

static NSString *CCTrimPrefsString(CFStringRef key) {
    CFTypeRef raw = CFPreferencesCopyAppValue(key, CFSTR("com.cctrim.prefs"));
    if (!raw) return nil;
    NSString *s = [(__bridge id)raw isKindOfClass:[NSString class]] ? (__bridge NSString *)raw : nil;
    CFRelease(raw);
    return s;
}

static NSArray *CCTrimPrefsArray(CFStringRef key) {
    CFTypeRef raw = CFPreferencesCopyAppValue(key, CFSTR("com.cctrim.prefs"));
    if (!raw) return nil;
    NSArray *a = [(__bridge id)raw isKindOfClass:[NSArray class]] ? (__bridge NSArray *)raw : nil;
    CFRelease(raw);
    return a;
}

static double CCTrimPrefsDouble(CFStringRef key, double fallback) {
    CFTypeRef raw = CFPreferencesCopyAppValue(key, CFSTR("com.cctrim.prefs"));
    if (!raw) return fallback;
    double v = fallback;
    if (CFGetTypeID(raw) == CFNumberGetTypeID()) v = [(__bridge NSNumber *)raw doubleValue];
    else if (CFGetTypeID(raw) == CFStringGetTypeID()) v = [(__bridge NSString *)raw doubleValue];
    CFRelease(raw);
    return v;
}

static BOOL CCTrimPrefsBool(CFStringRef key) {
    CFTypeRef raw = CFPreferencesCopyAppValue(key, CFSTR("com.cctrim.prefs"));
    if (!raw) return NO;
    BOOL v = NO;
    if (CFGetTypeID(raw) == CFBooleanGetTypeID()) v = CFBooleanGetValue((CFBooleanRef)raw);
    else if (CFGetTypeID(raw) == CFNumberGetTypeID()) v = [(__bridge NSNumber *)raw boolValue];
    else if (CFGetTypeID(raw) == CFStringGetTypeID()) v = [(__bridge NSString *)raw boolValue];
    CFRelease(raw);
    return v;
}

static UIColor *CCTrimColorFromHexString(NSString *hexString) {
    if (![hexString isKindOfClass:[NSString class]] || hexString.length == 0) return nil;
    NSString *hex = hexString;
    CGFloat alpha = 1.0;
    NSArray *parts = [hex componentsSeparatedByString:@":"];
    if (parts.count == 2) { hex = parts[0]; alpha = MIN(MAX([parts[1] doubleValue] / 100.0, 0), 1); }
    if ([hex hasPrefix:@"#"]) hex = [hex substringFromIndex:1];
    if (hex.length != 6) return nil;
    unsigned int rgb = 0;
    [[NSScanner scannerWithString:hex] scanHexInt:&rgb];
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF)/255.0
                           green:((rgb >> 8) & 0xFF)/255.0
                            blue:(rgb & 0xFF)/255.0
                           alpha:alpha];
}

void CCTrimReloadConnectivityBackgroundPrefs(void) {
    CFPreferencesAppSynchronize(CFSTR("com.cctrim.prefs"));
    cctrimConnLayout = CCTrimPrefsBool(CFSTR("connectivityModuleLayout"));
    cctrimConnLayoutOption = (NSInteger)CCTrimPrefsDouble(CFSTR("connectModSizeOption"), 0);
    cctrimConnOrder = CCTrimPrefsBool(CFSTR("elabledConnectivityModuleOrder"));
    cctrimConnColor = CCTrimPrefsBool(CFSTR("enabledConnectivityModuleColor"));
    cctrimConnDisableBg = CCTrimPrefsBool(CFSTR("disabledConnectivityButtonBackground"));
    cctrimConnBgMode = (NSInteger)CCTrimPrefsDouble(CFSTR("connectivityButtonBackgroundMode"), 0);
    cctrimBlurEffect = CCTrimPrefsBool(CFSTR("blurBackgroundEffect"));
    cctrimBlurRadius = CCTrimPrefsDouble(CFSTR("blurBackgroundRadius"), 10.0);
    cctrimWantsBackground = CCTrimPrefsBool(CFSTR("wantsBackground"));
    cctrimFillMode = (NSInteger)CCTrimPrefsDouble(CFSTR("fillMode"), 0);
    NSArray *order = CCTrimPrefsArray(CFSTR("buttonOrder"));
    cctrimButtonOrder = [order isKindOfClass:[NSArray class]] ? order : nil;
    NSDictionary *colors = CCTrimPrefsDict(CFSTR("connectivityButtonColors"));
    cctrimButtonColors = [colors isKindOfClass:[NSDictionary class]] ? colors : nil;
    CCTrimDiagNote(@"extra.conn", [NSString stringWithFormat:
        @"layout=%d opt=%ld order=%d color=%d disabledBg=%d mode=%ld blur=%d radius=%.1f bg=%d fill=%ld",
        cctrimConnLayout, (long)cctrimConnLayoutOption, cctrimConnOrder, cctrimConnColor,
        cctrimConnDisableBg, (long)cctrimConnBgMode, cctrimBlurEffect, cctrimBlurRadius,
        cctrimWantsBackground, (long)cctrimFillMode]);
    CCTrimDiagFlush();
}

#pragma mark - Connectivity: layout / order / color / disable round background

// ccBorder MODULESUPPORT.plist validTitles:
// 0:4x1(5按钮) 1:4x1(4按钮) 2:3x2(6按钮) 3:3x1(3按钮) 4:2x3(6按钮) 5:2x1(2按钮) 6:1x3(3按钮)
static const NSInteger CCTrimConnCols[7] = { 5, 4, 3, 3, 2, 2, 1 };
static const NSInteger CCTrimConnRows[7] = { 1, 1, 2, 1, 3, 1, 3 };

static NSString *CCTrimConnectivityButtonID(id obj) {
    if (!obj) return nil;
    NSString *cls = NSStringFromClass([obj class]);
    if ([cls containsString:@"Airplane"]) return @"airplaneButton";
    if ([cls containsString:@"CellularData"]) return @"cellularDataButton";
    if ([cls containsString:@"Wifi"] || [cls containsString:@"WiFi"]) return @"wifiButton";
    if ([cls containsString:@"Bluetooth"]) return @"bluetoothButton";
    if ([cls containsString:@"AirDrop"]) return @"airDropButton";
    if ([cls containsString:@"Hotspot"]) return @"hotspotButton";
    return nil;
}

static UIColor *CCTrimConnectivityButtonColor(id obj) {
    NSString *bid = CCTrimConnectivityButtonID(obj);
    NSString *key = nil;
    if ([bid isEqualToString:@"airplaneButton"]) key = @"airplaneColor";
    else if ([bid isEqualToString:@"cellularDataButton"]) key = @"cellulardataColor";
    else if ([bid isEqualToString:@"wifiButton"]) key = @"wifiColor";
    else if ([bid isEqualToString:@"bluetoothButton"]) key = @"bluetoothColor";
    else if ([bid isEqualToString:@"airDropButton"]) key = @"airdropColor";
    else if ([bid isEqualToString:@"hotspotButton"]) key = @"hotspotColor";
    if (!key) return nil;
    NSString *hex = cctrimButtonColors[key] ?: CCTrimPrefsString((__bridge CFStringRef)key);
    return CCTrimColorFromHexString(hex);
}

static NSInteger CCTrimIndexOfButtonID(NSString *bid) {
    if (!cctrimButtonOrder || bid.length == 0) return NSIntegerMax;
    NSUInteger idx = [cctrimButtonOrder indexOfObject:bid];
    return idx == NSNotFound ? NSIntegerMax : (NSInteger)idx;
}

static void CCTrimSetViewHidden(id view, BOOL hidden) {
    if (!view) return;
    @try {
        if ([view isKindOfClass:[UIView class]]) ((UIView *)view).hidden = hidden;
        else if ([view isKindOfClass:[CALayer class]]) ((CALayer *)view).hidden = hidden;
    } @catch (__unused NSException *e) {}
}

static void CCTrimApplyConnectivityButtonStyle(id vc) {
    if (!vc) return;
    @try {
        BOOL isConnectivity = CCTrimConnectivityButtonID(vc) != nil;
        if (!isConnectivity) return;
        if (cctrimConnColor) {
            UIColor *color = CCTrimConnectivityButtonColor(vc);
            if (color) {
                UIView *glyphView = nil;
                Ivar iv = class_getInstanceVariable([vc class], "_glyphView");
                if (iv) glyphView = object_getIvar(vc, iv);
                if ([glyphView isKindOfClass:[UIView class]]) glyphView.tintColor = color;
                UIView *root = [vc isKindOfClass:[UIViewController class]] ? ((UIViewController *)vc).view : nil;
                if (root) root.tintColor = color;
                CCTrimDiagNote(@"extra.conn.color", CCTrimConnectivityButtonID(vc));
            }
        }
        if (cctrimConnDisableBg) {
            BOOL selected = NO;
            if ([vc respondsToSelector:@selector(isSelected)])
                selected = ((BOOL (*)(id, SEL))objc_msgSend)(vc, @selector(isSelected));
            BOOL hide = (cctrimConnBgMode == 1) || !selected;
            UIView *root = [vc isKindOfClass:[UIViewController class]] ? ((UIViewController *)vc).view : nil;
            NSArray *names = @[@"_normalStateBackgroundView", @"_highlightedBackgroundView", @"_backgroundView"];
            for (NSString *name in names) {
                Ivar iv = class_getInstanceVariable([vc class], name.UTF8String);
                if (iv) {
                    id bg = object_getIvar(vc, iv);
                    CCTrimSetViewHidden(bg, hide);
                }
                if (root && [root respondsToSelector:@selector(valueForKey:)]) {
                    id bg = [root valueForKey:name];
                    if (bg && bg != [NSNull null]) CCTrimSetViewHidden(bg, hide);
                }
            }
            CCTrimDiagNote(@"extra.conn.disabledBg", cctrimConnBgMode == 1 ? @"all" : @"off-only");
        }
    } @catch (__unused NSException *e) {}
}

static void CCTrimReorderConnectivityButtons(id controller) {
    if (!controller || !cctrimConnOrder || cctrimButtonOrder.count == 0) return;
    @try {
        NSArray *candidates = @[@"_buttons", @"_portraitButtons", @"_landscapeButtons", @"_buttonViewControllers"];
        for (NSString *name in candidates) {
            Ivar iv = class_getInstanceVariable([controller class], name.UTF8String);
            if (!iv) continue;
            id value = object_getIvar(controller, iv);
            if (![value isKindOfClass:[NSArray class]] || ((NSArray *)value).count < 2) continue;
            NSArray *orig = value;
            NSMutableArray *sorted = [orig mutableCopy];
            [sorted sortUsingComparator:^NSComparisonResult(id a, id b) {
                NSInteger ia = CCTrimIndexOfButtonID(CCTrimConnectivityButtonID(a));
                NSInteger ib = CCTrimIndexOfButtonID(CCTrimConnectivityButtonID(b));
                if (ia == NSIntegerMax && ib == NSIntegerMax) return NSOrderedSame;
                if (ia == NSIntegerMax) return NSOrderedDescending;
                if (ib == NSIntegerMax) return NSOrderedAscending;
                return ia < ib ? NSOrderedAscending : (ia > ib ? NSOrderedDescending : NSOrderedSame);
            }];
            BOOL changed = ![sorted isEqualToArray:orig];
            if (changed) {
                if (ivar_getTypeEncoding(iv)[0] == '@') object_setIvar(controller, iv, [sorted copy]);
                CCTrimDiagNote(@"extra.conn.order", @"applied");
            }
            return;
        }
    } @catch (__unused NSException *e) {}
}

%group CCTrimConnectivityExtra

%hook CCUIConnectivityModuleViewController
- (long long)numOfColsCompressed {
    if (cctrimConnLayout && cctrimConnLayoutOption >= 0 && cctrimConnLayoutOption < 7) {
        CCTrimDiagNote(@"extra.conn.layout", @"cols");
        return CCTrimConnCols[cctrimConnLayoutOption];
    }
    return %orig;
}
- (long long)numOfRowsCompressed {
    if (cctrimConnLayout && cctrimConnLayoutOption >= 0 && cctrimConnLayoutOption < 7) {
        return CCTrimConnRows[cctrimConnLayoutOption];
    }
    return %orig;
}
- (void)_setupPortraitButtons {
    %orig;
    CCTrimReorderConnectivityButtons(self);
}
- (void)_setupLandscapeButtons {
    %orig;
    CCTrimReorderConnectivityButtons(self);
}
%end

%hook CCUILabeledRoundButtonViewController
- (void)viewDidLayoutSubviews {
    %orig;
    CCTrimApplyConnectivityButtonStyle(self);
}
%end

%end

#pragma mark - Control Center background: blur + image

static NSString *const kCCTrimCCBackgroundViewKey = @"cctrim_cc_background_view";

static NSString *CCTrimCCBackgroundImagePath(void) {
    BOOL dark = NO;
    if (@available(iOS 13.0, *)) {
        UITraitCollection *tc = [UITraitCollection currentTraitCollection];
        dark = tc.userInterfaceStyle == UIUserInterfaceStyleDark;
    }
    NSString *name = dark ? @"BackgroundImageDark" : @"BackgroundImageLight";
    return [@"/var/mobile/Library/CCTrim" stringByAppendingPathComponent:name];
}

static void CCTrimSetMTMaterialBlur(id layer, double radius) {
    if (!layer) return;
    @try {
        NSNumber *r = @(radius);
        if ([layer respondsToSelector:@selector(setBlurRadius:)]) {
            ((void (*)(id, SEL, double))objc_msgSend)(layer, @selector(setBlurRadius:), radius);
        } else {
            [layer setValue:r forKey:@"blurRadius"];
        }
        CCTrimDiagNote(@"extra.bg.blur", [NSString stringWithFormat:@"%.1f", radius]);
    } @catch (__unused NSException *e) {}
}

static void CCTrimWalkLayersForBlur(CALayer *layer, double radius) {
    if (!layer) return;
    NSString *cls = NSStringFromClass([layer class]);
    if ([cls containsString:@"MTMaterialLayer"]) CCTrimSetMTMaterialBlur(layer, radius);
    for (CALayer *sub in layer.sublayers) CCTrimWalkLayersForBlur(sub, radius);
}

static void CCTrimApplyCCBackground(id vc) {
    if (!vc) return;
    @try {
        BOOL loaded = ((BOOL (*)(id, SEL))objc_msgSend)(vc, @selector(isViewLoaded));
        if (!loaded) return;
        UIView *host = ((UIView * (*)(id, SEL))objc_msgSend)(vc, @selector(view));
        UIImageView *bgView = objc_getAssociatedObject(vc, (__bridge const void *)kCCTrimCCBackgroundViewKey);
        if (!cctrimWantsBackground) {
            if (bgView) bgView.hidden = YES;
        } else {
            NSString *path = CCTrimCCBackgroundImagePath();
            UIImage *img = [UIImage imageWithContentsOfFile:path];
            if (img) {
                if (!bgView) {
                    bgView = [[UIImageView alloc] initWithFrame:host.bounds];
                    bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                    bgView.clipsToBounds = YES;
                    bgView.userInteractionEnabled = NO;
                    objc_setAssociatedObject(vc, (__bridge const void *)kCCTrimCCBackgroundViewKey,
                                             bgView, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    [host insertSubview:bgView atIndex:0];
                }
                bgView.hidden = NO;
                bgView.frame = host.bounds;
                bgView.image = img;
                bgView.contentMode = cctrimFillMode == 0 ? UIViewContentModeScaleAspectFill : UIViewContentModeScaleToFill;
                CCTrimDiagNote(@"extra.bg.image", @"applied");
            } else if (bgView) {
                bgView.hidden = YES;
            }
        }
        if (cctrimBlurEffect) {
            CCTrimWalkLayersForBlur(host.layer, cctrimBlurRadius);
        }
    } @catch (__unused NSException *e) {}
}

%group CCTrimBackgroundExtra

%hook CCUIModularControlCenterOverlayViewController
- (void)viewDidLoad {
    %orig;
    CCTrimApplyCCBackground(self);
}
- (void)viewDidLayoutSubviews {
    %orig;
    CCTrimApplyCCBackground(self);
}
- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    %orig(previousTraitCollection);
    CCTrimApplyCCBackground(self);
}
- (void)presentAnimated:(BOOL)animated withCompletionHandler:(id)completion {
    %orig(animated, completion);
    CCTrimApplyCCBackground(self);
}
%end

%end

#pragma mark - Install

void CCTrimInitConnectivityBackgroundHooks(void) {
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        (CFNotificationCallback)CCTrimReloadConnectivityBackgroundPrefs,
        CFSTR("com.cctrim.prefs.reload"), NULL, CFNotificationSuspensionBehaviorCoalesce);
    CCTrimReloadConnectivityBackgroundPrefs();
    static BOOL inited = NO;
    if (inited) return;
    inited = YES;
    dlopen("/System/Library/ControlCenter/Bundles/ConnectivityModule.bundle/ConnectivityModule", RTLD_NOW);
    if (NSClassFromString(@"CCUIConnectivityModuleViewController") ||
        NSClassFromString(@"CCUILabeledRoundButtonViewController")) {
        %init(CCTrimConnectivityExtra);
    }
    if (NSClassFromString(@"CCUIModularControlCenterOverlayViewController")) {
        %init(CCTrimBackgroundExtra);
    }
}
