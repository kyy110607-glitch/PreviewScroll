// Render synthetic scrollbar travel using the same motion curve as the app.
// No screen recording, PDF, network access or Accessibility permission.
#import <Cocoa/Cocoa.h>
#import <ImageIO/ImageIO.h>
#import <assert.h>
#import "Motion.h"
static NSColor *rgb(unsigned n) {
    return [NSColor colorWithSRGBRed:(n>>16)/255. green:((n>>8)&255)/255. blue:(n&255)/255. alpha:1];
}
static void box(double x,double y,double w,double h,double r,unsigned c){
    [rgb(c) setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x,y,w,h) xRadius:r yRadius:r] fill];
}
static void text(NSString *s,double x,double y,double size,unsigned c){
    [s drawAtPoint:NSMakePoint(x,y) withAttributes:@{
        NSFontAttributeName:[NSFont monospacedDigitSystemFontOfSize:size weight:NSFontWeightSemibold],
        NSForegroundColorAttributeName:rgb(c)}];
}
static void panel(double x,double travel,BOOL boosted){
    unsigned accent=boosted?0x54E5D2:0xB9C7DE;
    text(boosted?@"PreviewScroll   6×":@"Preview   1×",x,22,21,accent);
    text([NSString stringWithFormat:@"%02d / 73",12+(int)floor(travel+.5)],x+274,24,17,0xF2F6FB);
    box(x,62,360,258,12,0xD3DDE7);
    [NSGraphicsContext saveGraphicsState];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x,62,360,258) xRadius:12 yRadius:12] addClip];
    for(int i=-1;i<=11;i++){
        double y=74+round(246*(i-travel));
        if(y>320 || y+234<62)continue;
        box(x+30,y,300,234,5,0xFFFFFF);
        box(x+53,y+24,42,5,2,boosted?0x139C99:0x7C91A9);
        text([NSString stringWithFormat:@"%02d",12+i],x+51,y+37,36,0x172D46);
        for(int j=0;j<8;j++)
            box(x+53,y+96+j*14,j%4==3?135+(i%3)*20:250-(j*11+i*13)%25,5,2,0xD8E1ED);
    }
    box(x+345,72+travel*22,5,50,2,boosted?0x139C99:0x7C91A9);
    [NSGraphicsContext restoreGraphicsState];
}
int main(void){@autoreleasepool{
    NSURL *url=[NSURL fileURLWithPath:@"Docs/Images/scroll.gif"];
    CGImageDestinationRef gif=CGImageDestinationCreateWithURL((__bridge CFURLRef)url,CFSTR("com.compuserve.gif"),41,NULL);
    assert(gif);
    CGImageDestinationSetProperties(gif,(__bridge CFDictionaryRef)@{(id)kCGImagePropertyGIFDictionary:@{(id)kCGImagePropertyGIFLoopCount:@0}});
    Motion m; motionReset(&m);
    double start=11./72, pos=start, raw=0;
    motionStep(&m,start,1,73,6,true);
    for(int i=0;i<=120;i++) @autoreleasepool {
        if(i){
            double delta=.105*exp(-(i-1)/12.);
            raw+=delta;
            pos=motionStep(&m,pos+delta/72,1+i/60.,73,6,true);
            motionCommit(&m,pos);
        }
        if(i%3) continue;
        NSBitmapImageRep *bm=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:800 pixelsHigh:374 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext *ctx=[NSGraphicsContext graphicsContextWithBitmapImageRep:bm];
        NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithCGContext:ctx.CGContext flipped:YES];
        CGContextTranslateCTM(ctx.CGContext,0,374);
        CGContextScaleCTM(ctx.CGContext,1,-1);
        box(0,0,800,374,0,0x11223A);
        panel(28,raw,NO);panel(412,(pos-start)*72,YES);
        text(@"Same input   /   Simulated flick",28,337,14,0xBDD0DF);
        text(@"PreviewScroll",677,337,14,0x54E5D2);
        [NSGraphicsContext restoreGraphicsState];
        NSNumber *delay=i==0?@.75:i==120?@1.35:@.05;
        CGImageDestinationAddImage(gif,bm.CGImage,(__bridge CFDictionaryRef)@{(id)kCGImagePropertyGIFDictionary:@{(id)kCGImagePropertyGIFDelayTime:delay}});
    }
    assert(CGImageDestinationFinalize(gif));
    CFRelease(gif);
    printf("Simulated travel %.2f vs %.2f pages\n",raw,(pos-start)*72);
    return 0;
}}
