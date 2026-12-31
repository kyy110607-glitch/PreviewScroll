#import <Cocoa/Cocoa.h>
static NSColor *color(unsigned rgb) {
    return [NSColor colorWithSRGBRed:(rgb>>16)/255.0 green:((rgb>>8)&255)/255.0 blue:(rgb&255)/255.0 alpha:1];
}
static NSBezierPath *rect(double x,double y,double w,double h,double radius) {
    return [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x,y,w,h) xRadius:radius yRadius:radius];
}
static void draw(void) {
    NSBezierPath *tile=rect(96,96,832,832,191);
    NSGradient *bg=[[NSGradient alloc] initWithStartingColor:color(0x46DFCE) endingColor:color(0x143C8C)];
    [bg drawInBezierPath:tile angle:-65];
    [color(0x194E84) setFill];
    [rect(261,206,489,576,60) fill];
    [color(0xAAF1EB) setFill];
    [rect(261,227,489,576,60) fill];
    [color(0xF8FFFF) setFill];
    [rect(261,259,489,562,60) fill];
    [color(0x5499C0) setFill];
    [rect(346,661,235,37,18) fill];
    [color(0xACD8E8) setFill];
    [rect(346,558,321,34,17) fill];
    [rect(346,463,196,34,17) fill];
    [rect(346,368,136,34,17) fill];
    NSBezierPath *disc=[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(515,161,351,351)];
    [[[NSGradient alloc] initWithStartingColor:color(0x1E66BE) endingColor:color(0x0D245C)] drawInBezierPath:disc angle:-90];
    for(int i=0;i<2;i++){
        NSBezierPath *chevron=[NSBezierPath bezierPath];
        chevron.lineWidth=39;
        chevron.lineCapStyle=NSLineCapStyleRound;
        chevron.lineJoinStyle=NSLineJoinStyleRound;
        [chevron moveToPoint:NSMakePoint(609,416-101*i)];
        [chevron lineToPoint:NSMakePoint(690,354-101*i)];
        [chevron lineToPoint:NSMakePoint(771,416-101*i)];
        [color(i?0x5CF6D9:0xFFFFFF) setStroke];
        [chevron stroke];
    }
}
int main(void) {
    for(int n=16;n<=512;n*=2)for(int k=1;k<=2;k++)@autoreleasepool{
        if(n==64)continue;
        int w=n*k;
        NSBitmapImageRep *bitmap=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:w
            bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
        NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
        NSAffineTransform *scale=[NSAffineTransform transform];
        [scale scaleBy:w/1024.0];[scale concat];
        draw();
        NSGraphicsContext.currentContext=nil;
        NSString *path=[NSString stringWithFormat:@"build/Icon.iconset/icon_%dx%d%@.png",n,n,k==2?@"@2x":@""];
        if(![[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:path atomically:YES])return 1;
    }
    return 0;
}
