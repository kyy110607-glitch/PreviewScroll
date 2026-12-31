#define main PreviewScrollEntry
#import "main.m"
#undef main
#define UI_KEY(k) NSLocalizedString(k,nil)

// Exercise the delegate, controls and defaults without opening a document,
// registering a login item or changing the installed application's preferences.
@interface TestDelegate : AppDelegate
@end
@implementation TestDelegate
- (void)reconcileWith:(NSRunningApplication *)candidate {}
@end
static void checkMenu(void) { @autoreleasepool {
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
    assert([NSBundle.mainBundle.bundleIdentifier isEqual:@"test.previewscroll.PreviewScrollUITests"]);
    TestDelegate *d=[TestDelegate new];
    NSMenuItem *pause=[[NSMenuItem alloc] initWithTitle:@"Pause" action:NULL keyEquivalent:@""];
    [d setValue:pause forKey:@"pause"];
    FactorControl *control=[[FactorControl alloc] initWithChange:^(int tick){ [d applyTick:tick]; }];
    [d setValue:control forKey:@"control"];
    [d setValue:@4 forKey:@"factor"];
    NSMenu *menu=[[NSMenu alloc] initWithTitle:@"Peak"];
    NSMenuItem *viewItem=[menu addItemWithTitle:@"Peak" action:NULL keyEquivalent:@""];
    viewItem.view=control;
    [menu addItem:pause];
    [menu update];
    NSSlider *slider=[control valueForKey:@"slider"];
    NSButton *plus=[control valueForKey:@"more"];
    assert(plus.enabled && slider.enabled);
    slider.doubleValue=6.58;
    [slider sendAction:slider.action to:slider.target];
    assert(slider.doubleValue==6.6);
    [plus performClick:nil];
    assert(slider.doubleValue==6.7);
    NSUserDefaults *prefs=NSUserDefaults.standardUserDefaults;
    assert([prefs doubleForKey:@"factor"]==6.7);
    [d togglePause:nil];
    assert(slider.doubleValue==1 && [prefs doubleForKey:@"resumeFactor"]==6.7);
    [d togglePause:nil];
    assert(slider.doubleValue==6.7 && [prefs doubleForKey:@"factor"]==6.7);
    NSMenuItem *item=[NSMenuItem new];
    item.tag=40;
    [d choose:item];
    assert(slider.doubleValue==4);
    for (int tick=40;tick>=10;tick--) {
        slider.doubleValue=tick/10.;
        [slider sendAction:slider.action to:slider.target];
    }
    [d togglePause:nil];
    printf("Drag 4.0 to 1.0 then resume=%.1f\n",slider.doubleValue);
    assert(slider.doubleValue==4);
    for (int start=11;start<=120;start++) {
        item.tag=start;
        [d choose:item];
        [slider setValue:@(start) forKey:@"startingTick"];
        for(int tick=start;tick>=10;tick-=1) {
            slider.doubleValue=tick/10.;
            [slider sendAction:slider.action to:slider.target];
        }
        [slider setValue:@0 forKey:@"startingTick"];
        assert(fabs([prefs doubleForKey:@"resumeFactor"]-start/10.)<1e-8);
        [d togglePause:nil];
        assert(slider.doubleValue==start/10.);
    }
    [prefs removeObjectForKey:@"factor"];
    [prefs removeObjectForKey:@"resumeFactor"];
    puts("PASS: Native menu control, slider rounding, +0.1, saved preferences, pause/resume and default.");
}}

#import "FactorControl.h"
#import "Motion.h"
static void checkControls(void) { @autoreleasepool {
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
    __block int n=0;
    __weak __block FactorControl *owner;
    FactorControl *control=[[FactorControl alloc] initWithChange:^(int tick){ n++; [owner displayTick:tick]; }];
    owner=control;
    NSSlider *slider=[control valueForKey:@"slider"];
    NSButton *less=[control valueForKey:@"less"], *more=[control valueForKey:@"more"];
    NSTextField *label=[control valueForKey:@"value"];
    for(int i=10;i<=120;i++){
        slider.doubleValue=i/10.;
        [slider sendAction:slider.action to:slider.target];
        assert(slider.doubleValue==tickFactor(i));
        assert(less.enabled==(i>10));
        assert(more.enabled==(i<120));
        assert(([label.stringValue isEqual:[NSString stringWithFormat:@"%.1f×",i/10.]]));
    }
    [less performClick:nil];
    assert(slider.doubleValue==11.9);
    [more performClick:nil];
    assert(slider.doubleValue==12 && !more.enabled);
    assert(n==113);
    printf("PASS: 111 native slider values, both buttons, endpoints.\n");
}}

#import "Setup.h"
@interface MockReader : NSObject
@end
@implementation MockReader
- (BOOL)hasBar {return YES;}
- (BOOL)denied {return NO;}
- (BOOL)writeFailed {return NO;}
- (BOOL)verified {return YES;}
@end
@interface NoBarReader : MockReader
@end
@implementation NoBarReader
- (BOOL)hasBar {return NO;}
- (BOOL)verified {return NO;}
@end
@interface TestSetup : Setup
@property BOOL success;
@end
@implementation TestSetup
- (BOOL)openSettingsURL:(NSURL *)url { return self.success; }
@end

int main(void) {@autoreleasepool{
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
    if(getenv("DARK"))NSApp.appearance=[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    checkControls(); checkMenu();
    __block PSAccess s=PSAccessPending;
    TestSetup *ui=[[TestSetup alloc] initWithStatus:^{return s;}];
    [ui performSelector:@selector(build)];
    NSWindow *window=[ui valueForKey:@"window"];
    [window setAnimationBehavior:NSWindowAnimationBehaviorNone];
    [window setAlphaValue:0];
    [window orderBack:nil];
    NSView *root=window.contentView;
    root.wantsLayer=YES;
    root.layer.backgroundColor=(getenv("DARK")?[NSColor colorWithWhite:.15 alpha:1]:[NSColor colorWithWhite:.98 alpha:1]).CGColor;
    for(s=0;s<=PSAccessVerified;s++){
        [ui refreshIfVisible];
        [root layoutSubtreeIfNeeded];
        [window displayIfNeeded];
        NSTextField *desc=[ui valueForKey:@"detail"];
        NSTextField *title=[ui valueForKey:@"headline"];
        printf("%d %.1f vs %.1f pt %s\n",s,desc.fittingSize.height,desc.frame.size.height,title.stringValue.UTF8String);
        assert(desc.fittingSize.height <= desc.frame.size.height);
        assert(title.fittingSize.height <= title.frame.size.height);
    }
    s=PSAccessVerified;
    NSTextField *detail=[ui valueForKey:@"detail"];
    [[ui valueForKey:@"settings"] performClick:nil];
    assert([detail.stringValue isEqual:UI_KEY(@"settingsHint")]);
    [ui performSelector:@selector(check:) withObject:nil];
    assert([detail.stringValue isEqual:UI_KEY(@"verifiedHint")]);
    [[ui valueForKey:@"settings"] performClick:nil];
    ui.success=YES;
    [[ui valueForKey:@"settings"] performClick:nil];
    assert([detail.stringValue isEqual:UI_KEY(@"verifiedHint")]);
    puts("PASS: settings failure followed by manual refresh or successful retry");
    [ui recordTrial:(PreviewReader *)[MockReader new]];
    s=PSAccessReadable;
    [ui refreshIfVisible];
    NSTextField *txt=[ui valueForKey:@"detail"];
    assert([txt.stringValue isEqual:NSLocalizedString(@"trialOK", nil)]);
    [ui recordTrial:(PreviewReader *)[NoBarReader new]];
    [ui refreshIfVisible];
    printf("After a different session without a bar, retains previous trial=%d\n", [txt.stringValue isEqual:NSLocalizedString(@"trialOK",nil)]);
    assert([txt.stringValue isEqual:UI_KEY(@"readableHint")]);
    [ui recordTrial:(PreviewReader *)[MockReader new]];
    [ui refreshIfVisible];
    [ui recordTrial:nil];
    [ui refreshIfVisible];
    assert([txt.stringValue isEqual:UI_KEY(@"readableHint")]);
    s=PSAccessDenied;
    [ui refreshIfVisible];
    assert([txt.stringValue isEqual:NSLocalizedString(@"deniedHint", nil)]);
    [window close];
    [ui show];
    NSTimer *timer=[ui valueForKey:@"timer"];
    assert(timer.valid);
    s=PSAccessReported;
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.55]];
    assert([txt.stringValue isEqual:NSLocalizedString(@"reportedHint", nil)]);
    [window close];
    assert(!timer.valid);
    printf("Live refresh, trial, revocation and close passed.\n");
}}
