#import <AppKit/AppKit.h>

enum { SMGraph, SMCompact, SMOff, SMOriginal, SMBins = 40 };

typedef struct {
    double fps, ms, cpu, ram, peak;
    double rates[SMBins], stalls[SMBins];
    unsigned long long left;
    float fraction;
    BOOL compiling;
} SMReading;

static int smStyle(void) {
    static int style;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        const char *s = getenv("SCARLETT_HUD");
        style = !s ? SMGraph : !strcmp(s, "compact") ? SMCompact :
                !strcmp(s, "off") ? SMOff : !strcmp(s, "original") ? SMOriginal : SMGraph;
    });
    return style;
}

static NSColor *smColor(unsigned rgb, double a) {
    return [NSColor colorWithSRGBRed:(rgb >> 16) / 255.0 green:((rgb >> 8) & 255) / 255.0
                               blue:(rgb & 255) / 255.0 alpha:a];
}

static CGFloat smLabel(NSString *text, CGFloat x, CGFloat y, CGFloat size, CGFloat weight, NSColor *ink, BOOL numeric) {
    NSFont *font = numeric ? [NSFont monospacedDigitSystemFontOfSize:size weight:weight] :
                             [NSFont systemFontOfSize:size weight:weight];
    NSDictionary *style = @{ NSFontAttributeName:font, NSForegroundColorAttributeName:ink };
    [text drawAtPoint:NSMakePoint(x,y) withAttributes:style];
    return [text sizeWithAttributes:style].width;
}

static void smStripe(CGFloat x, CGFloat y, NSColor *ink) {
    NSBezierPath *b = [NSBezierPath bezierPath];
    [b moveToPoint:NSMakePoint(x+5,y)];
    [b relativeLineToPoint:NSMakePoint(6,0)];
    [b relativeLineToPoint:NSMakePoint(-5,14)];
    [b relativeLineToPoint:NSMakePoint(-6,0)];
    [b closePath];
    [ink setFill];
    [b fill];
}

static void smPlot(SMReading r, CGFloat x, CGFloat y, CGFloat width) {
    CGFloat step = width / (SMBins-1);
    NSColor *mint = smColor(0x67f5d3, 1);
    NSBezierPath *target = [NSBezierPath bezierPath];
    CGFloat pattern[] = {2,3};
    [target setLineDash:pattern count:2 phase:0];
    [target moveToPoint:NSMakePoint(x,y+14)];
    [target lineToPoint:NSMakePoint(x+width,y+14)];
    [smColor(0xf1f6ff,0.43) setStroke];
    target.lineWidth = 0.75;
    [target stroke];
    smLabel(@"30",x-15,y+8,9,NSFontWeightMedium,smColor(0xd6e4fa,0.86),YES);
    NSBezierPath *trace = [NSBezierPath bezierPath];
    trace.lineJoinStyle = NSLineJoinStyleRound;
    trace.lineCapStyle = NSLineCapStyleRound;
    trace.lineWidth = 1.65;
    NSPoint last = NSZeroPoint;
    BOOL connected = NO;
    for (int i=0; i<SMBins; i++) {
        CGFloat px = x + i * step;
        CGFloat peak = r.stalls[i];
        if (peak > 0) {
            CGFloat height = fmin(14, peak * 0.14);
            NSColor *bar = peak >= 100 ? smColor(0xff568a,1) : peak >= 50 ?
                           smColor(0xffad69,1) : smColor(0x8599d5,0.74);
            [bar setFill];
            NSRectFill(NSMakeRect(px-1, y+44-height, 2, height));
        }
        if (r.rates[i] <= 0) { connected = NO; continue; }
        NSPoint p = NSMakePoint(px, y+28-fmin(60,r.rates[i])*28/60);
        if (connected) {
            [trace lineToPoint:p];
            NSBezierPath *fill = [NSBezierPath bezierPath];
            [fill moveToPoint:last];
            [fill lineToPoint:p];
            [fill lineToPoint:NSMakePoint(px,y+28)];
            [fill lineToPoint:NSMakePoint(last.x,y+28)];
            [fill closePath];
            [smColor(0x53edca,0.11) setFill];
            [fill fill];
        } else [trace moveToPoint:p];
        last = p;
        connected = YES;
    }
    [mint setStroke];
    [trace stroke];
    if (connected) {
        [smColor(0x62fad6,0.25) setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(last.x-4.5,last.y-4.5,9,9)] fill];
        [mint setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(last.x-2.3,last.y-2.3,4.6,4.6)] fill];
    }
}

@interface ScarlettStatsView : NSView
@property(nonatomic) SMReading reading;
@end

@implementation ScarlettStatsView
- (BOOL)isFlipped { return YES; }
- (NSView *)hitTest:(NSPoint)point { return nil; }
- (BOOL)acceptsFirstResponder { return NO; }
- (void)drawRect:(NSRect)dirty {
    SMReading r = self.reading;
    NSColor *white = smColor(0xf5f7ff, 1);
    NSColor *muted = smColor(0xaab7d3, 1);
    NSColor *coral = smColor(0xff795e, 1);
    NSColor *pink = smColor(0xff467f, 1);
    NSColor *mint = smColor(0x67f5d3, 1);
    NSBezierPath *card = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds,.5,.5) xRadius:13 yRadius:13];
    NSGradient *bg = [[NSGradient alloc] initWithColors:@[smColor(0x2b182b,.96),smColor(0x101529,.96),smColor(0x081425,.93)]];
    [bg drawInBezierPath:card angle:12];
    [smColor(0xffffff,.21) setStroke];
    card.lineWidth = 1;
    [card stroke];
    smStripe(12,11,coral);
    smStripe(20,11,pink);
    smLabel(@"ScarlettMac",36,9,13,NSFontWeightBold,white,NO);
    NSString *fps = r.fps < 0 ? @"--" : [NSString stringWithFormat:@"%.1f", fmin(r.fps,999.9)];
    NSString *ms = r.ms < 0 ? @"-- ms" : [NSString stringWithFormat:@"%.1f ms", fmin(r.ms,999.9)];
    if (smStyle()==SMCompact) {
        smLabel([fps stringByAppendingString:@" FPS"],124,10,12,NSFontWeightBold,mint,YES);
        smLabel(ms,202,11,11,NSFontWeightMedium,white,YES);
        return;
    }
    [mint setFill];
    [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(191,15,5,5)] fill];
    smLabel(@"METAL",201,11,10,NSFontWeightBold,muted,NO);
    CGFloat n = smLabel(fps,12,30,fps.length>4 ? 23 : 27,NSFontWeightBold,white,YES);
    smLabel(@"FPS",16+n,44,10,NSFontWeightBold,mint,NO);
    smLabel(ms,14,62,12,NSFontWeightMedium,muted,YES);
    smPlot(r,127,32,107);
    [smColor(0xd3e1ff,.18) setFill];
    NSRectFill(NSMakeRect(13,84,222,0.5));
    NSString *cpu = r.cpu<0 ? @"--" : [NSString stringWithFormat:@"%.0f%%",r.cpu];
    NSString *ram = r.ram<0 ? @"--" : [NSString stringWithFormat:@"%.1f GiB",r.ram];
    NSString *peak = r.peak<=0 ? @"--" : [NSString stringWithFormat:@"%.0f ms",fmin(r.peak,9999)];
    smLabel(@"CPU",13,93,9,NSFontWeightBold,muted,NO);
    smLabel(cpu,37,91,11,NSFontWeightSemibold,white,YES);
    smLabel(@"RAM",78,93,9,NSFontWeightBold,muted,NO);
    smLabel(ram,105,91,11,NSFontWeightSemibold,white,YES);
    smLabel(@"PEAK",164,93,9,NSFontWeightBold,muted,NO);
    smLabel(peak,194,91,11,NSFontWeightSemibold,r.peak>=100 ? coral : white,YES);
    if (r.compiling) {
        smLabel([NSString stringWithFormat:@"Pipelines   %llu remaining",r.left],13,112,10,NSFontWeightMedium,white,YES);
        smLabel([NSString stringWithFormat:@"%.0f%%",r.fraction*100],205,112,10,NSFontWeightBold,coral,YES);
        [smColor(0xffffff,.14) setFill];
        NSRectFill(NSMakeRect(13,130,222,3));
        [pink setFill];
        NSRectFill(NSMakeRect(13,130,222*r.fraction,3));
    }
}
@end

static ScarlettStatsView *smPanel;
static __weak NSWindow *smWindow;
static _Atomic int smPending;

static void smAttach(NSView *view) {
    NSWindow *win = view.window;
    if (!win) return;
    if (![win.title hasPrefix:@"ScarlettMac"]) {
        win.title = win.title.length ? [@"ScarlettMac  /  " stringByAppendingString:win.title] : @"ScarlettMac";
    }
    if (win == smWindow) return;
    smWindow = win;
    fprintf(stderr,"ScarlettMac: window attached, HUD mode %d\n", smStyle());
    if (smStyle()==SMOff || smStyle()==SMOriginal) return;
    [smPanel removeFromSuperview];
    smPanel = [[ScarlettStatsView alloc] initWithFrame:NSZeroRect];
    smPanel.wantsLayer = YES;
    smPanel.layer.zPosition = 100;
    smPanel.hidden = YES;
    [win.contentView addSubview:smPanel positioned:NSWindowAbove relativeTo:nil];
}

static void smSample(uint64_t now, double fps, double ms, double cpu, double ram,
                     BOOL compiling, unsigned long long left, float fraction) {
    static uint64_t start, previous, refresh;
    static SMReading history;
    static double worst;
    if (!start) start=now;
    if (previous) worst=fmax(worst,(now-previous)*1e-6);
    previous=now;
    uint64_t bin=(now-start)/200000000ull;
    if (refresh==bin+1) return;
    unsigned shift = !refresh || bin+1-refresh>=SMBins ? SMBins : (unsigned)(bin+1-refresh);
    refresh=bin+1;
    memmove(history.rates,history.rates+shift,(SMBins-shift)*sizeof(double));
    memmove(history.stalls,history.stalls+shift,(SMBins-shift)*sizeof(double));
    for (int i=SMBins-shift;i<SMBins;i++) history.rates[i]=history.stalls[i]=0;
    history.rates[SMBins-1]=fps;
    history.stalls[SMBins-1]=worst;
    worst=0;
    history.peak=0;
    for(int i=0; i<SMBins; i++) history.peak=fmax(history.peak,history.stalls[i]);
    history.fps=fps; history.ms=ms; history.cpu=cpu; history.ram=ram;
    history.left=left; history.compiling=compiling; history.fraction=fraction;
    if (atomic_exchange(&smPending,1)) return;
    SMReading snapshot=history;
    dispatch_async(dispatch_get_main_queue(), ^{
        @autoreleasepool {
            NSView *parent=smPanel.superview;
            if (parent) {
                BOOL compact=smStyle()==SMCompact;
                CGFloat w=compact ? 268 : 248, h=compact ? 36 : (snapshot.compiling ? 143 : 112);
                CGFloat x=NSMaxX(parent.bounds)-w-14;
                CGFloat y=parent.isFlipped ? NSMinY(parent.bounds)+14 : NSMaxY(parent.bounds)-h-14;
                smPanel.frame = NSMakeRect(x,y,w,h);
                smPanel.reading = snapshot;
                smPanel.hidden = NO;
                smPanel.needsDisplay = YES;
            }
            atomic_store(&smPending,0);
        }
    });
}
