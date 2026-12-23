#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>

@interface CCTrimBaseListController : PSListController
- (NSMutableArray *)specifiersFromPlist:(NSString *)plistName;
- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier;
@end

@interface CCTrimRootListController : CCTrimBaseListController <UIDocumentPickerDelegate>
- (void)confirmRespring;
- (void)exportPreferences;
- (void)importPreferencesFromFile;
- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls;
- (void)afterImportPreferencesConfirmRespring;
- (void)confirmResetPreferences;
- (void)resetPreferences;
- (void)afterResetPreferencesConfirmRespring;
- (void)respring;
@end

@interface CCTrimTuneListController : CCTrimBaseListController
@end

@interface CCTrimReservedListController : CCTrimBaseListController
@end

@interface CCTrimBorderListController : CCTrimBaseListController
@end

@interface CCTrimRadiusListController : CCTrimBaseListController
@end

@interface CCTrimRadiusBorderListController : CCTrimBaseListController
@end

@interface CCTrimSlidersSettingsListController : CCTrimBaseListController
@end

@interface CCTrimPercentageListController : CCTrimBaseListController
@end

@interface CCTrimModuleSupportListController : CCTrimBaseListController
- (void)openReadme;
- (void)ccthemePath;
@end

@interface CCTrimMediaLayoutListController : CCTrimBaseListController
- (void)bgimage;
@end

@interface CCTrimLayoutSupportListController : CCTrimBaseListController
@end

@interface CCTrimConnectivityModuleColorListController : CCTrimBaseListController
@end

@interface CCTrimConnectivityModuleOrderListController : CCTrimBaseListController
@property (nonatomic, strong) NSArray<NSString *> *order;
@property (nonatomic, strong) NSUserDefaults *prefs;
@end

@interface CCTrimModulesListController : CCTrimBaseListController
@end

@interface CCTrimSystemListController : CCTrimBaseListController
- (void)respring;
- (void)openDiagFolder;
- (void)showDiagnostics;
@end

@interface CCTrimOtherListController : CCTrimBaseListController
@end

@interface CCTrimBackgroundListController : CCTrimBaseListController
- (void)bgimage;
@end

@interface CCTrimReadmeViewController : UIViewController
@end
