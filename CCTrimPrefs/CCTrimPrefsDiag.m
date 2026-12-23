#import "CCTrimPrefsDiag.h"
#import <UIKit/UIKit.h>

static void CCTrimPrefsWrite(NSString *text) {
    NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithObject:@"/tmp/cctrim_prefs_trace.txt"];
    NSString *own = NSTemporaryDirectory();
    if (own.length) [paths addObject:[own stringByAppendingPathComponent:@"cctrim_prefs_trace.txt"]];
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) return;
    for (NSString *path in paths) {
        @try {
            NSFileManager *fm = [NSFileManager defaultManager];
            if (![fm fileExistsAtPath:path]) {
                [fm createFileAtPath:path contents:nil attributes:nil];
            }
            NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
            if (!fh) continue;
            [fh seekToEndOfFile];
            [fh writeData:data];
            [fh closeFile];
        } @catch (__unused NSException *e) {
        }
    }
}

void CCTrimPrefsTrace(NSString *format, ...) {
    @try {
        va_list args;
        va_start(args, format);
        NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
        va_end(args);
        NSString *line = [NSString stringWithFormat:@"[%.3f] %@\n", [NSDate date].timeIntervalSince1970, msg];
        CCTrimPrefsWrite(line);
    } @catch (__unused NSException *e) {
    }
}

static void CCTrimPrefsUncaught(NSException *e) {
    CCTrimPrefsTrace(@"!!! UNCAUGHT %@ | %@ | %@",
        e.name, e.reason,
        [e.callStackSymbols componentsJoinedByString:@" <- "]);
}

__attribute__((constructor)) static void CCTrimPrefsDiagInit(void) {
    NSSetUncaughtExceptionHandler(&CCTrimPrefsUncaught);
    CCTrimPrefsTrace(@"==== CCTrimPrefs bundle loaded ====");
}
