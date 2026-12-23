// CCTrim 1.0.0 - Main Tweak (RootHide / arm64e / iOS 16+)
// Faithful rebuild of the original 78 hook points, with CCTrim-independent identifiers.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <substrate.h>
#import <MediaRemote/MediaRemote.h>
#import "CCTrimSettings.h"
#import "CCTrimUtils.h"
#import "CCTrimActionButton.h"

extern void CCTrimInitBetterCCBHooks(void);
extern void CCTrimInstallHorizontalSlidersHooks(void);

#pragma mark - Private interfaces

@interface UIView (CCTrimPrivate)
- (UIViewController *)_viewControllerForAncestor;
- (void)_setContinuousCornerRadius:(CGFloat)radius;
@end

@interface CALayer (CCTrimPrivate)
- (void)_setContinuousCornerRadius:(CGFloat)radius;
- (void)setContentsMultiplyColor:(CGColorRef)color;
@end

@interface CCTrimMaterialView : UIView
@end

@interface MTMaterialView : UIView
@end

@interface MTMaterialLayer : CALayer
@property (nonatomic, assign) CGFloat blurRadius;
- (void)_configureIfNecessaryWithSettingsInterpolator:(id)arg1;
@end

@interface CCUIContentModuleContentContainerView : UIView {
    CCTrimMaterialView *_moduleMaterialView;
}
@property (nonatomic, assign) CGFloat compactContinuousCornerRadius;
- (CGFloat)compactContinuousCornerRadius;
@end

@interface CCUIContentModuleContainerViewController : UIViewController
- (BOOL)isExpanded;
- (void)expandModule;
- (CGFloat)_continuousCornerRadiusForCompactState;
@end

@interface CCUIContinuousSliderView : UIControl
@property (nonatomic, assign) NSInteger axis;
@property (nonatomic, assign) CGFloat value;
@property (nonatomic, assign) CGFloat continousSliderCornerRadius;
- (void)setContinuousSliderCornerRadius:(CGFloat)radius;
- (void)colorSliderGlyphs;
- (void)_applyGlyphState:(NSInteger)state performConfiguration:(BOOL)configuration;
- (void)_setActiveGlyphView:(UIView *)view;
@end

@interface CCUIButtonModuleViewController : UIViewController
- (void)viewDidLayoutSubviews;
@end

@interface CCUIRoundButton : UIButton
@property (nonatomic, strong) id glyphPackageView;
- (void)setUseAlternateBackground:(BOOL)arg1;
@end

@interface CCUIButtonModuleView : UIView
- (CGFloat)_continuousCornerRadius;
- (void)_setContinuousCornerRadius:(CGFloat)radius;
- (void)setUseAlternateBackground:(BOOL)arg1;
@end

@interface CCUILabeledRoundButtonViewController : UIViewController
@property (nonatomic, strong) CCUIRoundButton *button;
@end

@interface CCUIModularControlCenterOverlayViewController : UIViewController
@property (nonatomic, strong) UIView *overlayBackgroundView;
@property (nonatomic, strong) UIView *leftButton;
@property (nonatomic, strong) UIView *rightButton;
- (void)setPresentationState:(NSInteger)state;
- (void)_cctrimSetActionButton:(BOOL)right;
- (void)_cctrimSetupBackground;
- (void)_cctrimLayoutBackground;
- (void)_cctrimLayoutActionButtons;
@end

@interface CCUIStatusUpdate : NSObject
+ (instancetype)statusUpdateWithMessage:(NSString *)message type:(NSInteger)type;
- (instancetype)_initWithMessage:(NSString *)message type:(NSInteger)type;
@end

@interface STUIStatusBarItem : NSObject
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data;
@end

@interface _UIStatusBarIndicatorVPNItem : STUIStatusBarItem
- (NSString *)imageNameForUpdate:(id)update;
- (NSString *)systemImageNameForUpdate:(id)update;
@end

@interface STUIStatusBarVPNItem : UIView
@property (nonatomic, strong) UIView *_compensatingGlyphView;
@end

@interface CCUIConnectivityModuleViewController : UIViewController
- (NSInteger)numOfRowsCompressed;
- (NSInteger)numOfColsCompressed;
- (void)_setupPortraitButtons;
- (void)_setupLandscapeButtons;
- (void)_cctrimApplyLayout;
- (void)_cctrimApplyOrder;
@end

@interface CCUIConnectivityAirDropViewController : UIViewController
- (void)buttonTapped:(id)sender;
@end

@interface CCUIModuleSettingsManager : NSObject
+ (instancetype)sharedInstance;
- (id)moduleSettingsForModuleIdentifier:(NSString *)identifier prototypeSize:(CGSize)size;
@end

@interface WFControlCenterStateMonitor : NSObject
@property (nonatomic, assign) BOOL forceAirplaneMode;
@property (nonatomic, readonly, assign) BOOL _airplaneModeEnabled;
- (void)performAction:(NSInteger)action;
@end

@interface BluetoothManager : NSObject
+ (instancetype)sharedInstance;
- (void)bluetoothStateActionWithCompletion:(id)completion;
@end

@interface MRUControlCenterView : UIView
@property (nonatomic, strong) UIView *materialView;
- (void)setRoutingButtonBackgroundLayer:(CALayer *)layer;
- (CGFloat)cornerRadius;
- (void)setCornerRadius:(CGFloat)radius;
@end

@interface MRUContinuousSliderView : UIView
@property (nonatomic, readonly) UIView *materialView;
@end

@interface MRUControlCenterButton : UIControl
@end

@interface MRUNowPlayingView : UIView
@property (nonatomic, strong) UIView *artworkView;
@property (nonatomic, strong) UIView *transportControlsView;
- (void)setGestureView:(UIView *)view;
- (void)openNowPlayingApplication;
@end

@interface MRUNowPlayingLabelView : UIView
- (void)setGestureView:(UIView *)view;
@end

@interface MRUNowPlayingTransportControlsView : UIView
- (void)setGestureView:(UIView *)view;
@end

@interface MRUTransportButton : UIButton
@end

@interface FCUIActivityControl : UIView {
    CCTrimMaterialView *_backgroundView;
}
@end

@interface _FCUIAddActivityControl : UIView {
    CCTrimMaterialView *_backgroundMaterialView;
}
@end

@interface FCCCModuleViewController : UIViewController
- (void)_updateTitle:(id)title on:(BOOL)on buttonSize:(CGSize)size;
@end

@interface CCUIDisplayBackgroundViewController : UIViewController
- (void)viewDidLayoutSubviews;
@end

@interface HUGridCell : UICollectionViewCell
@end

#pragma mark - Associated keys & helpers

static const void *kCCTrimTapKey = &kCCTrimTapKey;
static const void *kCCTrimPercentLabelKey = &kCCTrimPercentLabelKey;
static const void *kCCTrimCenterXKey = &kCCTrimCenterXKey;
static const void *kCCTrimCenterYKey = &kCCTrimCenterYKey;
static const void *kCCTrimActionButtonsKey = &kCCTrimActionButtonsKey;
static const void *kCCTrimBackgroundViewKey = &kCCTrimBackgroundViewKey;
static const void *kCCTrimArtworkOffsetKey = &kCCTrimArtworkOffsetKey;
static const void *kCCTrimLabelOffsetKey = &kCCTrimLabelOffsetKey;
static const void *kCCTrimControlsOffsetKey = &kCCTrimControlsOffsetKey;
static const void *kCCTrimPlaceholderOffsetKey = &kCCTrimPlaceholderOffsetKey;

// Safe counterpart to MSHookIvar (unavailable in plain Objective-C .x files).
static id CCTrimGetIvar(id object, const char *name) {
    if (!object || !name) return nil;
    Ivar ivar = class_getInstanceVariable(object_getClass(object), name);
    if (!ivar) return nil;
    void *slot = (char *)(__bridge void *)object + ivar_getOffset(ivar);
    __unsafe_unretained id value = nil;
    memcpy(&value, slot, sizeof(value));
    return value;
}

static void CCTrimApplyAppearance(UIView *view, UIView *materialView, BOOL isSlider) {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled || !view) return;

    view.layer.borderWidth = s.wantsBorder ? s.useBorderWidth : 0.0;
    view.layer.borderColor = s.wantsBorder ? s.useBorderColor.CGColor : NULL;

    if (materialView) {
        if (s.wantsBorder || s.disabledmoduleHightedBackground) materialView.alpha = 0.0;
        else if (s.moduleBlurBackgroundEffect) materialView.alpha = s.moduleBlurBackgroundAlpha;
        else materialView.alpha = 1.0;
    }

    if (s.wantsCornerRadius) {
        CGFloat radius = isSlider ? s.sliderCornerRadius : s.otherCornerRadius;
        view.layer.cornerRadius = radius;
        if ([view respondsToSelector:@selector(_setContinuousCornerRadius:)]) {
            [view _setContinuousCornerRadius:radius];
        }
    } else {
        CGFloat radius = materialView ? materialView.layer.cornerRadius : 0.0;
        view.layer.cornerRadius = radius;
        if ([view respondsToSelector:@selector(_setContinuousCornerRadius:)]) {
            [view _setContinuousCornerRadius:radius];
        }
    }
}

static void CCTrimUpdatePercentLabel(CCUIContinuousSliderView *slider) {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    UILabel *label = CCTrimGetAssociated(slider, kCCTrimPercentLabelKey);
    if (!label) return;
    CGFloat value = MAX(0.0, MIN(1.0, slider.value));
    label.text = [NSString stringWithFormat:@"%.f%@", value * 100.0, s.DisplayUnit];
    label.font = s.UseMonospacedFont
        ? [UIFont monospacedSystemFontOfSize:s.labeltextsize weight:UIFontWeightMedium]
        : [UIFont systemFontOfSize:s.labeltextsize weight:UIFontWeightMedium];
    label.textColor = value > 0.49 ? s.labeltextpluscolor : s.labeltextcolor;
    ((NSLayoutConstraint *)CCTrimGetAssociated(slider, kCCTrimCenterXKey)).constant = s.labeltextX;
    ((NSLayoutConstraint *)CCTrimGetAssociated(slider, kCCTrimCenterYKey)).constant = s.labeltextY;
}

static void CCTrimEnsurePercentLabel(CCUIContinuousSliderView *slider) {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    UILabel *label = CCTrimGetAssociated(slider, kCCTrimPercentLabelKey);
    if (!s.wantsLabeltext) {
        [label removeFromSuperview];
        CCTrimSetAssociated(slider, kCCTrimPercentLabelKey, nil);
        return;
    }
    if (!label) {
        label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.textAlignment = NSTextAlignmentCenter;
        label.userInteractionEnabled = NO;
        label.translatesAutoresizingMaskIntoConstraints = NO;
        [slider addSubview:label];
        NSLayoutConstraint *cx = [label.centerXAnchor constraintEqualToAnchor:slider.centerXAnchor];
        NSLayoutConstraint *cy = [label.centerYAnchor constraintEqualToAnchor:slider.centerYAnchor];
        [NSLayoutConstraint activateConstraints:@[cx, cy]];
        CCTrimSetAssociated(slider, kCCTrimPercentLabelKey, label);
        CCTrimSetAssociated(slider, kCCTrimCenterXKey, cx);
        CCTrimSetAssociated(slider, kCCTrimCenterYKey, cy);
    }
    CCTrimUpdatePercentLabel(slider);
}

// Recursively recolor a CCUICAPackageView layer tree (SF Symbol layers),
// matching the original tweak's shape-layer / leaf-layer handling.
static void CCTrimRecolorLayerTree(CALayer *layer, CGColorRef color) {
    if (!layer || !color) return;
    static Class shapeClass;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shapeClass = objc_getClass("CAShapeLayer"); });
    NSArray *sublayers = layer.sublayers ?: @[];
    if (shapeClass && [layer isMemberOfClass:shapeClass]) {
        CAShapeLayer *shape = (CAShapeLayer *)layer;
        shape.fillColor = color;
        shape.strokeColor = color;
    } else if (sublayers.count == 0) {
        layer.backgroundColor = color;
        layer.borderColor = color;
        if ([layer respondsToSelector:@selector(setContentsMultiplyColor:)]) {
            ((void (*)(id, SEL, CGColorRef))objc_msgSend)(layer, @selector(setContentsMultiplyColor:), color);
        }
    }
    for (CALayer *sub in sublayers) {
        CCTrimRecolorLayerTree(sub, color);
    }
}

// Dynamically added to CCUIContinuousSliderView via class_addMethod as
// -colorSliderGlyphs. Distinguishes brightness vs volume by ancestor VC,
// then recolors _compensatingGlyphView.
static void CCTrimApplySliderGlyphColors(id self, SEL _cmd) {
    (void)_cmd;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled || !s.wantsGlyphColoring || ![self isKindOfClass:[UIView class]]) return;

    static Class displayVC, volumeVC, elasticVC, packageView;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        displayVC = objc_getClass("CCUIDisplayModuleViewController");
        volumeVC = objc_getClass("MRUVolumeViewController");
        elasticVC = objc_getClass("SBElasticVolumeViewController");
        packageView = objc_getClass("CCUICAPackageView");
    });

    UIViewController *vc = [(UIView *)self _viewControllerForAncestor];
    if (!vc) return;
    BOOL isBrightness = (displayVC && [vc isKindOfClass:displayVC]);
    BOOL isVolume = (volumeVC && [vc isKindOfClass:volumeVC]) ||
                    (elasticVC && [vc isKindOfClass:elasticVC]);
    if (!isBrightness && !isVolume) return;

    UIColor *color = isBrightness ? s.brightnessGlyphColor : s.volumeGlyphColor;
    if (!color) return;

    UIView *glyph = CCTrimGetIvar(self, "_compensatingGlyphView");
    if (!glyph) return;
    if (packageView && [glyph isKindOfClass:packageView]) {
        CCTrimRecolorLayerTree(glyph.layer, color.CGColor);
    } else if ([glyph isKindOfClass:[UIImageView class]]) {
        ((UIImageView *)glyph).tintColor = color;
    }
}

static void CCTrimApplyGlyphColors(CCUIContinuousSliderView *slider) {
    CCTrimApplySliderGlyphColors(slider, @selector(colorSliderGlyphs));
}

static void CCTrimApplyBorderToLayer(CALayer *layer) {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled || !s.wantsBorder || !layer) return;
    layer.borderWidth = s.useBorderWidth;
    layer.borderColor = s.useBorderColor.CGColor;
}

// Keep brightness/volume slider glyphs and system module icons fully opaque
// during system opacity animations (CALayer -setOpacity:).
static BOOL CCTrimShouldForceLayerOpacity(CALayer *layer) {
    id delegate = layer.delegate;
    if (!delegate) return NO;
    static Class capClass, displayVC, volumeVC, elasticVC;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        capClass = objc_getClass("CCUICAPackageView");
        displayVC = objc_getClass("CCUIDisplayModuleViewController");
        volumeVC = objc_getClass("MRUVolumeViewController");
        elasticVC = objc_getClass("SBElasticVolumeViewController");
    });
    if (capClass && [delegate isKindOfClass:capClass]) return YES;
    if (![delegate isKindOfClass:[UIView class]]) return NO;
    UIViewController *vc = [(UIView *)delegate _viewControllerForAncestor];
    if (!vc) return NO;
    return (displayVC && [vc isKindOfClass:displayVC]) ||
           (volumeVC && [vc isKindOfClass:volumeVC]) ||
           (elasticVC && [vc isKindOfClass:elasticVC]);
}

static void CCTrimApplyOffset(UIView *view, const void *key, CGFloat newOffset) {
    if (!view) return;
    CGFloat old = [CCTrimGetAssociated(view, key) doubleValue];
    if (old == newOffset) return;
    CGRect f = view.frame;
    f.origin.y += (newOffset - old);
    view.frame = f;
    CCTrimSetAssociated(view, key, @(newOffset));
}

#pragma mark - Core appearance

%group CCTrimCore

%hook CCUIContentModuleContentContainerView
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, (CCTrimMaterialView *)CCTrimGetIvar(self, "_moduleMaterialView"), NO);
}
- (CGFloat)compactContinuousCornerRadius {
    CGFloat r = %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : r;
}
- (void)setCompactContinuousCornerRadius:(CGFloat)radius {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    %orig((s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : radius);
}
%end

%hook CCUIContentModuleContainerViewController
- (CGFloat)_continuousCornerRadiusForCompactState {
    CGFloat r = %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : r;
}
- (void)viewDidLayoutSubviews {
    %orig;
}
%end

%hook CCUIButtonModuleView
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, nil, NO);
}
- (CGFloat)_continuousCornerRadius {
    CGFloat r = %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : r;
}
- (void)_setContinuousCornerRadius:(CGFloat)radius {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    %orig((s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : radius);
}
- (void)_updateForStateChange {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && (s.disabledfcmoduleHightedBackground || s.disabledmoduleHightedBackground)) {
        self.layer.backgroundColor = [UIColor clearColor].CGColor;
    }
}
%end

%hook CCUIRoundButton
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, nil, NO);
}
- (void)didMoveToWindow {
    %orig;
    CCTrimApplyAppearance(self, nil, NO);
}
- (void)setUseAlternateBackground:(BOOL)arg1 {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.disabledConnectivityButtonBackground && s.connectivityButtonBackgroundMode == 1) {
        %orig(NO);
        return;
    }
    %orig(arg1);
}
- (void)_updateForStateChange {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.disabledConnectivityButtonBackground && s.connectivityButtonBackgroundMode == 0 && !self.selected) {
        [self setUseAlternateBackground:NO];
    }
}
%end

%hook CCUIContinuousSliderView
- (instancetype)initWithFrame:(CGRect)frame {
    self = %orig(frame);
    if (self) CCTrimEnsurePercentLabel(self);
    return self;
}
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, nil, YES);
    CCTrimEnsurePercentLabel(self);
    CCTrimApplyGlyphColors(self);
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsTapGesture && !CCTrimGetAssociated(self, kCCTrimTapKey)) {
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                             action:@selector(_cctrimTapToExpand)];
        tap.cancelsTouchesInView = NO;
        [self addGestureRecognizer:tap];
        CCTrimSetAssociated(self, kCCTrimTapKey, tap);
    }
    if (s.enabled && !s.enabledSystemExpand && !s.wantsTapGesture) {
        for (UIGestureRecognizer *g in self.gestureRecognizers) {
            if ([g isKindOfClass:[UILongPressGestureRecognizer class]]) g.enabled = NO;
        }
    }
}
- (void)didMoveToWindow {
    %orig;
    CCTrimApplyGlyphColors(self);
    CCTrimEnsurePercentLabel(self);
}
- (void)setValue:(CGFloat)value {
    %orig;
    CCTrimUpdatePercentLabel(self);
}
- (void)_handleFluidSliderInteractionUpdate:(id)arg1 {
    %orig;
    CCTrimUpdatePercentLabel(self);
}
- (CGFloat)continousSliderCornerRadius {
    CGFloat r = %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.wantsCornerRadius) ? s.sliderCornerRadius : r;
}
- (void)setContinuousSliderCornerRadius:(CGFloat)radius {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    %orig((s.enabled && s.wantsCornerRadius) ? s.sliderCornerRadius : radius);
}
- (void)_applyGlyphState:(NSInteger)state performConfiguration:(BOOL)configuration {
    %orig(state, configuration);
    [self colorSliderGlyphs];
}
- (void)_setActiveGlyphView:(UIView *)view {
    %orig(view);
    [self colorSliderGlyphs];
}
%new
- (void)_cctrimTapToExpand {
    UIViewController *vc = [self _viewControllerForAncestor];
    if ([vc respondsToSelector:@selector(expandModule)]) [vc performSelector:@selector(expandModule)];
}
%end

%hook CCUIContentModuleContainerViewController
- (BOOL)clickPresentationInteractionShouldBegin:(id)arg1 {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsTapGesture && ![self isExpanded]) return NO;
    return %orig;
}
%end

%hook MRUContinuousSliderView
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, self.materialView, YES);
}
%end

%hook MRUControlCenterView
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, self.materialView, NO);
}
- (CGFloat)cornerRadius {
    CGFloat r = %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : r;
}
- (void)setCornerRadius:(CGFloat)radius {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    %orig((s.enabled && s.wantsCornerRadius) ? s.otherCornerRadius : radius);
}
- (void)setRoutingButtonBackgroundLayer:(CALayer *)layer {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && (s.likaixin || s.wantsMedia)) layer.opacity = 0.0;
    %orig(layer);
}
%end

%hook FCUIActivityControl
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, (CCTrimMaterialView *)CCTrimGetIvar(self, "_backgroundView"), NO);
}
- (void)didMoveToWindow {
    %orig;
    CCTrimApplyAppearance(self, (CCTrimMaterialView *)CCTrimGetIvar(self, "_backgroundView"), NO);
}
%end

%hook _FCUIAddActivityControl
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self, (CCTrimMaterialView *)CCTrimGetIvar(self, "_backgroundMaterialView"), NO);
}
- (void)didMoveToWindow {
    %orig;
    CCTrimApplyAppearance(self, (CCTrimMaterialView *)CCTrimGetIvar(self, "_backgroundMaterialView"), NO);
}
%end

%hook HUGridCell
- (void)layoutSubviews {
    %orig;
    CCTrimApplyAppearance(self.contentView, nil, NO);
}
%end

%hook MTMaterialView
- (void)layoutSubviews {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled || !s.moduleBlurBackgroundEffect) return;
    self.alpha = s.moduleBlurBackgroundAlpha;
}
%end

%hook MTMaterialLayer
- (void)_configureIfNecessaryWithSettingsInterpolator:(id)arg1 {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.blurBackgroundEffect) self.blurRadius = s.blurBackgroundRadius;
}
%end

%hook MRUControlCenterButton
- (void)didMoveToWindow {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.likaixin) self.alpha = 0.0;
}
- (void)layoutSubviews {
    %orig;
    CCTrimApplyBorderToLayer(CCTrimGetIvar(self, "_backgroundView"));
}
%end

%hook UICollectionViewCell
- (void)didMoveToWindow {
    %orig;
    static Class gridCell;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ gridCell = objc_getClass("HUGridCell"); });
    if (gridCell && [self isKindOfClass:gridCell]) {
        CCTrimApplyBorderToLayer(self.layer);
    }
}
%end

%hook CCUIButtonModuleViewController
- (void)viewDidLayoutSubviews {
    %orig;
    static Class flashlightVC;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ flashlightVC = objc_getClass("CCUIFlashlightModuleViewController"); });
    if (flashlightVC && [self isKindOfClass:flashlightVC]) {
        CCTrimApplyBorderToLayer(self.view.layer);
    }
}
%end

%hook CALayer
- (void)setOpacity:(float)opacity {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && opacity > 0.0f && CCTrimShouldForceLayerOpacity(self)) {
        opacity = 1.0f;
    }
    %orig(opacity);
}
%end

%end // CCTrimCore

#pragma mark - Connectivity

// Layout modes: 0=4x1(6), 1=4x1(4), 2=3x2(6), 3=3x1(3),
//               4=2x3(6), 5=2x1(2), 6=1x3(3).
static NSInteger CCTrimRows(NSInteger opt) {
    return (opt == 2 || opt == 4) ? 2 : (opt == 6) ? 3 : 1;
}
static NSInteger CCTrimCols(NSInteger opt) {
    switch (opt) {
        case 0: case 1: return 4;
        case 2: case 3: case 6: return 3;
        case 4: case 5: return 2;
        default: return 4;
    }
}
static NSInteger CCTrimButtonCount(NSInteger opt) {
    switch (opt) {
        case 1: return 4;
        case 3: case 5: case 6: return 3;
        default: return 6;
    }
}

%group CCTrimConnectivity

%hook CCUILabeledRoundButtonViewController
- (instancetype)initWithGlyphImage:(UIImage *)image
                    highlightColor:(UIColor *)color
                highlightTintColor:(UIColor *)tintColor
                     useLightStyle:(BOOL)light {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.enabledConnectivityModuleColor) {
        NSString *cname = NSStringFromClass(self.class);
        for (NSString *bid in s.connectivityColors) {
            if ([cname containsString:bid]) { color = s.connectivityColors[bid]; break; }
        }
    }
    return %orig(image, color, tintColor, light);
}
%end

%hook CCUIConnectivityModuleViewController
- (NSInteger)numOfRowsCompressed {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.connectivityModuleLayout) ? CCTrimRows(s.connectModSizeOption) : %orig;
}
- (NSInteger)numOfColsCompressed {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    return (s.enabled && s.connectivityModuleLayout) ? CCTrimCols(s.connectModSizeOption) : %orig;
}
- (void)_setupPortraitButtons {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled || !s.connectivityModuleLayout) return;
    [self _cctrimApplyLayout];
}
- (void)_setupLandscapeButtons {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled || !s.connectivityModuleLayout) return;
    [self _cctrimApplyLayout];
}
- (void)viewWillLayoutSubviews {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled) return;
    if (s.connectivityModuleLayout) [self _cctrimApplyLayout];
    if (s.elabledConnectivityModuleOrder) [self _cctrimApplyOrder];
}
%new
- (void)_cctrimApplyLayout {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    UIView *container = self.view;
    NSInteger rows = MAX(CCTrimRows(s.connectModSizeOption), 1);
    NSInteger cols = MAX(CCTrimCols(s.connectModSizeOption), 1);
    CGFloat w = container.bounds.size.width / cols;
    CGFloat h = container.bounds.size.height / rows;
    NSUInteger count = CCTrimButtonCount(s.connectModSizeOption);
    NSUInteger i = 0;
    for (UIView *v in container.subviews) {
        if (i >= MIN(container.subviews.count, count)) break;
        v.frame = CGRectMake((i % cols) * w, (i / cols) * h, w, h);
        i++;
    }
}
%new
- (void)_cctrimApplyOrder {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    UIView *container = self.view;
    NSArray<UIView *> *buttons = container.subviews;
    NSMutableArray<UIView *> *ordered = [NSMutableArray array];
    for (NSString *bid in s.buttonOrder) {
        for (UIView *v in buttons) {
            if ([NSStringFromClass(v.class) containsString:bid] ||
                [[v valueForKey:@"_moduleIdentifier"] isEqual:bid]) [ordered addObject:v];
        }
    }
    for (UIView *v in buttons) if (![ordered containsObject:v]) [ordered addObject:v];
    NSInteger cols = MAX(CCTrimCols(s.connectModSizeOption), 1);
    NSInteger rows = MAX(CCTrimRows(s.connectModSizeOption), 1);
    CGFloat w = container.bounds.size.width / cols;
    CGFloat h = container.bounds.size.height / rows;
    NSUInteger count = CCTrimButtonCount(s.connectModSizeOption);
    for (NSUInteger i = 0; i < MIN(ordered.count, count); i++) {
        ordered[i].frame = CGRectMake((i % cols) * w, (i / cols) * h, w, h);
    }
}
%end

%hook CCUIConnectivityAirDropViewController
- (void)buttonTapped:(id)sender {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.enabledConnectivityModuleColor && s.connectivityColors[@"airDropButton"]) {
        if ([self respondsToSelector:NSSelectorFromString(@"button")]) {
            UIView *button = [self valueForKey:@"button"];
            if ([button isKindOfClass:[UIView class]]) {
                button.tintColor = s.connectivityColors[@"airDropButton"];
            }
        }
    }
    %orig(sender);
}
%end

%hook CCUIModuleSettingsManager
- (id)moduleSettingsForModuleIdentifier:(NSString *)identifier prototypeSize:(CGSize)size {
    id settings = %orig(identifier, size);
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && [settings respondsToSelector:NSSelectorFromString(@"setGlyphCenter:")]) {
        // Glyph centering is driven by the settings object; preserve original value unless customized.
    }
    return settings;
}
%end

%hook WFControlCenterStateMonitor
- (BOOL)_airplaneModeEnabled {
    BOOL enabled = %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.enabledOffwifi && enabled) return NO;
    return enabled;
}
- (void)performAction:(NSInteger)action {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.enabledOffwifi && !self._airplaneModeEnabled && !self.forceAirplaneMode) {
        self.forceAirplaneMode = YES;
    }
}
%end

%hook BluetoothManager
- (void)bluetoothStateActionWithCompletion:(id)completion {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.enabledOffbluetooth &&
        [self respondsToSelector:NSSelectorFromString(@"setPowered:")]) {
        NSInteger state = -1;
        SEL stateSel = NSSelectorFromString(@"_state");
        if ([self respondsToSelector:stateSel]) {
            NSMethodSignature *sig = [self methodSignatureForSelector:stateSel];
            NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
            inv.selector = stateSel;
            [inv invokeWithTarget:self];
            [inv getReturnValue:&state];
        }
        if (state == 0) {
            ((void (*)(id, SEL, BOOL))objc_msgSend)(self, NSSelectorFromString(@"setPowered:"), NO);
            return;
        }
    }
    %orig(completion);
}
%end

%end // CCTrimConnectivity

#pragma mark - Overlay: background image and top action buttons

%group CCTrimOverlay

%hook CCUIModularControlCenterOverlayViewController
- (void)setPresentationState:(NSInteger)state {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsBackground) [self _cctrimSetupBackground];
}
- (void)viewDidLoad {
    %orig;
    [self _cctrimSetupBackground];
    if ([[CCTrimSettings sharedInstance] enabled]) [self _cctrimSetActionButton:YES];
}
- (void)viewDidLayoutSubviews {
    %orig;
    [self _cctrimLayoutBackground];
    [self _cctrimLayoutActionButtons];
}
- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    %orig;
    [self _cctrimSetupBackground];
}
- (void)presentAnimated:(BOOL)animated withCompletionHandler:(id)completion {
    %orig;
    [self _cctrimSetupBackground];
}
- (void)dismissAnimated:(BOOL)animated withCompletionHandler:(id)completion {
    %orig;
}
- (void)setLeftButton:(id)button {
    if ([[CCTrimSettings sharedInstance] enabled] && [[CCTrimSettings sharedInstance] enabledActionsButton]) {
        [self _cctrimSetActionButton:YES];
        return;
    }
    %orig;
}
- (void)setRightButton:(id)button {
    if ([[CCTrimSettings sharedInstance] enabled] && [[CCTrimSettings sharedInstance] enabledActionsButton]) {
        [self _cctrimSetActionButton:NO];
        return;
    }
    %orig;
}
%new
- (void)_cctrimSetActionButton:(BOOL)right {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    NSMutableArray *buttons = CCTrimGetAssociated(self, kCCTrimActionButtonsKey);
    if (!buttons) {
        buttons = [NSMutableArray array];
        CCTrimSetAssociated(self, kCCTrimActionButtonsKey, buttons);
    }
    CCTrimActionButton *existing = nil;
    for (CCTrimActionButton *b in buttons) {
        if ([b isKindOfClass:[CCTrimActionButton class]] && b.isRightButton == right) {
            existing = b;
            break;
        }
    }
    if (s.enabled && s.enabledActionsButton && !existing) {
        existing = [[CCTrimActionButton alloc] initWithFrame:CGRectZero rightButton:right];
        [buttons addObject:existing];
        [self.view addSubview:existing];
    } else if (!s.enabled || !s.enabledActionsButton) {
        [existing removeFromSuperview];
        [buttons removeObject:existing];
    }
    [self _cctrimLayoutActionButtons];
}
%new
- (void)_cctrimSetupBackground {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    UIImageView *bgView = CCTrimGetAssociated(self, kCCTrimBackgroundViewKey);
    UIView *host = self.overlayBackgroundView ?: self.view;
    if (!s.enabled || !s.wantsBackground) {
        [bgView removeFromSuperview];
        CCTrimSetAssociated(self, kCCTrimBackgroundViewKey, nil);
        return;
    }
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    UIImage *image = [UIImage imageWithContentsOfFile:CCTrimBackgroundImagePath(dark)];
    if (!image) return;
    if (![bgView isKindOfClass:[UIImageView class]]) {
        bgView = [[UIImageView alloc] initWithFrame:host.bounds];
        bgView.clipsToBounds = YES;
        bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [host insertSubview:bgView atIndex:0];
        CCTrimSetAssociated(self, kCCTrimBackgroundViewKey, bgView);
    }
    bgView.image = image;
    bgView.frame = host.bounds;
    bgView.contentMode = s.fillMode == 1 ? UIViewContentModeScaleToFill : UIViewContentModeScaleAspectFill;
}
%new
- (void)_cctrimLayoutBackground {
    UIView *bgView = CCTrimGetAssociated(self, kCCTrimBackgroundViewKey);
    if ([bgView isKindOfClass:[UIImageView class]]) {
        bgView.frame = (self.overlayBackgroundView ?: self.view).bounds;
    }
}
%new
- (void)_cctrimLayoutActionButtons {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    NSMutableArray *buttons = CCTrimGetAssociated(self, kCCTrimActionButtonsKey);
    if (!s.enabled || !s.enabledActionsButton || ![buttons isKindOfClass:[NSMutableArray class]]) return;
    CGFloat diameter = MAX(s.buttonIconSize * 2.0 + 10.0, 26.0);
    CGFloat inset = 12.0 + s.buttonX;
    for (CCTrimActionButton *b in buttons) {
        if (![b isKindOfClass:[CCTrimActionButton class]]) continue;
        b.frame = CGRectMake(b.isRightButton ? self.view.bounds.size.width - diameter - inset : inset,
                             14.0, diameter, diameter);
        b.layer.cornerRadius = diameter / 2.0;
    }
}
%end

%end // CCTrimOverlay

#pragma mark - Media

%group CCTrimMedia

%hook MRUNowPlayingView
- (void)layoutSubviews {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled) return;
    CGFloat scale = 1.0 + s.iconScale;
    self.artworkView.transform = CGAffineTransformMakeScale(scale, scale);
    self.artworkView.layer.cornerRadius = s.albumRadius;
    self.artworkView.layer.masksToBounds = s.albumRadius > 0;
    CCTrimApplyOffset(self.artworkView, kCCTrimArtworkOffsetKey, s.iconDistance);
    CCTrimApplyOffset(self.transportControlsView, kCCTrimControlsOffsetKey, s.buttonDistance);
}
- (void)didMoveToWindow {
    %orig;
}
- (void)setGestureView:(UIView *)view {
    %orig;
}
%end

%hook MRUNowPlayingLabelView
- (void)layoutSubviews {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled) return;
    CCTrimApplyOffset(self, kCCTrimLabelOffsetKey, s.labelDistance);
    for (UIView *sub in self.subviews) {
        if ([sub isKindOfClass:[UILabel class]] &&
            [((UILabel *)sub).text containsString:@"未在播放"]) {
            CCTrimApplyOffset(sub, kCCTrimPlaceholderOffsetKey, s.placeholderY);
        }
    }
}
%end

%hook MRUNowPlayingTransportControlsView
- (void)layoutSubviews {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (!s.enabled) return;
    for (UIView *sub in self.subviews) {
        CCTrimApplyOffset(sub, kCCTrimControlsOffsetKey, s.buttonDistance);
    }
}
%end

%hook MRUTransportButton
- (void)setImage:(UIImage *)image forState:(UIControlState)state animated:(BOOL)animated {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.iconScale != 0.0 && image.CGImage) {
        CGFloat scale = 1.0 + s.iconScale;
        UIImage *scaled = [UIImage imageWithCGImage:image.CGImage
                                              scale:image.scale / scale
                                        orientation:image.imageOrientation];
        if (scaled) image = scaled;
    }
    %orig(image, state, animated);
}
%end

%end // CCTrimMedia

#pragma mark - Status bar & focus

%group CCTrimStatus

%hook CCUIStatusUpdate
+ (instancetype)statusUpdateWithMessage:(NSString *)message type:(NSInteger)type {
    if ([[CCTrimSettings sharedInstance] enabled] && [[CCTrimSettings sharedInstance] wantsStatusUpdate]) return nil;
    return %orig;
}
- (instancetype)_initWithMessage:(NSString *)message type:(NSInteger)type {
    if ([[CCTrimSettings sharedInstance] enabled] && [[CCTrimSettings sharedInstance] wantsStatusUpdate]) return nil;
    return %orig;
}
%end

%hook _UIStatusBarIndicatorVPNItem
- (NSString *)imageNameForUpdate:(id)update {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsStatusVPN) return nil;
    return %orig;
}
- (NSString *)systemImageNameForUpdate:(id)update {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsStatusVPN) return nil;
    return %orig;
}
%end

%hook STUIStatusBarItem
- (BOOL)canEnableDisplayItem:(id)item fromData:(id)data {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsStatusVPN &&
        [NSStringFromClass(self.class) containsString:@"VPN"]) return NO;
    return %orig;
}
%end

%hook STUIStatusBarVPNItem
- (void)layoutSubviews {
    %orig;
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.wantsStatusVPN) {
        self._compensatingGlyphView.hidden = YES;
        self.hidden = YES;
    }
}
%end

%hook FCCCModuleViewController
- (void)_updateTitle:(id)title on:(BOOL)on buttonSize:(CGSize)size {
    CCTrimSettings *s = [CCTrimSettings sharedInstance];
    if (s.enabled && s.customizefcmoduleTitle && [title isKindOfClass:[NSString class]]) title = s.userFCModuleTitle;
    %orig(title, on, size);
}
%end

%hook CCUIDisplayBackgroundViewController
- (void)viewDidLayoutSubviews {
    %orig;
}
%end

%end // CCTrimStatus

#pragma mark - Constructor

%ctor {
    @autoreleasepool {
        // Hooks must be installed unconditionally: the master switch is read inside
        // every hook, and toggling it only posts a preferences-change notification.
        %init(CCTrimCore);
        %init(CCTrimConnectivity);
        %init(CCTrimOverlay);
        %init(CCTrimMedia);
        %init(CCTrimStatus);
        // Original tweak installs a -colorSliderGlyphs method on the slider class
        // and calls it from glyph-state / active-glyph hooks to reapply custom colors.
        Class sliderClass = objc_getClass("CCUIContinuousSliderView");
        if (sliderClass) {
            class_addMethod(sliderClass, @selector(colorSliderGlyphs),
                            (IMP)CCTrimApplySliderGlyphColors, "v16@0:8");
        }
        CCTrimInitBetterCCBHooks();
        CCTrimInstallHorizontalSlidersHooks();
    }
}
