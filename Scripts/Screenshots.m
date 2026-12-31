#import "Setup.h"
#import "FactorControl.h"
#import <assert.h>
@interface Setup (Docs)
- (void)build;
@end
static void saveView(NSView *view, NSString *name) {
    [view layoutSubtreeIfNeeded];
    [view displayIfNeeded];
    NSBitmapImageRep *bitmap = [view bitmapImageRepForCachingDisplayInRect:view.bounds];
    [view cacheDisplayInRect:view.bounds toBitmapImageRep:bitmap];
    NSData *png = [bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    NSString *path = [NSString stringWithFormat:@"Docs/Images/%@-%@.png", name,
                      [NSUserDefaults.standardUserDefaults stringForKey:@"localeTag"]];
    assert([png writeToFile:path atomically:YES]);
}
int main(void) { @autoreleasepool {
    [NSApplication sharedApplication];
    [NSApp setActivationPolicy:NSApplicationActivationPolicyProhibited];
    NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    NSApp.applicationIconImage = [[NSImage alloc] initWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"PreviewScrollDocs" ofType:@"icns"]];
    assert(NSApp.applicationIconImage);
    Setup *guide = [[Setup alloc] initWithStatus:^{ return PSAccessPending; }];
    [guide build];
    NSWindow *window = [guide valueForKey:@"window"];
    window.alphaValue = 0;
    [window orderBack:nil];
    [guide refreshIfVisible];
    NSTextField *stamp = [guide valueForKey:@"stamp"];
    stamp.stringValue = @"";
    NSView *root = window.contentView;
    root.wantsLayer = YES;
    root.layer.backgroundColor = [NSColor colorWithWhite:.975 alpha:1].CGColor;
    [window displayIfNeeded];
    saveView(root, @"setup");
    FactorControl *control = [[FactorControl alloc] initWithChange:^(int tick){(void)tick;}];
    [control displayTick:60];
    NSView *panel = [[NSView alloc] initWithFrame:NSMakeRect(0,0,300,90)];
    panel.wantsLayer = YES;
    panel.layer.backgroundColor = [NSColor colorWithWhite:.975 alpha:1].CGColor;
    [panel addSubview:control];
    [root addSubview:panel];
    saveView(panel, @"factor");
    [window close];
    return 0;
}}
