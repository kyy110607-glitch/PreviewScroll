#import "PreviewReader.h"
#import "Access.h"

PSAccess currentAccess(PreviewReader *reader);
NSString *accessTitle(PSAccess state);

@interface Setup : NSObject <NSWindowDelegate>
- (instancetype)initWithStatus:(PSAccess (^)(void))status;
- (void)show;
- (void)recordTrial:(PreviewReader *)reader;
- (void)refreshIfVisible;
@end
