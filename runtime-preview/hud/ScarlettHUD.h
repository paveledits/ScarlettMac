#import <AppKit/AppKit.h>
#include <dlfcn.h>
#include <stdatomic.h>
#include <stdint.h>
#include <math.h>
#include <fcntl.h>
#include <unistd.h>

enum { SMGraph, SMCompact, SMOff, SMOriginal, SMBins = 40, SMWindow = 2048 };
typedef struct {
    double fps, ms, cpu, ram, metal, peak, p95, p99, onTime;
    unsigned stalls100;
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

static NSImage *smLogo(void) {
    static const unsigned char mark[] = {
#include "ScarlettLogo.inc"
    };
    static NSImage *logo;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        logo = [[NSImage alloc] initWithData:[NSData dataWithBytesNoCopy:(void *)mark length:sizeof(mark) freeWhenDone:NO]];
    });
    return logo;
}

static NSColor *smColor(unsigned rgb, double a) {
    return [NSColor colorWithSRGBRed:(rgb >> 16) / 255.0 green:((rgb >> 8) & 255) / 255.0
                               blue:(rgb & 255) / 255.0 alpha:a];
}

static void smRect(CGFloat x, CGFloat y, CGFloat w, CGFloat h, NSColor *ink) {
    [ink setFill];
    NSRectFillUsingOperation(NSMakeRect(x,y,w,h),NSCompositingOperationSourceOver);
}

static CGFloat smText(NSString *s, CGFloat x, CGFloat y, CGFloat size, NSColor *ink, BOOL right) {
    NSFont *face = [NSFont monospacedSystemFontOfSize:size weight:size > 15 ? NSFontWeightBold : NSFontWeightSemibold];
    NSDictionary *attrs = @{NSFontAttributeName:face, NSForegroundColorAttributeName:ink};
    CGFloat width = [s sizeWithAttributes:attrs].width;
    [s drawAtPoint:NSMakePoint(right ? x-width : x,y) withAttributes:attrs];
    return width;
}

static NSString *smValue(double n) {
    if (n < 0 || !isfinite(n)) return @"--";
    return [NSString stringWithFormat:n>=99.95 ? @"%.0f" : @"%.1f",fmin(n,9999)];
}

static void smScope(SMReading r, NSColor *amber, NSColor *rose, NSColor *dim) {
    CGFloat x=33, width=262, step=width/SMBins;
    double ceiling=60;
    for (int i=0;i<SMBins;i++)
        if (r.rates[i]>ceiling*1.03) ceiling=30*ceil(r.rates[i]/30);
    CGFloat target=90-33*30/ceiling;
    NSColor *wire = smColor(0x9DA9CE,.22);
    smRect(x,57,width,64,smColor(0x13121F,.84));
    for (int i=0;i<=8;i++) {
        CGFloat tick = x+width*i/8;
        smRect(tick,57,.5,64,wire);
        smRect(tick,121,.5,i%2 ? 2 : 4,dim);
        if (i%2==0) {
            NSString *label=i==8 ? @"NOW" : [NSString stringWithFormat:@"-%ds",8-i];
            smText(label,tick+(i==0 || i==8 ? 0 : -7),125,8.5,dim,i==8);
        }
    }
    smRect(x,57,width,.5,wire);
    smRect(x,90,width,.5,wire);
    smRect(x,121,width,.5,wire);
    for (CGFloat i=x;i<x+width;i+=4) {
        smRect(i,target,2,.5,smColor(0xFFC080,.8));
        smRect(i,112,2,.5,smColor(0xFF89AF,.7));
    }
    smText([NSString stringWithFormat:@"%.0f",ceiling],27,52,9,dim,YES);
    smText(@"30",27,target-5,9,amber,YES);
    if (target<80) smText(@"0",27,84,9,dim,YES);
    smText(@"100+",28,93,9,dim,YES);
    smText(@"33",27,106,9,rose,YES);
    smText(@"ms",27,118,9,dim,YES);
    NSBezierPath *trace=[NSBezierPath bezierPath];
    trace.lineJoinStyle=NSLineJoinStyleRound;
    trace.lineCapStyle=NSLineCapStyleRound;
    trace.lineWidth=1.65;
    NSPoint last=NSZeroPoint;
    BOOL connected=NO;
    for(int i=0; i<SMBins; i++) {
        CGFloat px=x+(i+.5)*step;
        double t=r.stalls[i];
        if (t>0) {
            CGFloat h=fmin(1,t/100)*27;
            NSColor *bar=t>=100 ? rose : t>1000./30 ? smColor(0xff855c,1) : smColor(0xc889ff,.85);
            smRect(px-2,121-h,4,h,bar);
            if (t>=100) smRect(px-2.5,93,5,1.5,smColor(0xffc7d9,1));
        }
        if (r.rates[i]<=0) { connected=NO; continue; }
        NSPoint p=NSMakePoint(px,90-fmin(ceiling,r.rates[i])*33/ceiling);
        if (connected) {
            [trace lineToPoint:p];
            NSBezierPath *fill=[NSBezierPath bezierPath];
            [fill moveToPoint:last];
            [fill lineToPoint:p];
            [fill lineToPoint:NSMakePoint(px,90)];
            [fill lineToPoint:NSMakePoint(last.x,90)];
            [fill closePath];
            [smColor(0xFFAB65,.12) setFill];
            [fill fill];
        } else [trace moveToPoint:p];
        last=p;
        connected=YES;
    }
    [amber setStroke];
    [trace stroke];
    if (connected) {
        [amber setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(last.x-2.4,last.y-2.4,4.8,4.8)] fill];
    }
}

static BOOL smBatchActive(int style, const SMReading *r) {
    return (style==SMGraph || style==SMCompact) && r->compiling && r->left>0;
}

static NSSize smPanelSize(int style, const SMReading *r) {
    if(style!=SMGraph && style!=SMCompact) return NSZeroSize;
    BOOL compact=style==SMCompact;
    return NSMakeSize(compact ? 210 : 308, (compact ? 44 : 204)+(smBatchActive(style,r) ? 54 : 0));
}

static unsigned smBatchPercent(float fraction) {
    return (unsigned)fmin(99,fmax(0,round(fraction*100)));
}

@interface ScarlettStatsView : NSView
@property(nonatomic) SMReading reading;
@end

@implementation ScarlettStatsView
- (BOOL)isFlipped { return YES; }
- (NSView *)hitTest:(NSPoint)point { return nil; }
- (BOOL)acceptsFirstResponder { return NO; }
- (void)drawRect:(NSRect)dirty {
    SMReading r=self.reading;
    BOOL compact=smStyle()==SMCompact;
    CGFloat w=NSWidth(self.bounds);
    NSColor *ink=smColor(0xf7f6ff,1), *dim=smColor(0xb4b3cb,1);
    NSColor *amber=smColor(0xffbb76,1), *rose=smColor(0xff4185,1);
    NSColor *wire=smColor(0xc4c0da,.26);
    NSBezierPath *frame=[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(self.bounds,.5,.5) xRadius:6 yRadius:6];
    [smColor(0x07070f,.94) setFill];
    [frame fill];
    [wire setStroke];
    frame.lineWidth=.75;
    [frame stroke];
    [frame addClip];
    NSGradient *tint=[[NSGradient alloc] initWithColors:@[amber,rose,smColor(0x9422e1,1)]];
    [tint drawInRect:NSMakeRect(0,0,w,2) angle:0];
    CGFloat side=compact ? 34 : 46;
    [smLogo() drawInRect:NSMakeRect(7,5,side,side) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver
               fraction:1 respectFlipped:YES hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
    if(smBatchActive(smStyle(),&r)) {
        CGFloat y=NSHeight(self.bounds)-54;
        smRect(11,y,w-22,.5,wire);
        smText(@"PREPARING SHADERS",12,y+6,11.5,amber,NO);
        unsigned percent=smBatchPercent(r.fraction);
        smText([NSString stringWithFormat:@"%u%%",percent],w-12,y+5,13,ink,YES);
        smText(@"Current batch",12,y+23,10.5,dim,NO);
        NSString *count=compact ? [NSString stringWithFormat:@"%llu left",r.left]
                                : [NSString stringWithFormat:@"%llu pipeline%@ left",r.left,r.left==1 ? @"" : @"s"];
        smText(count,w-12,y+22,11,ink,YES);
        smRect(12,y+40,w-24,4,wire);
        if(percent) [tint drawInRect:NSMakeRect(12,y+40,(w-24)*percent/100,4) angle:0];
    }
    if(compact) {
        smText(smValue(r.fps),91,12,17,ink,YES);
        smText(@"FPS",96,18,10,amber,NO);
        smRect(125,11,.5,22,wire);
        smText(smValue(r.ms),179,12,17,ink,YES);
        smText(@"ms",184,18,10,rose,NO);
        return;
    }
    smText(@"BASE RATE",62,10,9.5,amber,NO);
    smText(@"FRAME TIME",153,10,9.5,rose,NO);
    CGFloat a=smText(smValue(r.fps),61,21,22,ink,NO);
    smText(@"FPS",64+a,32,10,dim,NO);
    CGFloat b=smText(smValue(r.ms),152,21,22,ink,NO);
    smText(@"ms",156+b,32,10,dim,NO);
    smRect(144,11,.5,34,wire);
    smRect(231,11,.5,34,wire);
    smRect(252,14,5,5,smColor(0x6ff1c0,1));
    smText(@"METAL",295,10,10.5,ink,YES);
    const char *output=getenv("WINMAC_OUTPUT");
    smText(output ? [NSString stringWithUTF8String:output] : @"AUTO",295,29,10.5,dim,YES);
    smScope(r,amber,rose,dim);
    smRect(11,139,w-22,.5,wire);
    NSString *titles[] = {@"CPU %",@"RAM GiB",@"MTL GiB",@"P95 ms",@"MAX ms"};
    for(int i=0;i<5;i++) {
        double n=((double[]){r.cpu,r.ram,r.metal,r.p95,r.peak})[i];
        CGFloat x=12+59*i;
        if(i) smRect(x-8,146,.5,26,wire);
        smText(titles[i],x,144,9.5,dim,NO);
        NSString *value=i==0 && n>=0 ? [NSString stringWithFormat:@"%.0f",n] : smValue(n);
        smText(value,x,156,14,i>=3 && n>=100 ? rose : ink,NO);
    }
    smRect(11,178,w-22,.5,wire);
    NSString *budget=r.onTime>=0 ? [NSString stringWithFormat:@"%.0f%%",r.onTime] : @"--";
    smText([NSString stringWithFormat:@"P99 %@ ms",smValue(r.p99)],12,185,9.5,dim,NO);
    smText([NSString stringWithFormat:@"%@ ≤33.3ms",budget],108,185,9.5,ink,NO);
    smText([NSString stringWithFormat:@"%u ≥100ms",r.stalls100],296,185,9.5,r.stalls100 ? rose : dim,YES);
}
@end

static ScarlettStatsView *smPanel;
static __weak NSWindow *smWindow;
static _Atomic int smPending;

static NSString *const smGTATitle = @"Grand Theft Auto VI | ScarlettMac";

static NSString *smCaption(NSString *title) {
    const char *game = getenv("SCARLETT_GAME");
    if (game && !strcmp(game,"gtavi")) return smGTATitle;
    if (!title.length || [title hasPrefix:@"WinMac"]) return @"ScarlettMac";
    if ([title hasPrefix:@"Americas"] || [title hasPrefix:@"ScarlettMac  /  Americas"] ||
        [title isEqualToString:@"Grand Theft Auto VI"] || [title isEqualToString:smGTATitle])
        return smGTATitle;
    if ([title hasPrefix:@"ScarlettMac"] || [title hasSuffix:@" running on ScarlettMac"]) return title;
    return [title stringByAppendingString:@" running on ScarlettMac"];
}

static void smGameName(void) {
    CFTypeRef (*current)(void) = dlsym(RTLD_DEFAULT,"_LSGetCurrentApplicationASN");
    OSStatus (*update)(int,CFTypeRef,CFStringRef,CFTypeRef,CFDictionaryRef *) =
        dlsym(RTLD_DEFAULT,"_LSSetApplicationInformationItem");
    CFStringRef *key = dlsym(RTLD_DEFAULT,"_kLSDisplayNameKey");
    CFTypeRef app = current ? current() : NULL;
    if (!app || !update || !key || !*key || update(-2,app,*key,CFSTR("Grand Theft Auto VI"),NULL) != noErr)
        NSProcessInfo.processInfo.processName = @"Grand Theft Auto VI";
}

static NSImage *smGameIcon(NSImage *art) {
    return [NSImage imageWithSize:NSMakeSize(512,512) flipped:NO drawingHandler:^BOOL(NSRect bounds) {
        NSRect tile = NSInsetRect(bounds,50,50);
        [[NSBezierPath bezierPathWithRoundedRect:tile xRadius:96 yRadius:96] addClip];
        [NSColor.blackColor setFill];
        NSRectFill(tile);
        CGFloat scale = 412 / MAX(art.size.width, art.size.height);
        CGFloat w = art.size.width * scale, h = art.size.height * scale;
        [art drawInRect:NSMakeRect(256-w/2,256-h/2,w,h) fromRect:NSZeroRect
              operation:NSCompositingOperationSourceOver fraction:1 respectFlipped:YES
                  hints:@{NSImageHintInterpolation:@(NSImageInterpolationHigh)}];
        return YES;
    }];
}

static void smListenForClose(void) {
    static dispatch_source_t listener;
    const char *path = getenv("SCARLETT_CLOSE_FILE");
    if (listener || !path || path[0] != '/') return;
    int fd = open(path, O_CREAT | O_EXCL | O_EVTONLY, 0600);
    if (fd < 0) return;
    listener = dispatch_source_create(DISPATCH_SOURCE_TYPE_VNODE, fd, DISPATCH_VNODE_WRITE,
                                      dispatch_get_main_queue());
    if (!listener) { close(fd); return; }
    dispatch_source_set_cancel_handler(listener, ^{ close(fd); });
    dispatch_source_set_event_handler(listener, ^{
        dispatch_source_cancel(listener);
        [smWindow performClose:nil];
    });
    dispatch_resume(listener);
}

static void smAttach(NSView *view) {
    NSWindow *win = view.window;
    if (!win) return;
    NSString *caption = smCaption(win.title);
    if (![win.title isEqualToString:caption]) win.title = caption;
    if (win == smWindow) return;
    smWindow = win;
    smListenForClose();
    if ([caption isEqualToString:smGTATitle]) {
        smGameName();
        fprintf(stderr,"ScarlettMac: Grand Theft Auto VI window ready\n");
    }
    NSImage *icon = smGameIcon(smLogo());
    NSApp.applicationIconImage = icon;
    win.miniwindowImage = icon;
    if (win.styleMask & NSWindowStyleMaskTitled) {
        NSTitlebarAccessoryViewController *badge = [NSTitlebarAccessoryViewController new];
        NSImageView *image = [[NSImageView alloc] initWithFrame:NSMakeRect(0,0,28,24)];
        image.image = icon;
        image.imageScaling = NSImageScaleProportionallyUpOrDown;
        badge.view = image;
        badge.layoutAttribute = NSLayoutAttributeRight;
        [win addTitlebarAccessoryViewController:badge];
    }
    fprintf(stderr,"ScarlettMac: window attached, HUD mode %d\n", smStyle());
    if (smStyle()==SMOff || smStyle()==SMOriginal) return;
    [smPanel removeFromSuperview];
    smPanel = [[ScarlettStatsView alloc] initWithFrame:NSZeroRect];
    smPanel.wantsLayer = YES;
    smPanel.layer.zPosition = 100;
    smPanel.hidden = YES;
    [win.contentView addSubview:smPanel positioned:NSWindowAbove relativeTo:nil];
}

static int smCompare(const void *a, const void *b) {
    double x=*(const double *)a, y=*(const double *)b;
    return (x>y)-(x<y);
}

static BOOL smUpdate(SMReading *r, uint64_t now) {
    static uint64_t start, previous, refresh;
    static struct { uint64_t at; double duration; } frames[SMWindow];
    static int head, count;
    if(!start) start=now;
    if(previous && now>previous) {
        double ms=(now-previous)*1e-6;
        frames[head].at=now;
        frames[head].duration=ms;
        head=(head+1)%SMWindow;
        if(count<SMWindow) count++;
    }
    previous=now;
    uint64_t bin=(now-start)/200000000ull;
    if(refresh==bin+1) return NO;
    refresh=bin+1;
    memset(r->rates,0,sizeof(r->rates));
    memset(r->stalls,0,sizeof(r->stalls));
    r->stalls100=0;
    unsigned perBin[SMBins]={0}, good=0;
    double sorted[SMWindow];
    int n=0;
    for(int i=0;i<count;i++) {
        int pos=(head+SMWindow-1-i)%SMWindow;
        uint64_t age=now-frames[pos].at;
        if(age>=8000000000ull) break;
        int bucket=SMBins-1-(int)(age/200000000ull);
        double ms=frames[pos].duration;
        perBin[bucket]++;
        r->rates[bucket]+=ms;
        r->stalls[bucket]=fmax(r->stalls[bucket],ms);
        if(ms<=1000./30) good++;
        if(ms>=100) r->stalls100++;
        sorted[n++]=ms;
    }
    for(int i=0;i<SMBins;i++)
        if(perBin[i]) r->rates[i]=1000.*perBin[i]/r->rates[i];
    count=n;
    qsort(sorted,n,sizeof(*sorted),smCompare);
    r->peak=n ? sorted[n-1] : -1;
    r->p95=n ? sorted[(95*n-1)/100] : -1;
    r->p99=n ? sorted[(99*n-1)/100] : -1;
    r->onTime=n ? 100.*good/n : -1;
    return YES;
}

static void smSample(uint64_t now, double fps, double ms, double cpu, double ram,
                     BOOL compiling, unsigned long long left, float fraction) {
    static SMReading history;
    if(!smUpdate(&history,now)) return;
    history.metal=(double)device.currentAllocatedSize/1073741824.0;
    history.fps=fps; history.ms=ms; history.cpu=cpu; history.ram=ram;
    history.left=left; history.compiling=compiling; history.fraction=fraction;
    if (atomic_exchange(&smPending,1)) return;
    SMReading snapshot=history;
    dispatch_async(dispatch_get_main_queue(), ^{
        @autoreleasepool {
            NSView *parent=smPanel.superview;
            if (parent) {
                NSSize size=smPanelSize(smStyle(),&snapshot);
                CGFloat w=size.width, h=size.height;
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
