#import "Setup.h"
#import "Motion.h"
#import "FactorControl.h"
#import <ServiceManagement/ServiceManagement.h>
#define L(key) NSLocalizedString(key, nil)

static void showMessage(NSString *title, NSString *body) {
    NSAlert *alert = [NSAlert new];
    alert.messageText = title;
    alert.informativeText = body;
    [alert addButtonWithTitle:L(@"ok")];
    [alert runModal];
}

@interface AppDelegate : NSObject <NSApplicationDelegate, NSMenuDelegate>
@end

@implementation AppDelegate {
    NSStatusItem *_item;
    NSMenuItem *_status, *_count, *_login, *_approval;
    Setup *_setup;
    FactorControl *_control;
    NSMenuItem *_pause;
    int _resumeTick;
    PreviewReader *_reader;
    NSTimer *_reporter;
    BOOL _asleep, _sessionAway, _screenOff;
    double _factor;
}

- (void)stop {
    [_reporter invalidate];
    _reporter = nil;
    [_reader cancel];
    if (_reader) [_setup recordTrial:_reader];
    _reader = nil;
}

- (void)reconcileWith:(NSRunningApplication *)candidate {
    BOOL front = [candidate.bundleIdentifier isEqual:@"com.apple.Preview"];
    if (!shouldSample(front, _asleep, _sessionAway, _screenOff, _factor)) {
        [self stop];
    } else if (!_reader || _reader.pid != candidate.processIdentifier) {
        [self stop];
        [_setup recordTrial:nil];
        _reader = [[PreviewReader alloc] initWithPreview:candidate];
        if (!_reader) return;
        [_reader startWithFactor:_factor];
        _reporter = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer * __unused timer) {
            [self reconcileWith:NSWorkspace.sharedWorkspace.frontmostApplication];
        }];
    }
}

- (void)workspaceChanged:(NSNotification *)note {
    NSString *name = note.name;
    NSRunningApplication *changed = note.userInfo[NSWorkspaceApplicationKey];
    if ([name isEqual:NSWorkspaceDidActivateApplicationNotification]) {
        [self reconcileWith:changed];
        return;
    }
    if ([name isEqual:NSWorkspaceDidDeactivateApplicationNotification] ||
        [name isEqual:NSWorkspaceDidTerminateApplicationNotification]) {
        if ([changed.bundleIdentifier isEqual:@"com.apple.Preview"] &&
            _reader.pid == changed.processIdentifier) [self stop];
        return;
    }
    if ([name isEqual:NSWorkspaceWillSleepNotification]) _asleep = YES;
    if ([name isEqual:NSWorkspaceDidWakeNotification]) _asleep = NO;
    if ([name isEqual:NSWorkspaceScreensDidSleepNotification]) _screenOff = YES;
    if ([name isEqual:NSWorkspaceScreensDidWakeNotification]) _screenOff = NO;
    if ([name isEqual:NSWorkspaceSessionDidResignActiveNotification]) _sessionAway = YES;
    if ([name isEqual:NSWorkspaceSessionDidBecomeActiveNotification]) _sessionAway = NO;
    [self reconcileWith:NSWorkspace.sharedWorkspace.frontmostApplication];
}

- (void)updateLabel {
    _item.button.title = _factor == 1 ? L(@"pausedLabel") : [NSString stringWithFormat:@" %g×", _factor];
    _item.button.toolTip = @"PreviewScroll";
}

- (void)syncControls {
    int tick = factorTick(_factor);
    [_control displayTick:tick];
    _pause.title = tick == PSMinTick ?
        [NSString stringWithFormat:L(@"resume"), tickFactor(_resumeTick)] : L(@"pause");
    for (NSMenuItem *m in _item.menu.itemArray)
        if (m.tag > 0) m.state = m.tag == tick ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)applyTick:(int)tick {
    double factor = tickFactor(tick);
    if (_factor == factor) return;
    BOOL wasPaused = _factor == 1;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (factor == 1) {
        _resumeTick = _control.dragStartTick > PSMinTick ? _control.dragStartTick : factorTick(_factor);
        [defaults setDouble:tickFactor(_resumeTick) forKey:@"resumeFactor"];
    }
    _factor = factor;
    [_reader updateFactor:factor];
    [defaults setDouble:_factor forKey:@"factor"];
    [self updateLabel];
    [self syncControls];
    if (wasPaused || factor == 1) {
        [self reconcileWith:NSWorkspace.sharedWorkspace.frontmostApplication];
        if (factor == 1) [_setup recordTrial:nil];
        _status.title = factor == 1 ? L(@"paused") : accessTitle(currentAccess(_reader));
        _count.hidden = !_reader.hasBar;
    }
}

- (void)choose:(NSMenuItem *)sender { [self applyTick:(int)sender.tag]; }
- (void)togglePause:(id)sender { [self applyTick:_factor == 1 ? _resumeTick : PSMinTick]; }

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [self syncControls];
    SMAppServiceStatus state = SMAppService.mainAppService.status;
    _login.state = state == SMAppServiceStatusEnabled ? NSControlStateValueOn :
                   state == SMAppServiceStatusRequiresApproval ? NSControlStateValueMixed : NSControlStateValueOff;
    _approval.hidden = state != SMAppServiceStatusRequiresApproval;
    _status.title = _factor == 1 ? L(@"paused") : accessTitle(currentAccess(_reader));
    _count.hidden = !_reader.hasBar;
    _count.title = [NSString stringWithFormat:L(@"count"), (unsigned long)_reader.writes];
}

- (void)toggleLogin:(id)sender {
    SMAppService *service = SMAppService.mainAppService;
    NSError *err = nil;
    BOOL remove = service.status == SMAppServiceStatusEnabled ||
                  service.status == SMAppServiceStatusRequiresApproval;
    BOOL ok = remove ? [service unregisterAndReturnError:&err] : [service registerAndReturnError:&err];
    if (!ok) showMessage(L(@"loginError"), err.localizedDescription ?: L(@"install"));
    else if (!remove && service.status == SMAppServiceStatusRequiresApproval)
        [SMAppService openSystemSettingsLoginItems];
}

- (void)openLoginSettings:(id)sender {
    [SMAppService openSystemSettingsLoginItems];
}

- (void)help:(id)sender {
    if (!_setup) {
        __weak AppDelegate *owner = self;
        _setup = [[Setup alloc] initWithStatus:^PSAccess{
            AppDelegate *live = owner;
            return live ? currentAccess(live->_reader) : PSAccessUnknown;
        }];
    }
    [_setup show];
}

- (NSMenuItem *)add:(NSString *)title action:(SEL)action {
    NSMenuItem *entry = [_item.menu addItemWithTitle:title action:action keyEquivalent:@""];
    entry.target = self;
    return entry;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    // Suppress simultaneous copies, including local development builds.
    for (NSRunningApplication *other in NSWorkspace.sharedWorkspace.runningApplications) {
        if (other.processIdentifier != NSProcessInfo.processInfo.processIdentifier &&
            [other.bundleURL.lastPathComponent isEqual:@"PreviewScroll.app"] &&
            [other.executableURL.lastPathComponent isEqual:@"PreviewScroll"]) {
            showMessage(@"PreviewScroll", L(@"duplicate"));
            [NSApp terminate:nil];
            return;
        }
    }
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    _factor = tickFactor(factorTick([defaults doubleForKey:@"factor"]));
    _resumeTick = factorTick([defaults doubleForKey:@"resumeFactor"]);
    if (_resumeTick == PSMinTick) _resumeTick = PSDefaultTick;
    _item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    _item.button.image = [NSImage imageWithSystemSymbolName:@"doc.text" accessibilityDescription:@"PreviewScroll"];
    _item.button.imagePosition = NSImageLeft;
    _item.menu = [NSMenu new];
    _item.menu.delegate = self;
    [self updateLabel];
    NSString *version = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    NSString *build = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"];
    [self add:[NSString stringWithFormat:@"PreviewScroll   %@ β%@", version, build] action:NULL];
    _status = [self add:L(@"pending") action:NULL];
    _count = [self add:@"" action:NULL];
    [_item.menu addItem:NSMenuItem.separatorItem];
    __weak AppDelegate *owner = self;
    _control = [[FactorControl alloc] initWithChange:^(int tick) { [owner applyTick:tick]; }];
    [self add:L(@"peak") action:NULL].view = _control;
    _pause = [self add:L(@"pause") action:@selector(togglePause:)];
    for (NSNumber *n in @[@20,@40,@60,@80,@100,@120]) {
        NSString *title = n.intValue == PSDefaultTick ? L(@"standard") :
            [NSString stringWithFormat:@"%g×", tickFactor(n.intValue)];
        [self add:title action:@selector(choose:)].tag = n.intValue;
    }
    [self syncControls];
    [_item.menu addItem:NSMenuItem.separatorItem];
    _login = [self add:L(@"login") action:@selector(toggleLogin:)];
    _approval = [self add:L(@"approval") action:@selector(openLoginSettings:)];
    [self add:L(@"help") action:@selector(help:)];
    [_item.menu addItem:NSMenuItem.separatorItem];
    [_item.menu addItemWithTitle:L(@"quit") action:@selector(terminate:) keyEquivalent:@"q"].target = NSApp;
    NSNotificationCenter *center = NSWorkspace.sharedWorkspace.notificationCenter;
    for (NSString *name in @[NSWorkspaceDidActivateApplicationNotification, NSWorkspaceDidDeactivateApplicationNotification,
            NSWorkspaceDidTerminateApplicationNotification, NSWorkspaceWillSleepNotification, NSWorkspaceDidWakeNotification,
            NSWorkspaceScreensDidSleepNotification, NSWorkspaceScreensDidWakeNotification,
            NSWorkspaceSessionDidResignActiveNotification, NSWorkspaceSessionDidBecomeActiveNotification]) {
        [center addObserver:self selector:@selector(workspaceChanged:) name:name object:nil];
    }
    if (![NSUserDefaults.standardUserDefaults boolForKey:@"introducedBetaTwo"]) {
        [NSUserDefaults.standardUserDefaults setBool:YES forKey:@"introducedBetaTwo"];
        [self help:nil];
    } else {
        [self reconcileWith:NSWorkspace.sharedWorkspace.frontmostApplication];
    }
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    [self stop];
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        static AppDelegate *delegate;
        delegate = [AppDelegate new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
