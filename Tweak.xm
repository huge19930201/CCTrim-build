// Core: fiore / P2KDev CCBorder (Sini921/CCBorder) - genuine source, minimal namespace adaptation.
// Integrated modules: level3tjg/BetterCCBrightness, NightwindDev/HorizontalSliders.
// Added: live slider percentage + media player layout (reproduced from com.sini921.ccborder 1.1.2-44).
// Removed: slider glyph coloring.
@import Foundation;
@import UIKit;
#import <substrate.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>
#import <string.h>
#import "CCTrimUtils.h"
#import "CCTrimSettings.h"
#import "CCTrimDiag.h"

#ifdef __cplusplus
extern "C" {
#endif
extern void CCTrimInitBetterCCBHooks(void);
extern void CCTrimInstallHorizontalSlidersHooks(void);
extern void CCTrimInitConnectivityHooks(void);
extern void CCTrimInitConnectivityBackgroundHooks(void);
#ifdef __cplusplus
}
#endif

static UIColor *CCTrimParseColor(id value, NSString *fallback) {
    NSString *hex = [value isKindOfClass:[NSString class]] ? value :
                    ([value respondsToSelector:@selector(stringValue)] ? [value stringValue] : nil);
    return CCTrimColorFromHex(hex.length ? hex : fallback);
}

@interface FBSystemService : NSObject
  +(id)sharedInstance;
  -(void)exitAndRelaunch:(BOOL)arg1;
@end

@interface MTMaterialView : UIView
@end

@interface CCUIContentModuleContainerViewController : UIViewController
	@property (nonatomic,copy) NSString * moduleIdentifier;
	@property (assign,getter=isTransitioning,nonatomic) BOOL transitioning;
	@property (assign,getter=isExpanded,nonatomic) BOOL expanded; 
@end

@interface UIView (Private)
	- (id)_viewControllerForAncestor;
@end

@interface CCUIContentModuleContentContainerView : UIView {
	MTMaterialView *_moduleMaterialView;
}
	@property (assign,nonatomic) double compactContinuousCornerRadius;
	@property (assign,nonatomic) double expandedContinuousCornerRadius;	
@end

@interface CCUIRoundButton : UIView {
	MTMaterialView *_normalStateBackgroundView;
}
@end

@interface CCUIContinuousSliderView : UIView {
	MTMaterialView *_backgroundView;
}
@property (assign,getter=isGlyphVisible,nonatomic) BOOL glyphVisible;
@end

@interface MRUContinuousSliderView : CCUIContinuousSliderView
	@property (nonatomic,readonly) UIView *materialView;
@end

@interface HUGridCellBackgroundView : UIView
	@property (assign,nonatomic) double cornerRadius;
	-(void)setCornerRadius:(double)arg1;
@end

@interface HUGridCell : UIView
	@property (nonatomic,retain) HUGridCellBackgroundView * gridBackgroundView;
@end

@interface HUTileCell : UIView
@end

@interface FCUIActivityControl : UIView {
	MTMaterialView *_backgroundView;
}
@end

@interface MRUTransportButton : UIButton
- (void)setImage:(UIImage *)image forState:(UIControlState)state animated:(BOOL)animated;
@end

@interface MRUControlCenterView : UIView
	@property (retain, nonatomic) UIView *materialView;
	@property (nonatomic,readonly) MRUTransportButton * routingButton;
	- (long)state;
@end

@interface MRUControlCenterButton : UIView
	@property (retain, nonatomic) UIView *backgroundView;
@end

@interface MRUMarqueeView : UIView
	@property (nonatomic, readonly) UILabel *label;
	@property (nonatomic) NSTextAlignment textAlignment;
@end

@interface MRUNowPlayingView : UIView
	@property (nonatomic,readonly) UIView *headerView;
	@property (nonatomic,readonly) UIView *transportControlsView;
	@property (nonatomic,readonly) UIView *gestureView;
	- (UIView *)artworkView;
@end

@interface MRUNowPlayingLabelView : UIView
	- (MRUMarqueeView *)titleMarqueeView;
	- (MRUMarqueeView *)subtitleMarqueeView;
	- (MRUMarqueeView *)placeholderMarqueeView;
@end

@interface MRUNowPlayingTransportControlsView : UIView
	- (UIView *)centerButton;
	- (UIView *)leftButton;
	- (UIView *)rightButton;
@end

@interface _FCUIAddActivityControl : UIView {
	MTMaterialView *_backgroundMaterialView;
}
@end

@interface MediaControlsVolumeSliderView : UIView {
	UIView *_materialView;
}
@end

static BOOL wantsBorder = YES;
static double borderWidth = 4.0;
static UIColor *borderColor = nil;

static BOOL wantsCornerRadius = YES;
static double cornerRadius = 36;
static double sliderCornerRadius = 28;

// Slider percentage
static BOOL showPercentage = YES;
static double percentageSize = 21;
static double percentageX = 0;
static double percentageY = 0;
static BOOL percentageMono = YES;
static NSString *percentageUnit = @"%";
static UIColor *percentageLowColor = nil;
static UIColor *percentageHighColor = nil;
static double percentageThreshold = 50;

// Media player layout (reproduced from com.sini921.ccborder)
static BOOL wantsMediaLayout = YES;
static double mediaIconScale = 0;
static double mediaAlbumRadius = 0;
static double mediaIconDistance = 0;
static double mediaLabelDistance = 0;
static double mediaButtonDistance = 0;
static double mediaPlaceholderY = 0;
static BOOL disableAirPlayBackground = NO;

static char kCCTrimPercentageLabelKey;
static char kCCTrimAirPlayBgKey;

// Shared media state: [MRUControlCenterView state] captured during its layoutSubviews.
// 0 = idle / not playing; sini's media layout only restyles the idle placeholder.
static long gCCTrimMediaState = 0;
// routingButton.bounds.size after scaling, used as the base size for the album artwork square.
static CGSize gCCTrimRoutingBoundsSize = {0, 0};

// Title / subtitle marquee and album artwork bounce.
static double mediaMarqueeSpeed = 28.0;
static BOOL albumBounceEnabled = YES;
static double albumBounceIntensity = 50.0;
static double albumBounceSpeed = 1.0;
static int gCCTrimMarqueeGeneration = 0;
static char kCCTrimMarqueeStateKey;
static char kCCTrimMarqueeCheckTimerKey;
static char kCCTrimBounceStateKey;

// MediaRemote (weak linked, linked via CCTrim_PRIVATE_FRAMEWORKS).
extern "C" {
    void MRMediaRemoteGetNowPlayingApplicationIsPlaying(dispatch_queue_t queue, void (^completion)(Boolean isPlaying)) __attribute__((weak_import));
    extern CFStringRef kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification __attribute__((weak_import));
}
static BOOL gCCTrimIsPlaying = NO;
static void CCTrimScheduleControlCenterRefresh(void);

static void CCTrimQueryPlaybackState(void) {
    if (!MRMediaRemoteGetNowPlayingApplicationIsPlaying) return;
    MRMediaRemoteGetNowPlayingApplicationIsPlaying(dispatch_get_main_queue(), ^(Boolean isPlaying) {
        BOOL next = isPlaying ? YES : NO;
        if (next != gCCTrimIsPlaying) {
            gCCTrimIsPlaying = next;
            CCTrimDiagNote(@"media.playing", next ? @"yes" : @"no");
            CCTrimScheduleControlCenterRefresh();
        }
    });
}

// Only restyle the Control Center Now Playing module. iOS 16 lock screen reuses the
// same MRU* view classes, but its card geometry is completely different; never touch it.
static BOOL CCTrimIsControlCenterMediaView(UIView *view) {
    if (!view) return NO;
    Class ccView = NSClassFromString(@"MRUControlCenterView");
    for (UIView *v = view; v; v = v.superview) {
        if (ccView && [v isKindOfClass:ccView]) return YES;
    }
    if (![view respondsToSelector:@selector(_viewControllerForAncestor)]) return NO;
    id vc = [view _viewControllerForAncestor];
    if (!vc) return NO;
    Class ccContainer = NSClassFromString(@"CCUIContentModuleContainerViewController");
    Class mruController = NSClassFromString(@"MRUControlCenterViewController");
    if ((ccContainer && [vc isKindOfClass:ccContainer]) ||
        (mruController && [vc isKindOfClass:mruController])) return YES;
    if ([vc respondsToSelector:@selector(moduleIdentifier)]) {
        NSString *mid = [vc moduleIdentifier];
        if ([mid containsString:@"mediaremote.controlcenter"] ||
            [mid containsString:@"NowPlaying"]) return YES;
    }
    return NO;
}

static void CCTrimMarqueeRefresh(MRUMarqueeView *mv, NSString *tag);

// iOS 16 的 MRUMarqueeView 自身也在滚动它的 label（改 frame / 加动画），以前我们又用
// CADisplayLink 每帧 [label sizeThatFits:] + 改 transform 去抢同一个 label，主线程每帧
// 都要做一次文字排版，还和系统自己的滚动互相覆盖，表现就是一卡一卡。
// 现在改为：
//   1) 把系统 label 隐藏，不再让它参与显示；
//   2) 在 MRUMarqueeView 上叠一层同外观的 overlay UILabel；
//   3) 用 CAKeyframeAnimation 直接动画 overlay.layer 的 transform.translation.x，
//      滚动完全由渲染服务器按刷新率执行，主线程零逐帧开销，速度任意都线性顺滑。
static NSString *const kCCTrimMarqueeAnimKey = @"com.cctrim.marquee";

@interface CCTrimMarqueeState : NSObject
@property (nonatomic, weak) MRUMarqueeView *view;
@property (nonatomic, strong) UILabel *overlay;
@property (nonatomic, copy) NSString *tag;
@property (nonatomic, copy) NSString *shownText;
@property (nonatomic, assign) BOOL shownAttributed;
@property (nonatomic, assign) CGFloat shownFontSize;
@property (nonatomic, strong) UIColor *shownColor;
@property (nonatomic, assign) CGFloat textWidth;
@property (nonatomic, assign) CGFloat viewWidth;
@property (nonatomic, assign) int generation;
@property (nonatomic, assign) BOOL running;
@end

@implementation CCTrimMarqueeState
@end

static void CCTrimMarqueeRemoveOverlay(CCTrimMarqueeState *state) {
    if (!state) return;
    MRUMarqueeView *mv = state.view;
    UILabel *sys = (mv && [mv respondsToSelector:@selector(label)]) ? mv.label : nil;
    if (sys) {
        sys.hidden = NO;
        sys.transform = CGAffineTransformIdentity;
    }
    UILabel *ov = state.overlay;
    if (ov) {
        [ov.layer removeAnimationForKey:kCCTrimMarqueeAnimKey];
        [ov removeFromSuperview];
        state.overlay = nil;
    }
    state.running = NO;
}

static void CCTrimMarqueeStop(CCTrimMarqueeState *state) {
    CCTrimMarqueeRemoveOverlay(state);
}

static CAKeyframeAnimation *CCTrimMarqueeAnimation(CGFloat maxOffset, double speed) {
    if (speed < 1.0) speed = 1.0;
    double moveDur = maxOffset / speed;
    if (moveDur < 0.35) moveDur = 0.35;
    const double holdEnd = 1.6;
    const double holdStart = 1.8;
    const double resetDur = 0.0001;
    double total = moveDur + holdEnd + resetDur + holdStart;

    CAKeyframeAnimation *anim = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
    anim.values = @[@0.0, @(-maxOffset), @(-maxOffset), @0.0, @0.0];
    anim.keyTimes = @[@0.0,
                      @(moveDur / total),
                      @((moveDur + holdEnd) / total),
                      @((moveDur + holdEnd + resetDur) / total),
                      @1.0];
    CAMediaTimingFunction *linear = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    anim.timingFunctions = @[linear, linear, linear, linear];
    anim.calculationMode = kCAAnimationLinear;
    anim.duration = total;
    anim.repeatCount = HUGE_VALF;
    anim.removedOnCompletion = NO;
    return anim;
}

static void CCTrimMarqueeRefreshUnsafe(MRUMarqueeView *mv, NSString *tag) {
    if (!mv || ![mv respondsToSelector:@selector(label)]) return;
    UILabel *label = mv.label;
    if (!label) return;

    CCTrimMarqueeState *state = objc_getAssociatedObject(mv, &kCCTrimMarqueeStateKey);
    if (!state) {
        state = [[CCTrimMarqueeState alloc] init];
        state.view = mv;
        state.tag = tag ?: @"";
        objc_setAssociatedObject(mv, &kCCTrimMarqueeStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    NSAttributedString *attr = label.attributedText;
    NSString *text = label.text;
    if (text.length == 0 && attr.length > 0) text = attr.string;
    if (!text) text = @"";

    CGFloat viewW = mv.bounds.size.width;
    CGFloat fontSize = label.font ? label.font.pointSize : 0;
    BOOL isAttributed = attr.length > 0;
    UIColor *textColor = label.textColor;
    BOOL sameColor = (state.shownColor == textColor) || (textColor != nil && [state.shownColor isEqual:textColor]);

    // Master switch off / speed 0 / view not laid out yet: restore plain system label.
    if (!wantsMediaLayout || mediaMarqueeSpeed <= 0.01 || viewW <= 1) {
        CCTrimMarqueeRemoveOverlay(state);
        label.numberOfLines = 1;
        label.lineBreakMode = NSLineBreakByTruncatingTail;
        CGRect f = label.frame;
        if (fabs(f.origin.x) > 0.25 || fabs(f.size.width - viewW) > 0.5) {
            f.origin.x = 0;
            f.size.width = viewW;
            label.frame = f;
        }
        state.shownText = text;
        state.shownAttributed = isAttributed;
        state.shownFontSize = fontSize;
        state.shownColor = textColor;
        state.textWidth = 0;
        state.viewWidth = viewW;
        state.generation = gCCTrimMarqueeGeneration;
        return;
    }

    BOOL same = state.running && state.overlay &&
        state.generation == gCCTrimMarqueeGeneration &&
        fabs(state.viewWidth - viewW) < 0.5 &&
        fabs(state.shownFontSize - fontSize) < 0.01 &&
        sameColor &&
        state.shownAttributed == isAttributed &&
        [state.shownText isEqualToString:text];

    if (same) {
        // Cheap upkeep only: system label stays hidden, overlay stays on top and keeps animating.
        if (!label.hidden) label.hidden = YES;
        UILabel *ov = state.overlay;
        if (ov.superview != mv) [mv addSubview:ov];
        else if (mv.subviews.lastObject != ov) [mv bringSubviewToFront:ov];
        if (![ov.layer animationForKey:kCCTrimMarqueeAnimKey]) {
            CGFloat maxOffset = state.textWidth - viewW + 6.0;
            if (maxOffset > 1.0)
                [ov.layer addAnimation:CCTrimMarqueeAnimation(maxOffset, mediaMarqueeSpeed) forKey:kCCTrimMarqueeAnimKey];
        }
        return;
    }

    // Text / size / color / speed changed: rebuild from scratch.
    CCTrimMarqueeRemoveOverlay(state);

    mv.clipsToBounds = YES;
    CGFloat labelH = label.bounds.size.height > 1 ? label.bounds.size.height
        : (mv.bounds.size.height > 1 ? mv.bounds.size.height : ceil(fontSize * 1.3) + 2.0);
    CGSize fit = [label sizeThatFits:CGSizeMake(CGFLOAT_MAX, labelH)];
    CGFloat textW = ceil(fit.width) + 2.0;
    if (!isfinite(textW) || !isfinite(labelH) || !isfinite(viewW)) {
        CCTrimDiagNote(@"media.marquee.exception",
            [NSString stringWithFormat:@"%@: non-finite metrics textW=%f labelH=%f viewW=%f",
                tag ?: @"", textW, labelH, viewW]);
        CCTrimDiagFlush();
        return;
    }

    state.shownText = text;
    state.shownAttributed = isAttributed;
    state.shownFontSize = fontSize;
    state.shownColor = textColor;
    state.textWidth = textW;
    state.viewWidth = viewW;
    state.generation = gCCTrimMarqueeGeneration;

    CGFloat maxOffset = textW - viewW + 6.0;
    if (textW <= viewW + 0.5 || maxOffset <= 1.0) {
        label.numberOfLines = 1;
        label.lineBreakMode = NSLineBreakByTruncatingTail;
        label.transform = CGAffineTransformIdentity;
        CGRect f = label.frame;
        if (fabs(f.origin.x) > 0.25 || fabs(f.size.width - viewW) > 0.5) {
            f.origin.x = 0;
            f.size.width = viewW;
            label.frame = f;
        }
        CCTrimDiagNote([NSString stringWithFormat:@"media.marquee.%@", state.tag],
            [NSString stringWithFormat:@"idle view=%.1f text=%.1f", viewW, textW]);
        return;
    }

    UILabel *ovl = [[UILabel alloc] initWithFrame:CGRectMake(0, label.frame.origin.y, textW, labelH)];
    ovl.userInteractionEnabled = NO;
    ovl.backgroundColor = [UIColor clearColor];
    ovl.opaque = NO;
    ovl.numberOfLines = 1;
    ovl.lineBreakMode = NSLineBreakByClipping;
    ovl.textAlignment = NSTextAlignmentLeft;
    if (attr.length > 0) {
        ovl.attributedText = attr;
    } else {
        ovl.text = text;
        ovl.font = label.font;
        ovl.textColor = label.textColor;
    }
    ovl.autoresizingMask = UIViewAutoresizingNone;
    state.overlay = ovl;
    label.hidden = YES;
    [mv addSubview:ovl];
    [mv bringSubviewToFront:ovl];

    [ovl.layer removeAnimationForKey:kCCTrimMarqueeAnimKey];
    [ovl.layer addAnimation:CCTrimMarqueeAnimation(maxOffset, mediaMarqueeSpeed) forKey:kCCTrimMarqueeAnimKey];
    state.running = YES;
    CCTrimDiagNote([NSString stringWithFormat:@"media.marquee.%@", state.tag],
        [NSString stringWithFormat:@"scroll view=%.1f text=%.1f speed=%.1f", viewW, textW, mediaMarqueeSpeed]);
}

// 统一的安全包装：任何跑马灯逻辑抛出的 ObjC 异常都在这里被吞掉并记录到诊断日志，
// 绝不向上传播（否则会在系统 dispatch block 里被 _objc_terminate 直接 abort SpringBoard）。
static void CCTrimMarqueeRefresh(MRUMarqueeView *mv, NSString *tag) {
    if (!mv || ![mv respondsToSelector:@selector(label)]) return;
    @try {
        CCTrimMarqueeRefreshUnsafe(mv, tag);
    } @catch (NSException *e) {
        CCTrimMarqueeState *state = objc_getAssociatedObject(mv, &kCCTrimMarqueeStateKey);
        if (state) CCTrimMarqueeRemoveOverlay(state);
        UILabel *sys = (UILabel *)mv.label;
        if (sys) {
            sys.hidden = NO;
            sys.transform = CGAffineTransformIdentity;
        }
        CCTrimDiagNote(@"media.marquee.exception",
            [NSString stringWithFormat:@"%@: %@: %@", tag ?: @"", e.name ?: @"NSException", e.reason ?: @""]);
        CCTrimDiagFlush();
    }
}

static void CCTrimMarqueeCheck(id labelView) {
    if (!labelView) return;
    if ([labelView respondsToSelector:@selector(titleMarqueeView)])
        CCTrimMarqueeRefresh((MRUMarqueeView *)[(id)labelView titleMarqueeView], @"title");
    if ([labelView respondsToSelector:@selector(subtitleMarqueeView)])
        CCTrimMarqueeRefresh((MRUMarqueeView *)[(id)labelView subtitleMarqueeView], @"subtitle");
    if ([labelView respondsToSelector:@selector(placeholderMarqueeView)])
        CCTrimMarqueeRefresh((MRUMarqueeView *)[(id)labelView placeholderMarqueeView], @"placeholder");
}

// 用 block 定时器代替「target=私有类 + 自定义 selector」：Substrate 的
// MSHookMessageEx 不能可靠给原本不存在的私有类方法注入实现，一旦 NSTimer
// 触发就会 doesNotRecognizeSelector 导致 SpringBoard 崩溃进安全模式。
static void CCTrimMarqueeWatch(MRUNowPlayingLabelView *labelView) {
    if (!labelView || objc_getAssociatedObject(labelView, &kCCTrimMarqueeCheckTimerKey)) return;
    __weak MRUNowPlayingLabelView *weakLabel = labelView;
    NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:0.4 repeats:YES block:^(NSTimer *t) {
        MRUNowPlayingLabelView *lv = weakLabel;
        if (!lv || !lv.window) {
            [t invalidate];
            if (lv) objc_setAssociatedObject(lv, &kCCTrimMarqueeCheckTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        CCTrimMarqueeCheck(lv);
    }];
    objc_setAssociatedObject(labelView, &kCCTrimMarqueeCheckTimerKey, timer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@interface CCTrimAlbumBounceState : NSObject
@property (nonatomic, weak) MRUNowPlayingView *view;
@property (nonatomic, strong) CADisplayLink *link;
@property (nonatomic, assign) NSTimeInterval lastTime;
@property (nonatomic, assign) double phase;
@property (nonatomic, assign) double energy;
@property (nonatomic, assign) double velocity;
@property (nonatomic, assign) BOOL active;
@end

@implementation CCTrimAlbumBounceState
- (void)tick {
    MRUNowPlayingView *np = self.view;
    if (!np || !np.window) {
        [self.link invalidate];
        self.link = nil;
        self.active = NO;
        return;
    }
    UIView *artwork = [np respondsToSelector:@selector(artworkView)] ? [np artworkView] : nil;
    if (!artwork) {
        [self.link invalidate];
        self.link = nil;
        self.active = NO;
        return;
    }
    UIView *gesture = [np respondsToSelector:@selector(gestureView)] ? [np gestureView] : nil;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    double dt = now - self.lastTime;
    self.lastTime = now;
    if (dt < 0 || dt > 0.1) dt = 1.0 / 60.0;

    double speed = albumBounceSpeed > 0.1 ? albumBounceSpeed : 1.0;
    double intensity = fmin(fmax(albumBounceIntensity, 0.0), 100.0) / 100.0;
    double target = 0.0;
    if (wantsMediaLayout && albumBounceEnabled && gCCTrimIsPlaying && intensity > 0.001) {
        self.phase += dt * speed;
        // 112 BPM beat envelope plus a softer half-time groove, shaped for punchy pulses.
        double beat = fabs(sin(M_PI * self.phase * (112.0 / 60.0)));
        double groove = 0.35 * (0.5 + 0.5 * sin(2.0 * M_PI * self.phase * (56.0 / 60.0)));
        target = pow(beat, 3.0) * 0.85 + groove * 0.35;
    }

    // Damped spring: overshoot gives the soft "Q弹" squash-and-stretch feel.
    double stiffness = 170.0;
    double damping = 13.0;
    self.velocity += ((target - self.energy) * stiffness - self.velocity * damping) * dt;
    self.energy += self.velocity * dt;

    if (!target && fabs(self.energy) < 0.002 && fabs(self.velocity) < 0.01) {
        self.energy = 0;
        self.velocity = 0;
        artwork.transform = CGAffineTransformIdentity;
        if (gesture) gesture.transform = CGAffineTransformIdentity;
        [self.link invalidate];
        self.link = nil;
        self.active = NO;
        return;
    }

    double e = self.energy * intensity;
    double scaleX = 1.0 + e * 0.065;
    double scaleY = 1.0 + e * 0.095;
    double bounceY = -e * 5.0;
    double sway = sin(self.phase * 1.7) * 0.038 * intensity +
                  sin(self.phase * 3.1) * e * 0.012;

    CGAffineTransform t = CGAffineTransformMakeTranslation(0, bounceY);
    t = CGAffineTransformConcat(CGAffineTransformMakeRotation(sway), t);
    t = CGAffineTransformConcat(CGAffineTransformMakeScale(scaleX, scaleY), t);
    artwork.transform = t;
    if (gesture) gesture.transform = t;
}
@end

static void CCTrimAlbumBounceAttach(MRUNowPlayingView *np) {
    if (!np) return;
    CCTrimAlbumBounceState *state = objc_getAssociatedObject(np, &kCCTrimBounceStateKey);
    if (!state) {
        state = [[CCTrimAlbumBounceState alloc] init];
        state.view = np;
        objc_setAssociatedObject(np, &kCCTrimBounceStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (state.active || (!wantsMediaLayout || !albumBounceEnabled || !gCCTrimIsPlaying)) {
        if (!wantsMediaLayout || !albumBounceEnabled) {
            UIView *artwork = [np respondsToSelector:@selector(artworkView)] ? [np artworkView] : nil;
            UIView *gesture = [np respondsToSelector:@selector(gestureView)] ? [np gestureView] : nil;
            artwork.transform = CGAffineTransformIdentity;
            gesture.transform = CGAffineTransformIdentity;
            if (state.link) {
                [state.link invalidate];
                state.link = nil;
                state.active = NO;
                state.energy = 0;
                state.velocity = 0;
            }
        }
        return;
    }
    state.lastTime = CFAbsoluteTimeGetCurrent();
    state.active = YES;
    state.link = [CADisplayLink displayLinkWithTarget:state selector:@selector(tick)];
    [state.link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    CCTrimDiagNote(@"media.bounce", @"started");
}

// Diagnostics: record whether a hook target actually exists at runtime.
static void CCTrimDiagCheck(BOOL active, const char *clsName, const char *selName, const char *label) {
    if (!active) { CCTrimDiagHookState(label, @"not-inited"); return; }
    Class c = objc_getClass(clsName);
    if (!c) { CCTrimDiagHookState(label, @"missing-class"); return; }
    if (!class_getInstanceMethod(c, sel_getUid(selName))) {
        CCTrimDiagHookState(label, @"missing-method");
        return;
    }
    CCTrimDiagHookState(label, @"hooked");
}

static void CCTrimDiagReportHookStates(BOOL pct, BOOL borders, BOOL corners) {
    CCTrimDiagCheck(pct, "CCUIContinuousSliderView", "layoutSubviews", "pct.CCUIContinuousSliderView.layoutSubviews");
    CCTrimDiagCheck(pct, "CCUIContinuousSliderView", "didMoveToWindow", "pct.CCUIContinuousSliderView.didMoveToWindow");
    CCTrimDiagCheck(pct, "MRUContinuousSliderView", "layoutSubviews", "pct.MRUContinuousSliderView.layoutSubviews");
    CCTrimDiagCheck(pct, "MRUContinuousSliderView", "didMoveToWindow", "pct.MRUContinuousSliderView.didMoveToWindow");

    CCTrimDiagCheck(borders, "CCUIContentModuleContentContainerView", "layoutSubviews", "borders.CCUIContentModuleContentContainerView.layoutSubviews");
    CCTrimDiagCheck(borders, "UICollectionViewCell", "didMoveToWindow", "borders.UICollectionViewCell.didMoveToWindow");
    CCTrimDiagCheck(borders, "CCUIRoundButton", "layoutSubviews", "borders.CCUIRoundButton.layoutSubviews");
    CCTrimDiagCheck(borders, "CCUIContinuousSliderView", "layoutSubviews", "borders.CCUIContinuousSliderView.layoutSubviews");
    CCTrimDiagCheck(borders, "FCUIActivityControl", "layoutSubviews", "borders.FCUIActivityControl.layoutSubviews");
    CCTrimDiagCheck(borders, "_FCUIAddActivityControl", "layoutSubviews", "borders._FCUIAddActivityControl.layoutSubviews");
    CCTrimDiagCheck(borders, "MRUControlCenterButton", "layoutSubviews", "borders.MRUControlCenterButton.layoutSubviews");

    CCTrimDiagCheck(corners, "CCUIButtonModuleView", "_continuousCornerRadius", "corners.CCUIButtonModuleView._continuousCornerRadius");
    CCTrimDiagCheck(corners, "CCUIButtonModuleView", "_setContinuousCornerRadius:", "corners.CCUIButtonModuleView._setContinuousCornerRadius");
    CCTrimDiagCheck(corners, "CCUIButtonModuleView", "layoutSubviews", "corners.CCUIButtonModuleView.layoutSubviews");
    CCTrimDiagCheck(corners, "MRUContinuousSliderView", "layoutSubviews", "corners.MRUContinuousSliderView.layoutSubviews");
    CCTrimDiagCheck(corners, "CCUIContinuousSliderView", "continuousSliderCornerRadius", "corners.CCUIContinuousSliderView.continuousSliderCornerRadius");
    CCTrimDiagCheck(corners, "CCUIContinuousSliderView", "setContinuousSliderCornerRadius:", "corners.CCUIContinuousSliderView.setContinuousSliderCornerRadius");
    CCTrimDiagCheck(corners, "CCUIContentModuleContainerViewController", "_continuousCornerRadiusForCompactState", "corners.CCUIContentModuleContainerViewController._continuousCornerRadiusForCompactState");
    CCTrimDiagCheck(corners, "CCUIContentModuleContentContainerView", "layoutSubviews", "corners.CCUIContentModuleContentContainerView.layoutSubviews");
    CCTrimDiagCheck(corners, "CCUIContentModuleContentContainerView", "compactContinuousCornerRadius", "corners.CCUIContentModuleContentContainerView.compactContinuousCornerRadius");
    CCTrimDiagCheck(corners, "CCUIContentModuleContentContainerView", "setCompactContinuousCornerRadius:", "corners.CCUIContentModuleContentContainerView.setCompactContinuousCornerRadius");
}

static void CCTrimDiagReportMediaHooks(BOOL active) {
    CCTrimDiagCheck(active, "MRUTransportButton", "setImage:forState:animated:", "media.MRUTransportButton.setImage");
    CCTrimDiagCheck(active, "MRUControlCenterView", "cornerRadius", "media.MRUControlCenterView.cornerRadius");
    CCTrimDiagCheck(active, "MRUControlCenterView", "setCornerRadius:", "media.MRUControlCenterView.setCornerRadius");
    CCTrimDiagCheck(active, "MRUControlCenterView", "layoutSubviews", "media.MRUControlCenterView.layoutSubviews");
    CCTrimDiagCheck(active, "MRUNowPlayingView", "layoutSubviews", "media.MRUNowPlayingView.layoutSubviews");
    CCTrimDiagCheck(active, "MRUNowPlayingView", "willMoveToWindow:", "media.MRUNowPlayingView.willMoveToWindow");
    CCTrimDiagCheck(active, "MRUNowPlayingLabelView", "layoutSubviews", "media.MRUNowPlayingLabelView.layoutSubviews");
    CCTrimDiagCheck(active, "MRUNowPlayingLabelView", "willMoveToWindow:", "media.MRUNowPlayingLabelView.willMoveToWindow");
    CCTrimDiagCheck(active, "MRUMarqueeView", "layoutSubviews", "media.MRUMarqueeView.layoutSubviews");
    CCTrimDiagCheck(active, "MRUNowPlayingTransportControlsView", "layoutSubviews", "media.MRUNowPlayingTransportControlsView.layoutSubviews");

    // Selector probes: tells us which private APIs this iOS version actually has.
    Class cc = objc_getClass("MRUControlCenterView");
    Class np = objc_getClass("MRUNowPlayingView");
    Class lb = objc_getClass("MRUNowPlayingLabelView");
    Class tc = objc_getClass("MRUNowPlayingTransportControlsView");
    CCTrimDiagNote(@"sel.MRUControlCenterView.state",
        (cc && class_getInstanceMethod(cc, sel_getUid("state"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingView.artworkView",
        (np && class_getInstanceMethod(np, sel_getUid("artworkView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingView.gestureView",
        (np && class_getInstanceMethod(np, sel_getUid("gestureView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingView.headerView",
        (np && class_getInstanceMethod(np, sel_getUid("headerView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingView.transportControlsView",
        (np && class_getInstanceMethod(np, sel_getUid("transportControlsView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingLabelView.titleMarqueeView",
        (lb && class_getInstanceMethod(lb, sel_getUid("titleMarqueeView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingLabelView.subtitleMarqueeView",
        (lb && class_getInstanceMethod(lb, sel_getUid("subtitleMarqueeView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingLabelView.placeholderMarqueeView",
        (lb && class_getInstanceMethod(lb, sel_getUid("placeholderMarqueeView"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingTransportControlsView.centerButton",
        (tc && class_getInstanceMethod(tc, sel_getUid("centerButton"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingTransportControlsView.leftButton",
        (tc && class_getInstanceMethod(tc, sel_getUid("leftButton"))) ? @"yes" : @"no");
    CCTrimDiagNote(@"sel.MRUNowPlayingTransportControlsView.rightButton",
        (tc && class_getInstanceMethod(tc, sel_getUid("rightButton"))) ? @"yes" : @"no");
}

static CGFloat CCTrimNormalizeSliderValue(CGFloat v) {
    if (v >= 0.0 && v <= 1.5) return v * 100.0;
    if (v > 1.5 && v <= 100.0) return v;
    if (v > 100.0) return 100.0;
    return -1.0;
}

static CGFloat CCTrimReadSliderValue(UIView *slider) {
    SEL sel = @selector(value);
    Method m = class_getInstanceMethod(object_getClass(slider), sel);
    if (m) {
        const char *enc = method_getTypeEncoding(m);
        char t = enc ? enc[0] : 0;
        IMP imp = method_getImplementation(m);
        if (t == 'f') {
            float (*fn)(id, SEL) = (float (*)(id, SEL))imp;
            CGFloat r = CCTrimNormalizeSliderValue(fn(slider, sel));
            if (r >= 0) return r;
        } else if (t == 'd') {
            double (*fn)(id, SEL) = (double (*)(id, SEL))imp;
            CGFloat r = CCTrimNormalizeSliderValue(fn(slider, sel));
            if (r >= 0) return r;
        }
    }
    Ivar ivar = class_getInstanceVariable(object_getClass(slider), "_value");
    if (ivar) {
        const char *enc = ivar_getTypeEncoding(ivar);
        if (enc && enc[0] == 'f') {
            float fv = 0;
            memcpy(&fv, (char *)(__bridge void *)slider + ivar_getOffset(ivar), sizeof(fv));
            CGFloat r = CCTrimNormalizeSliderValue(fv);
            if (r >= 0) return r;
        } else if (enc && enc[0] == 'd') {
            double dv = 0;
            memcpy(&dv, (char *)(__bridge void *)slider + ivar_getOffset(ivar), sizeof(dv));
            CGFloat r = CCTrimNormalizeSliderValue(dv);
            if (r >= 0) return r;
        }
    }
    return -1;
}

static void CCTrimUpdatePercentageLabel(UIView *slider) {
    UILabel *label = objc_getAssociatedObject(slider, &kCCTrimPercentageLabelKey);
    if (!showPercentage) {
        if (label) label.hidden = YES;
        return;
    }
    id vc = nil;
    if ([slider respondsToSelector:@selector(_viewControllerForAncestor)])
        vc = [(id)slider _viewControllerForAncestor];
    BOOL isDisplay = [vc isKindOfClass:NSClassFromString(@"CCUIDisplayModuleViewController")];
    BOOL isVolume = [vc isKindOfClass:NSClassFromString(@"MRUVolumeViewController")] ||
                    [vc isKindOfClass:NSClassFromString(@"SBElasticVolumeViewController")];
    if (!isDisplay && !isVolume) {
        if (label) label.hidden = YES;
        CCTrimDiagNote([NSString stringWithFormat:@"pct.%@.skippedVC", NSStringFromClass([slider class])],
                       vc ? NSStringFromClass([vc class]) : @"nil");
        return;
    }
    CGFloat v = CCTrimReadSliderValue(slider);
    if (v < 0 && isDisplay) v = [UIScreen mainScreen].brightness * 100.0;
    if (v < 0) {
        CCTrimDiagNote([NSString stringWithFormat:@"pct.%@.valueReadFailed", NSStringFromClass([slider class])], @"yes");
        return;
    }
    v = MAX(0, MIN(100, v));

    if (!label) {
        label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.textAlignment = NSTextAlignmentCenter;
        label.userInteractionEnabled = NO;
        label.shadowColor = [UIColor colorWithWhite:0 alpha:0.45];
        label.shadowOffset = CGSizeMake(0, 1);
        objc_setAssociatedObject(slider, &kCCTrimPercentageLabelKey, label, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [slider addSubview:label];
    }
    label.hidden = NO;
    label.text = [NSString stringWithFormat:@"%.0f%@", round(v), percentageUnit.length ? percentageUnit : @""];
    label.font = percentageMono
        ? [UIFont monospacedDigitSystemFontOfSize:percentageSize weight:UIFontWeightBold]
        : [UIFont systemFontOfSize:percentageSize weight:UIFontWeightBold];
    label.textColor = v >= percentageThreshold ? percentageHighColor : percentageLowColor;
    CGSize sz = [label sizeThatFits:CGSizeMake(CGFLOAT_MAX, CGFLOAT_MAX)];
    label.frame = CGRectMake((slider.bounds.size.width - sz.width) / 2.0 + percentageX,
                             (slider.bounds.size.height - sz.height) / 2.0 + percentageY,
                             sz.width, sz.height);

    NSString *scls = NSStringFromClass([slider class]);
    CCTrimDiagNote([NSString stringWithFormat:@"pct.%@.vc", scls], NSStringFromClass([vc class]));
    CCTrimDiagNote([NSString stringWithFormat:@"pct.%@.value", scls], [NSString stringWithFormat:@"%.1f", v]);
    CCTrimDiagNote([NSString stringWithFormat:@"pct.%@.label", scls], label.text ?: @"");
    CCTrimDiagNote([NSString stringWithFormat:@"pct.%@.frame", scls], NSStringFromCGRect(label.frame));
    CCTrimDiagBump("pct.updateLabel");
}

%group CCTrimPercentage
	%hook CCUIContinuousSliderView
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("pct.CCUIContinuousSliderView.layoutSubviews");
			CCTrimUpdatePercentageLabel(self);
		}
		- (void)didMoveToWindow {
			%orig;
			CCTrimDiagBump("pct.CCUIContinuousSliderView.didMoveToWindow");
			CCTrimUpdatePercentageLabel(self);
		}
	%end

	%hook MRUContinuousSliderView
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("pct.MRUContinuousSliderView.layoutSubviews");
			CCTrimUpdatePercentageLabel(self);
		}
		- (void)didMoveToWindow {
			%orig;
			CCTrimDiagBump("pct.MRUContinuousSliderView.didMoveToWindow");
			CCTrimUpdatePercentageLabel(self);
		}
	%end
%end

%group CCTrimMedia
	%hook MRUTransportButton
		- (void)setImage:(UIImage *)image forState:(UIControlState)state animated:(BOOL)animated {
			if (!CCTrimIsControlCenterMediaView(self)) {
				%orig(image, state, animated);
				return;
			}
			CCTrimDiagBump("media.MRUTransportButton.setImage");
			%orig(image, state, NO);
		}
	%end

	%hook MRUControlCenterView
		-(double)cornerRadius {
			CCTrimDiagBump("media.MRUControlCenterView.cornerRadius");
			if (!wantsCornerRadius) return %orig;
			return cornerRadius;
		}

		-(void)setCornerRadius:(double)arg1 {
			CCTrimDiagBump("media.MRUControlCenterView.setCornerRadius");
			%orig(wantsCornerRadius ? cornerRadius : arg1);
		}

		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("media.MRUControlCenterView.layoutSubviews");
			// Capture module state for the other media hooks (0 = idle / not playing).
			if ([self respondsToSelector:@selector(state)]) gCCTrimMediaState = [self state];
			MRUTransportButton *rb = self.routingButton;
			CCTrimDiagNote(@"media.cc.bounds", NSStringFromCGRect(self.bounds));
			CCTrimDiagNote(@"media.cc.routingButton", rb ? NSStringFromClass([rb class]) : @"nil");
			CCTrimDiagNote(@"media.cc.state", [NSString stringWithFormat:@"%ld", gCCTrimMediaState]);
			if (!rb) return;
			if (!wantsMediaLayout) return;

			// sini B: w = (1+iconScale) * routingButton.bounds, x = bounds.w - 17 - w, y = 16 + iconDistance.
			CGRect rbBounds = rb.bounds;
			if (rbBounds.size.width <= 0 || rbBounds.size.height <= 0) return;
			CGFloat scale = 1.0 + mediaIconScale;
			CGFloat w = rbBounds.size.width * scale;
			CGFloat h = rbBounds.size.height * scale;
			rb.frame = CGRectMake(self.bounds.size.width - 17.0 - w, 16.0 + mediaIconDistance, w, h);
			gCCTrimRoutingBoundsSize = rb.bounds.size;

			if ([rb respondsToSelector:@selector(imageView)]) {
				UIImageView *iv = rb.imageView;
				iv.clipsToBounds = NO;
				iv.transform = CGAffineTransformIdentity;
				iv.transform = CGAffineTransformMakeScale(1.3 + mediaIconScale, 1.3 + mediaIconScale);
			}

			// sini B: circular light-gray backdrop behind the AirPlay glyph (skipped when likaixin == 1).
			CALayer *bg = objc_getAssociatedObject(self, &kCCTrimAirPlayBgKey);
			if (disableAirPlayBackground) {
				if (bg) bg.hidden = YES;
			} else {
				if (!bg) {
					bg = [CALayer layer];
					bg.backgroundColor = [[UIColor lightGrayColor] colorWithAlphaComponent:0.5].CGColor;
					objc_setAssociatedObject(self, &kCCTrimAirPlayBgKey, bg, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
					[rb.layer insertSublayer:bg atIndex:0];
				}
				bg.hidden = NO;
				bg.frame = rb.bounds;
				bg.cornerRadius = rb.bounds.size.height / 2.0;
				bg.masksToBounds = YES;
			}
			CCTrimDiagNote(@"media.cc.scale", [NSString stringWithFormat:@"%.2f", scale]);
			CCTrimDiagNote(@"media.cc.routingFrame", NSStringFromCGRect(rb.frame));
		}
	%end

	%hook MRUNowPlayingView
		- (void)willMoveToWindow:(UIWindow *)newWindow {
			%orig;
			if (!newWindow) {
				CCTrimAlbumBounceState *state = objc_getAssociatedObject(self, &kCCTrimBounceStateKey);
				if (state.link) {
					[state.link invalidate];
					state.link = nil;
				}
				state.active = NO;
				state.energy = 0;
				state.velocity = 0;
			}
		}

		- (void)layoutSubviews {
			%orig;
			BOOL ccMedia = CCTrimIsControlCenterMediaView(self);
			if (ccMedia) CCTrimAlbumBounceAttach(self);
			CCTrimDiagBump("media.MRUNowPlayingView.layoutSubviews");
			if (ccMedia) {
				if (wantsBorder) {
					self.layer.borderWidth = borderWidth;
					self.layer.borderColor = borderColor.CGColor;
				} else {
					self.layer.borderWidth = 0;
				}
			}
			if (!ccMedia || !wantsMediaLayout) {
				CCTrimDiagNote(@"media.np.layout", ccMedia ? @"skipped(wantsMediaLayout=0)" : @"skipped(lockscreen)");
				return;
			}
			if (gCCTrimMediaState != 0) {
				CCTrimDiagNote(@"media.np.layout", [NSString stringWithFormat:@"skipped(state=%ld)", gCCTrimMediaState]);
				return;
			}

			UIView *header = [self respondsToSelector:@selector(headerView)] ? self.headerView : nil;
			if (header) {
				// sini B: absolute y = 81.5 + labelDistance.
				CGRect f = header.frame;
				f.origin.y = 81.5 + mediaLabelDistance;
				header.frame = f;
			}
			UIView *controls = [self respondsToSelector:@selector(transportControlsView)] ? self.transportControlsView : nil;
			if (controls) {
				// sini B: y = bounds.h - 3.5 + buttonDistance - controls.h.
				CGRect f = controls.frame;
				f.origin.y = self.bounds.size.height - 3.5 + mediaButtonDistance - f.size.height;
				controls.frame = f;
			}
			UIView *artwork = [self respondsToSelector:@selector(artworkView)] ? [self artworkView] : nil;
			if (artwork) {
				// sini B: artworkView becomes the rounded square at top-left, sized from scaled routingButton + 15.
				artwork.alpha = 1.0;
				artwork.translatesAutoresizingMaskIntoConstraints = YES;
				CGSize rs = gCCTrimRoutingBoundsSize;
				if (rs.width <= 0 || rs.height <= 0) rs = CGSizeMake(44.0, 44.0);
				artwork.frame = CGRectMake(18.0, 16.0 + mediaIconDistance, rs.width + 15.0, rs.height + 15.0);
				artwork.layer.cornerRadius = 15.0 + mediaAlbumRadius;
				artwork.layer.cornerCurve = kCACornerCurveContinuous;
				artwork.clipsToBounds = YES;
				UIView *gesture = [self respondsToSelector:@selector(gestureView)] ? self.gestureView : nil;
				if (gesture) {
					gesture.hidden = NO;
					gesture.frame = artwork.frame;
				}
			}
			CCTrimDiagNote(@"media.np.bounds", NSStringFromCGRect(self.bounds));
			CCTrimDiagNote(@"media.np.layout", @"applied(state=0)");
			CCTrimDiagNote(@"media.np.headerFrame", header ? NSStringFromCGRect(header.frame) : @"nil");
			CCTrimDiagNote(@"media.np.controlsFrame", controls ? NSStringFromCGRect(controls.frame) : @"nil");
			CCTrimDiagNote(@"media.np.artworkFrame", artwork ? NSStringFromCGRect(artwork.frame) : @"nil");
			CCTrimDiagNote(@"media.np.artworkClass", artwork ? NSStringFromClass([artwork class]) : @"nil");
		}
	%end

	%hook MRUMarqueeView
		- (void)layoutSubviews {
			%orig;
			if (!CCTrimIsControlCenterMediaView(self)) return;
			CCTrimDiagBump("media.MRUMarqueeView.layoutSubviews");
			UIView *sup = self.superview;
			if ([sup isKindOfClass:NSClassFromString(@"MRUNowPlayingLabelView")]) {
				NSString *tag = @"other";
				if ([sup respondsToSelector:@selector(titleMarqueeView)] && [(id)sup titleMarqueeView] == self) tag = @"title";
				else if ([sup respondsToSelector:@selector(subtitleMarqueeView)] && [(id)sup subtitleMarqueeView] == self) tag = @"subtitle";
				else if ([sup respondsToSelector:@selector(placeholderMarqueeView)] && [(id)sup placeholderMarqueeView] == self) tag = @"placeholder";
				CCTrimMarqueeRefresh(self, tag);
			}
		}
	%end

	%hook MRUNowPlayingLabelView
		- (void)willMoveToWindow:(UIWindow *)newWindow {
			%orig;
			if (!newWindow) {
				NSTimer *timer = objc_getAssociatedObject(self, &kCCTrimMarqueeCheckTimerKey);
				if (timer) {
					[timer invalidate];
					objc_setAssociatedObject(self, &kCCTrimMarqueeCheckTimerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
				}
				MRUMarqueeView *views[3] = {
					[self respondsToSelector:@selector(titleMarqueeView)] ? [self titleMarqueeView] : nil,
					[self respondsToSelector:@selector(subtitleMarqueeView)] ? [self subtitleMarqueeView] : nil,
					[self respondsToSelector:@selector(placeholderMarqueeView)] ? [self placeholderMarqueeView] : nil
				};
				for (int i = 0; i < 3; i++) {
					CCTrimMarqueeState *st = views[i] ? objc_getAssociatedObject(views[i], &kCCTrimMarqueeStateKey) : nil;
					CCTrimMarqueeStop(st);
				}
			}
		}

		- (void)layoutSubviews {
			%orig;
			if (!CCTrimIsControlCenterMediaView(self)) return;
			CCTrimDiagBump("media.MRUNowPlayingLabelView.layoutSubviews");
			CCTrimMarqueeWatch(self);
			if (!wantsMediaLayout || gCCTrimMediaState != 0) return;
			CGFloat newWidth = self.bounds.size.width - 13.0;
			MRUMarqueeView *title = [self respondsToSelector:@selector(titleMarqueeView)] ? [self titleMarqueeView] : nil;
			MRUMarqueeView *subtitle = [self respondsToSelector:@selector(subtitleMarqueeView)] ? [self subtitleMarqueeView] : nil;
			MRUMarqueeView *placeholder = [self respondsToSelector:@selector(placeholderMarqueeView)] ? [self placeholderMarqueeView] : nil;
			MRUMarqueeView *leftViews[2] = { title, subtitle };
			for (int i = 0; i < 2; i++) {
				MRUMarqueeView *mv = leftViews[i];
				if (!mv) continue;
				if ([mv respondsToSelector:@selector(setTextAlignment:)]) mv.textAlignment = NSTextAlignmentLeft;
				CGRect f = mv.frame;
				f.origin.x = 5.0;
				f.size.width = newWidth;
				mv.frame = f;
			}
			if (placeholder) {
				if ([placeholder respondsToSelector:@selector(setTextAlignment:)]) placeholder.textAlignment = NSTextAlignmentLeft;
				CGRect f = placeholder.frame;
				f.origin.x = 5.0;
				f.origin.y += mediaPlaceholderY;
				f.size.width = newWidth;
				placeholder.frame = f;
			}
			CCTrimMarqueeRefresh(title, @"title");
			CCTrimMarqueeRefresh(subtitle, @"subtitle");
			CCTrimMarqueeRefresh(placeholder, @"placeholder");
			CCTrimDiagNote(@"media.label.titleFrame", title ? NSStringFromCGRect(title.frame) : @"nil");
			CCTrimDiagNote(@"media.label.placeholderFrame", placeholder ? NSStringFromCGRect(placeholder.frame) : @"nil");
		}
	%end

	%hook MRUNowPlayingTransportControlsView
		- (void)layoutSubviews {
			%orig;
			if (!CCTrimIsControlCenterMediaView(self)) return;
			CCTrimDiagBump("media.MRUNowPlayingTransportControlsView.layoutSubviews");
			if (!wantsMediaLayout || gCCTrimMediaState != 0) return;
			UIView *center = [self respondsToSelector:@selector(centerButton)] ? [self centerButton] : nil;
			if (!center) return;
			CGFloat midX = CGRectGetMidX(center.frame);
			UIView *left = [self respondsToSelector:@selector(leftButton)] ? [self leftButton] : nil;
			if (left) {
				CGRect f = left.frame;
				f.origin.x = midX - 40.0 - f.size.width / 2.0;
				left.frame = f;
			}
			UIView *right = [self respondsToSelector:@selector(rightButton)] ? [self rightButton] : nil;
			if (right) {
				CGRect f = right.frame;
				f.origin.x = midX + 40.0 - f.size.width / 2.0;
				right.frame = f;
			}
			CCTrimDiagNote(@"media.tc.leftFrame", left ? NSStringFromCGRect(left.frame) : @"nil");
			CCTrimDiagNote(@"media.tc.rightFrame", right ? NSStringFromCGRect(right.frame) : @"nil");
		}
	%end
%end

%group Corners

	%hook CCUIButtonModuleView
	
		-(double)_continuousCornerRadius {
			CCTrimDiagBump("corners.CCUIButtonModuleView._continuousCornerRadius");
			if (!wantsCornerRadius) return %orig;
			return cornerRadius;
		}

		-(void)_setContinuousCornerRadius:(double)arg1 {
			CCTrimDiagBump("corners.CCUIButtonModuleView._setContinuousCornerRadius");
			if (!wantsCornerRadius) { %orig(arg1); return; }
			%orig(cornerRadius);
		}

		-(void)layoutSubviews {
			%orig;
			CCTrimDiagBump("corners.CCUIButtonModuleView.layoutSubviews");
			if (!wantsCornerRadius) return;
			UIView *bgView = MSHookIvar<UIView*>(self,"_highlightedBackgroundView");
			if (bgView)
				bgView.layer.cornerRadius = cornerRadius;
		}

	%end

	%hook MRUContinuousSliderView
	
		-(void)layoutSubviews {
			%orig;
			CCTrimDiagBump("corners.MRUContinuousSliderView.layoutSubviews");
			if (!wantsCornerRadius) return;
			if ([[self _viewControllerForAncestor] isKindOfClass:NSClassFromString(@"MRUVolumeViewController")])			
				self.materialView.layer.cornerRadius = sliderCornerRadius;
		}
	%end

	%hook CCUIContinuousSliderView

		-(double)continuousSliderCornerRadius {
			CCTrimDiagBump("corners.CCUIContinuousSliderView.continuousSliderCornerRadius");
			if (!wantsCornerRadius) return %orig;
			if (([[self _viewControllerForAncestor] isKindOfClass:NSClassFromString(@"CCUIDisplayModuleViewController")] && !MSHookIvar<BOOL>([self _viewControllerForAncestor],"_expanded")) || [[self _viewControllerForAncestor] isKindOfClass:NSClassFromString(@"MRUVolumeViewController")])
				return sliderCornerRadius;

			return %orig;
		}

		-(void)setContinuousSliderCornerRadius:(double)arg1 {
			CCTrimDiagBump("corners.CCUIContinuousSliderView.setContinuousSliderCornerRadius");
			if (!wantsCornerRadius) { %orig(arg1); return; }
			if (([[self _viewControllerForAncestor] isKindOfClass:NSClassFromString(@"CCUIDisplayModuleViewController")] && !MSHookIvar<BOOL>([self _viewControllerForAncestor],"_expanded")) || [[self _viewControllerForAncestor] isKindOfClass:NSClassFromString(@"MRUVolumeViewController")])
				arg1 = sliderCornerRadius;

			%orig(arg1);
		}	

	%end	

	%hook CCUIContentModuleContainerViewController

		-(double)_continuousCornerRadiusForCompactState {
			CCTrimDiagBump("corners.CCUIContentModuleContainerViewController._continuousCornerRadiusForCompactState");
			if (!wantsCornerRadius) return %orig;
			if ([[self moduleIdentifier] isEqualToString:@"com.apple.control-center.DisplayModule"]) 
				return sliderCornerRadius;
			else
				return cornerRadius;
		}

	%end

	%hook CCUIContentModuleContentContainerView

		-(void)layoutSubviews {
			%orig;
			CCTrimDiagBump("corners.CCUIContentModuleContentContainerView.layoutSubviews");
			if (!wantsCornerRadius) return;
			CCUIContentModuleContainerViewController *viewController = [self _viewControllerForAncestor];			
			if ([[viewController moduleIdentifier] isEqualToString:@"com.apple.FocusUIModule"] && !viewController.expanded) {
					for (UIView *subview in self.subviews) {
						UIView *currentView = subview;
						while (currentView) {
							if([currentView isKindOfClass:%c(MTMaterialView)])
								currentView.layer.cornerRadius = cornerRadius;

							currentView = currentView.subviews.count > 0 ? currentView.subviews[0] : nil;
						}
				}					
			}			
		}

		-(double)compactContinuousCornerRadius {
			CCTrimDiagBump("corners.CCUIContentModuleContentContainerView.compactContinuousCornerRadius");
			if (!wantsCornerRadius) return %orig;
			CCUIContentModuleContainerViewController *viewController = [self _viewControllerForAncestor];
			if ([[viewController moduleIdentifier] isEqualToString:@"com.apple.control-center.DisplayModule"]) 
				return sliderCornerRadius;
			else
				return cornerRadius;
		}

		-(void)setCompactContinuousCornerRadius:(double)arg1 {
			CCTrimDiagBump("corners.CCUIContentModuleContentContainerView.setCompactContinuousCornerRadius");
			if (!wantsCornerRadius) { %orig(arg1); return; }
			CCUIContentModuleContainerViewController *viewController = [self _viewControllerForAncestor];
			if ([[viewController moduleIdentifier] isEqualToString:@"com.apple.control-center.DisplayModule"]) 
				arg1 = sliderCornerRadius;

			%orig(arg1);
		}
	%end

%end

%group Borders

	//Most CC modules
	%hook CCUIContentModuleContentContainerView	
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("borders.CCUIContentModuleContentContainerView.layoutSubviews");
			MTMaterialView *matView = MSHookIvar<MTMaterialView *>(self, "_moduleMaterialView");
			CCUIContentModuleContainerViewController *viewController = [self _viewControllerForAncestor];
			if (!matView) {
				CCTrimDiagNote(@"borders.matView", [NSString stringWithFormat:@"nil module=%@", viewController.moduleIdentifier ?: @"nil"]);
			} else {
				CCTrimDiagNote(@"borders.matView", [NSString stringWithFormat:@"found module=%@ r=%.1f", viewController.moduleIdentifier ?: @"nil", matView.layer.cornerRadius]);
			}

			if (!wantsBorder) {
				self.layer.borderWidth = 0;
				if (!wantsCornerRadius) self.layer.cornerRadius = 0;
				return;
			}
			{
				CGFloat borderWidthTemp = borderWidth;
				CGFloat cornerRadius = 0;
				if (!matView) {
					//Fixes focus indicator
					if ([[viewController moduleIdentifier] isEqualToString:@"com.apple.FocusUIModule"]) {
						if (!viewController.expanded)
							cornerRadius = self.compactContinuousCornerRadius;
						else
							borderWidthTemp = 0.0;
					}
					else
						return;
				}
				else {
					if (matView.layer.cornerRadius > 0)
						cornerRadius = matView.layer.cornerRadius;
					else //Fixes flashlight expanded module
						cornerRadius = viewController.expanded ? self.expandedContinuousCornerRadius : self.compactContinuousCornerRadius;
				}

				self.layer.borderWidth = borderWidthTemp;
				self.layer.borderColor = borderColor.CGColor;
				if (wantsCornerRadius) [self.layer setCornerRadius:cornerRadius];
				else self.layer.cornerRadius = 0;
			}
		}

	%end

	//Home Tiles in CC
	%hook UICollectionViewCell

		-(void)didMoveToWindow {
			%orig;			
			CCTrimDiagBump("borders.UICollectionViewCell.didMoveToWindow");
			if ([self isKindOfClass:%c(HUGridCell)]) {
				if (wantsBorder) {
					self.layer.borderWidth = borderWidth;
					self.layer.borderColor = borderColor.CGColor;
				} else {
					self.layer.borderWidth = 0;
				}

				// if (wantsCornerRadius) {
				// 	[((HUGridCell*)self).gridBackgroundView setCornerRadius:cornerRadius-8];
				// }
			}
		}	

	%end	

	//Round Toggle Controls, True Tone etc
	%hook CCUIRoundButton
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("borders.CCUIRoundButton.layoutSubviews");
			MTMaterialView *matView = MSHookIvar<MTMaterialView *>(self, "_normalStateBackgroundView");
			if (!matView) return;

			if (wantsBorder) {
				self.layer.borderWidth = borderWidth;
				self.layer.borderColor = borderColor.CGColor;
			} else {
				self.layer.borderWidth = 0;
			}
			if (wantsCornerRadius) [self.layer setCornerRadius:matView.layer.cornerRadius];
			else self.layer.cornerRadius = 0;
		}

	%end

	//Volume & Brightness Controls
	%hook CCUIContinuousSliderView
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("borders.CCUIContinuousSliderView.layoutSubviews");
			MTMaterialView *matView = MSHookIvar<MTMaterialView *>(self, "_backgroundView");
			if (!matView) return;		

			if (wantsBorder) {
				self.layer.borderWidth = self.frame.size.width < 15 ? 1.0 : borderWidth;
				self.layer.borderColor = borderColor.CGColor;
			} else {
				self.layer.borderWidth = 0;
			}
			if (wantsCornerRadius) [self.layer setCornerRadius:matView.layer.cornerRadius];
			else self.layer.cornerRadius = 0;
		}

	%end

	//Focus Modes
	%hook FCUIActivityControl	
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("borders.FCUIActivityControl.layoutSubviews");

			MTMaterialView *matView = MSHookIvar<MTMaterialView *>(self, "_backgroundView");
			if (!matView) return;

			if (wantsBorder) {
				self.layer.borderWidth = borderWidth;
				self.layer.borderColor = borderColor.CGColor;
			} else {
				self.layer.borderWidth = 0;
			}
			if (wantsCornerRadius) [self.layer setCornerRadius:matView.layer.cornerRadius];
			else self.layer.cornerRadius = 0;
		}
	%end

	//Tiny + button when 3d touching on dnd module
	%hook _FCUIAddActivityControl	
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("borders._FCUIAddActivityControl.layoutSubviews");

			MTMaterialView *matView = MSHookIvar<MTMaterialView *>(self, "_backgroundMaterialView");
			if (!matView) return;

			if (wantsBorder) {
				self.layer.borderWidth = borderWidth;
				self.layer.borderColor = borderColor.CGColor;
			} else {
				self.layer.borderWidth = 0;
			}
			if (wantsCornerRadius) [self.layer setCornerRadius:matView.layer.cornerRadius];
			else self.layer.cornerRadius = 0;
		}

	%end

	//Music Platter Control Center button
	%hook MRUControlCenterButton	
		- (void)layoutSubviews {
			%orig;
			CCTrimDiagBump("borders.MRUControlCenterButton.layoutSubviews");

			MTMaterialView *matView = MSHookIvar<MTMaterialView *>(self, "_backgroundView");
			if (!matView) return;		

			if (wantsBorder) {
				matView.layer.borderWidth = borderWidth;
				matView.layer.borderColor = borderColor.CGColor;
			} else {
				matView.layer.borderWidth = 0;
			}
		}

	%end

%end

//Home App in CC, Needs hook in com.apple.HomeUI
// %hook HUControllableItemCollectionViewController

// 	-(void)collectionView:(id)arg1 didEndDisplayingCell:(id)arg2 forItemAtIndexPath:(id)arg3 {
// 		if ([arg2 isKindOfClass:%c(HUTileCell)]) {
// 			HUTileCell *cell = arg2;
// 			cell.layer.borderWidth = borderWidth;
// 			cell.layer.borderColor = borderColor.CGColor;
// 		}
// 		%orig;
// 	}

// %end

static void respring(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
  [[%c(FBSystemService) sharedInstance] exitAndRelaunch:YES];
}

static id CCTrimPrefValue(CFStringRef key, NSString *name) {
    id v = CFBridgingRelease(CFPreferencesCopyAppValue((CFStringRef)name, key));
    return v;
}

static void CCTrimRelayoutView(UIView *view) {
    if (!view) return;
    NSString *cls = NSStringFromClass([view class]);
    if ([cls hasPrefix:@"MRU"] || [cls isEqualToString:@"CCUIContinuousSliderView"] ||
        [cls isEqualToString:@"CCUIDisplayModuleViewController"] || [cls isEqualToString:@"MRUVolumeViewController"]) {
        [view setNeedsLayout];
    }
    for (UIView *sub in view.subviews) CCTrimRelayoutView(sub);
}

static BOOL gCCTrimRefreshScheduled = NO;

static void CCTrimScheduleControlCenterRefresh(void) {
    if (gCCTrimRefreshScheduled) return;
    gCCTrimRefreshScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(80 * NSEC_PER_MSEC)), dispatch_get_main_queue(), ^{
        gCCTrimRefreshScheduled = NO;
        UIApplication *app = [UIApplication sharedApplication];
        if (!app) return;
        for (UIWindow *window in app.windows) {
            CCTrimRelayoutView(window);
        }
    });
}

static void reloadSettings() {
	static CFStringRef prefsKey = CFSTR("com.cctrim.prefs");
	CFPreferencesAppSynchronize(prefsKey);

	id v;
	v = CCTrimPrefValue(prefsKey, @"wantsBorder");
	if (v) wantsBorder = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"wantsCornerRadius");
	if (v) wantsCornerRadius = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"borderWidth");
	if (v) borderWidth = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"cornerRadius");
	if (v) cornerRadius = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"sliderCornerRadius");
	if (v) sliderCornerRadius = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"borderColor");
	if (v) borderColor = CCTrimParseColor(v, @"#A9A9A9");
	if (!borderColor) borderColor = CCTrimParseColor(nil, @"#A9A9A9");

	// Slider percentage
	v = CCTrimPrefValue(prefsKey, @"showPercentage");
	if (v) showPercentage = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"percentageSize");
	if (v) percentageSize = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"percentageX");
	if (v) percentageX = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"percentageY");
	if (v) percentageY = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"percentageMono");
	if (v) percentageMono = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"percentageUnit");
	if (v) percentageUnit = [v isKindOfClass:[NSString class]] ? [v copy] : [v stringValue];
	v = CCTrimPrefValue(prefsKey, @"percentageThreshold");
	if (v) percentageThreshold = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"percentageLowColor");
	if (v) percentageLowColor = CCTrimParseColor(v, @"#FFFFFF");
	if (!percentageLowColor) percentageLowColor = CCTrimParseColor(nil, @"#FFFFFF");
	v = CCTrimPrefValue(prefsKey, @"percentageHighColor");
	if (v) percentageHighColor = CCTrimParseColor(v, @"#FFD166");
	if (!percentageHighColor) percentageHighColor = CCTrimParseColor(nil, @"#FFD166");

	// Media player layout
	v = CCTrimPrefValue(prefsKey, @"wantsMediaLayout");
	if (v) wantsMediaLayout = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"iconScale");
	if (v) mediaIconScale = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"albumRadius");
	if (v) mediaAlbumRadius = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"iconDistance");
	if (v) mediaIconDistance = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"labelDistance");
	if (v) mediaLabelDistance = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"buttonDistance");
	if (v) mediaButtonDistance = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"placeholderY");
	if (v) mediaPlaceholderY = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"disableAirPlayBackground");
	if (v) disableAirPlayBackground = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"mediaMarqueeSpeed");
	if (v) mediaMarqueeSpeed = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"albumBounceEnabled");
	if (v) albumBounceEnabled = [v boolValue];
	v = CCTrimPrefValue(prefsKey, @"albumBounceIntensity");
	if (v) albumBounceIntensity = [v doubleValue];
	v = CCTrimPrefValue(prefsKey, @"albumBounceSpeed");
	if (v) albumBounceSpeed = [v doubleValue];
	gCCTrimMarqueeGeneration++;

	CCTrimDiagFlush();
	CCTrimScheduleControlCenterRefresh();
}

static void CCTrimInstallMediaGroup(void) {
    static int tries = 0;
    Class nowPlaying = objc_getClass("MRUNowPlayingView");
    Class controlCenter = objc_getClass("MRUControlCenterView");
    if (!nowPlaying && !controlCenter) {
        CCTrimDiagNote(@"media.group", [NSString stringWithFormat:@"waiting tries=%d", tries]);
        if (tries++ < 60) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                CCTrimInstallMediaGroup();
            });
        } else {
            CCTrimDiagNote(@"media.group", @"gave-up-classes-never-loaded");
            CCTrimDiagReportMediaHooks(NO);
            CCTrimDiagFlush();
        }
        return;
    }
    CCTrimDiagNote(@"media.group",
        [NSString stringWithFormat:@"inited tries=%d NP=%@ CC=%@",
            tries, nowPlaying ? @"yes" : @"no", controlCenter ? @"yes" : @"no"]);
    %init(CCTrimMedia);
    CCTrimDiagReportMediaHooks(YES);
    CCTrimDiagFlush();
}

%ctor {
	CCTrimDiagInit();
	CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, (CFNotificationCallback)reloadSettings, CFSTR("com.cctrim.prefs.reload"), NULL, CFNotificationSuspensionBehaviorCoalesce);
	reloadSettings();
	CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, respring, CFSTR("com.cctrim.prefs.respring"), NULL, CFNotificationSuspensionBehaviorCoalesce);

	%init(CCTrimPercentage);
	CCTrimDiagNote(@"group.percentage", @"inited");
	if (kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification) {
		[[NSNotificationCenter defaultCenter] addObserverForName:(__bridge NSString *)kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification
			object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
				CCTrimQueryPlaybackState();
			}];
	}
	CCTrimQueryPlaybackState();
	CCTrimInstallMediaGroup();

	// 两个总开关在 hook 内部按变量实时判断，始终安装 hook，
	// 这样从「关」切到「开」也能免注销即时生效。
	%init(Borders);
	%init(Corners);
	CCTrimDiagNote(@"group.borders", @"inited");
	CCTrimDiagNote(@"group.corners", @"inited");

	%init;
	CCTrimDiagReportHookStates(YES, wantsBorder, wantsCornerRadius);
	CCTrimDiagNote(@"ctor.flags",
		[NSString stringWithFormat:@"wantsBorder=%d wantsCorner=%d wantsMedia=%d showPct=%d",
			wantsBorder, wantsCornerRadius, wantsMediaLayout, showPercentage]);
	CCTrimDiagFlush();
    CCTrimInitBetterCCBHooks();
    CCTrimInstallHorizontalSlidersHooks();
    CCTrimInitConnectivityHooks();
    CCTrimInitConnectivityBackgroundHooks();
}
