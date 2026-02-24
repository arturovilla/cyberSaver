//
//  cyberSaverView.m
//  cyberSaver
//
//  Created by Arturo  Villalobos on 2/22/26.
//

#import "cyberSaverView.h"
#import <ScreenSaver/ScreenSaver.h>
#import <Cocoa/Cocoa.h>
#import <CoreImage/CoreImage.h>

static NSString * const kCyberSaverDefaultsModule = @"com.rtvro.cyberSaver";
static NSString * const kUse24HourKey = @"use24Hour";
static NSString * const kUseDarkModeKey = @"useDarkMode";
static NSString * const kBackgroundBookmarkKey = @"backgroundBookmark";

static inline ScreenSaverDefaults *CyberDefaults(void) {
    return [ScreenSaverDefaults defaultsForModuleWithName:kCyberSaverDefaultsModule];
}

@interface cyberSaverView ()
@property (nonatomic, strong) NSDateFormatter *timeFormatter;
@property (nonatomic, copy) NSString *currentTimeString;

@property (nonatomic, strong) NSWindow *configWindow;
@property (nonatomic, strong) NSButton *use24HourCheckbox;
@property (nonatomic, strong) NSButton *darkModeCheckbox;
@property (nonatomic, strong) CIContext *ciContext;
@property (nonatomic, strong) NSBitmapImageRep *bloomRep;

@end

@implementation cyberSaverView

#pragma mark - Settings

- (void)applySettings
{
    ScreenSaverDefaults *d = CyberDefaults();

    // ✅ Default to 12-hour time (use24Hour = NO), dark mode = YES
    [d registerDefaults:@{ kUse24HourKey: @NO, kUseDarkModeKey: @YES }];

    BOOL use24 = [d boolForKey:kUse24HourKey];

    if (!self.timeFormatter) {
        self.timeFormatter = [[NSDateFormatter alloc] init];
    }
    self.timeFormatter.dateFormat = use24 ? @"HH:mm:ss" : @"hh:mm:ss a";
}

- (NSColor *)backgroundColorFromSettings
{
    ScreenSaverDefaults *d = CyberDefaults();
    BOOL dark = [d boolForKey:kUseDarkModeKey];
    return dark ? [NSColor blackColor] : [NSColor whiteColor];
}

// Returns a themed color for a named UI component.
// Usage: [self colorForComponent:@"frame"] etc.
- (NSColor *)accentColorFromSettings:(NSString *)component
{
    ScreenSaverDefaults *d = CyberDefaults();
    BOOL dark = [d boolForKey:kUseDarkModeKey];

    // Normalize key
    NSString *key = (component ?: @"").lowercaseString;

    // ---- Define your palette here (edit freely) ----
    // DARK
    NSColor *darkFrame      = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0];
    NSColor *darkLines      = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:0.92];
    NSColor *darkNumbers    = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0];
    NSColor *darkTimeString = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0];

    // LIGHT
    NSColor *lightFrame      = [NSColor colorWithSRGBRed:0.10 green:0.20 blue:0.80 alpha:1.0];
    NSColor *lightLines      = [NSColor colorWithSRGBRed:0.10 green:0.20 blue:0.80 alpha:0.85];
    NSColor *lightNumbers    = [NSColor colorWithSRGBRed:0.10 green:0.20 blue:0.80 alpha:1.0];
    NSColor *lightTimeString = [NSColor colorWithSRGBRed:0.10 green:0.20 blue:0.80 alpha:1.0];

    // ---- Map component keys -> colors ----
    if ([key isEqualToString:@"frame"]) {
        return dark ? darkFrame : lightFrame;
    }
    if ([key isEqualToString:@"lines"]) {
        return dark ? darkLines : lightLines;
    }
    if ([key isEqualToString:@"numbers"]) {
        return dark ? darkNumbers : lightNumbers;
    }
    if ([key isEqualToString:@"time"]) {
        return dark ? darkTimeString : lightTimeString;
    }

    // Default fallback
    return dark ? darkFrame : lightFrame;
}

- (void)configOK:(id)sender
{
    ScreenSaverDefaults *d = CyberDefaults();
    [d setBool:(self.use24HourCheckbox.state == NSControlStateValueOn) forKey:kUse24HourKey];
    [d setBool:(self.darkModeCheckbox.state == NSControlStateValueOn) forKey:kUseDarkModeKey];
    [d synchronize];

    [self applySettings];
    [self setNeedsDisplay:YES];

    // Close the sheet
    [NSApp endSheet:self.configWindow];
    [self.configWindow orderOut:nil];
}

- (BOOL)hasConfigureSheet
{
    return YES;
}


- (NSWindow *)configureSheet
{
    if (self.configWindow) return self.configWindow;

    // Ensure defaults exist (match applySettings defaults)
    ScreenSaverDefaults *d = CyberDefaults();
    [d registerDefaults:@{ kUse24HourKey: @NO, kUseDarkModeKey: @YES }];

    NSRect frame = NSMakeRect(0, 0, 360, 180);
    NSWindow *w = [[NSWindow alloc] initWithContentRect:frame
                                              styleMask:(NSWindowStyleMaskTitled)
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    w.title = @"cyberSaver Settings";

    NSView *content = w.contentView;

    // Checkbox: 24-hour time
    NSButton *use24 = [[NSButton alloc] initWithFrame:NSMakeRect(20, 110, 320, 24)];
    use24.buttonType = NSButtonTypeSwitch;
    use24.title = @"Use 24-hour time";
    use24.state = [d boolForKey:kUse24HourKey] ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:use24];
    self.use24HourCheckbox = use24;

    // Checkbox: dark mode
    NSButton *dark = [[NSButton alloc] initWithFrame:NSMakeRect(20, 78, 320, 24)];
    dark.buttonType = NSButtonTypeSwitch;
    dark.title = @"Dark mode";
    dark.state = [d boolForKey:kUseDarkModeKey] ? NSControlStateValueOn : NSControlStateValueOff;
    [content addSubview:dark];
    self.darkModeCheckbox = dark;

    // OK button
    NSButton *ok = [[NSButton alloc] initWithFrame:NSMakeRect(260, 20, 80, 30)];
    ok.bezelStyle = NSBezelStyleRounded;
    ok.title = @"OK";
    ok.target = self;
    ok.action = @selector(configOK:);
    [content addSubview:ok];

    self.configWindow = w;
    return self.configWindow;
}

#pragma mark - Lifecycle

- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview
{
    self = [super initWithFrame:frame isPreview:isPreview];
    if (self) {
        [self setAnimationTimeInterval:1.0/30.0];

        [self applySettings];
        self.currentTimeString = [self.timeFormatter stringFromDate:[NSDate date]];
    }
    return self;
}

- (void)startAnimation
{
    [super startAnimation];
    [self applySettings];
}

- (void)stopAnimation
{
    [super stopAnimation];
}

#pragma mark - Drawing helpers





- (void)drawBowedRoundedFrame:(NSRect)rect
                        color:(NSColor *)color
                    lineWidth:(CGFloat)lineWidth
                     topBulge:(CGFloat)topBulge
                  bottomBulge:(CGFloat)bottomBulge
                    leftBulge:(CGFloat)leftBulge
                   rightBulge:(CGFloat)rightBulge
                      topLeft:(CGFloat)tl
                     topRight:(CGFloat)tr
                  bottomRight:(CGFloat)br
                   bottomLeft:(CGFloat)bl
{
    NSRect r = NSInsetRect(rect, lineWidth * 0.5, lineWidth * 0.5);

    CGFloat minX = NSMinX(r);
    CGFloat maxX = NSMaxX(r);
    CGFloat minY = NSMinY(r);
    CGFloat maxY = NSMaxY(r);

    CGFloat w = r.size.width;
    CGFloat h = r.size.height;

    CGFloat maxR = 0.45 * MIN(w, h);
    tl = MAX(0.0, MIN(tl, maxR));
    tr = MAX(0.0, MIN(tr, maxR));
    br = MAX(0.0, MIN(br, maxR));
    bl = MAX(0.0, MIN(bl, maxR));

    if (tl + tr > w) { CGFloat s = w / (tl + tr); tl *= s; tr *= s; }
    if (bl + br > w) { CGFloat s = w / (bl + br); bl *= s; br *= s; }
    if (tl + bl > h) { CGFloat s = h / (tl + bl); tl *= s; bl *= s; }
    if (tr + br > h) { CGFloat s = h / (tr + br); tr *= s; br *= s; }

    CGFloat maxBulge = 0.5 * MIN(w, h);
    topBulge    = MAX(-maxBulge, MIN(topBulge, maxBulge));
    bottomBulge = MAX(-maxBulge, MIN(bottomBulge, maxBulge));
    leftBulge   = MAX(-maxBulge, MIN(leftBulge, maxBulge));
    rightBulge  = MAX(-maxBulge, MIN(rightBulge, maxBulge));

    NSPoint topL = NSMakePoint(minX + tl, maxY);
    NSPoint topR = NSMakePoint(maxX - tr, maxY);

    NSPoint rightT = NSMakePoint(maxX, maxY - tr);
    NSPoint rightB = NSMakePoint(maxX, minY + br);

    NSPoint botR = NSMakePoint(maxX - br, minY);
    NSPoint botL = NSMakePoint(minX + bl, minY);

    NSPoint leftBpt = NSMakePoint(minX, minY + bl);
    NSPoint leftTpt = NSMakePoint(minX, maxY - tl);

    NSPoint topMid    = NSMakePoint((topL.x + topR.x) * 0.5, maxY);
    NSPoint rightMid  = NSMakePoint(maxX, (rightT.y + rightB.y) * 0.5);
    NSPoint bottomMid = NSMakePoint((botL.x + botR.x) * 0.5, minY);
    NSPoint leftMid   = NSMakePoint(minX, (leftBpt.y + leftTpt.y) * 0.5);

    // positive bottomBulge bows downward (subtract from Y)
    NSPoint topCtrl    = NSMakePoint(topMid.x, topMid.y + topBulge);
    NSPoint rightCtrl  = NSMakePoint(rightMid.x + rightBulge, rightMid.y);
    NSPoint bottomCtrl = NSMakePoint(bottomMid.x, bottomMid.y - bottomBulge);
    NSPoint leftCtrl   = NSMakePoint(leftMid.x - leftBulge, leftMid.y);

    // Main outline path
    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:topL];

    if (topR.x > topL.x) {
        [path curveToPoint:topR
             controlPoint1:NSMakePoint((topL.x + topCtrl.x) * 0.5, (topL.y + topCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((topR.x + topCtrl.x) * 0.5, (topR.y + topCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:topR];
    }

    if (tr > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(maxX - tr, maxY - tr)
                                         radius:tr
                                     startAngle:90.0
                                       endAngle:0.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:rightT];
    }

    if (rightT.y > rightB.y) {
        [path curveToPoint:rightB
             controlPoint1:NSMakePoint((rightT.x + rightCtrl.x) * 0.5, (rightT.y + rightCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((rightB.x + rightCtrl.x) * 0.5, (rightB.y + rightCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:rightB];
    }

    if (br > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(maxX - br, minY + br)
                                         radius:br
                                     startAngle:0.0
                                       endAngle:-90.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:botR];
    }

    // bottom edge right->left
    if (botR.x > botL.x) {
        [path curveToPoint:botL
             controlPoint1:NSMakePoint((botR.x + bottomCtrl.x) * 0.5, (botR.y + bottomCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((botL.x + bottomCtrl.x) * 0.5, (botL.y + bottomCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:botL];
    }

    if (bl > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(minX + bl, minY + bl)
                                         radius:bl
                                     startAngle:-90.0
                                       endAngle:-180.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:leftBpt];
    }

    if (leftTpt.y > leftBpt.y) {
        [path curveToPoint:leftTpt
             controlPoint1:NSMakePoint((leftBpt.x + leftCtrl.x) * 0.5, (leftBpt.y + leftCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((leftTpt.x + leftCtrl.x) * 0.5, (leftTpt.y + leftCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:leftTpt];
    }

    if (tl > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(minX + tl, maxY - tl)
                                         radius:tl
                                     startAngle:180.0
                                       endAngle:90.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:topL];
    }

    [path closePath];

    path.lineWidth = lineWidth;
    path.lineJoinStyle = NSLineJoinStyleRound;
    path.lineCapStyle  = NSLineCapStyleRound;

    // ---- 3D-ish effect: shadow + highlight + base stroke ----

    // Resolve base stroke color once (avoid ?: in message sends)
    NSColor *base = color ? color : NSColor.whiteColor;

    // Convert to sRGB so we can blend reliably
    NSColor *baseSRGB = [base colorUsingColorSpace:[NSColorSpace sRGBColorSpace]] ?: base;
    NSColor *whiteSRGB = [NSColor.whiteColor colorUsingColorSpace:[NSColorSpace sRGBColorSpace]] ?: NSColor.whiteColor;

    // Helper: blend base -> white by fraction f
    CGFloat f = 0.65;
    CGFloat r0, g0, b0, a0;
    CGFloat r1, g1, b1, a1;
    [baseSRGB getRed:&r0 green:&g0 blue:&b0 alpha:&a0];
    [whiteSRGB getRed:&r1 green:&g1 blue:&b1 alpha:&a1];

    NSColor *highlightColor = [NSColor colorWithSRGBRed:(r0 + (r1 - r0) * f)
                                                  green:(g0 + (g1 - g0) * f)
                                                   blue:(b0 + (b1 - b0) * f)
                                                  alpha:1.0];

    // 1) Drop shadow (gives depth)
    NSShadow *shadow = [[NSShadow alloc] init];
    shadow.shadowColor = [baseSRGB colorWithAlphaComponent:0.35];
    shadow.shadowOffset = NSMakeSize(0.0, -3.0);
    shadow.shadowBlurRadius = 10.0;

    [NSGraphicsContext saveGraphicsState];
    [shadow set];

    [baseSRGB setStroke];
    [path stroke];
    [NSGraphicsContext restoreGraphicsState];

    // 2) Highlight stroke slightly offset up-left (rim light)
    NSBezierPath *highlight = [path copy];
    NSAffineTransform *hl = [NSAffineTransform transform];
    [hl translateXBy:-1.5 yBy:1.5];
    [highlight transformUsingAffineTransform:hl];

    [[highlightColor colorWithAlphaComponent:0.70] setStroke];
    highlight.lineWidth = MAX(1.0, lineWidth * 0.55);
    [highlight stroke];

    // 3) Dark inner stroke slightly offset down-right (adds bevel contrast)
    NSBezierPath *inner = [path copy];
    NSAffineTransform *in = [NSAffineTransform transform];
    [in translateXBy:1.0 yBy:-1.0];
    [inner transformUsingAffineTransform:in];

    NSColor *innerColor = [baseSRGB colorWithAlphaComponent:0.35];
    [innerColor setStroke];
    inner.lineWidth = MAX(1.0, lineWidth * 0.55);
    [inner stroke];
}

- (void)drawDashedCircleInRect:(NSRect)bounds
                         color:(NSColor *)color
                     lineWidth:(CGFloat)lineWidth
                        radius:(CGFloat)radius
                    dashLength:(CGFloat)dashLength
                       dashGap:(CGFloat)dashGap
{
    NSPoint center = NSMakePoint(NSMidX(bounds), NSMidY(bounds));
    CGFloat r = MAX(0.0, radius - lineWidth * 0.5);

    NSRect circleRect = NSMakeRect(center.x - r, center.y - r, r * 2.0, r * 2.0);

    NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:circleRect];
    path.lineWidth = lineWidth;

    CGFloat pattern[2] = { MAX(0.1, dashLength), MAX(0.1, dashGap) };
    [path setLineDash:pattern count:2 phase:0.0];

    path.lineCapStyle = NSLineCapStyleRound;
    path.lineJoinStyle = NSLineJoinStyleRound;

    [color setStroke];
    [path stroke];
}

- (void)drawSixRadialLinesInRect:(NSRect)bounds
                           color:(NSColor *)color
                       lineWidth:(CGFloat)lineWidth
                         lengths:(const CGFloat[6])lengths
{
    NSPoint center = NSMakePoint(NSMidX(bounds), NSMidY(bounds));

    NSBezierPath *path = [NSBezierPath bezierPath];
    path.lineWidth = lineWidth;
    path.lineCapStyle = NSLineCapStyleRound;
    path.lineJoinStyle = NSLineJoinStyleRound;

    for (int i = 0; i < 6; i++) {
        CGFloat L = MAX(0.0, lengths[i]);
        CGFloat half = 0.5 * L;

        CGFloat angleDeg = 90.0 - (30.0 * i);
        CGFloat angleRad = angleDeg * (M_PI / 180.0);

        CGFloat ux = cos(angleRad);
        CGFloat uy = sin(angleRad);

        NSPoint p0 = NSMakePoint(center.x - ux * half, center.y - uy * half);
        NSPoint p1 = NSMakePoint(center.x + ux * half, center.y + uy * half);

        [path moveToPoint:p0];
        [path lineToPoint:p1];
    }

    [color setStroke];
    [path stroke];
}

- (void)drawTime:(NSString *)text
          degree:(CGFloat)degree
            font:(NSFont *)font
        distance:(CGFloat)distance
           color:(NSColor *)color
{
    if (text.length == 0 || font == nil) { return; }

    NSPoint center = NSMakePoint(NSMidX(self.bounds), NSMidY(self.bounds));
    CGFloat angleRad = (90.0 - degree) * (M_PI / 180.0);

    CGFloat dx = cos(angleRad) * distance;
    CGFloat dy = sin(angleRad) * distance;

    NSDictionary *attrs = @{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: (color ?: NSColor.whiteColor)
    };

    NSSize textSize = [text sizeWithAttributes:attrs];
    NSPoint pos = NSMakePoint(center.x + dx - textSize.width * 0.5,
                              center.y + dy - textSize.height * 0.5);

    [text drawAtPoint:pos withAttributes:attrs];
}

// ✅ NEW: time positioning referenced to the bottom edge of the display (self.bounds)
- (void)drawBottomCenteredTime:(NSString *)timeString
                          font:(NSFont *)font
                         color:(NSColor *)color
                      yPadding:(CGFloat)yPadding
{
    if (timeString.length == 0 || font == nil) { return; }

    NSDictionary *attrs = @{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: (color ?: NSColor.whiteColor)
    };

    NSSize textSize = [timeString sizeWithAttributes:attrs];

    CGFloat x = NSMidX(self.bounds) - textSize.width * 0.5;
    CGFloat y = NSMinY(self.bounds) + yPadding;

    [timeString drawAtPoint:NSMakePoint(x, y) withAttributes:attrs];
}

- (void)drawRotatedDiamondWithSideTopBottom:(CGFloat)sideTopBottom
                              sideLeftRight:(CGFloat)sideLeftRight
                                      color:(NSColor *)color
                                  lineWidth:(CGFloat)lineWidth
                                  degreesCW:(CGFloat)degreesCW
                                       fill:(BOOL)fill
{
    if (sideTopBottom <= 0.0 || sideLeftRight <= 0.0) { return; }
    if (!fill && lineWidth <= 0.0) { return; }

    NSPoint center = NSMakePoint(NSMidX(self.bounds), NSMidY(self.bounds));

    CGFloat wMax = MIN(sideTopBottom, sideLeftRight) - 0.0001;
    if (wMax <= 0.0) { return; }
    CGFloat w = 0.70 * wMax;

    CGFloat t = sqrt(MAX(0.0, sideTopBottom * sideTopBottom - w * w));
    CGFloat b = sqrt(MAX(0.0, sideLeftRight * sideLeftRight - w * w));

    NSPoint pTop    = NSMakePoint(center.x,     center.y + t);
    NSPoint pRight  = NSMakePoint(center.x + w, center.y);
    NSPoint pBottom = NSMakePoint(center.x,     center.y - b);
    NSPoint pLeft   = NSMakePoint(center.x - w, center.y);

    if (!fill) {
        CGFloat inset = lineWidth * 0.5;
        pTop.y    -= inset;
        pBottom.y += inset;
        pRight.x  -= inset;
        pLeft.x   += inset;
    }

    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:pTop];
    [path lineToPoint:pRight];
    [path lineToPoint:pBottom];
    [path lineToPoint:pLeft];
    [path closePath];

    path.lineJoinStyle = NSLineJoinStyleRound;
    path.lineCapStyle  = NSLineCapStyleRound;

    NSAffineTransform *xf = [NSAffineTransform transform];
    [xf translateXBy:center.x yBy:center.y];
    [xf rotateByDegrees:-degreesCW]; // CW
    [xf translateXBy:-center.x yBy:-center.y];
    [path transformUsingAffineTransform:xf];

    NSColor *drawColor = (color ?: NSColor.whiteColor);
    if (fill) {
        [drawColor setFill];
        [path fill];
    } else {
        path.lineWidth = lineWidth;
        [drawColor setStroke];
        [path stroke];
    }
}

#pragma mark - Main draw

- (void)drawScene
{
    NSColor *bg = [self backgroundColorFromSettings];
    NSColor *c  = [self accentColorFromSettings:@"frame"];

    [bg setFill];
    NSRectFill(self.bounds);

    CGFloat w = 1800.0, h = 1100.0;
    NSRect box = NSMakeRect(NSMidX(self.bounds) - w/2.0,
                            NSMidY(self.bounds) - h/2.0,
                            w, h);

    NSFont *fontTime = [NSFont fontWithName:@"DrukWide-Bold" size:60.0];
    if (!fontTime) fontTime = [NSFont systemFontOfSize:36.0];

    [self drawTime:@"12" degree:0.0   font:fontTime distance:450.0 color:c];
    [self drawTime:@"3"  degree:90.0  font:fontTime distance:800.0 color:c];
    [self drawTime:@"6"  degree:180.0 font:fontTime distance:450.0 color:c];
    [self drawTime:@"9"  degree:270.0 font:fontTime distance:800.0 color:c];

    [self drawTime:@"●" degree:30.0  font:fontTime distance:490.0 color:c];
    [self drawTime:@"●" degree:60.0  font:fontTime distance:625.0 color:c];
    [self drawTime:@"●" degree:120.0 font:fontTime distance:625.0 color:c];
    [self drawTime:@"●" degree:150.0 font:fontTime distance:490.0 color:c];
    [self drawTime:@"●" degree:210.0 font:fontTime distance:490.0 color:c];
    [self drawTime:@"●" degree:240.0 font:fontTime distance:625.0 color:c];
    [self drawTime:@"●" degree:300.0 font:fontTime distance:625.0 color:c];
    [self drawTime:@"●" degree:330.0 font:fontTime distance:490.0 color:c];

    CGFloat lengths[6] = { 800, 820, 1100, 1400, 1100, 820 };
    NSColor *linesC = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:0.92];

    [self drawSixRadialLinesInRect:self.bounds
                             color:linesC
                         lineWidth:2.0
                           lengths:lengths];

    [self drawDashedCircleInRect:self.bounds
                           color:c
                       lineWidth:3.0
                          radius:220.0
                      dashLength:2.0
                         dashGap:15.0];

    CGFloat frameLineWidth = 20.0;
    CGFloat topBulge = 180.0;
    CGFloat bottomBulge = 180.0;
    CGFloat leftBulge = 30.0;
    CGFloat rightBulge = 30.0;
    CGFloat tl = 15.0, tr = 15.0, br = 15.0, bl = 15.0;

    [self drawBowedRoundedFrame:box
                          color:c
                      lineWidth:frameLineWidth
                       topBulge:topBulge
                    bottomBulge:bottomBulge
                      leftBulge:leftBulge
                     rightBulge:rightBulge
                        topLeft:tl
                       topRight:tr
                    bottomRight:br
                     bottomLeft:bl];

    NSString *timeString = self.currentTimeString ?: @"--:--:--";

    NSFont *timeFont = [NSFont fontWithName:@"BerkeleyMono-Bold" size:60.0];
    if (!timeFont) timeFont = [NSFont monospacedDigitSystemFontOfSize:60.0 weight:NSFontWeightSemibold];

    [self drawBottomCenteredTime:timeString font:timeFont color:c yPadding:60.0];

    NSDate *now = [NSDate date];
    NSCalendar *cal = [NSCalendar currentCalendar];
    NSDateComponents *comp = [cal components:(NSCalendarUnitHour | NSCalendarUnitMinute | NSCalendarUnitSecond)
                                    fromDate:now];

    NSInteger hour = comp.hour % 12;
    NSInteger minute = comp.minute;
    NSInteger secInt = comp.second;

    NSTimeInterval tRef = [now timeIntervalSinceReferenceDate];
    double secFrac = tRef - floor(tRef);
    double sec = (double)secInt + secFrac;

    CGFloat secondDeg = (CGFloat)(sec * 6.0);
    CGFloat minuteDeg = (CGFloat)(minute * 6.0 + (sec / 60.0) * 6.0);
    CGFloat hourDeg   = (CGFloat)(hour * 30.0 + (minute / 60.0) * 30.0 + (sec / 3600.0) * 30.0);

    [self drawRotatedDiamondWithSideTopBottom:300.0
                                sideLeftRight:30.0
                                        color:c
                                    lineWidth:4.0
                                    degreesCW:hourDeg
                                         fill:YES];

    [self drawRotatedDiamondWithSideTopBottom:400.0
                                sideLeftRight:30.0
                                        color:c
                                    lineWidth:4.0
                                    degreesCW:minuteDeg
                                         fill:YES];

    [self drawRotatedDiamondWithSideTopBottom:450.0
                                sideLeftRight:10.0
                                        color:c
                                    lineWidth:1.0
                                    degreesCW:secondDeg
                                         fill:NO];
}

- (void)drawSceneWithBloomIntensity:(CGFloat)intensity radius:(CGFloat)radius
{
    intensity = MAX(0.0, intensity);
    radius = MAX(0.0, radius);

    NSRect b = self.bounds;
    NSInteger pxW = (NSInteger)ceil(b.size.width);
    NSInteger pxH = (NSInteger)ceil(b.size.height);
    if (pxW <= 1 || pxH <= 1) return;

    // Allocate/resize offscreen bitmap
    if (!self.bloomRep ||
        self.bloomRep.pixelsWide != pxW ||
        self.bloomRep.pixelsHigh != pxH)
    {
        self.bloomRep = [[NSBitmapImageRep alloc]
                         initWithBitmapDataPlanes:NULL
                         pixelsWide:pxW
                         pixelsHigh:pxH
                         bitsPerSample:8
                         samplesPerPixel:4
                         hasAlpha:YES
                         isPlanar:NO
                         colorSpaceName:NSDeviceRGBColorSpace
                         bytesPerRow:0
                         bitsPerPixel:0];
    }

    // Render the scene into the bitmap
    NSGraphicsContext *old = NSGraphicsContext.currentContext;
    NSGraphicsContext *off = [NSGraphicsContext graphicsContextWithBitmapImageRep:self.bloomRep];
    [NSGraphicsContext setCurrentContext:off];

    // Clear bitmap
    [[NSColor clearColor] setFill];
    NSRectFill(NSMakeRect(0, 0, b.size.width, b.size.height));

    // Draw your normal scene (uses self.bounds, which matches b)
    [self drawScene];

    [NSGraphicsContext setCurrentContext:old];

    // Convert bitmap -> CIImage
    CGImageRef cg = self.bloomRep.CGImage;
    if (!cg) return;

    CIImage *input = [CIImage imageWithCGImage:cg];

    // Apply bloom
    CIFilter *bloom = [CIFilter filterWithName:@"CIBloom"];
    [bloom setValue:input forKey:kCIInputImageKey];
    [bloom setValue:@(radius) forKey:kCIInputRadiusKey];
    [bloom setValue:@(intensity) forKey:kCIInputIntensityKey];

    CIImage *out = bloom.outputImage ?: input;

    // Crop (bloom expands extent)
    CGRect crop = CGRectMake(0, 0, b.size.width, b.size.height);
    out = [out imageByCroppingToRect:crop];

    if (!self.ciContext) {
        self.ciContext = [CIContext contextWithOptions:nil];
    }

    // ✅ Render CIImage -> CGImage and draw into the VIEW CGContext
    CGImageRef outCG = [self.ciContext createCGImage:out fromRect:crop];
    if (!outCG) return;

    CGContextRef viewCtx = NSGraphicsContext.currentContext.CGContext;
    if (!viewCtx) {
        CGImageRelease(outCG);
        return;
    }

    // CoreGraphics coordinate system is bottom-left; our drawing is too, so this is fine.
    CGContextDrawImage(viewCtx, crop, outCG);
    CGImageRelease(outCG);
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];

       // Instead of drawing directly, draw everything into a bitmap and bloom it.
       [self drawSceneWithBloomIntensity:1.2 radius:18.0];
}

#pragma mark - Animation tick

- (void)animateOneFrame
{
    [self applySettings];

    NSString *newTime = [self.timeFormatter stringFromDate:[NSDate date]];
    if (![newTime isEqualToString:self.currentTimeString]) {
        self.currentTimeString = newTime;
    }

    [self setNeedsDisplay:YES];
}

@end
