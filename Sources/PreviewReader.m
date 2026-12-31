#import "PreviewReader.h"
#import "Motion.h"
#import "Access.h"
#import <ApplicationServices/ApplicationServices.h>
#import <stdatomic.h>

static double uptime(void) { return NSProcessInfo.processInfo.systemUptime; }

// Each element has its own AX messaging timeout. Limit both an individual
// message and the whole sampling round, including a full window traversal.
typedef struct {
    double deadline;
    AXError error;
} AXRound;

static BOOL prepare(AXRound *round, id node) {
    if (!node || round->error) return NO;
    double left = round->deadline - uptime();
    if (left < .001) {
        round->error = kAXErrorCannotComplete;
        return NO;
    }
    round->error = AXUIElementSetMessagingTimeout((__bridge AXUIElementRef)node, fmin(.018, left));
    return !round->error;
}

static id attribute(AXRound *round, id node, NSString *name) {
    if (!prepare(round, node)) return nil;
    CFTypeRef result = NULL;
    AXError err = AXUIElementCopyAttributeValue((__bridge AXUIElementRef)node,
                                                (__bridge CFStringRef)name, &result);
    if (err == kAXErrorCannotComplete || err == kAXErrorAPIDisabled || err == kAXErrorInvalidUIElement)
        round->error = err;
    return err == kAXErrorSuccess ? CFBridgingRelease(result) : nil;
}

static CGRect frameOf(AXRound *round, id node) {
    CGRect frame = CGRectZero;
    id pos = attribute(round, node, @"AXPosition"), size = attribute(round, node, @"AXSize");
    if (pos && size && CFGetTypeID((__bridge CFTypeRef)pos) == AXValueGetTypeID() &&
        CFGetTypeID((__bridge CFTypeRef)size) == AXValueGetTypeID()) {
        AXValueGetValue((__bridge AXValueRef)pos, kAXValueCGPointType, &frame.origin);
        AXValueGetValue((__bridge AXValueRef)size, kAXValueCGSizeType, &frame.size);
    }
    return frame;
}

// Keep Beta 3's selection order and page-count heuristic. Remember the
// selected elements so that we can check their identity before writing.
@interface PSTarget : NSObject
@property (nonatomic, strong) id window, group, area, document, bar;
@property (nonatomic) CGRect bounds;
@property (nonatomic) NSInteger pages;
@property (nonatomic) BOOL directBar;
@end
@implementation PSTarget
@end

static PSTarget *findTarget(AXRound *round, id window) {
    if (![attribute(round, window, @"AXIdentifier") isEqual:@"PVDocumentWindow"]) return nil;
    for (id group in attribute(round, window, @"AXChildren")) {
        if (![attribute(round, group, @"AXRole") isEqual:@"AXSplitGroup"]) continue;
        for (id area in [attribute(round, group, @"AXChildren") reverseObjectEnumerator]) {
            if (![attribute(round, area, @"AXRole") isEqual:@"AXScrollArea"]) continue;
            CGRect frame = frameOf(round, area);
            if (frame.size.width < 120 || frame.size.height < 90) continue;
            PSTarget *target = [PSTarget new];
            target.window = window;
            target.group = group;
            target.area = area;
            target.bounds = frame;
            target.bar = attribute(round, area, @"AXVerticalScrollBar");
            target.directBar = target.bar != nil;
            for (id child in attribute(round, area, @"AXChildren")) {
                if ([attribute(round, child, @"AXRole") isEqual:@"AXScrollBar"]) {
                    if (!target.bar && [attribute(round, child, @"AXOrientation") isEqual:@"AXVerticalOrientation"])
                        target.bar = child;
                    continue;
                }
                if (target.pages || !prepare(round, child)) continue;
                CFIndex count = 0;
                AXError err = AXUIElementGetAttributeValueCount((__bridge AXUIElementRef)child,
                                                                kAXChildrenAttribute, &count);
                if (err == kAXErrorCannotComplete || err == kAXErrorAPIDisabled) round->error = err;
                if (err == kAXErrorSuccess && count > 1) {
                    target.pages = count;
                    target.document = child;
                }
            }
            return target.pages > 1 && target.bar ? target : nil;
        }
    }
    return nil;
}

static BOOL sameTarget(PSTarget *a, PSTarget *b) {
    return a && b && [a.window isEqual:b.window] && [a.area isEqual:b.area] &&
        [a.document isEqual:b.document] && [a.bar isEqual:b.bar] &&
        a.pages == b.pages && CGRectEqualToRect(a.bounds, b.bounds);
}

static BOOL stillFocused(AXRound *round, id app, PSTarget *target) {
    // A tab may replace the document without replacing its window.
    if (![attribute(round, target.window, @"AXChildren") containsObject:target.group] ||
        ![attribute(round, target.group, @"AXChildren") containsObject:target.area]) return NO;
    NSArray *children = attribute(round, target.area, @"AXChildren");
    if (![children containsObject:target.document]) return NO;
    if (target.directBar) {
        if (![attribute(round, target.area, @"AXVerticalScrollBar") isEqual:target.bar]) return NO;
    } else if (![children containsObject:target.bar]) return NO;
    return [attribute(round, app, @"AXFocusedWindow") isEqual:target.window];
}

static double positionOf(AXRound *round, id bar) {
    id v = attribute(round, bar, @"AXValue");
    if (![v isKindOfClass:NSNumber.class]) return NAN;
    double p = [v doubleValue];
    return p >= 0 && p <= 1 ? p : NAN;
}

typedef struct {
    BOOL hasWindow, hasBar, denied, writeFailed, verified;
    NSUInteger writes;
} PSResult;

typedef struct {
    double before, requested, deadline;
} PSWrite;

@implementation PreviewReader {
    NSRunningApplication *_preview;
    id _app;
    PSTarget *_target;
    Motion _motion;
    PSWrite _pending;
    PSResult _result;
    double _nextCheck, _lastRefresh, _fullRateUntil, _lastTick;
    unsigned _failures;
    dispatch_queue_t _worker;
    atomic_bool _cancelled;
    dispatch_source_t _timer;  // Retained until deallocation, even after cancellation.
    BOOL _idleTimer;          // Worker only.
    atomic_int _tick;
}

- (instancetype)initWithPreview:(NSRunningApplication *)preview {
    if (!(self = [super init])) return nil;
    if (![preview.bundleIdentifier isEqual:@"com.apple.Preview"] || preview.processIdentifier <= 0)
        return nil;
    _preview = preview;
    _pid = preview.processIdentifier;
    _app = CFBridgingRelease(AXUIElementCreateApplication(_pid));
    if (!_app) return nil;
    atomic_init(&_cancelled, false);
    atomic_init(&_tick, PSMinTick);
    _worker = dispatch_queue_create("app.previewscroll.reader",
        dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0));
    motionReset(&_motion);
    return self;
}

// Lifecycle methods run on the main thread. Never wait on _worker here.
- (void)cancel {
    atomic_store(&_cancelled, true);
    if (_timer) dispatch_source_cancel(_timer);
}

- (void)updateFactor:(double)factor {
    atomic_store(&_tick, factorTick(factor));
}

- (void)startWithFactor:(double)factor {
    if (_timer || atomic_load(&_cancelled)) return;
    [self updateFactor:factor];
    // A single source on the reader queue coalesces ticks during slow AX calls.
    _timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, _worker);
    __weak PreviewReader *owner = self;
    dispatch_source_set_event_handler(_timer, ^{
        @autoreleasepool { [owner sample]; }
    });
    dispatch_source_set_timer(_timer, DISPATCH_TIME_NOW, NSEC_PER_SEC/60, NSEC_PER_MSEC);
    dispatch_activate(_timer);
}

- (void)invalidateTarget:(AXError)error {
    _target = nil;
    _fullRateUntil = 0;
    _result = (PSResult){.denied = error == kAXErrorAPIDisabled};
    _pending = (PSWrite){0};
    motionReset(&_motion);
    if (error == kAXErrorCannotComplete || error == kAXErrorAPIDisabled) {
        if (_failures < 5) _failures++;
        _nextCheck = uptime() + .05 * (1u << (_failures - 1));
    } else {
        _nextCheck = 0;
    }
}

- (void)refresh:(AXRound *)round {
    id window = attribute(round, _app, @"AXFocusedWindow");
    PSTarget *target = findTarget(round, window);
    if (round->error) { [self invalidateTarget:round->error]; return; }
    if (!sameTarget(_target, target)) [self invalidateTarget:kAXErrorSuccess];
    _target = target;
    _result.hasWindow = window != nil;
    _result.hasBar = target != nil;
    _lastRefresh = uptime();
    _nextCheck = _lastRefresh + .45;
}

// The read immediately following a successful AX call can still be stale.
// Only a matching readback confirms a write. Consume uncertain positions as
// baselines, never feed them straight back into the acceleration curve.
- (void)observeWrite:(double)value at:(double)now {
    if (now < _pending.deadline && PSMatchesWrite(_pending.before, _pending.requested, value)) {
        _result.verified = YES;
        _result.writes++;
        _pending = (PSWrite){0};
        motionCommit(&_motion, value);
        return;
    }
    double direction = _pending.requested - _pending.before;
    // Some scrollbars round the result. Allow the next sample to resume
    // from a near miss without treating rounding alone as verification.
    BOOL rounded = isfinite(value) && fabs(value - _pending.requested)*(_target.pages-1) < .001 &&
                   fabs(value - _pending.requested) < fabs(direction)*.05;
    if (now >= _pending.deadline || (isfinite(value) && (value - _pending.before) * direction < 0)) {
        _result.writeFailed = now >= _pending.deadline;
        _pending = (PSWrite){0};
        motionReset(&_motion);
    } else if (rounded || (isfinite(value) && (value - _pending.requested) * direction > 0)) {
        // Preserve the existing momentum and distance cap when the scrollbar
        // rounds the position or native scrolling already passed the target.
        _pending = (PSWrite){0};
    }
    motionCommit(&_motion, value);
}

// Only a changed position can enter the gesture calculation. Keep AppKit
// calls on the main thread, and avoid waking it to process stationary frames.
- (BOOL)eligibleInBounds:(CGRect)bounds {
    __block BOOL eligible = NO;
    dispatch_sync(dispatch_get_main_queue(), ^{
        if (atomic_load(&self->_cancelled) || !self->_preview.active) return;
        NSEventModifierFlags modifiers = NSEventModifierFlagCommand | NSEventModifierFlagControl |
                                         NSEventModifierFlagOption | NSEventModifierFlagShift;
        if (NSEvent.pressedMouseButtons || (NSEvent.modifierFlags & modifiers)) return;
        CGPoint pt = NSEvent.mouseLocation;
        pt.y = NSMaxY(NSScreen.screens.firstObject.frame) - pt.y;
        eligible = CGRectContainsPoint(bounds, pt);
    });
    return eligible;
}

- (void)advance:(double)factor at:(double)t {
    AXRound round = {t + .045, kAXErrorSuccess};
    // While stationary check focus on the original cadence. Defer the
    // geometry walk only while the same document is still attached.
    BOOL quiet = _target && !_pending.deadline && t >= _fullRateUntil;
    if (quiet && t >= _nextCheck && t - _lastRefresh < 1.80 &&
        [attribute(&round, _app, @"AXFocusedWindow") isEqual:_target.window] &&
        [attribute(&round, _target.area, @"AXChildren") containsObject:_target.document])
        _nextCheck = t + .45;
    if (t >= _nextCheck || (!quiet && t - _lastRefresh >= .45)) [self refresh:&round];
    if (!_target) return;
    double position = positionOf(&round, _target.bar);
    if (!isfinite(position) || round.error) {
        [self invalidateTarget:round.error ?: kAXErrorCannotComplete];
        return;
    }
    if (_pending.deadline) {
        if (!stillFocused(&round, _app, _target)) { [self invalidateTarget:round.error]; return; }
        [self observeWrite:position at:t];
        return;
    }
    BOOL changed = fabs(position - _motion.previous) >= 1e-8;
    if (changed && t - _lastRefresh >= .45) {
        // A non-wheel input can wake a cached target too. Never use stale
        // geometry or apply movement from one document to a different one.
        [self refresh:&round];
        if (!_target || !isfinite(_motion.previous)) return;
    }
    if (changed || !isfinite(_motion.previous)) _fullRateUntil = t + .50;
    BOOL eligible = changed && [self eligibleInBounds:_target.bounds];
    double out = motionStep(&_motion, position, t, _target.pages, factor, eligible);
    if (!(fabs(out - position) > 1e-8)) {
        if (t > _nextCheck - .1) _failures = 0;
        return;
    }
    _result.verified = NO;
    if (!stillFocused(&round, _app, _target) || !prepare(&round, _target.bar)) {
        [self invalidateTarget:round.error];
        return;
    }
    if (atomic_load(&_cancelled) || !_preview.active || uptime()-t > .030 ||
        atomic_load(&_tick) != factorTick(factor)) {
        motionReset(&_motion);
        return;
    }
    AXError err = AXUIElementSetAttributeValue((__bridge AXUIElementRef)_target.bar, kAXValueAttribute,
                                               (__bridge CFTypeRef)@(out));
    _result.writeFailed = err != kAXErrorSuccess;
    if (err != kAXErrorSuccess) {
        if (err == kAXErrorCannotComplete || err == kAXErrorAPIDisabled || err == kAXErrorInvalidUIElement)
            [self invalidateTarget:err];
        else motionReset(&_motion);
        return;
    }
    _pending = (PSWrite){position, out, uptime() + .105};
    double actual = positionOf(&round, _target.bar);
    if (round.error) { [self invalidateTarget:round.error]; return; }
    [self observeWrite:actual at:uptime()];
    _failures = 0;
}

- (void)publish:(PSResult)s {
    _hasWindow = s.hasWindow;
    _hasBar = s.hasBar;
    _denied = s.denied;
    _writeFailed = s.writeFailed;
    _verified = s.verified;
    _writes = s.writes;
}

// The wake check moves from 16.7 ms to 22.2 ms only after half a
// second without movement. Restart the active cadence from the wake tick.
- (void)setIdleTimer:(BOOL)idle {
    if (!_timer || _idleTimer == idle || atomic_load(&_cancelled)) return;
    _idleTimer = idle;
    int64_t interval = NSEC_PER_SEC / (idle ? 45 : 60);
    dispatch_source_set_timer(_timer, dispatch_time(DISPATCH_TIME_NOW, interval),
                              interval, NSEC_PER_MSEC);
}

- (void)sample {
    if (atomic_load(&_cancelled)) return;
    double factor = tickFactor(atomic_load(&_tick));
    double t = uptime();
    if (!activeFactor(factor) || (!_target && t < _nextCheck)) return;
    // Keep the same clock while idle. Query only elapsed time, never the
    // event or its contents. Non-wheel movement still gets a periodic probe.
    double previousTick = _lastTick;
    _lastTick = t;
    if (_target && !_pending.deadline && t >= _fullRateUntil) {
        double age = CGEventSourceSecondsSinceLastEventType(
            kCGEventSourceStateCombinedSessionState, kCGEventScrollWheel);
        if (isfinite(age) && age > .10) {
            [self setIdleTimer:YES];
            if (t < _nextCheck && t - _motion.lastSample < .080) return;
        } else {
            // A wheel event can precede the scrollbar update. Restore full
            // sampling now, including the first movement after a long pause.
            _fullRateUntil = t + .50;
            if (age >= 0 && age <= .10 && previousTick > _motion.lastSample &&
                t - _motion.lastSample <= .12 && t - previousTick <= .030)
                _motion.lastSample = previousTick;
        }
    }
    if (t < _fullRateUntil || _pending.deadline) [self setIdleTimer:NO];
    PSResult before = _result;
    [self advance:factor at:t];
    if (t < _fullRateUntil || _pending.deadline || !_target) [self setIdleTimer:NO];
    PSResult after = _result;
    if (before.hasWindow == after.hasWindow && before.hasBar == after.hasBar &&
        before.denied == after.denied && before.writeFailed == after.writeFailed &&
        before.verified == after.verified && before.writes == after.writes) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!atomic_load(&self->_cancelled)) [self publish:after];
    });
}
@end
