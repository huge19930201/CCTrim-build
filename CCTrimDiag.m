#import "CCTrimDiag.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static BOOL gDiagInited = NO;
static NSMutableDictionary *gDiagHooks = nil;
static NSMutableDictionary *gDiagNotes = nil;
static NSMutableDictionary *gDiagFeatures = nil;
static NSArray<NSString *> *gDiagClasses = nil;
static NSArray<NSString *> *gDiagPrefKeys = nil;
static NSString *gDiagProcess = nil;
static NSInteger gDiagBumpTotal = 0;
static id gDiagLock = nil;

static NSString *CCTrimDiagTimestamp(void) {
    static NSDateFormatter *fmt = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        fmt = [[NSDateFormatter alloc] init];
        fmt.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    });
    return [fmt stringFromDate:[NSDate date]];
}

NSString *CCTrimDiagDirectory(void) {
    static NSString *dir = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *preferred = @"/var/mobile/Library/CCTrim/diag";
        [fm createDirectoryAtPath:preferred withIntermediateDirectories:YES attributes:nil error:nil];
        if ([fm isWritableFileAtPath:preferred]) {
            dir = preferred;
        } else {
            dir = @"/tmp";
        }
    });
    return dir;
}

static NSString *CCTrimDiagFileName(NSString *ext) {
    NSString *safe = gDiagProcess.length ? gDiagProcess : @"unknown";
    safe = [[safe componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"/ :"]] componentsJoinedByString:@"_"];
    return [NSString stringWithFormat:@"cctrim_diag_%@.%@", safe, ext];
}

static NSString *CCTrimDiagPath(NSString *ext) {
    return [CCTrimDiagDirectory() stringByAppendingPathComponent:CCTrimDiagFileName(ext)];
}

static void CCTrimDiagWriteData(NSData *data, NSString *ext) {
    if (!data) return;
    NSString *path = CCTrimDiagPath(ext);
    if (![data writeToFile:path atomically:YES]) {
        // Fallback when the preferred directory is not writable from this process.
        [[NSFileManager defaultManager] createDirectoryAtPath:@"/var/mobile/Library/CCTrim/diag"
                                  withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *tmp = [@"/tmp" stringByAppendingPathComponent:CCTrimDiagFileName(ext)];
        [data writeToFile:tmp atomically:YES];
    }
}

void CCTrimDiagFeature(NSString *name, BOOL implemented, BOOL enabled, NSString *detail) {
    if (!gDiagInited || name.length == 0) return;
    @synchronized (gDiagLock) {
        gDiagFeatures[name] = @{
            @"implemented": @(implemented),
            @"enabled": @(enabled),
            @"detail": detail ?: @""
        };
    }
}

void CCTrimDiagHookState(const char *hookName, NSString *state) {
    if (!gDiagInited || !hookName) return;
    NSString *name = [NSString stringWithUTF8String:hookName];
    if (!name) return;
    @synchronized (gDiagLock) {
        NSMutableDictionary *h = gDiagHooks[name];
        if (!h) {
            h = [NSMutableDictionary dictionary];
            gDiagHooks[name] = h;
            h[@"calls"] = @0;
        }
        h[@"state"] = state ?: @"";
    }
}

void CCTrimDiagBump(const char *hookName) {
    if (!gDiagInited || !hookName) return;
    NSString *name = [NSString stringWithUTF8String:hookName];
    if (!name) return;
    BOOL shouldFlush = NO;
    @synchronized (gDiagLock) {
        NSMutableDictionary *h = gDiagHooks[name];
        if (!h) {
            h = [NSMutableDictionary dictionary];
            gDiagHooks[name] = h;
            h[@"first"] = CCTrimDiagTimestamp();
            h[@"state"] = @"hooked";
        }
        NSInteger calls = [h[@"calls"] integerValue] + 1;
        h[@"calls"] = @(calls);
        h[@"last"] = CCTrimDiagTimestamp();
        gDiagBumpTotal++;
        shouldFlush = (calls == 1 || calls == 5);
    }
    if (shouldFlush) CCTrimDiagFlush();
}

void CCTrimDiagNote(NSString *key, NSString *value) {
    if (!gDiagInited || key.length == 0) return;
    BOOL isNew = NO;
    @synchronized (gDiagLock) {
        isNew = (gDiagNotes[key] == nil);
        gDiagNotes[key] = value ?: @"";
    }
    if (isNew) CCTrimDiagFlush();
}

void CCTrimDiagInit(void) {
    if (gDiagInited) return;
    gDiagLock = [[NSObject alloc] init];
    gDiagInited = YES;
    gDiagHooks = [NSMutableDictionary dictionary];
    gDiagNotes = [NSMutableDictionary dictionary];
    gDiagFeatures = [NSMutableDictionary dictionary];
    gDiagProcess = [[NSProcessInfo processInfo] processName] ?: @"unknown";
    gDiagNotes[@"diag.dir"] = CCTrimDiagDirectory();

    gDiagClasses = @[
        @"CCUIContentModuleContentContainerView",
        @"CCUIContentModuleContainerViewController",
        @"CCUIRoundButton",
        @"CCUIContinuousSliderView",
        @"CCUIButtonModuleView",
        @"CCUIButtonModuleViewController",
        @"MRUContinuousSliderView",
        @"MRUControlCenterView",
        @"MRUControlCenterButton",
        @"MRUNowPlayingView",
        @"MRUNowPlayingTransportControlsView",
        @"MRUNowPlayingLabelView",
        @"MRUTransportButton",
        @"HUGridCell",
        @"FCUIActivityControl",
        @"_FCUIAddActivityControl",
        @"CCUIDisplayModuleViewController",
        @"MRUVolumeViewController",
        @"SBElasticVolumeViewController",
        @"CCUIModuleSettingsManager",
        @"SBWidgetIcon",
        @"MTMaterialView",
        @"CCUIConnectivityModuleViewController",
        @"CCUILabeledRoundButtonViewController",
        @"CCUIDisplayBackgroundViewController",
        @"WFControlCenterStateMonitor",
        @"BluetoothManager",
        @"CCUIStatusUpdate",
        @"STUIStatusBarItem",
        @"STUIStatusBarVPNItem",
        @"_UIStatusBarIndicatorVPNItem",
        @"UIStatusBarIndicatorVPNItem",
        @"CCUIConnectivityModuleViewController",
        @"CCUILabeledRoundButtonViewController",
        @"CCUIModularControlCenterOverlayViewController"
    ];

    gDiagPrefKeys = @[
        @"wantsBorder", @"borderWidth", @"borderColor",
        @"wantsCornerRadius", @"cornerRadius", @"sliderCornerRadius",
        @"showPercentage", @"percentageSize", @"percentageX", @"percentageY",
        @"percentageMono", @"percentageUnit", @"percentageLowColor",
        @"percentageHighColor", @"percentageThreshold",
        @"wantsMediaLayout", @"iconScale", @"albumRadius", @"iconDistance",
        @"labelDistance", @"buttonDistance", @"placeholderY", @"disableAirPlayBackground",
        @"DisplayModuleEnable", @"enableHorizontalSliders",
        @"enabledOffwifi", @"enabledOffbluetooth", @"wantsStatusUpdate", @"wantsStatusVPN",
        @"connectivityModuleLayout", @"connectModSizeOption", @"elabledConnectivityModuleOrder",
        @"enabledConnectivityModuleColor", @"disabledConnectivityButtonBackground",
        @"connectivityButtonBackgroundMode", @"blurBackgroundEffect", @"blurBackgroundRadius",
        @"wantsBackground", @"fillMode"
    ];

    // sini (com.sini921.ccborder 1.1.2-44) parity checklist.
    CCTrimDiagFeature(@"边框 Borders", YES, YES, @"CCBorder 真实源码");
    CCTrimDiagFeature(@"圆角 Corners", YES, YES, @"CCBorder 真实源码");
    CCTrimDiagFeature(@"滑块百分比 Percentage", YES, YES, @"自研实时取值");
    CCTrimDiagFeature(@"播放器模块 MediaLayout", YES, YES, @"复刻 sini 媒体布局");
    CCTrimDiagFeature(@"滑块图标着色 GlyphColoring", NO, NO, @"已按要求彻底移除");
    CCTrimDiagFeature(@"连接模块颜色 ConnectivityColor", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"连接模块背景 ConnectivityBackground", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"连接模块排序 ConnectivityOrder", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"模块支持 ModuleSupport", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"专注模式 Focus", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"自定义背景 Background", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"顶部按钮 ActionsButton", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"状态栏 StatusBar", NO, NO, @"待复刻");
    CCTrimDiagFeature(@"系统与生效 Respring", YES, YES, @"已实现");

    CCTrimDiagFlush();
}

static NSString *CCTrimDiagTextReport(NSDictionary *report) {
    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"CCTrim 诊断报告\n"];
    [out appendFormat:@"时间: %@\n", report[@"time"]];
    [out appendFormat:@"进程: %@ (pid %@)  bundle: %@\n", report[@"process"], report[@"pid"], report[@"bundle"]];
    [out appendFormat:@"系统: iOS %@  设备: %@\n", report[@"ios"], report[@"device"]];
    [out appendFormat:@"\n== 功能清单 (sini 对照) ==\n"];
    NSDictionary *features = report[@"features"] ?: @{};
    for (NSString *name in [features.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        NSDictionary *f = features[name];
        [out appendFormat:@"%@ %@ | %@ | %@\n",
            [f[@"implemented"] boolValue] ? @"[已实现]" : @"[未实现]",
            name,
            [f[@"enabled"] boolValue] ? @"开" : @"关",
            f[@"detail"] ?: @""];
    }
    [out appendFormat:@"\n== 类检查 ==\n"];
    NSDictionary *classes = report[@"classes"] ?: @{};
    for (NSString *name in [classes.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        [out appendFormat:@"%@ %@\n", [classes[name] boolValue] ? @"✓" : @"✗", name];
    }
    [out appendFormat:@"\n== Hook 状态与调用次数 ==\n"];
    NSDictionary *hooks = report[@"hooks"] ?: @{};
    for (NSString *name in [hooks.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        NSDictionary *h = hooks[name];
        [out appendFormat:@"%@  calls=%@  state=%@  last=%@\n", name, h[@"calls"], h[@"state"] ?: @"", h[@"last"] ?: @"-"];
    }
    [out appendFormat:@"\n== 探测记录 ==\n"];
    NSDictionary *notes = report[@"notes"] ?: @{};
    for (NSString *key in [notes.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        [out appendFormat:@"%@ = %@\n", key, notes[key]];
    }
    [out appendFormat:@"\n== 当前偏好值 ==\n"];
    NSDictionary *prefs = report[@"prefs"] ?: @{};
    for (NSString *key in [prefs.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        [out appendFormat:@"%@ = %@\n", key, prefs[key]];
    }
    return out;
}

void CCTrimDiagFlush(void) {
    if (!gDiagInited) return;
    static NSObject *flushLock = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ flushLock = [[NSObject alloc] init]; });
    @synchronized (flushLock) {
        NSMutableDictionary *report = [NSMutableDictionary dictionary];
        report[@"time"] = CCTrimDiagTimestamp();
        report[@"process"] = gDiagProcess ?: @"unknown";
        report[@"pid"] = @([[NSProcessInfo processInfo] processIdentifier]);
        report[@"ios"] = [[UIDevice currentDevice] systemVersion] ?: @"";
        report[@"device"] = [[UIDevice currentDevice] model] ?: @"";
        report[@"bundle"] = [[NSBundle mainBundle] bundleIdentifier] ?: @"";
        report[@"bumpTotal"] = @(gDiagBumpTotal);

        NSMutableDictionary *classes = [NSMutableDictionary dictionary];
        for (NSString *c in gDiagClasses) {
            classes[c] = @(objc_getClass(c.UTF8String) != nil);
        }
        report[@"classes"] = classes;

        @synchronized (gDiagLock) {
            report[@"hooks"] = [gDiagHooks copy];
            report[@"notes"] = [gDiagNotes copy];
            report[@"features"] = [gDiagFeatures copy];
        }

        NSMutableDictionary *prefs = [NSMutableDictionary dictionary];
        for (NSString *key in gDiagPrefKeys) {
            id v = CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR("com.cctrim.prefs")));
            prefs[key] = v ? [v description] : @"<nil>";
        }
        report[@"prefs"] = prefs;

        NSData *json = [NSJSONSerialization dataWithJSONObject:report options:NSJSONWritingPrettyPrinted error:nil];
        CCTrimDiagWriteData(json, @"json");
        NSString *txt = CCTrimDiagTextReport(report);
        CCTrimDiagWriteData([txt dataUsingEncoding:NSUTF8StringEncoding], @"txt");
    }
}
