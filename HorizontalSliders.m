// Ported to Objective-C from NightwindDev/HorizontalSliders (MIT License, Copyright (c) 2025 Nightwind)
// Gated by the "enableHorizontalSliders" preference.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <substrate.h>
#import "CCTrimSettings.h"
#import "CCTrimUtils.h"
#import "CCTrimDiag.h"

typedef struct {
    NSUInteger width;
    NSUInteger height;
} CCTrimLayoutSize;

static IMP gAxisOrig = NULL;
static IMP gGlyphCenterOrig = NULL;
static IMP gSettingsOrig = NULL;
static IMP gGridSizeOrig = NULL;
static BOOL gHorizontalInstalled = NO;

static BOOL CCTrimIsMinimizedInCC(UIView *target) {
    Class containerClass = objc_getClass("CCUIContentModuleContainerViewController");
    if (!containerClass) return NO;
    SEL vcSel = NSSelectorFromString(@"_viewControllerForAncestor");
    id vc = nil;
    if ([target.superview respondsToSelector:vcSel]) {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        vc = [target.superview performSelector:vcSel];
        #pragma clang diagnostic pop
    }
    if (![vc isKindOfClass:containerClass] && [target.superview.superview respondsToSelector:vcSel]) {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        vc = [target.superview.superview performSelector:vcSel];
        #pragma clang diagnostic pop
    }
    if (![vc isKindOfClass:containerClass]) return NO;
    SEL expandedSel = NSSelectorFromString(@"isExpanded");
    BOOL expanded = NO;
    if ([vc respondsToSelector:expandedSel]) {
        NSMethodSignature *sig = [vc methodSignatureForSelector:expandedSel];
        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
        inv.selector = expandedSel;
        [inv invokeWithTarget:vc];
        [inv getReturnValue:&expanded];
    }
    return !expanded;
}

static NSInteger CCTrimAxisHook(id self, SEL _cmd) {
    CCTrimDiagBump("hsliders.CCUIContinuousSliderView.axis");
    NSInteger (*orig)(id, SEL) = (NSInteger (*)(id, SEL))gAxisOrig;
    BOOL enabled = [[CCTrimSettings sharedInstance] enableHorizontalSliders];
    CCTrimDiagNote(@"hsliders.axis.enabled", enabled ? @"1" : @"0");
    if (enabled && CCTrimIsMinimizedInCC((UIView *)self)) {
        return 1; // horizontal
    }
    return orig ? orig(self, _cmd) : 0;
}

static CGPoint CCTrimGlyphCenterHook(id self, SEL _cmd) {
    CCTrimDiagBump("hsliders.CCUIContinuousSliderView.glyphCenter");
    CGPoint (*orig)(id, SEL) = (CGPoint (*)(id, SEL))gGlyphCenterOrig;
    CGPoint center = orig ? orig(self, _cmd) : CGPointZero;
    if ([[CCTrimSettings sharedInstance] enableHorizontalSliders] &&
        CCTrimIsMinimizedInCC((UIView *)self)) {
        CGFloat offset = CCTrimIsIOSAtLeast(17) ? -10.0 : 10.0;
        center.x += offset;
    }
    return center;
}

static id CCTrimModuleSettingsHook(id self, SEL _cmd, NSString *identifier, CCTrimLayoutSize prototypeSize) {
    CCTrimDiagBump("hsliders.CCUIModuleSettingsManager.moduleSettings");
    id (*orig)(id, SEL, NSString *, CCTrimLayoutSize) = (id (*)(id, SEL, NSString *, CCTrimLayoutSize))gSettingsOrig;
    BOOL enabled = [[CCTrimSettings sharedInstance] enableHorizontalSliders];
    BOOL isTarget = [identifier isEqualToString:@"com.apple.control-center.DisplayModule"] ||
                    [identifier isEqualToString:@"com.apple.mediaremote.controlcenter.audio"];
    if (enabled && isTarget) {
        Class settingsClass = objc_getClass("CCUIModuleSettings");
        SEL initSel = NSSelectorFromString(@"initWithPortraitLayoutSize:landscapeLayoutSize:");
        if (settingsClass && [settingsClass instancesRespondToSelector:initSel]) {
            id settings = [settingsClass alloc];
            NSMethodSignature *sig = [settings methodSignatureForSelector:initSel];
            if (sig) {
                NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
                inv.selector = initSel;
                CCTrimLayoutSize size = {2, 1};
                [inv setArgument:&size atIndex:2];
                [inv setArgument:&size atIndex:3];
                [inv invokeWithTarget:settings];
                __unsafe_unretained id result = nil;
                [inv getReturnValue:&result];
                if (result) return result;
            }
        }
    }
    return orig ? orig(self, _cmd, identifier, prototypeSize) : nil;
}

static NSString *CCTrimGridSizeClassHook(id self, SEL _cmd) {
    CCTrimDiagBump("hsliders.SBWidgetIcon.gridSizeClass");
    NSString *(*orig)(id, SEL) = (NSString *(*)(id, SEL))gGridSizeOrig;
    NSString *result = orig ? orig(self, _cmd) : nil;
    if (![[CCTrimSettings sharedInstance] enableHorizontalSliders]) return result;
    Class iconElementClass = objc_getClass("CCUIModuleIconElement");
    SEL dataSel = NSSelectorFromString(@"_bestDataSource");
    id dataSource = nil;
    if ([self respondsToSelector:dataSel]) {
        #pragma clang diagnostic push
        #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        dataSource = [self performSelector:dataSel];
        #pragma clang diagnostic pop
    }
    SEL moduleSel = NSSelectorFromString(@"moduleIdentifier");
    if (!iconElementClass || ![dataSource isKindOfClass:iconElementClass] ||
        ![dataSource respondsToSelector:moduleSel]) return result;
    NSString *identifier = nil;
    #pragma clang diagnostic push
    #pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    identifier = [dataSource performSelector:moduleSel];
    #pragma clang diagnostic pop
    if ([identifier isEqualToString:@"com.apple.control-center.DisplayModule"] ||
        [identifier isEqualToString:@"com.apple.mediaremote.controlcenter.audio"]) {
        return @"CCUIIconGridSizeClassSmallWide";
    }
    return result;
}

void CCTrimInstallHorizontalSlidersHooks(void) {
    if (gHorizontalInstalled) return;
    gHorizontalInstalled = YES;
    Class sliderClass = objc_getClass("CCUIContinuousSliderView");
    if (sliderClass) {
        BOOL hasAxis = class_getInstanceMethod(sliderClass, sel_getUid("axis")) != NULL;
        BOOL hasGlyph = class_getInstanceMethod(sliderClass, sel_getUid("glyphCenter")) != NULL;
        MSHookMessageEx(sliderClass, sel_getUid("axis"), (IMP)CCTrimAxisHook, &gAxisOrig);
        MSHookMessageEx(sliderClass, sel_getUid("glyphCenter"), (IMP)CCTrimGlyphCenterHook, &gGlyphCenterOrig);
        CCTrimDiagHookState("hsliders.CCUIContinuousSliderView.axis", hasAxis ? @"hooked" : @"missing-method");
        CCTrimDiagHookState("hsliders.CCUIContinuousSliderView.glyphCenter", hasGlyph ? @"hooked" : @"missing-method");
    } else {
        CCTrimDiagHookState("hsliders.CCUIContinuousSliderView.axis", @"missing-class");
        CCTrimDiagHookState("hsliders.CCUIContinuousSliderView.glyphCenter", @"missing-class");
    }
    if (CCTrimIsIOSAtLeast(18)) {
        Class widgetClass = objc_getClass("SBWidgetIcon");
        if (widgetClass) {
            MSHookMessageEx(widgetClass, sel_getUid("gridSizeClass"), (IMP)CCTrimGridSizeClassHook, &gGridSizeOrig);
            CCTrimDiagHookState("hsliders.SBWidgetIcon.gridSizeClass", @"hooked");
        } else {
            CCTrimDiagHookState("hsliders.SBWidgetIcon.gridSizeClass", @"missing-class");
        }
        CCTrimDiagHookState("hsliders.CCUIModuleSettingsManager.moduleSettings", @"skipped(iOS>=18)");
    } else {
        Class managerClass = objc_getClass("CCUIModuleSettingsManager");
        if (managerClass) {
            MSHookMessageEx(managerClass,
                            sel_getUid("moduleSettingsForModuleIdentifier:prototypeSize:"),
                            (IMP)CCTrimModuleSettingsHook, &gSettingsOrig);
            CCTrimDiagHookState("hsliders.CCUIModuleSettingsManager.moduleSettings", @"hooked");
        } else {
            CCTrimDiagHookState("hsliders.CCUIModuleSettingsManager.moduleSettings", @"missing-class");
        }
        CCTrimDiagHookState("hsliders.SBWidgetIcon.gridSizeClass", @"skipped(iOS<18)");
    }
    CCTrimDiagNote(@"hsliders.enabled",
        [[CCTrimSettings sharedInstance] enableHorizontalSliders] ? @"1" : @"0");
    CCTrimDiagFlush();
}
