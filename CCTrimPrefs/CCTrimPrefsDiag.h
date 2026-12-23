#import <Foundation/Foundation.h>

// Lightweight crash tracer for the Preferences bundle. Writes to
// /tmp/cctrim_prefs_trace.txt (plus the app's own tmp dir as a fallback) so a
// crash inside Settings can be diagnosed from Filza.
void CCTrimPrefsTrace(NSString *format, ...);
