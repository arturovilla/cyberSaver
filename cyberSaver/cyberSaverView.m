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
    // Inset so stroke stays within rect
    NSRect r = NSInsetRect(rect, lineWidth * 0.5, lineWidth * 0.5);

    CGFloat minX = NSMinX(r);
    CGFloat maxX = NSMaxX(r);
    CGFloat minY = NSMinY(r);
    CGFloat maxY = NSMaxY(r);

    CGFloat w = r.size.width;
    CGFloat h = r.size.height;

    // ---- Clamp corner radii ----
    CGFloat maxR = 0.5 * MIN(w, h);
    tl = MAX(0.0, MIN(tl, maxR));
    tr = MAX(0.0, MIN(tr, maxR));
    br = MAX(0.0, MIN(br, maxR));
    bl = MAX(0.0, MIN(bl, maxR));

    // Avoid overlap on each edge
    if (tl + tr > w) { CGFloat s = w / (tl + tr); tl *= s; tr *= s; }
    if (bl + br > w) { CGFloat s = w / (bl + br); bl *= s; br *= s; }
    if (tl + bl > h) { CGFloat s = h / (tl + bl); tl *= s; bl *= s; }
    if (tr + br > h) { CGFloat s = h / (tr + br); tr *= s; br *= s; }

    // ---- Clamp bulges ----
    CGFloat maxBulge = 0.45 * MIN(w, h);
    topBulge    = MAX(-maxBulge, MIN(topBulge, maxBulge));
    bottomBulge = MAX(-maxBulge, MIN(bottomBulge, maxBulge));
    leftBulge   = MAX(-maxBulge, MIN(leftBulge, maxBulge));
    rightBulge  = MAX(-maxBulge, MIN(rightBulge, maxBulge));

    // Edge endpoints after accounting for corner radii
    NSPoint topL = NSMakePoint(minX + tl, maxY);
    NSPoint topR = NSMakePoint(maxX - tr, maxY);

    NSPoint rightT = NSMakePoint(maxX, maxY - tr);
    NSPoint rightB = NSMakePoint(maxX, minY + br);

    NSPoint botR = NSMakePoint(maxX - br, minY);
    NSPoint botL = NSMakePoint(minX + bl, minY);

    NSPoint leftBpt = NSMakePoint(minX, minY + bl);
    NSPoint leftTpt = NSMakePoint(minX, maxY - tl);

    // Midpoints for each edge segment
    NSPoint topMid    = NSMakePoint((topL.x + topR.x) * 0.5, maxY);
    NSPoint rightMid  = NSMakePoint(maxX, (rightT.y + rightB.y) * 0.5);
    NSPoint bottomMid = NSMakePoint((botL.x + botR.x) * 0.5, minY);
    NSPoint leftMid   = NSMakePoint(minX, (leftBpt.y + leftTpt.y) * 0.5);

    // Control points for bowed edges.
    // IMPORTANT: for the bottom edge, "outward" is downward => subtract from Y.
    // We'll interpret bottomBulge > 0 as "bow downward".
    CGFloat bottomCtrlY = bottomMid.y - bottomBulge;

    NSPoint topCtrl    = NSMakePoint(topMid.x,    topMid.y + topBulge);
    NSPoint rightCtrl  = NSMakePoint(rightMid.x + rightBulge, rightMid.y);
    NSPoint bottomCtrl = NSMakePoint(bottomMid.x, bottomCtrlY);
    NSPoint leftCtrl   = NSMakePoint(leftMid.x - leftBulge,  leftMid.y);

    // Build path clockwise with: bowed edge -> rounded corner -> bowed edge -> ...
    NSBezierPath *path = [NSBezierPath bezierPath];

    // Start at top edge (after TL corner)
    [path moveToPoint:topL];

    // ---- Top bowed edge (cubic) ----
    if (topR.x > topL.x) {
        [path curveToPoint:topR
             controlPoint1:NSMakePoint((topL.x + topCtrl.x) * 0.5, (topL.y + topCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((topR.x + topCtrl.x) * 0.5, (topR.y + topCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:topR];
    }

    // ---- Top-right corner arc ----
    if (tr > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(maxX - tr, maxY - tr)
                                         radius:tr
                                     startAngle:90.0
                                       endAngle:0.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:rightT];
    }

    // ---- Right bowed edge (cubic) ----
    if (rightT.y > rightB.y) {
        [path curveToPoint:rightB
             controlPoint1:NSMakePoint((rightT.x + rightCtrl.x) * 0.5, (rightT.y + rightCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((rightB.x + rightCtrl.x) * 0.5, (rightB.y + rightCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:rightB];
    }

    // ---- Bottom-right corner arc ----
    if (br > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(maxX - br, minY + br)
                                         radius:br
                                     startAngle:0.0
                                       endAngle:-90.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:botR];
    }

    // ---- Bottom bowed edge (cubic) ----
    // NOTE: we go from botR -> botL (right to left). This avoids the "straight" artifact.
    if (botR.x > botL.x) {
        [path curveToPoint:botL
             controlPoint1:NSMakePoint((botR.x + bottomCtrl.x) * 0.5, (botR.y + bottomCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((botL.x + bottomCtrl.x) * 0.5, (botL.y + bottomCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:botL];
    }

    // ---- Bottom-left corner arc ----
    if (bl > 0.0) {
        [path appendBezierPathWithArcWithCenter:NSMakePoint(minX + bl, minY + bl)
                                         radius:bl
                                     startAngle:-90.0
                                       endAngle:-180.0
                                      clockwise:YES];
    } else {
        [path lineToPoint:leftBpt];
    }

    // ---- Left bowed edge (cubic) ----
    if (leftTpt.y > leftBpt.y) {
        [path curveToPoint:leftTpt
             controlPoint1:NSMakePoint((leftBpt.x + leftCtrl.x) * 0.5, (leftBpt.y + leftCtrl.y) * 0.5)
             controlPoint2:NSMakePoint((leftTpt.x + leftCtrl.x) * 0.5, (leftTpt.y + leftCtrl.y) * 0.5)];
    } else {
        [path lineToPoint:leftTpt];
    }

    // ---- Top-left corner arc ----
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

    [color setStroke];
    [path stroke];
}

- (void)drawDashedCircleInRect:(NSRect)bounds
                         color:(NSColor *)color
                     lineWidth:(CGFloat)lineWidth
                        radius:(CGFloat)radius
                    dashLength:(CGFloat)dashLength
                     dashGap:(CGFloat)dashGap
{
    // Center of the screen/view
    NSPoint center = NSMakePoint(NSMidX(bounds), NSMidY(bounds));

    // Inset by half the stroke so the circle stays inside the radius you asked for
    CGFloat r = MAX(0.0, radius - lineWidth * 0.5);

    NSRect circleRect = NSMakeRect(center.x - r, center.y - r, r * 2.0, r * 2.0);

    NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:circleRect];
    path.lineWidth = lineWidth;

    // Dashed stroke: [dashLength, dashGap, dashLength, dashGap, ...]
    CGFloat pattern[2] = { MAX(0.1, dashLength), MAX(0.1, dashGap) };
    [path setLineDash:pattern count:2 phase:0.0];

    path.lineCapStyle = NSLineCapStyleRound;   // makes dashes look nicer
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

    // Each line is centered on `center` (so it extends +/- half length along its direction)
    for (int i = 0; i < 6; i++) {
        CGFloat L = MAX(0.0, lengths[i]);
        CGFloat half = 0.5 * L;

        // Start pointing straight up, rotate 30° each line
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

    // 0° = straight up, 90° = right, 180° = down, 270° = left
    CGFloat angleRad = (90.0 - degree) * (M_PI / 180.0);

    CGFloat dx = cos(angleRad) * distance;
    CGFloat dy = sin(angleRad) * distance;

    NSDictionary *attrs = @{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: (color ?: [NSColor whiteColor])
    };

    NSSize textSize = [text sizeWithAttributes:attrs];

    // Center the text at the computed point
    NSPoint pos = NSMakePoint(center.x + dx - textSize.width * 0.5,
                              center.y + dy - textSize.height * 0.5);

    [text drawAtPoint:pos withAttributes:attrs];
}

- (void)drawCenteredTime:(NSString *)timeString
                    font:(NSFont *)font
                   color:(NSColor *)color
        relativeToFrame:(NSRect)frameRect
              lineWidth:(CGFloat)lineWidth
           bottomBulge:(CGFloat)bottomBulge
             bottomLeft:(CGFloat)bl
            bottomRight:(CGFloat)br
             yPadding:(CGFloat)yPadding
{
    if (timeString.length == 0 || font == nil) { return; }

    // Match the same inset your frame function uses so we reference the same geometry
    NSRect r = NSInsetRect(frameRect, lineWidth * 0.5, lineWidth * 0.5);

    CGFloat minY = NSMinY(r);

    // For a bowed bottom edge, the lowest point is roughly (minY - bottomBulge).
    // Add padding upward so text sits above the curve.
    CGFloat bottomCurveY = minY - bottomBulge;

    NSDictionary *attrs = @{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: (color ?: [NSColor whiteColor])
    };

    NSSize textSize = [timeString sizeWithAttributes:attrs];

    // Center horizontally in the display, but position vertically relative to bottom edge
    CGFloat x = NSMidX(self.bounds) - textSize.width * 0.5;
    CGFloat y = bottomCurveY + yPadding;

    [timeString drawAtPoint:NSMakePoint(x, y) withAttributes:attrs];
}


- (void)drawDiamondWithSideTopBottom:(CGFloat)sideTopBottom
                       sideLeftRight:(CGFloat)sideLeftRight
                               color:(NSColor *)color
                           lineWidth:(CGFloat)lineWidth
{
    if (sideTopBottom <= 0.0 || sideLeftRight <= 0.0 || lineWidth <= 0.0) { return; }

    NSPoint center = NSMakePoint(NSMidX(self.bounds), NSMidY(self.bounds));

    // For a symmetric "kite diamond" aligned to axes:
    //   Top    (0, +t)
    //   Right  (+w, 0)
    //   Bottom (0, -b)
    //   Left   (-w, 0)
    //
    // sideTopBottom^2 = w^2 + t^2
    // sideLeftRight^2 = w^2 + b^2
    //
    // We must pick a w such that w <= min(sideTopBottom, sideLeftRight).

    CGFloat wMax = MIN(sideTopBottom, sideLeftRight) - 0.0001;
    if (wMax <= 0.0) { return; }

    // Choose a reasonable width; you can change 0.70 to taste.
    CGFloat w = 0.70 * wMax;

    CGFloat t = sqrt(MAX(0.0, sideTopBottom  * sideTopBottom  - w * w)); // top height
    CGFloat b = sqrt(MAX(0.0, sideLeftRight  * sideLeftRight  - w * w)); // bottom height

    // Centered at the intersection of diagonals (screen center)
    NSPoint pTop    = NSMakePoint(center.x,     center.y + t);
    NSPoint pRight  = NSMakePoint(center.x + w, center.y);
    NSPoint pBottom = NSMakePoint(center.x,     center.y - b);
    NSPoint pLeft   = NSMakePoint(center.x - w, center.y);

    // Inset so stroke doesn't clip
    CGFloat inset = lineWidth * 0.5;
    pTop.y    -= inset;
    pBottom.y += inset;
    pRight.x  -= inset;
    pLeft.x   += inset;

    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:pTop];
    [path lineToPoint:pRight];
    [path lineToPoint:pBottom];
    [path lineToPoint:pLeft];
    [path closePath];

    path.lineWidth = lineWidth;
    path.lineJoinStyle = NSLineJoinStyleRound;
    path.lineCapStyle  = NSLineCapStyleRound;

    [(color ?: NSColor.whiteColor) setStroke];
    [path stroke];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];

    // Background color
    NSColor *bg = [NSColor colorWithSRGBRed: 0.0/255.0
                                     green: 0.0/255.0
                                      blue: 0.0/255.0
                                     alpha: 1.0];
    [bg setFill];
    NSRectFill(self.bounds);

    // Draw a centered cyan box (frame)
    CGFloat w = 1900.0, h = 1100.0;
    NSRect box = NSMakeRect(NSMidX(self.bounds) - w/2.0,
                            NSMidY(self.bounds) - h/2.0,
                            w, h);
    
    NSFont *fontTime = [NSFont fontWithName:@"DrukWide-Bold" size:60.0];
    if (!fontTime) fontTime = [NSFont systemFontOfSize:36.0];

    NSColor *c = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0];

    // Draw "12" 200 points from center at 0° (top)
    [self drawTime:@"12" degree:0.0 font:fontTime distance:450.0 color:c];

    // Draw "3" to the right (90°)
    [self drawTime:@"3" degree:90.0 font:fontTime distance:850.0 color:c];

    // Draw "6" bottom (180°)
    [self drawTime:@"6" degree:180.0 font:fontTime distance:450.0 color:c];

    // Draw "9" left (270°)
    [self drawTime:@"9" degree:270.0 font:fontTime distance:850.0 color:c];
    
    
    CGFloat lengths[6] = { 800, 600, 600, 1600, 600, 600 };

    [self drawSixRadialLinesInRect:self.bounds
                             color:[NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0]
                         lineWidth:3.0
                           lengths:lengths];

    [self drawDashedCircleInRect:self.bounds
                           color:[NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0]
                       lineWidth:6.0
                          radius:220.0
                      dashLength:5.0
                         dashGap:15.0];
    
    // Bowed/rounded frame (keep these values so we can reuse them below)
        CGFloat frameLineWidth = 6.0;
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

        // Current time string (draw last so it’s on top)
        NSString *timeString = self.currentTimeString ?: @"--:--:--";

        // Font for the changing time
        NSFont *timeFont = [NSFont fontWithName:@"BerkeleyMono-Bold" size:60.0];
        if (!timeFont) {
            timeFont = [NSFont monospacedDigitSystemFontOfSize:120.0 weight:NSFontWeightSemibold];
        }

        // Draw time centered horizontally, vertically relative to the bottom bowed edge
        [self drawCenteredTime:timeString
                          font:timeFont
                         color:c
              relativeToFrame:box
                    lineWidth:frameLineWidth
                 bottomBulge:bottomBulge
                   bottomLeft:bl
                  bottomRight:br
                     yPadding:60.0];
    
    
//    Draw the hour and minute hands
    NSColor *hourC = [NSColor colorWithSRGBRed:51.0/255.0 green:242.0/255.0 blue:217.0/255.0 alpha:1.0];

    // Tall diamond, center intersects 70% down from top
    
    // Two different side lengths => kite-like diamond
    [self drawDiamondWithSideTopBottom:50.0
                         sideLeftRight:300.0
                                 color:hourC
                             lineWidth:4.0];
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


@end
