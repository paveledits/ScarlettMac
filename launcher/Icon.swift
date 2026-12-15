import AppKit

let target = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = ctx
        ctx.cgContext.scaleBy(x: Double(px) / 1024, y: Double(px) / 1024)
        let plate = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 192, yRadius: 192)
        NSGradient(starting: NSColor(srgbRed: 0.14, green: 0.17, blue: 0.28, alpha: 1), ending: NSColor(srgbRed: 0.03, green: 0.05, blue: 0.10, alpha: 1))!.draw(in: plate, angle: -90)
        let mark = NSBezierPath()
        for x in [215.0, 440.0] {
            mark.move(to: CGPoint(x: x, y: 245))
            mark.line(to: CGPoint(x: x + 200, y: 779))
            mark.line(to: CGPoint(x: x + 369, y: 779))
            mark.line(to: CGPoint(x: x + 169, y: 245))
            mark.close()
        }
        NSGradient(starting: NSColor(srgbRed: 1, green: 0.51, blue: 0.32, alpha: 1), ending: NSColor(srgbRed: 1, green: 0.19, blue: 0.47, alpha: 1))!.draw(in: mark, angle: -60)
        ctx.flushGraphics()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: target.appendingPathComponent(name))
    }
}
