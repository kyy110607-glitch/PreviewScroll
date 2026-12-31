#include "../Sources/Access.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    PSAccessEvidence e = {0};
    assert(PSResolveAccess(e) == PSAccessPending);
    e.reported = true;
    assert(PSResolveAccess(e) == PSAccessNeedsApp);
    e.targeted = true;
    assert(PSResolveAccess(e) == PSAccessReported);
    e.running = true;
    assert(PSResolveAccess(e) == PSAccessUnknown);
    e.denied = true;
    assert(PSResolveAccess(e) == PSAccessDenied);
    e.denied = e.reported = false;
    assert(PSResolveAccess(e) == PSAccessPending);
    // Direct evidence can be available even without an advisory grant.
    e.readable = true;
    assert(PSResolveAccess(e) == PSAccessReadable);
    e.bar = true;
    assert(PSResolveAccess(e) == PSAccessReady);
    e.verified = true;
    assert(PSResolveAccess(e) == PSAccessVerified);
    e.failed = true;
    assert(PSResolveAccess(e) == PSAccessWriteFailed);
    e.denied = true;
    assert(PSResolveAccess(e) == PSAccessDenied);
    e.running = false;
    assert(PSResolveAccess(e) == PSAccessPending);

    assert(PSMatchesWrite(.4,.6,.6));
    assert(PSMatchesWrite(.6,.4,.40000001));
    assert(!PSMatchesWrite(.4,.4,.4));
    assert(!PSMatchesWrite(.4,.6,.4));
    assert(!PSMatchesWrite(.4,.6,.5));
    assert(!PSMatchesWrite(.4,.40000002,.39999998));
    assert(!PSMatchesWrite(.4,.6,NAN));
    assert(!PSMatchesWrite(NAN,.6,.6));
    puts("Access states and scroll readback tests passed.");
}
