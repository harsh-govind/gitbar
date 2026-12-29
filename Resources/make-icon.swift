import AppKit

let out = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)

func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform()
    t.scale(by: CGFloat(px) / 1024)
    t.concat()
    let tile = NSBezierPath(
        roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
        xRadius: 186,
        yRadius: 186
    )
    NSGradient(starting: NSColor(white: 0.26, alpha: 1), ending: NSColor(white: 0.09, alpha: 1))!
        .draw(in: tile, angle: -90)

    let line = NSBezierPath()
    line.lineWidth = 52
    line.lineCapStyle = .round
    line.move(to: NSPoint(x: 400, y: 330))
    line.line(to: NSPoint(x: 400, y: 694))
    line.move(to: NSPoint(x: 400, y: 400))
    line.curve(
        to: NSPoint(x: 640, y: 610),
        controlPoint1: NSPoint(x: 400, y: 520),
        controlPoint2: NSPoint(x: 640, y: 480)
    )
    NSColor.white.setStroke()
    line.stroke()
    func dot(_ x: CGFloat, _ y: CGFloat, _ c: NSColor) {
        c.setFill()
        NSBezierPath(ovalIn: NSRect(x: x - 72, y: y - 72, width: 144, height: 144)).fill()
    }
    dot(400, 312, .white)
    dot(400, 712, .white)
    dot(640, 650, NSColor(srgbRed: 0.25, green: 0.56, blue: 1, alpha: 1))
    return rep.representation(using: .png, properties: [:])!
}
for s in [16, 32, 128, 256, 512] {
    try draw(s).write(to: URL(fileURLWithPath: "\(out)/icon_\(s)x\(s).png"))
    try draw(s * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(s)x\(s)@2x.png"))
}
