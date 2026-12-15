import AppKit

let target = URL(fileURLWithPath: CommandLine.arguments[1])
let logo = NSImage(contentsOfFile: CommandLine.arguments[2])!
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = ctx
        ctx.cgContext.scaleBy(x: Double(px) / 1024, y: Double(px) / 1024)
        let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
        NSBezierPath(roundedRect: rect, xRadius: 192, yRadius: 192).addClip()
        ctx.imageInterpolation = .high
        logo.draw(in: rect)
        ctx.flushGraphics()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: target.appendingPathComponent(name))
    }
}
