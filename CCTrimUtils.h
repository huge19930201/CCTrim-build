#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#ifdef __cplusplus
extern "C" {
#endif

NS_ASSUME_NONNULL_BEGIN

UIColor *CCTrimColorFromHex(NSString *hexString);
NSString *CCTrimJBRootPath(NSString *path);
NSString *CCTrimBackgroundImagePath(BOOL dark);
BOOL CCTrimIsIOSAtLeast(NSInteger majorVersion);

BOOL CCTrimRunCommand(NSString *launchPath, NSArray<NSString *> *arguments);
void CCTrimRespring(BOOL fast);
void CCTrimRestartBackboard(void);
void CCTrimSafeMode(void);
void CCTrimRebootDevice(BOOL shutdown);
void CCTrimNotifySettingsChanged(void);

void CCTrimSetAssociated(id object, const void *key, id _Nullable value);
id _Nullable CCTrimGetAssociated(id object, const void *key);

NS_ASSUME_NONNULL_END

#ifdef __cplusplus
}
#endif
