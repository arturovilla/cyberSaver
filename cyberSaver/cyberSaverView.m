//
//  cyberSaverView.m
//  cyberSaver
//
//  Created by Arturo  Villalobos on 2/22/26.
//

#import "cyberSaverView.h"
@interface cyberSaverView ()
@property (nonatomic, strong) NSDateFormatter *timeFormatter;
@property (nonatomic, copy) NSString *currentTimeString;   // <-- cache
@end

@implementation cyberSaverView

- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview
{
    self = [super initWithFrame:frame isPreview:isPreview];
        if (self) {
            [self setAnimationTimeInterval:1.0/30.0];

            _timeFormatter = [[NSDateFormatter alloc] init];
            _timeFormatter.dateFormat = @"HH:mm:ss";

            _currentTimeString = [_timeFormatter stringFromDate:[NSDate date]];
        }
        return self;
}

- (void)startAnimation
{
    [super startAnimation];
}

- (void)stopAnimation
{
    [super stopAnimation];
}

- (void)drawRect:(NSRect)rect
{
    [super drawRect:rect];

       [[NSColor blackColor] setFill];
       NSRectFill(self.bounds);

       NSString *timeString = self.currentTimeString ?: @"--:--:--";

//       BOOL preview = self.isPreview;
        CGFloat minDim = MIN(self.bounds.size.width, self.bounds.size.height);
        CGFloat fontSize = minDim * 0.18;          // 18% of smallest dimension
        fontSize = MAX(24.0, MIN(fontSize, 180.0)); // clamp
        NSString *fontName = @"GeistPixel-Line";
        NSFont *font = [NSFont fontWithName:fontName size:fontSize];

        if (!font) {
            font = [NSFont monospacedDigitSystemFontOfSize:fontSize weight:NSFontWeightSemibold];
        }

       NSDictionary *attrs = @{
           NSFontAttributeName: font,
           NSForegroundColorAttributeName: [NSColor colorWithSRGBRed: 51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0]
       };

       NSSize textSize = [timeString sizeWithAttributes:attrs];
       NSRect bounds = self.bounds;

       NSPoint origin = NSMakePoint(
           NSMidX(bounds) - textSize.width * 0.5,
           NSMidY(bounds) - textSize.height * 0.5
       );

       [timeString drawAtPoint:origin withAttributes:attrs];
}

- (void)animateOneFrame
{
    // Update time string (once per frame is fine too, but this is cheap)
    NSString *newTime = [self.timeFormatter stringFromDate:[NSDate date]];

    if (![newTime isEqualToString:self.currentTimeString]) {
        self.currentTimeString = newTime;
    }

    // <-- THIS is the key line: request a redraw
    [self setNeedsDisplay:YES];
}

- (BOOL)hasConfigureSheet { return NO; }
- (NSWindow*)configureSheet { return nil; }

//- (BOOL)hasConfigureSheet
//{
//    return NO;
//}
//
//- (NSWindow*)configureSheet
//{
//    return nil;
//}

@end
