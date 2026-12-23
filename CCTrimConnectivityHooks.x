// CCTrim - 其他实用功能（按 com.sini921.ccborder 1.1.2-44 原版反汇编对齐）
//  1) 彻底关闭 WiFi      : WFControlCenterStateMonitor.forceAirplaneMode / _airplaneModeEnabled
//  2) 彻底关闭蓝牙       : BluetoothManager._state (int) 直接写 3 + BluetoothStateChangedNotification
//  3) 隐藏状态栏提示     : CCUIStatusUpdate.statusUpdateWithMessage:type: / _initWithMessage:type:
//  4) 隐藏状态栏 VPN     : STUIStatusBarItem.canEnableDisplayItem:fromData: / _UIStatusBarIndicatorVPNItem
// 所有开关通过 com.cctrim.prefs.reload 实时生效，不需要注销 SpringBoard。
#import <substrate.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import "CCTrimDiag.h"

static BOOL cctrimOffWifi = NO;
static BOOL cctrimOffBluetooth = NO;
static BOOL cctrimHideStatusUpdate = NO;
static BOOL cctrimHideStatusVPN = NO;

// ccBorder 通过 WFControlCenterStateMonitor 的 forceAirplaneMode 属性传递「强制关闭 WiFi」状态。
// 用全局布尔实现 getter/setter，避免标志挂在类对象、_airplaneModeEnabled 却在实例上读取的错配。
static BOOL cctrimForceAirplane = NO;

static BOOL CCTrimForceAirplaneGetter(id self, SEL _cmd) {
    (void)self; (void)_cmd;
    return cctrimForceAirplane;
}

static void CCTrimForceAirplaneSetter(id self, SEL _cmd, BOOL on) {
    (void)self; (void)_cmd;
    cctrimForceAirplane = on;
    CCTrimDiagNote(@"extra.wifi.force", on ? @"yes" : @"no");
}

@interface WFControlCenterStateMonitor : NSObject
@property (nonatomic, assign) BOOL forceAirplaneMode;
- (BOOL)_airplaneModeEnabled;
@end

@interface CCUIConnectivityWifiViewController : UIViewController
- (void)performAction:(id)sender;
@end

@interface CCUIConnectivityBluetoothViewController : UIViewController
- (void)performAction:(id)sender;
@end

@interface BluetoothManager : NSObject
+ (void)bluetoothStateActionWithCompletion:(id)completion;
@end

@interface CCUIStatusUpdate : NSObject
+ (id)statusUpdateWithMessage:(id)message type:(long long)type;
- (id)_initWithMessage:(id)message type:(long long)type;
@end

@interface STUIStatusBarItem : NSObject
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
@end

@interface STUIStatusBarVPNItem : STUIStatusBarItem
- (id)imageNameForUpdate:(id)update;
- (id)systemImageNameForUpdate:(id)update;
@end

@interface _UIStatusBarIndicatorVPNItem : STUIStatusBarItem
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
- (id)imageNameForUpdate:(id)update;
- (id)systemImageNameForUpdate:(id)update;
@end

// iOS 16.3 上还可能存在不带下划线前缀的 UIKit 状态栏 VPN 项
@interface UIStatusBarIndicatorVPNItem : NSObject
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
- (id)imageNameForUpdate:(id)update;
- (id)systemImageNameForUpdate:(id)update;
@end

#pragma mark - WiFi: 强制飞行标志（ccBorder 原版 0xc0e0–0xc360）

// 尽量从 WiFiKit 读取点击前的 WiFi 开关状态；读不到时退回按标志翻转
static BOOL CCTrimWifiCurrentlyEnabled(id vc) {
    Class wifiMgr = NSClassFromString(@"WFWiFiManager");
    if (wifiMgr && [wifiMgr respondsToSelector:@selector(sharedInstance)]) {
        id inst = ((id (*)(id, SEL))objc_msgSend)(wifiMgr, @selector(sharedInstance));
        if ([inst respondsToSelector:@selector(isWiFiEnabled)])
            return ((BOOL (*)(id, SEL))objc_msgSend)(inst, @selector(isWiFiEnabled));
        if ([inst respondsToSelector:@selector(wifiEnabled)])
            return ((BOOL (*)(id, SEL))objc_msgSend)(inst, @selector(wifiEnabled));
    }
    if ([vc respondsToSelector:@selector(isSelected)])
        return ((BOOL (*)(id, SEL))objc_msgSend)(vc, @selector(isSelected));
    if ([vc respondsToSelector:@selector(glyphState)]) {
        long st = ((long (*)(id, SEL))objc_msgSend)(vc, @selector(glyphState));
        return st != 0;
    }
    return !cctrimForceAirplane;
}

%group CCTrimExtraWifi

%hook WFControlCenterStateMonitor
// 伪装成「飞行模式已开」，让 WiFiKit 彻底停掉 WiFi 且不会自动重新打开
- (BOOL)_airplaneModeEnabled {
    if (cctrimOffWifi && cctrimForceAirplane) return YES;
    return %orig;
}
%end

%hook CCUIConnectivityWifiViewController
- (void)performAction:(id)sender {
    BOOL wasOn = cctrimOffWifi ? CCTrimWifiCurrentlyEnabled(self) : NO;
    %orig;
    if (!cctrimOffWifi) {
        cctrimForceAirplane = NO;
        return;
    }
    // 刚把 WiFi 关掉 → 置强制标志；刚重新打开 → 清标志
    cctrimForceAirplane = !wasOn;
    CCTrimDiagNote(@"extra.wifi.force", cctrimForceAirplane ? @"yes" : @"no");
}
%end

%end

#pragma mark - Bluetooth: _state (int) 直接写 3（ccBorder 原版 0xc3ec）

// ccBorder 对 BluetoothManager 的 _state ivar（类型编码 "i"）直接写整数 3，
// 不用 KVC / object_setIvar 传 NSValue（那会把对象指针写进 int ivar）。
static BOOL CCTrimWriteIntIvar(id target, Class ivarClass, const char *name, int value) {
    if (!target || !ivarClass) return NO;
    Ivar iv = class_getInstanceVariable(ivarClass, name);
    if (!iv) return NO;
    const char *enc = ivar_getTypeEncoding(iv);
    if (!enc || (enc[0] != 'i' && enc[0] != 'I')) return NO;
    ptrdiff_t off = ivar_getOffset(iv);
    *(int *)((uint8_t *)(__bridge void *)target + off) = value;
    return YES;
}

static void CCTrimBluetoothForceOff(void) {
    Class bm = NSClassFromString(@"BluetoothManager");
    if (!bm) return;

    // _state 是实例 ivar（编码 "i"），绝不能拿类对象当实例按 ivar 偏移写入，
    // 否则会踩坏 Class 内存；只写 sharedInstance 真实实例。
    BOOL wrote = NO;
    if ([bm respondsToSelector:@selector(sharedInstance)]) {
        id shared = ((id (*)(id, SEL))objc_msgSend)(bm, @selector(sharedInstance));
        if (shared) {
            wrote = CCTrimWriteIntIvar(shared, bm, "_state", 3);
        }
    }
    CCTrimDiagNote(@"extra.bt.force", wrote ? @"_state=3 (int ivar)" : @"_state ivar not found");

    [[NSNotificationCenter defaultCenter] postNotificationName:@"BluetoothStateChangedNotification" object:nil];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("BluetoothStateChangedNotification"), NULL, NULL, YES);
}

%group CCTrimExtraBluetooth

%hook BluetoothManager
+ (void)bluetoothStateActionWithCompletion:(id)completion {
    %orig;
    if (cctrimOffBluetooth) CCTrimBluetoothForceOff();
}
%end

%hook CCUIConnectivityBluetoothViewController
- (void)performAction:(id)sender {
    %orig;
    if (cctrimOffBluetooth) CCTrimBluetoothForceOff();
}
%end

%end

#pragma mark - 状态栏提示（ccBorder 原版 0x9ca4 / 0x9cac：直接返回 nil）

%group CCTrimExtraStatus

%hook CCUIStatusUpdate
+ (id)statusUpdateWithMessage:(id)message type:(long long)type {
    if (cctrimHideStatusUpdate) {
        CCTrimDiagNote(@"extra.statusUpdate", @"hidden");
        return nil;
    }
    return %orig;
}
- (id)_initWithMessage:(id)message type:(long long)type {
    if (cctrimHideStatusUpdate) return nil;
    return %orig;
}
%end

%end

#pragma mark - 状态栏 VPN（ccBorder 原版 0x9c80 / 0x9d3c）

static BOOL CCTrimIsVPNIdentifier(id item) {
    if (!item) return NO;
    NSString *iden = nil;
    if ([item respondsToSelector:@selector(identifier)]) {
        id value = ((id (*)(id, SEL))objc_msgSend)(item, @selector(identifier));
        if ([value isKindOfClass:NSString.class]) iden = value;
    }
    if (!iden && [item respondsToSelector:@selector(itemIdentifier)]) {
        id value = ((id (*)(id, SEL))objc_msgSend)(item, @selector(itemIdentifier));
        if ([value isKindOfClass:NSString.class]) iden = value;
    }
    return (iden != nil && [iden rangeOfString:@"VPN" options:NSCaseInsensitiveSearch].location != NSNotFound);
}

static BOOL CCTrimIsVPNItem(id item) {
    if (!item) return NO;
    Class vpn = NSClassFromString(@"STUIStatusBarVPNItem");
    Class legacy = NSClassFromString(@"_UIStatusBarIndicatorVPNItem");
    Class alt = NSClassFromString(@"STUIStatusBarIndicatorVPNItem");
    if (object_isClass(item)) {
        Class c = (Class)item;
        if (vpn && [c isSubclassOfClass:vpn]) return YES;
        if (legacy && [c isSubclassOfClass:legacy]) return YES;
        if (alt && [c isSubclassOfClass:alt]) return YES;
        return CCTrimIsVPNIdentifier(c);
    }
    if (vpn && [item isKindOfClass:vpn]) return YES;
    if (legacy && [item isKindOfClass:legacy]) return YES;
    if (alt && [item isKindOfClass:alt]) return YES;
    return CCTrimIsVPNIdentifier(item);
}

// ccBorder 0x9cb4 的 +canEnableDisplayItem:fromData:  replacements 判断的是
// 接收者 self（例如 [STUIStatusBarVPNItem canEnableDisplayItem:...] 的 self 是 VPN 类），
// 不是第一个参数 item；iOS 16.3 的「VPN」文字徽标还会走 stringForUpdate: 等路径。
%group CCTrimExtraVPN

%hook STUIStatusBarItem
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN && CCTrimIsVPNItem(self)) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (STUIStatusBarItem -canEnable)");
        return NO;
    }
    return %orig;
}
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN && (CCTrimIsVPNItem(self) || CCTrimIsVPNItem(item))) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (STUIStatusBarItem +canEnable)");
        return NO;
    }
    return %orig;
}
- (id)imageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN && CCTrimIsVPNItem(self)) return nil;
    return %orig;
}
- (id)systemImageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN && CCTrimIsVPNItem(self)) return nil;
    return %orig;
}
- (id)stringForUpdate:(id)update {
    if (cctrimHideStatusVPN && CCTrimIsVPNItem(self)) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (STUIStatusBarItem stringForUpdate)");
        return nil;
    }
    return %orig;
}
- (id)attributedStringForUpdate:(id)update {
    if (cctrimHideStatusVPN && CCTrimIsVPNItem(self)) return nil;
    return %orig;
}
- (id)titleForUpdate:(id)update {
    if (cctrimHideStatusVPN && CCTrimIsVPNItem(self)) return nil;
    return %orig;
}
%end

%hook STUIStatusBarVPNItem
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (STUIStatusBarVPNItem +canEnable)");
        return NO;
    }
    return %orig;
}
- (id)imageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)systemImageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)stringForUpdate:(id)update {
    if (cctrimHideStatusVPN) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (STUIStatusBarVPNItem stringForUpdate)");
        return nil;
    }
    return %orig;
}
- (id)attributedStringForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)titleForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
%end

%hook _UIStatusBarIndicatorVPNItem
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (_UIStatusBarIndicatorVPNItem +canEnable)");
        return NO;
    }
    return %orig;
}
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (_UIStatusBarIndicatorVPNItem -canEnable)");
        return NO;
    }
    return %orig;
}
- (id)imageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)systemImageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)stringForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)attributedStringForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)titleForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
%end

%hook UIStatusBarIndicatorVPNItem
+ (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (UIStatusBarIndicatorVPNItem +canEnable)");
        return NO;
    }
    return %orig;
}
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    if (cctrimHideStatusVPN) {
        CCTrimDiagNote(@"extra.vpn", @"hidden (UIStatusBarIndicatorVPNItem -canEnable)");
        return NO;
    }
    return %orig;
}
- (id)imageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)systemImageNameForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)stringForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)attributedStringForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
- (id)titleForUpdate:(id)update {
    if (cctrimHideStatusVPN) return nil;
    return %orig;
}
%end

%end

#pragma mark - 偏好读取与安装

static void CCTrimReloadExtraPrefs(void) {
    CFStringRef domain = CFSTR("com.cctrim.prefs");
    CFPreferencesAppSynchronize(domain);
#define CCTRM_READ_BOOL(_key, _var) do { \
    CFTypeRef raw = CFPreferencesCopyAppValue(CFSTR(_key), domain); \
    if (raw) { \
        CFTypeID tid = CFGetTypeID(raw); \
        if (tid == CFBooleanGetTypeID()) _var = CFBooleanGetValue((CFBooleanRef)raw); \
        else if (tid == CFNumberGetTypeID()) { \
            _var = [(__bridge NSNumber *)raw boolValue]; \
        } \
        CFRelease(raw); \
    } \
} while (0)

    CCTRM_READ_BOOL("enabledOffwifi", cctrimOffWifi);
    CCTRM_READ_BOOL("enabledOffbluetooth", cctrimOffBluetooth);
    CCTRM_READ_BOOL("wantsStatusUpdate", cctrimHideStatusUpdate);
    CCTRM_READ_BOOL("wantsStatusVPN", cctrimHideStatusVPN);
#undef CCTRM_READ_BOOL

    // 关闭总开关时撤销强制飞行标志
    if (!cctrimOffWifi) cctrimForceAirplane = NO;
    CCTrimDiagNote(@"extra.flags", [NSString stringWithFormat:@"wifi=%d bt=%d status=%d vpn=%d forceAirplane=%d",
        cctrimOffWifi, cctrimOffBluetooth, cctrimHideStatusUpdate, cctrimHideStatusVPN, cctrimForceAirplane]);
    CCTrimDiagFlush();
}

static void CCTrimInstallExtraGroups(void) {
    static BOOL wifiInited = NO, btInited = NO, statusInited = NO, vpnInited = NO;
    static int tries = 0;

    // 与 ccBorder 原版一致：先显式 dlopen 私有框架，再查类并挂载附加方法
    dlopen("/System/Library/PrivateFrameworks/WiFiKit.framework/WiFiKit", RTLD_NOW);
    dlopen("/System/Library/PrivateFrameworks/BluetoothManager.framework/BluetoothManager", RTLD_NOW);

    Class monitor = NSClassFromString(@"WFControlCenterStateMonitor");
    if (!wifiInited && monitor && NSClassFromString(@"CCUIConnectivityWifiViewController")) {
        // ccBorder 0xc160–0xc1ec：给 WFControlCenterStateMonitor 增加 forceAirplaneMode 属性与方法
        objc_property_attribute_t attrs[] = { { "T", "B" } };
        class_addProperty(monitor, "forceAirplaneMode", attrs, 1);
        class_addMethod(monitor, @selector(forceAirplaneMode),
                        (IMP)CCTrimForceAirplaneGetter, "B@:");
        class_addMethod(monitor, @selector(setForceAirplaneMode:),
                        (IMP)CCTrimForceAirplaneSetter, "v@:B");
        %init(CCTrimExtraWifi);
        wifiInited = YES;
    }
    if (!btInited && NSClassFromString(@"BluetoothManager")) {
        %init(CCTrimExtraBluetooth);
        btInited = YES;
    }
    if (!statusInited && NSClassFromString(@"CCUIStatusUpdate")) {
        %init(CCTrimExtraStatus);
        statusInited = YES;
    }
    BOOL stItem = NSClassFromString(@"STUIStatusBarItem") != Nil;
    BOOL underscoreVPN = NSClassFromString(@"_UIStatusBarIndicatorVPNItem") != Nil;
    BOOL plainVPN = NSClassFromString(@"UIStatusBarIndicatorVPNItem") != Nil;
    BOOL stVPN = NSClassFromString(@"STUIStatusBarVPNItem") != Nil;
    if (!vpnInited && (stItem || underscoreVPN || plainVPN || stVPN)) {
        %init(CCTrimExtraVPN);
        vpnInited = YES;
        CCTrimDiagNote(@"extra.vpn.inited", @"yes");
    }

    CCTrimDiagNote(@"extra.groups", [NSString stringWithFormat:
        @"tries=%d wifi=%d bt=%d status=%d vpn=%d vpnClasses(STItem=%d _UI=%d UI=%d STVPN=%d)",
        tries, wifiInited, btInited, statusInited, vpnInited, stItem, underscoreVPN, plainVPN, stVPN]);
    if ((wifiInited && btInited && statusInited && vpnInited) || tries++ >= 40) {
        CCTrimDiagFlush();
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        CCTrimInstallExtraGroups();
    });
}

void CCTrimInitConnectivityHooks(void) {
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        (CFNotificationCallback)CCTrimReloadExtraPrefs,
        CFSTR("com.cctrim.prefs.reload"), NULL, CFNotificationSuspensionBehaviorCoalesce);
    CCTrimReloadExtraPrefs();
    CCTrimInstallExtraGroups();
}
