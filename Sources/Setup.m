#import "Setup.h"
#define L(key) NSLocalizedString(key, nil)

NSString *accessTitle(PSAccess state) {
    switch (state) {
        case PSAccessPending: return L(@"pending");
        case PSAccessDenied: return L(@"denied");
        case PSAccessUnknown: return L(@"unknown");
        case PSAccessNeedsApp: return L(@"needsApp");
        case PSAccessReported: return L(@"reported");
        case PSAccessReadable: return L(@"readable");
        case PSAccessReady: return L(@"ready");
        case PSAccessWriteFailed: return L(@"failed");
        case PSAccessVerified: return L(@"verified");
    }
    return L(@"unknown");
}

static NSString *hint(PSAccess state) {
    switch (state) {
        case PSAccessPending: return L(@"pendingHint");
        case PSAccessDenied: return L(@"deniedHint");
        case PSAccessUnknown: return L(@"unknownHint");
        case PSAccessNeedsApp: return L(@"needsAppHint");
        case PSAccessReported: return L(@"reportedHint");
        case PSAccessReadable: return L(@"readableHint");
        case PSAccessReady: return L(@"readyHint");
        case PSAccessWriteFailed: return L(@"failedHint");
        case PSAccessVerified: return L(@"verifiedHint");
    }
    return L(@"unknownHint");
}

@interface SheetView : NSView
@end
@implementation SheetView
- (BOOL)isFlipped { return YES; }
@end

static NSTextField *label(NSView *parent, NSString *text, CGFloat x, CGFloat y,
                          CGFloat width, CGFloat size, NSFontWeight weight) {
    NSTextField *f = [NSTextField wrappingLabelWithString:text];
    f.font = [NSFont systemFontOfSize:size weight:weight];
    f.preferredMaxLayoutWidth = width;
    f.frame = NSMakeRect(x, y, width, ceil(f.fittingSize.height) + 2);
    [parent addSubview:f];
    return f;
}

static NSButton *button(NSView *parent, NSString *name, id target, SEL action, CGFloat x, CGFloat y) {
    NSButton *b = [NSButton buttonWithTitle:name target:target action:action];
    [b sizeToFit];
    [b setFrameOrigin:NSMakePoint(x, y)];
    [parent addSubview:b];
    return b;
}

static void symbol(NSImageView *v, NSString *name, NSColor *color) {
    v.image = [NSImage imageWithSystemSymbolName:name accessibilityDescription:nil];
    v.contentTintColor = color;
    v.imageScaling = NSImageScaleProportionallyUpOrDown;
}

@implementation Setup {
    PSAccess (^_status)(void);
    NSWindow *_window;
    NSScrollView *_scroll;
    NSTextField *_headline, *_detail, *_stamp;
    NSImageView *_indicator;
    NSButton *_dismiss, *_settings;
    NSTimer *_timer;
    NSDateFormatter *_clock;
    PSAccess _last;
    BOOL _initialized;
    NSString *_trial;
}

- (instancetype)initWithStatus:(PSAccess (^)(void))status {
    if ((self = [super init])) {
        _status = [status copy];
        _clock = [NSDateFormatter new];
        _clock.timeStyle = NSDateFormatterMediumStyle;
    }
    return self;
}

- (void)copyPath:(NSButton *)sender {
    NSString *path = sender.tag == 1 ? NSBundle.mainBundle.bundlePath : @"/System/Applications/Preview.app";
    NSPasteboard *pb = NSPasteboard.generalPasteboard;
    [pb clearContents];
    if ([pb setString:path forType:NSPasteboardTypeString]) {
        sender.title = L(@"copied");
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC * 2), dispatch_get_main_queue(), ^{
            sender.title = L(@"copy");
        });
    }
}

- (BOOL)openSettingsURL:(NSURL *)url {
    return [NSWorkspace.sharedWorkspace openURL:url];
}

- (void)openSettings:(id)sender {
    NSURL *url = [NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"];
    if (![self openSettingsURL:url]) _detail.stringValue = L(@"settingsHint");
    else [self check:nil];
}

- (void)finish:(id)sender { [_window close]; }
- (void)check:(id)sender {
    _initialized = NO;
    [self refreshIfVisible];
}

// The reader goes away as soon as the user returns to setup. Remember
// only the outcome from this open guide, never carry a grant across checks.
- (void)recordTrial:(PreviewReader *)reader {
    _trial = nil;
    if (_window.visible && reader.hasBar && !reader.denied)
        _trial = reader.writeFailed ? L(@"trialFailed") : reader.verified ? L(@"trialOK") : nil;
    _initialized = NO;
}

- (void)refreshIfVisible {
    if (!_window.visible || _window.miniaturized) return;
    PSAccess s = _status();
    _stamp.stringValue = [NSString stringWithFormat:L(@"updated"), [_clock stringFromDate:NSDate.date]];
    if (_initialized && s == _last) return;
    _initialized = YES;
    _last = s;
    _headline.stringValue = accessTitle(s);
    if (s != PSAccessReadable) _trial = nil;
    _detail.stringValue = _trial ?: hint(s);
    BOOL ok = s == PSAccessReadable || s == PSAccessReady || s == PSAccessVerified;
    BOOL failed = s == PSAccessDenied || s == PSAccessWriteFailed;
    symbol(_indicator, ok ? @"checkmark.circle.fill" : failed ? @"exclamationmark.triangle.fill" : @"info.circle.fill",
           ok ? NSColor.systemGreenColor : failed ? NSColor.systemOrangeColor : NSColor.systemBlueColor);
    BOOL allowed = ok || s == PSAccessReported;
    _dismiss.title = allowed ? L(@"done") : L(@"later");
    _settings.keyEquivalent = allowed ? @"" : @"\r";
    _dismiss.keyEquivalent = allowed ? @"\r" : @"\e";
    if (_window.isKeyWindow)
        NSAccessibilityPostNotification(_headline, NSAccessibilityValueChangedNotification);
}

- (void)build {
    const CGFloat w = 558;
    SheetView *root = [[SheetView alloc] initWithFrame:NSMakeRect(0,0,w,640)];
    NSImageView *icon = [NSImageView imageViewWithImage:NSApp.applicationIconImage];
    icon.frame = NSMakeRect(19,13,54,54);
    [root addSubview:icon];
    label(root,L(@"helpTitle"),80,18,w-100,20,NSFontWeightBold);
    label(root,L(@"subtitle"),80,46,w-100,12.5,NSFontWeightRegular).textColor = NSColor.secondaryLabelColor;

    SheetView *card = [[SheetView alloc] initWithFrame:NSMakeRect(26,80,w-52,94)];
    card.wantsLayer = YES;
    card.layer.cornerRadius = 12;
    card.layer.backgroundColor = [NSColor colorWithSRGBRed:.15 green:.57 blue:.69 alpha:.10].CGColor;
    [root addSubview:card];
    _indicator = [[NSImageView alloc] initWithFrame:NSMakeRect(14,13,20,20)];
    [card addSubview:_indicator];
    _headline = label(card,@"",42,13,300,14,NSFontWeightSemibold);
    _headline.frame = NSMakeRect(42,12,300,22);
    _stamp = label(card,@"",340,15,150,11,NSFontWeightRegular);
    _stamp.frame = NSMakeRect(325,15,165,18);
    _stamp.alignment = NSTextAlignmentRight;
    _stamp.textColor = NSColor.secondaryLabelColor;
    _detail = label(card,@"",42,37,w-112,13,NSFontWeightRegular);
    _detail.frame = NSMakeRect(42,37,w-112,54);

    CGFloat y = 192;
    BOOL granular = NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27;
    NSArray *titles = granular ? @[L(@"first"),L(@"second"),L(@"third")] : @[L(@"legacyTitle")];
    NSArray *bodies = granular ? @[L(@"firstText"),L(@"secondText"),L(@"thirdText")] : @[L(@"legacyText")];
    for (NSUInteger i=0; i<titles.count; i++) {
        NSImageView *badge = [[NSImageView alloc] initWithFrame:NSMakeRect(26,y,21,21)];
        symbol(badge,[NSString stringWithFormat:@"%lu.circle.fill",(unsigned long)i+1],NSColor.systemTealColor);
        [root addSubview:badge];
        label(root,titles[i],56,y,w-215,14.5,NSFontWeightSemibold);
        if (i < 2) {
            NSButton *b = button(root,L(@"copy"),self,@selector(copyPath:),0,y-6);
            b.tag = i+1;
            b.toolTip = i == 0 ? NSBundle.mainBundle.bundlePath : @"/System/Applications/Preview.app";
            [b setAccessibilityLabel:i == 0 ? L(@"copyTool") : L(@"copyTarget")];
            [b setFrameOrigin:NSMakePoint(w-21-b.frame.size.width,y-5)];
        }
        NSTextField *body = label(root,bodies[i],56,y+26,w-85,13,NSFontWeightRegular);
        y = NSMaxY(body.frame)+15;
    }
    NSTextField *tip = label(root,L(@"pathTip"),28,y,w-56,12,NSFontWeightRegular);
    tip.textColor = NSColor.secondaryLabelColor;
    y = NSMaxY(tip.frame)+12;
    NSBox *divider = [[NSBox alloc] initWithFrame:NSMakeRect(26,y,w-52,1)];
    divider.boxType = NSBoxSeparator;
    [root addSubview:divider];
    NSTextField *privacy = label(root,L(@"privacy"),28,y+12,w-56,12,NSFontWeightRegular);
    privacy.textColor = NSColor.secondaryLabelColor;
    y = NSMaxY(privacy.frame)+12;
    root.frame = NSMakeRect(0,0,w,y);

    NSRect screen = NSScreen.mainScreen.visibleFrame;
    CGFloat height = MIN(y+60, MAX(350,screen.size.height-70));
    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,w,height)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
        backing:NSBackingStoreBuffered defer:NO];
    _window.releasedWhenClosed = NO;
    _window.delegate = self;
    _window.title = [NSString stringWithFormat:@"PreviewScroll  ·  %@ Beta %@",
        [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"],
        [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleVersion"]];
    SheetView *content = [[SheetView alloc] initWithFrame:NSMakeRect(0,0,w,height)];
    _window.contentView = content;
    _scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0,0,w,height-60)];
    _scroll.drawsBackground = NO;
    _scroll.hasVerticalScroller = YES;
    _scroll.autohidesScrollers = YES;
    _scroll.scrollerStyle = NSScrollerStyleOverlay;
    _scroll.documentView = root;
    [content addSubview:_scroll];
    _dismiss = button(content,L(@"later"),self,@selector(finish:),21,height-48);
    [_dismiss setFrameSize:NSMakeSize(MAX(86, _dismiss.frame.size.width), _dismiss.frame.size.height)];
    _dismiss.keyEquivalent = @"\e";
    _settings = button(content,L(@"settings"),self,@selector(openSettings:),0,height-48);
    [_settings setFrameOrigin:NSMakePoint(w-20-_settings.frame.size.width,height-48)];
    NSButton *check = button(content,L(@"recheck"),self,@selector(check:),0,height-48);
    [check setFrameOrigin:NSMakePoint(NSMinX(_settings.frame)-check.frame.size.width-2,height-48)];
    [_window center];
}

- (void)show {
    if (!_window) [self build];
    [NSApp activateIgnoringOtherApps:YES];
    [_window makeKeyAndOrderFront:nil];
    [self refreshIfVisible];
    // This timer exists only while the setup window is open. It never writes
    // to Preview. Stop it even when the user closes via the red window button.
    if (!_timer) {
        __weak Setup *weakSelf = self;
        _timer = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer * __unused t) {
            [weakSelf refreshIfVisible];
        }];
        _timer.tolerance = .15;
    }
}
- (void)windowDidBecomeKey:(NSNotification *)note { [self refreshIfVisible]; }
- (void)windowWillClose:(NSNotification *)note {
    _initialized = NO;
    _trial = nil;
    [_timer invalidate];
    _timer = nil;
}
@end
