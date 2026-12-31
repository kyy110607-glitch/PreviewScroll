// Run against the released PreviewReader using a simulated AX tree and clock.
#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import "PreviewReader.h"
#import <assert.h>
static double now=1, pos, request;
static int which, writes, lastTarget, mode, barReads;
static double wheelAge=10;
#define CGEventSourceSecondsSinceLastEventType(state,type) (wheelAge)
static BOOL swapped, disabled, changedTab, changedBar, suspended, slow, busyPreview, inactive;
static int calls, timeouts, focusChecks, pointerReads;
static NSUInteger keys, buttons;
static BOOL outside;
static double factor = 12;
static dispatch_semaphore_t entered, resumeWorker;
@interface Stub : NSObject
@property(readonly) int processIdentifier;
@property(readonly) NSString *bundleIdentifier;
@property(readonly,getter=isActive) BOOL active;
@property(readonly) NSTimeInterval systemUptime;
+ (Stub *)processInfo;
+ (NSPoint)mouseLocation;
+ (NSUInteger)pressedMouseButtons;
+ (NSUInteger)modifierFlags;
+ (NSArray<Stub *> *)screens;
- (NSRect)frame;
@end
@implementation Stub
- (int)processIdentifier {return 123;}
- (NSString *)bundleIdentifier {return @"com.apple.Preview";}
- (BOOL)isActive {return !inactive;}
- (NSTimeInterval)systemUptime {return now;}
+ (Stub *)processInfo {return [Stub new];}
+ (NSPoint)mouseLocation {assert(NSThread.isMainThread);pointerReads++;return NSMakePoint(outside?600:200,200);}
+ (NSUInteger)pressedMouseButtons {return buttons;}
+ (NSUInteger)modifierFlags {return keys;}
+ (NSArray<Stub *> *)screens {return @[[Stub new]];}
- (NSRect)frame {return NSMakeRect(0,0,800,600);}
@end
static AXError mockRead(AXUIElementRef target,CFStringRef attr,CFTypeRef *out) {
    NSString *name=(__bridge NSString *)attr;
    int node=[(__bridge NSNumber *)target intValue]; id v=nil;
    calls++;
    if(disabled)return kAXErrorAPIDisabled;
    if(busyPreview)return kAXErrorCannotComplete;
    if(slow)now+=.046;
    if(node==1) {
        focusChecks++;
        if (suspended) {
            dispatch_semaphore_signal(entered);
            dispatch_semaphore_wait(resumeWorker,dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC));
        }
    }
    if(node==1 && [name isEqual:@"AXFocusedWindow"])v=@(which);
    if(node==2 || node==3){
        if([name isEqual:@"AXIdentifier"])v=@"PVDocumentWindow";
        if([name isEqual:@"AXChildren"])v=@[@(node+10)];
    }
    if(node==12 || node==13){
        if([name isEqual:@"AXRole"])v=@"AXSplitGroup";
        if([name isEqual:@"AXChildren"])v=swapped?@[@22,@23]:@[@(node+10)];
    }
    if(node==22 || node==23){
        if([name isEqual:@"AXRole"])v=@"AXScrollArea";
        if([name isEqual:@"AXChildren"])v=@[@(node+10+changedTab)];
        if([name isEqual:@"AXVerticalScrollBar"])v=@(node+20+changedBar);
        if([name isEqual:@"AXPosition"]){CGPoint p={0,0}; *out=AXValueCreate(kAXValueCGPointType,&p);return 0;}
        if([name isEqual:@"AXSize"]){CGSize s={400,500}; *out=AXValueCreate(kAXValueCGSizeType,&s);return 0;}
    }
    if((node==32||node==33)&&[name isEqual:@"AXRole"])v=node==32?@"AXGroup":@"AXOutline";
    if((node==42||node==43)&&[name isEqual:@"AXValue"]){barReads++;v=@(pos);}
    if(!v)return kAXErrorAttributeUnsupported;
    *out=CFBridgingRetain(v);return kAXErrorSuccess;
}
static AXError mockWrite(AXUIElementRef t,CFStringRef k,CFTypeRef v){
    writes++; lastTarget=[(__bridge NSNumber *)t intValue];
    request=[(__bridge NSNumber *)v doubleValue];
    if(mode==0)pos=request;
    if(mode==3)pos=request-.000001;
    if(mode==4)return kAXErrorIllegalArgument;
    if(mode==5)pos=NAN;
    return mode==2?kAXErrorCannotComplete:kAXErrorSuccess;
}
static AXError mockCount(AXUIElementRef t,CFStringRef name,CFIndex *v){
    *v=[(__bridge NSNumber *)t intValue]==32?101:15; return 0;
}
#define NSProcessInfo Stub
#define NSEvent Stub
#define NSScreen Stub
#define AXUIElementCreateApplication(pid) ((AXUIElementRef)CFBridgingRetain(@1))
static AXError timeoutCheck(float t){
    assert(t>0 && t<=.01801); timeouts++; return kAXErrorSuccess;
}
#define AXUIElementSetMessagingTimeout(x,y) timeoutCheck(y)
#define AXUIElementCopyAttributeValue mockRead
#define AXUIElementSetAttributeValue mockWrite
#define AXUIElementGetAttributeValueCount mockCount
#import "PreviewReader.m"
@implementation PreviewReader (TestQueue)
- (dispatch_queue_t)testQueue {return _worker;}
@end
static void pumpUntil(BOOL (^done)(void)) {
    NSDate *limit=[NSDate dateWithTimeIntervalSinceNow:2];
    while (!done()) {
        assert(limit.timeIntervalSinceNow>0);
        [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.0002]];
    }
}
static void drain(PreviewReader *r) {
    __block BOOL finished=NO;
    dispatch_async(r.testQueue,^{
        dispatch_async(dispatch_get_main_queue(),^{finished=YES;});
    });
    pumpUntil(^BOOL{return finished;});
}
static void sample(PreviewReader *r){
    [r updateFactor:factor];
    dispatch_async(r.testQueue,^{[r sample];});
    drain(r);
}
static PreviewReader *fresh(void){
    which=2; writes=0; lastTarget=0; mode=0; pos=.4;
    disabled=changedTab=changedBar=suspended=slow=busyPreview=inactive=NO;
    PreviewReader *r=[[PreviewReader alloc] initWithPreview:(id)[Stub new]];
    sample(r);assert(r.hasBar);return r;
}
static void move(PreviewReader *r,double d){
    pos+=d; now+=.02; sample(r);
}
int main(void){@autoreleasepool{
    for(int f=4;f<=12;f+=2)for(int sign=-1;sign<=1;sign+=2)for(int delay=0;delay<=4;delay++){
        factor=f;
        PreviewReader *r=fresh();
        mode=delay?1:0;
        move(r,sign*.0007);move(r,sign*.0007);
        assert(writes==1 && lastTarget==42);
        assert(fabs(request-(.4+sign*(.0007+.0007*(1+(factor-1)*.5))))<1e-10);
        if(delay){
            assert(!r.verified && !r.writes);
            for(int i=1;i<delay;i++)move(r,0);
            pos=request;mode=0;move(r,0);
        }
        assert(r.writes==1 && r.verified && !r.writeFailed);
        move(r,0);assert(writes==1);
    }
    puts("PASS: immediate and 1–4 frame delayed readbacks in both directions, no self-acceleration");
    factor=12;
    PreviewReader *r=fresh();move(r,.001);move(r,.001);
    assert(r.verified && r.writes==1);
    mode=1;move(r,.001);
    assert(!r.verified && r.writes==1 && pos!=request);
    now+=.11;move(r,0);
    assert(!r.verified && r.writeFailed && writes==2);
    pos=request;move(r,0);assert(writes==2);
    r=fresh();mode=1;move(r,.001);move(r,.001);move(r,-.001);
    assert(!r.verified && !r.writes && writes==1);
    r=fresh();mode=3;move(r,.001);move(r,.001);move(r,0);
    assert(!r.verified && !r.writes && writes==1);
    move(r,.001);assert(writes==2 && !r.verified);
    r=fresh();mode=4;move(r,.001);move(r,.001);
    assert(!r.verified && !r.writes && r.writeFailed);
    r=fresh();mode=5;move(r,.001);move(r,.001);
    assert(!r.verified && !r.writes);
    pos=request;move(r,0);assert(writes==1 && r.verified);
    puts("PASS: no-op after success, timeout, reversal, rounded, rejected and missing readback");
    r=fresh();move(r,.001);which=3;move(r,.001);
    assert(!writes && !r.hasBar);
    move(r,0);assert(!r.verified && r.hasBar && !r.writes);
    move(r,.01);move(r,.01);assert(lastTarget==43 && r.verified);
    which=2;now+=.46;move(r,0);assert(!r.verified && r.hasBar && !r.writes);
    r=fresh();move(r,.001);changedTab=YES;move(r,.001);assert(!writes && !r.hasBar);
    r=fresh();move(r,.001);changedBar=YES;move(r,.001);assert(!writes && !r.hasBar);
    r=fresh();mode=1;move(r,.001);move(r,.001);which=3;pos=request;move(r,0);
    assert(writes==1 && !r.verified && !r.hasBar);
    r=fresh();move(r,.001);inactive=YES;move(r,.001);assert(!writes);
    r=fresh();disabled=YES;move(r,0);assert(!r.hasWindow && r.denied && !r.hasBar);
    disabled=NO;now+=.2;move(r,0);assert(!r.denied && r.hasBar);
    puts("PASS: focus, document, scrollbar, pending write across switch, inactivity and revocation");
    // Preserve the selection order independently of the new identity checks.
    swapped=YES;r=fresh();move(r,.002);move(r,.002);assert(lastTarget==43);
    swapped=NO;
    r=fresh();mode=2;move(r,.001);move(r,.001);assert(!r.hasBar && !r.verified);
    int prior=calls;move(r,0);assert(calls==prior);
    busyPreview=YES;now+=.11;move(r,0);prior=calls;now+=.04;move(r,0);assert(calls==prior);
    busyPreview=NO;now+=.85;move(r,0);assert(r.hasBar);
    r=fresh();slow=YES;move(r,.001);move(r,.001);assert(!writes && !r.hasBar);
    r=fresh();move(r,.001);
    entered=dispatch_semaphore_create(0);resumeWorker=dispatch_semaphore_create(0);
    suspended=YES;pos+=.001;now+=.02;prior=focusChecks;
    [r startWithFactor:factor];
    pumpUntil(^BOOL{return dispatch_semaphore_wait(entered,DISPATCH_TIME_NOW)==0;});
    [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.075]];
    [r cancel];dispatch_semaphore_signal(resumeWorker);drain(r);
    assert(writes==0 && focusChecks==prior+1 && timeouts>=calls);
    puts("PASS: timeouts, retry backoff, recovery, blocked worker, no backlog and cancellation");
    int before=pointerReads;
    factor=6;r=fresh();barReads=0;
    for (int i=0;i<600;i++) move(r,0);
    assert(pointerReads==before && !writes && r.hasBar);
    assert(barReads>120 && barReads<200);
    wheelAge=.003;
    move(r,.0012);assert(pointerReads==before+1 && !writes);
    move(r,.0012);assert(writes==1 && fabs(request-(.4+.0012*7))<1e-10);
    for(int i=0;i<50;i++) move(r,0);
    assert(pointerReads==before+2 && writes==1);
    for(int k=0;k<3;k++){
        r=fresh();
        buttons=k==0;keys=k==1?NSEventModifierFlagCommand:0;outside=k==2;
        move(r,.001); move(r,.001);assert(!writes);
        keys=buttons=outside=0;
        move(r,.001);assert(!writes);move(r,.001);assert(writes==1);
    }
    puts("PASS: 600 stationary frames without pointer reads, first 6x flick, modifiers, drag and bounds");
    for(int sign=-1;sign<=1;sign+=2)for(int skip=0;skip<5;skip++){
        wheelAge=20;r=fresh();
        for(int i=0;i<60+skip;i++) move(r,0);
        wheelAge=.001;
        move(r,sign*.0012);move(r,sign*.0006);
        assert(writes==1 && fabs(request-(.4+sign*.0048))<1e-10);
    }
    wheelAge=20;r=fresh();
    for(int i=0;i<70;i++) move(r,0);
    pos+=.001;int read=barReads;
    for(int i=0;i<5 && barReads==read;i++) move(r,0);
    assert(barReads>read);move(r,.001);assert(writes==1);
    for(int i=0;i<50;i++)move(r,0);
    wheelAge=NAN;read=barReads;move(r,0);move(r,0);assert(barReads==read+2);
    puts("PASS: sparse idle probes, both directions at every wake phase, non-wheel movement and invalid age");
    wheelAge=30;r=fresh();
    for(int i=0;i<48;i++)move(r,0);
    changedTab=YES;move(r,.001);move(r,.001);move(r,.001);move(r,.001);
    assert(!writes && !r.verified && r.hasBar);
    r=fresh();for(int i=0;i<48;i++)move(r,0);
    which=3;wheelAge=.001;move(r,.001);assert(!writes);
    move(r,.01);move(r,.01);assert(writes==1 && lastTarget==43);
    puts("PASS: idle tab and focused-window changes revalidated before acceleration");
    // Exercise the actual timer and serialized transitions using a frozen
    // clock. All updates to the stub tree happen on the reader queue.
    r=fresh(); now+=.7; wheelAge=20;
    [r startWithFactor:factor];
    __block BOOL idled=NO, restored=NO;
    PreviewReader *timed=r;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,100*NSEC_PER_MSEC),r.testQueue,^{
        BOOL idle=[[timed valueForKey:@"idleTimer"] boolValue];
        now+=.022;wheelAge=.002;pos+=.00132;
        dispatch_async(dispatch_get_main_queue(),^{idled=idle;});
    });
    pumpUntil(^BOOL{return idled;});
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,100*NSEC_PER_MSEC),r.testQueue,^{
        BOOL active=![[timed valueForKey:@"idleTimer"] boolValue];
        dispatch_async(dispatch_get_main_queue(),^{restored=active;});
    });
    pumpUntil(^BOOL{return restored;});
    [r cancel];drain(r);
    puts("PASS: live timer enters idle and returns to full rate after input");
    r=fresh(); [r startWithFactor:factor]; [r cancel];drain(r);
    prior=calls; [r startWithFactor:factor]; move(r,.003);
    assert(calls==prior && !writes);
    puts("PASS: cancelled timer cannot restart");
}}
