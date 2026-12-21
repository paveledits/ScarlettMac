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

int main(void) {
    @autoreleasepool {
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
        uint64_t t = 1000000000;
        assert(smUpdate(&r,t,30) && r.p95 < 0 && r.peak < 0);
        for (int i=0; i<100; i++) smUpdate(&r,t+=10000000,100);
        assert(fabs(r.p95-10) < .001);
        for (int i=0; i<4; i++) smUpdate(&r,t+=100000000,10);
        assert(fabs(r.p95-10) < .001 && fabs(r.peak-100) < .001);
        for (int i=0; i<6; i++) smUpdate(&r,t+=100000000,10);
        assert(fabs(r.p95-100) < .001);
        for (int i=0; i<450; i++) smUpdate(&r,t+=20000000,50);
        assert(fabs(r.p95-20) < .001 && fabs(r.peak-20) < .001);
        for (int i=0; i<4096; i++) smUpdate(&r,t+=10000000,100);
        assert(fabs(r.p95-10) < .001);
        assert(smUpdate(&r,t+=9000000000,1) && r.peak==9000 && r.rates[0]==0);
    }
}
""", text=True, check=True)
            subprocess.run([exe], cwd=folder, check=True)
