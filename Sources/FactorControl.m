#import "FactorControl.h"
#import "Motion.h"
#define L(key) NSLocalizedString(key, nil)

// AppKit sends multiple continuous actions during one mouseDown. Keep
// a gesture boundary so reaching 1× restores the pre-drag value.
@interface FactorSlider : NSSlider
@property (nonatomic) int startingTick;
@end

@implementation FactorSlider
- (void)mouseDown:(NSEvent *)event {
    self.startingTick = factorTick(self.doubleValue);
    [super mouseDown:event];
    self.startingTick = 0;
}
@end

@implementation FactorControl {
    FactorSlider *_slider;
    NSButton *_less, *_more;
    NSTextField *_value, *_hint;
    void (^_change)(int);
    int _tick, _actionStart;
}

- (BOOL)isFlipped { return YES; }

- (NSButton *)stepButton:(NSString *)symbol name:(NSString *)name x:(CGFloat)x {
    NSImage *image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:name];
    NSButton *button = [NSButton buttonWithImage:image target:self action:@selector(step:)];
    button.bezelStyle = NSBezelStyleCircular;
    button.frame = NSMakeRect(x, 30, 28, 28);
    button.toolTip = name;
    [button setAccessibilityLabel:name];
    [self addSubview:button];
    return button;
}

- (instancetype)initWithChange:(void (^)(int))change {
    if (!(self = [super initWithFrame:NSMakeRect(0, 0, 300, 86)])) return nil;
    _change = [change copy];
    NSTextField *label = [NSTextField labelWithString:L(@"peak")];
    label.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    label.frame = NSMakeRect(18, 6, 194, 20);
    [self addSubview:label];
    _value = [NSTextField labelWithString:@""];
    _value.font = [NSFont monospacedDigitSystemFontOfSize:15 weight:NSFontWeightSemibold];
    _value.alignment = NSTextAlignmentRight;
    _value.frame = NSMakeRect(215, 4, 67, 22);
    [self addSubview:_value];
    _less = [self stepButton:@"minus" name:L(@"less") x:14];
    _more = [self stepButton:@"plus" name:L(@"more") x:258];
    _slider = [[FactorSlider alloc] initWithFrame:NSMakeRect(47, 32, 206, 24)];
    _slider.minValue = tickFactor(PSMinTick);
    _slider.maxValue = tickFactor(PSMaxTick);
    _slider.target = self;
    _slider.action = @selector(slide:);
    _slider.continuous = YES;

    [_slider setAccessibilityLabel:L(@"peak")];
    [self addSubview:_slider];
    _hint = [NSTextField labelWithString:@""];
    _hint.textColor = NSColor.secondaryLabelColor;
    _hint.font = [NSFont systemFontOfSize:11.5];
    _hint.frame = NSMakeRect(18, 62, 264, 19);
    [self addSubview:_hint];
    [self displayTick:PSDefaultTick];
    return self;
}

- (void)displayTick:(int)tick {
    if (!_dragStartTick) _actionStart = 0;
    double factor = tickFactor(tick);
    _tick = factorTick(factor);
    _slider.doubleValue = factor;
    _less.enabled = _tick > PSMinTick;
    _more.enabled = _tick < PSMaxTick;
    _value.stringValue = [NSString stringWithFormat:@"%.1f×", factor];
    _hint.stringValue = _tick == PSMinTick ? L(@"paused") :
        [NSString stringWithFormat:L(@"threshold"), pageThreshold(factor)];
}

- (void)slide:(NSSlider *)slider {
    int tick = factorTick(slider.doubleValue);
    slider.doubleValue = tickFactor(tick);
    if (tick != _tick) {
        // Some accessibility clients send a burst of actions without a
        // mouse event. Treat synchronous actions in one run-loop turn as one.
        if (!_actionStart) {
            _actionStart = _tick;
            dispatch_async(dispatch_get_main_queue(), ^{ self->_actionStart = 0; });
        }
        _dragStartTick = _slider.startingTick ?: _actionStart;
        _change(tick);
        _dragStartTick = 0;
    }
}

- (void)step:(NSButton *)sender {
    _change(_tick + (sender == _more ? 1 : -1));
}
@end
