#import "Setup.h"
#import <ApplicationServices/ApplicationServices.h>

PSAccess currentAccess(PreviewReader *reader) {
    PSAccessEvidence e = {0};
    // A generic trust check may be true for a different target on macOS 27.
    // Never ask for access or bring up a system prompt from the status check.
#if __MAC_OS_X_VERSION_MAX_ALLOWED >= 270300
    if (@available(macOS 27.3, *)) {
        e.targeted = true;
        e.reported = AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)@{
            (__bridge NSString *)kAXTrustedCheckOptionTargetBundleIdentifier: @"com.apple.Preview",
            (__bridge NSString *)kAXTrustedCheckOptionPrompt: @NO
        });
    } else
#endif
    {
        e.reported = AXIsProcessTrusted();
    }
    NSRunningApplication *preview =
        [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.Preview"].firstObject;
    if (!preview || preview.terminated || preview.processIdentifier <= 0) return PSResolveAccess(e);
    e.running = true;
    // Foreground activity is stronger evidence than the advisory check.
    if (reader && reader.pid == preview.processIdentifier && preview.active) {
        e.denied = reader.denied;
        e.failed = reader.writeFailed;
        e.readable = reader.hasWindow;
        e.bar = reader.hasBar;
        e.verified = reader.verified;
        if (e.denied || e.failed || e.readable) return PSResolveAccess(e);
    }
    // No PDF or window is required. Request only the application role.
    // On pre-27.3 SDKs avoid probing a new target automatically on macOS 27.
    if (!e.reported || (!e.targeted && NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27))
        return PSResolveAccess(e);
    AXUIElementRef target = AXUIElementCreateApplication(preview.processIdentifier);
    if (!target) return PSResolveAccess(e);
    AXUIElementSetMessagingTimeout(target, .015);
    CFTypeRef role = NULL;
    AXError err = AXUIElementCopyAttributeValue(target, kAXRoleAttribute, &role);
    e.denied = err == kAXErrorAPIDisabled;
    e.readable = err == kAXErrorSuccess && role && CFEqual(role, kAXApplicationRole);
    if (role) CFRelease(role);
    CFRelease(target);
    return PSResolveAccess(e);
}
