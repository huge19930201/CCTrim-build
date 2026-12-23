#import "CCTrimSettings.h"
#import "CCTrimUtils.h"

NSString *const CCTrimPreferencesDomain = @"com.cctrim.prefs";
NSString *const CCTrimSettingsDidChangeNotification = @"CCTrimSettingsDidChangeNotification";

static void CCTrimPrefsChangedCallback(CFNotificationCenterRef center, void *observer,
                                       CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    (void)center; (void)name; (void)object; (void)userInfo;
    CCTrimSettings *s = (__bridge CCTrimSettings *)observer;
    [s reload];
    [[NSNotificationCenter defaultCenter] postNotificationName:CCTrimSettingsDidChangeNotification object:s];
}

#define CT_BOOL(P, K)   - (BOOL)P { return [self boolKey:@#K]; }
#define CT_INT(P, K)    - (NSInteger)P { return [self integerKey:@#K]; }
#define CT_DBL(P, K)    - (CGFloat)P { return [self doubleKey:@#K]; }
#define CT_STR(P, K, D) - (NSString *)P { return [self stringKey:@#K] ?: D; }
#define CT_COL(P, K, D) - (UIColor *)P { return [self colorForKey:@#K fallback:D]; }

@implementation CCTrimSettings {
    NSDictionary<NSString *, UIColor *> *_connectivityColors;
    UIColor *_useBorderColor;
    UIColor *_labeltextcolor, *_labeltextpluscolor;
    NSArray<NSString *> *_buttonOrder;
}

+ (instancetype)sharedInstance {
    static CCTrimSettings *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[self alloc] init]; });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _defaults = [[NSUserDefaults alloc] initWithSuiteName:CCTrimPreferencesDomain];
        [_defaults registerDefaults:@{
            @"enabledCCTrim": @NO, @"useBorderWidth": @4.0, @"useBorderColor": @"#A9A9A9:100",
            @"sliderCornerRadius": @28.0, @"otherCornerRadius": @36.0,
            @"showPercentage": @YES, @"percentageSize": @21.0, @"percentageX": @0.0,
            @"percentageY": @0.0, @"percentageMono": @YES, @"percentageUnit": @"%",
            @"percentageLowColor": @"#FFFFFF:100", @"percentageHighColor": @"#FFD166:100",
            @"percentageThreshold": @50.0,
            @"wantsMediaLayout": @YES, @"iconScale": @0.0, @"albumRadius": @0.0,
            @"iconDistance": @0.0, @"labelDistance": @0.0, @"buttonDistance": @0.0,
            @"placeholderY": @0.0, @"disableAirPlayBackground": @NO,
            @"labeltextsize": @16.0, @"DisplayUnit": @"⌀", @"UseMonospacedFont": @"0",
            @"labeltextcolor": @"#FFFFFF:100", @"labeltextpluscolor": @"#000000:100",
            @"connectModSizeOption": @0, @"connectivityButtonBackgroundMode": @0,
            @"blurBackgroundRadius": @4.0, @"buttonIconSize": @13.0, @"buttonX": @15.0,
            @"moduleBlurBackgroundAlpha": @0.8, @"userFCModuleTitle": @"专注模式",
            @"DisplayModuleEnable": @YES, @"enableHorizontalSliders": @NO,
            @"fillMode": @"0", @"airplaneColor": @"#FF9500:100", @"cellulardataColor": @"#34C759:100",
            @"wifiColor": @"#007AFF:100", @"bluetoothColor": @"#007AFF:100",
            @"airdropColor": @"#007AFF:100", @"hotspotColor": @"#34C759:100"
        }];
        [self updateUIColorPropertiesIfNeeded];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        (__bridge void *)self, CCTrimPrefsChangedCallback,
                                        CFSTR("com.cctrim.prefs.reload"), NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
    }
    return self;
}

- (void)reload {
    [_defaults synchronize];
    [self updateUIColorPropertiesIfNeeded];
}
- (id)prefValue:(NSString *)key {
    CFPropertyListRef v = CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)CCTrimPreferencesDomain);
    return v ? (__bridge_transfer id)v : nil;
}
- (BOOL)boolKey:(NSString *)key {
    id v = [self prefValue:key];
    if (v) return [v boolValue];
    return [_defaults boolForKey:key];
}
- (NSInteger)integerKey:(NSString *)key {
    id v = [self prefValue:key];
    if (v) return [v integerValue];
    return [_defaults integerForKey:key];
}
- (double)doubleKey:(NSString *)key {
    id v = [self prefValue:key];
    if (v) return [v doubleValue];
    return [_defaults doubleForKey:key];
}
- (NSString *)stringKey:(NSString *)key {
    id v = [self prefValue:key];
    if (v) return [v isKindOfClass:[NSString class]] ? v : [v stringValue];
    return [_defaults stringForKey:key];
}
- (UIColor *)colorForKey:(NSString *)key fallback:(NSString *)fallbackHex {
    NSString *hex = [self stringKey:key];
    return CCTrimColorFromHex(hex.length ? hex : fallbackHex);
}

- (void)updateUIColorPropertiesIfNeeded {
    _useBorderColor = [self colorForKey:@"useBorderColor" fallback:@"#A9A9A9:100"];
    _labeltextcolor = [self colorForKey:@"labeltextcolor" fallback:@"#FFFFFF:100"];
    _labeltextpluscolor = [self colorForKey:@"labeltextpluscolor" fallback:@"#000000:100"];
    _connectivityColors = @{
        @"airplaneButton": [self colorForKey:@"airplaneColor" fallback:@"#FF9500:100"],
        @"cellularDataButton": [self colorForKey:@"cellulardataColor" fallback:@"#34C759:100"],
        @"wifiButton": [self colorForKey:@"wifiColor" fallback:@"#007AFF:100"],
        @"bluetoothButton": [self colorForKey:@"bluetoothColor" fallback:@"#007AFF:100"],
        @"airDropButton": [self colorForKey:@"airdropColor" fallback:@"#007AFF:100"],
        @"hotspotButton": [self colorForKey:@"hotspotColor" fallback:@"#34C759:100"]
    };
    NSArray *saved = [_defaults arrayForKey:@"buttonOrder"];
    _buttonOrder = (saved.count == 6) ? saved :
        @[@"airplaneButton", @"cellularDataButton", @"wifiButton",
          @"bluetoothButton", @"airDropButton", @"hotspotButton"];
}

CT_BOOL(enabled, enabledCCTrim)
CT_BOOL(wantsBorder, wantsBorder)
CT_DBL(useBorderWidth, useBorderWidth)
CT_COL(useBorderColor, useBorderColor, @"#A9A9A9:100")
CT_BOOL(wantsCornerRadius, wantsCornerRadius)
CT_DBL(sliderCornerRadius, sliderCornerRadius)
CT_DBL(otherCornerRadius, otherCornerRadius)
CT_BOOL(wantsTapGesture, wantsTapGesture)
CT_BOOL(enabledSystemExpand, enabledSystemExpand)
CT_BOOL(DisplayModuleEnable, DisplayModuleEnable)
CT_BOOL(wantsLabeltext, wantsLabeltext)
CT_BOOL(UseMonospacedFont, UseMonospacedFont)
CT_STR(DisplayUnit, DisplayUnit, @"⌀")
CT_DBL(labeltextsize, labeltextsize)
CT_DBL(labeltextX, labeltextX)
CT_DBL(labeltextY, labeltextY)
CT_COL(labeltextcolor, labeltextcolor, @"#FFFFFF:100")
CT_COL(labeltextpluscolor, labeltextpluscolor, @"#000000:100")
CT_BOOL(connectivityModuleLayout, connectivityModuleLayout)
CT_INT(connectModSizeOption, connectModSizeOption)
CT_BOOL(elabledConnectivityModuleOrder, elabledConnectivityModuleOrder)
CT_BOOL(enabledConnectivityModuleColor, enabledConnectivityModuleColor)
CT_BOOL(disabledConnectivityButtonBackground, disabledConnectivityButtonBackground)
CT_INT(connectivityButtonBackgroundMode, connectivityButtonBackgroundMode)
CT_BOOL(enabledOffwifi, enabledOffwifi)
CT_BOOL(enabledOffbluetooth, enabledOffbluetooth)
CT_BOOL(wantsMedia, wantsMedia)
CT_BOOL(likaixin, likaixin)
CT_DBL(iconScale, iconScale)
CT_DBL(albumRadius, albumRadius)
CT_DBL(iconDistance, iconDistance)
CT_DBL(labelDistance, labelDistance)
CT_DBL(placeholderY, placeholderY)
CT_DBL(buttonDistance, buttonDistance)
CT_BOOL(customizefcmoduleTitle, customizefcmoduleTitle)
CT_STR(userFCModuleTitle, userFCModuleTitle, @"专注模式")
CT_BOOL(disabledfcmoduleHightedBackground, disabledfcmoduleHightedBackground)
CT_BOOL(enabledModuleSupport, enabledModuleSupport)
CT_BOOL(enableHorizontalSliders, enableHorizontalSliders)
CT_BOOL(moduleBlurBackgroundEffect, moduleBlurBackgroundEffect)
CT_DBL(moduleBlurBackgroundAlpha, moduleBlurBackgroundAlpha)
CT_BOOL(disabledmoduleHightedBackground, disabledmoduleHightedBackground)
CT_BOOL(enabledActionsButton, enabledActionsButton)
CT_DBL(buttonIconSize, buttonIconSize)
CT_DBL(buttonX, buttonX)
CT_BOOL(blurBackgroundEffect, blurBackgroundEffect)
CT_DBL(blurBackgroundRadius, blurBackgroundRadius)
CT_BOOL(wantsBackground, wantsBackground)
CT_INT(fillMode, fillMode)
CT_BOOL(wantsStatusUpdate, wantsStatusUpdate)
CT_BOOL(wantsStatusVPN, wantsStatusVPN)

- (NSArray<NSString *> *)buttonOrder { return _buttonOrder; }
- (NSDictionary<NSString *, UIColor *> *)connectivityColors { return _connectivityColors; }

@end
