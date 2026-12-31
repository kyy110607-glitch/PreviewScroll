#pragma once
#include <stdbool.h>
#include <math.h>

static inline bool PSMatchesWrite(double before, double requested, double observed) {
    return isfinite(before) && isfinite(requested) && isfinite(observed) &&
           fabs(requested - before) > 1e-8 && fabs(observed - requested) < 1e-7 &&
           fabs(observed - before) > 1e-8 && (observed - before) * (requested - before) > 0;
}

typedef enum {
    PSAccessPending,     // No positive evidence. Ask First can still work on demand.
    PSAccessDenied,      // An actual request to Preview failed with APIDisabled.
    PSAccessUnknown,     // Preview is busy or has not answered.
    PSAccessNeedsApp,    // Earlier systems cannot report per-target access.
    PSAccessReported,    // Advisory answer only, Preview isn't running.
    PSAccessReadable,    // Read Preview's application role or its focused window.
    PSAccessReady,       // A multi-page document and a readable scrollbar.
    PSAccessWriteFailed,
    PSAccessVerified     // A normal scroll write matched its readback.
} PSAccess;

typedef struct {
    bool targeted, reported, running, denied, readable, bar, failed, verified;
} PSAccessEvidence;

static inline PSAccess PSResolveAccess(PSAccessEvidence e) {
    if (!e.running) {
        if (e.reported && e.targeted) return PSAccessReported;
        return e.reported ? PSAccessNeedsApp : PSAccessPending;
    }
    if (e.denied) return PSAccessDenied;
    if (e.failed) return PSAccessWriteFailed;
    if (!e.readable) return e.reported ? PSAccessUnknown : PSAccessPending;
    if (!e.bar) return PSAccessReadable;
    return e.verified ? PSAccessVerified : PSAccessReady;
}
