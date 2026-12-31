#import <Cocoa/Cocoa.h>

@interface FactorControl : NSView
@property (readonly) int dragStartTick;
- (instancetype)initWithChange:(void (^)(int tick))change;
- (void)displayTick:(int)tick;
@end
