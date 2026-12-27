from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest


@unittest.skipUnless(sys.platform == "darwin", "Needs the macOS SDK")
class PanelTests(unittest.TestCase):
    def test_mark_and_timing_window(self):
        root = Path(__file__).resolve().parents[1]
        with TemporaryDirectory() as folder:
            exe = Path(folder) / "panel"
            with (root / "assets/brand/scarlettmac.png").open("rb") as logo:
                (exe.parent / "ScarlettLogo.inc").write_bytes(subprocess.check_output(["/usr/bin/xxd", "-i"], stdin=logo))
            subprocess.run([
                "xcrun", "clang", "-fobjc-arc", "-I", root / "runtime-preview/hud", "-I", folder,
                "-framework", "AppKit", "-framework", "Metal", "-x", "objective-c", "-", "-o", exe
            ], input="""
#import <Metal/Metal.h>
#include <assert.h>
static id<MTLDevice> device;
#import "ScarlettHUD.h"

@interface FakeWindow : NSObject
@property int calls;
@end
@implementation FakeWindow
- (void)performClose:(id)sender {
    assert(NSThread.isMainThread && !sender);
    self.calls++;
}
@end

static void testCloseRequest(void) {
    FakeWindow *window = [FakeWindow new];
    smWindow = (id)window;
    NSString *path = [NSFileManager.defaultManager.currentDirectoryPath stringByAppendingPathComponent:@"close.request"];
    setenv("SCARLETT_CLOSE_FILE", path.fileSystemRepresentation, 1);
    smListenForClose();
    NSRunLoop *loop = NSRunLoop.mainRunLoop;
    [loop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.05]];
    assert(window.calls==0);
    int fd = open(path.fileSystemRepresentation,O_WRONLY);
    assert(fd>=0 && write(fd,"1",1)==1);
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2];
    while (!window.calls && deadline.timeIntervalSinceNow>0)
        [loop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.01]];
    assert(window.calls==1 && write(fd,"1",1)==1);
    close(fd);
    [loop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:.05]];
    assert(window.calls==1);
}

int main(void) {
    @autoreleasepool {
        testCloseRequest();
        assert(smLogo().isValid);
        assert(smGameIcon(smLogo()).isValid);
        NSString *title = @"Grand Theft Auto VI | ScarlettMac";
        assert([smCaption(@"Americas") isEqualToString:title]);
        assert([smCaption(@"Grand Theft Auto VI") isEqualToString:title]);
        assert([smCaption(@"ScarlettMac  /  Americas") isEqualToString:title]);
        assert([smCaption(title) isEqualToString:title]);
        assert([smCaption(@"Demo") isEqualToString:@"Demo running on ScarlettMac"]);
        assert([smCaption(@"") isEqualToString:@"ScarlettMac"]);
        assert([smCaption(@"WinMac v0.1.13") isEqualToString:@"ScarlettMac"]);
        setenv("SCARLETT_GAME","gtavi",1);
        assert([smCaption(@"WinMac v0.1.13") isEqualToString:title]);
        unsetenv("SCARLETT_GAME");
        SMReading r = {0};
        assert(smPanelSize(SMGraph,&r).height==204 && smPanelSize(SMCompact,&r).height==44);
        r.compiling=YES;
        assert(!smBatchActive(SMCompact,&r) && !smBatchActive(SMGraph,&r));
        r.left=1234;
        assert(smBatchActive(SMGraph,&r) && smBatchActive(SMCompact,&r));
        assert(smPanelSize(SMGraph,&r).height==258 && smPanelSize(SMCompact,&r).height==98);
        assert(!smBatchActive(SMOff,&r) && !smBatchActive(SMOriginal,&r));
        assert(smPanelSize(SMOff,&r).height==0 && smPanelSize(SMOriginal,&r).height==0);
        assert(smBatchPercent(0)==0 && smBatchPercent(.327)==33 && smBatchPercent(.999)==99);
        r.left=0;
        assert(smPanelSize(SMGraph,&r).height==204 && smPanelSize(SMCompact,&r).height==44);
        uint64_t t = 1000000000;
        assert(smUpdate(&r,t) && r.p95 < 0 && r.peak < 0 && r.p99 < 0 && r.onTime < 0);
        for (int i=0; i<100; i++) smUpdate(&r,t+=10000000);
        assert(fabs(r.p95-10) < .001);
        for (int i=0; i<4; i++) smUpdate(&r,t+=100000000);
        assert(fabs(r.p95-10) < .001 && fabs(r.peak-100) < .001);
        assert(r.stalls100==4 && r.p99==100 && fabs(r.onTime-10000./104)<.001);
        assert(fabs(r.rates[SMBins-1]-10)<.001 && r.stalls[SMBins-1]==100);
        for (int i=0; i<6; i++) smUpdate(&r,t+=100000000);
        assert(fabs(r.p95-100) < .001);
        for (int i=0; i<450; i++) smUpdate(&r,t+=20000000);
        assert(fabs(r.p95-20) < .001 && fabs(r.peak-20) < .001);
        assert(r.p99==20 && r.stalls100==0 && r.onTime==100);
        for (int i=0;i<SMBins;i++) assert(r.rates[i]==50 && r.stalls[i]==20);
        for (int i=0; i<4096; i++) smUpdate(&r,t+=10000000);
        assert(fabs(r.p95-10) < .001);
        assert(smUpdate(&r,t+=9000000000) && r.peak==9000 && r.rates[0]==0);
        assert(r.p99==9000 && r.stalls100==1 && r.onTime==0);
        for (int i=0;i<SMBins-1;i++) assert(r.rates[i]==0 && r.stalls[i]==0);
    }
}
""", text=True, check=True)
            subprocess.run([exe], cwd=folder, check=True)
