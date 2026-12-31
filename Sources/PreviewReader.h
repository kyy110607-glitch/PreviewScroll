#import <Cocoa/Cocoa.h>

@interface PreviewReader : NSObject
@property (readonly) pid_t pid;
@property (readonly) BOOL hasWindow;
@property (readonly) BOOL hasBar;
@property (readonly) BOOL denied;
@property (readonly) BOOL writeFailed;
@property (readonly) NSUInteger writes;
@property (readonly) BOOL verified;
- (instancetype)initWithPreview:(NSRunningApplication *)preview;
- (void)cancel;
- (void)startWithFactor:(double)factor;
- (void)updateFactor:(double)factor;
@end
