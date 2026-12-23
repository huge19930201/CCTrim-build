#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Initialise diagnostics (call once from %ctor). Collects environment info and the
/// full sini feature checklist so every module can be diagnosed uniformly.
void CCTrimDiagInit(void);

/// Record one invocation of a hook (name is usually "Class method").
void CCTrimDiagBump(const char *hookName);

/// Record an arbitrary probe value (e.g. "routingButton=found").
void CCTrimDiagNote(NSString *key, NSString *value);

/// Register a feature in the sini parity checklist.
void CCTrimDiagFeature(NSString *name, BOOL implemented, BOOL enabled, NSString *detail);

/// Register a hook's install state ("installed" / "missing-class" / "missing-method").
void CCTrimDiagHookState(const char *hookName, NSString *state);

/// Flush the current report to /tmp/cctrim_diag_<process>.json and .txt.
void CCTrimDiagFlush(void);
NSString *CCTrimDiagDirectory(void);

#ifdef __cplusplus
}
#endif
