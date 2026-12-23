#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString *const CCTrimPreferencesDomain;
extern NSString *const CCTrimSettingsDidChangeNotification;

@interface CCTrimSettings : NSObject

+ (instancetype)sharedInstance;
- (void)reload;

@property (nonatomic, strong, readonly) NSUserDefaults *defaults;

// Generic accessors (all 62 keys are reachable through these)
- (BOOL)boolKey:(NSString *)key;
- (NSInteger)integerKey:(NSString *)key;
- (double)doubleKey:(NSString *)key;
- (nullable NSString *)stringKey:(NSString *)key;
- (nullable UIColor *)colorForKey:(NSString *)key fallback:(NSString *)fallbackHex;

// Master switch
@property (nonatomic, readonly) BOOL enabled;

// Border & corner radius
@property (nonatomic, readonly) BOOL wantsBorder;
@property (nonatomic, readonly) CGFloat useBorderWidth;
@property (nonatomic, readonly, strong) UIColor *useBorderColor;
@property (nonatomic, readonly) BOOL wantsCornerRadius;
@property (nonatomic, readonly) CGFloat sliderCornerRadius;
@property (nonatomic, readonly) CGFloat otherCornerRadius;

// Sliders
@property (nonatomic, readonly) BOOL wantsTapGesture;
@property (nonatomic, readonly) BOOL enabledSystemExpand;
@property (nonatomic, readonly) BOOL DisplayModuleEnable;
@property (nonatomic, readonly) BOOL wantsLabeltext;
@property (nonatomic, readonly) BOOL UseMonospacedFont;
@property (nonatomic, readonly, strong) NSString *DisplayUnit;
@property (nonatomic, readonly) CGFloat labeltextsize;
@property (nonatomic, readonly) CGFloat labeltextX;
@property (nonatomic, readonly) CGFloat labeltextY;
@property (nonatomic, readonly, strong) UIColor *labeltextcolor;
@property (nonatomic, readonly, strong) UIColor *labeltextpluscolor;

// Connectivity module
@property (nonatomic, readonly) BOOL connectivityModuleLayout;
@property (nonatomic, readonly) NSInteger connectModSizeOption;
@property (nonatomic, readonly) BOOL elabledConnectivityModuleOrder;
@property (nonatomic, readonly, strong) NSArray<NSString *> *buttonOrder;
@property (nonatomic, readonly) BOOL enabledConnectivityModuleColor;
@property (nonatomic, readonly) BOOL disabledConnectivityButtonBackground;
@property (nonatomic, readonly) NSInteger connectivityButtonBackgroundMode;
@property (nonatomic, readonly, strong) NSDictionary<NSString *, UIColor *> *connectivityColors;
@property (nonatomic, readonly) BOOL enabledOffwifi;
@property (nonatomic, readonly) BOOL enabledOffbluetooth;

// Media module
@property (nonatomic, readonly) BOOL wantsMedia;
@property (nonatomic, readonly) BOOL likaixin;
@property (nonatomic, readonly) CGFloat iconScale;
@property (nonatomic, readonly) CGFloat albumRadius;
@property (nonatomic, readonly) CGFloat iconDistance;
@property (nonatomic, readonly) CGFloat labelDistance;
@property (nonatomic, readonly) CGFloat placeholderY;
@property (nonatomic, readonly) CGFloat buttonDistance;

// Focus & module background
@property (nonatomic, readonly) BOOL customizefcmoduleTitle;
@property (nonatomic, readonly, strong) NSString *userFCModuleTitle;
@property (nonatomic, readonly) BOOL disabledfcmoduleHightedBackground;
@property (nonatomic, readonly) BOOL enabledModuleSupport;
@property (nonatomic, readonly) BOOL enableHorizontalSliders;
@property (nonatomic, readonly) BOOL moduleBlurBackgroundEffect;
@property (nonatomic, readonly) CGFloat moduleBlurBackgroundAlpha;
@property (nonatomic, readonly) BOOL disabledmoduleHightedBackground;

// Background & top buttons
@property (nonatomic, readonly) BOOL enabledActionsButton;
@property (nonatomic, readonly) CGFloat buttonIconSize;
@property (nonatomic, readonly) CGFloat buttonX;
@property (nonatomic, readonly) BOOL blurBackgroundEffect;
@property (nonatomic, readonly) CGFloat blurBackgroundRadius;
@property (nonatomic, readonly) BOOL wantsBackground;
@property (nonatomic, readonly) NSInteger fillMode;

// Misc
@property (nonatomic, readonly) BOOL wantsStatusUpdate;
@property (nonatomic, readonly) BOOL wantsStatusVPN;

- (void)updateUIColorPropertiesIfNeeded;

@end

NS_ASSUME_NONNULL_END
