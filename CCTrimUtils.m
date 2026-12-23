#import "CCTrimUtils.h"
#import <objc/runtime.h>
#import <objc/message.h>
#import <spawn.h>
#import <dlfcn.h>

extern char **environ;

UIColor *CCTrimColorFromHex(NSString *hexString) {
    if (![hexString isKindOfClass:[NSString class]] || !hexString.length) return [UIColor whiteColor];
    NSString *hex = hexString;
    CGFloat alpha = 1.0;
    NSArray *parts = [hex componentsSeparatedByString:@":"];
    if (parts.count == 2) {
        hex = parts[0];
        alpha = MIN(MAX([parts[1] doubleValue] / 100.0, 0.0), 1.0);
    }
    if ([hex hasPrefix:@"#"]) hex = [hex substringFromIndex:1];
    if (hex.length == 8) {
        unsigned int a = 0;
        [[NSScanner scannerWithString:[hex substringFromIndex:6]] scanHexInt:&a];
        alpha = a / 255.0;
        hex = [hex substringToIndex:6];
    }
    if (hex.length != 6) return [UIColor whiteColor];
    unsigned int rgb = 0;
    [[NSScanner scannerWithString:hex] scanHexInt:&rgb];
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:alpha];
}

NSString *CCTrimJBRootPath(NSString *path) {
    if (![path hasPrefix:@"/"]) return path;
    typedef NSString *(*JBRootFunc)(NSString *);
    JBRootFunc jbroot = (JBRootFunc)dlsym(RTLD_DEFAULT, "jbroot");
    if (jbroot) {
        NSString *resolved = jbroot(path);
        if (resolved.length) return resolved;
    }
    return [[NSFileManager defaultManager] fileExistsAtPath:@"/var/jb"]
        ? [@"/var/jb" stringByAppendingString:path] : path;
}

NSString *CCTrimBackgroundImagePath(BOOL dark) {
    return CCTrimJBRootPath([@"/var/mobile/Library/CCTrim/" stringByAppendingString:
        dark ? @"BackgroundImageDark" : @"BackgroundImageLight"]);
}

BOOL CCTrimIsIOSAtLeast(NSInteger majorVersion) {
    static NSInteger major = 0;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ major = [[[UIDevice currentDevice] systemVersion] integerValue]; });
    return major >= majorVersion;
}

BOOL CCTrimRunCommand(NSString *launchPath, NSArray<NSString *> *arguments) {
    if (!launchPath.length) return NO;
    posix_spawn_file_actions_t actions;
    posix_spawn_file_actions_init(&actions);
    posix_spawn_file_actions_addopen(&actions, 1, "/dev/null", O_WRONLY, 0);
    posix_spawn_file_actions_addopen(&actions, 2, "/dev/null", O_WRONLY, 0);
    NSMutableArray *argv = [NSMutableArray arrayWithObject:launchPath];
    [argv addObjectsFromArray:arguments ?: @[]];
    const char *cargv[argv.count + 1];
    for (NSUInteger i = 0; i < argv.count; i++) cargv[i] = [argv[i] UTF8String];
    cargv[argv.count] = NULL;
    pid_t pid = 0;
    int status = posix_spawn(&pid, launchPath.UTF8String, &actions, NULL, (char *const *)cargv, environ);
    posix_spawn_file_actions_destroy(&actions);
    if (status != 0) return NO;
    int waitStatus = 0;
    waitpid(pid, &waitStatus, 0);
    return WIFEXITED(waitStatus) && WEXITSTATUS(waitStatus) == 0;
}

void CCTrimRespring(BOOL fast) {
    if (fast) {
        if (CCTrimRunCommand(@"/usr/bin/sbreload", @[])) return;
    }
    CCTrimRunCommand(@"/usr/bin/killall", @[@"-9", @"SpringBoard"]);
}

void CCTrimRestartBackboard(void) {
    CCTrimRunCommand(@"/usr/bin/killall", @[@"-9", @"backboardd"]);
}

void CCTrimSafeMode(void) {
    CCTrimRunCommand(@"/usr/bin/killall", @[@"-SEGV", @"SpringBoard"]);
}

void CCTrimRebootDevice(BOOL shutdown) {
    Class fbs = NSClassFromString(@"FBSSystemService");
    SEL shared = NSSelectorFromString(@"sharedService");
    id service = (fbs && [fbs respondsToSelector:shared]) ?
        ((id (*)(id, SEL))objc_msgSend)(fbs, shared) : nil;
    SEL action = NSSelectorFromString(shutdown ? @"shutdown" : @"reboot");
    if (service && [service respondsToSelector:action]) {
        ((void (*)(id, SEL))objc_msgSend)(service, action);
        return;
    }
    CCTrimRunCommand(@"/bin/launchctl", @[@"reboot", shutdown ? @"-s" : @"userspace"]);
}

void CCTrimNotifySettingsChanged(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         CFSTR("com.cctrim.prefs.reload"), NULL, NULL, YES);
}

void CCTrimSetAssociated(id object, const void *key, id value) {
    objc_setAssociatedObject(object, key, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

id CCTrimGetAssociated(id object, const void *key) {
    return objc_getAssociatedObject(object, key);
}
