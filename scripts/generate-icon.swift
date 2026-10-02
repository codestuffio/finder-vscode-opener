// Original artwork for Finder Opener. Run with a destination PNG path.
// Example: swift scripts/generate-icon.swift /tmp/FinderOpener.png
import AppKit

guard CommandLine.arguments.count == 2 else {
    fatalError("Pass a destination PNG path")
}
let size = 1024
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
    isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Cannot create icon canvas")
}
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
NSColor(calibratedRed: 0.12, green: 0.15, blue: 0.20, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 64, y: 64, width: 896, height: 896),
             xRadius: 190, yRadius: 190).fill()

NSColor(calibratedRed: 0.97, green: 0.67, blue: 0.27, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 200, y: 600, width: 300, height: 150),
             xRadius: 32, yRadius: 32).fill()
NSBezierPath(roundedRect: NSRect(x: 200, y: 260, width: 624, height: 400),
             xRadius: 44, yRadius: 44).fill()

NSColor(calibratedRed: 0.12, green: 0.15, blue: 0.20, alpha: 1).setStroke()
let brackets = NSBezierPath()
brackets.lineWidth = 40
brackets.lineJoinStyle = .round
brackets.lineCapStyle = .round
brackets.move(to: NSPoint(x: 420, y: 550))
brackets.line(to: NSPoint(x: 330, y: 460))
brackets.line(to: NSPoint(x: 420, y: 370))
brackets.move(to: NSPoint(x: 604, y: 550))
brackets.line(to: NSPoint(x: 694, y: 460))
brackets.line(to: NSPoint(x: 604, y: 370))
brackets.stroke()
NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Cannot encode PNG")
}
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
