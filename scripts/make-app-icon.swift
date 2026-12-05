// Renders the app icon PNGs from the logo geometry (128-unit grid, see AvaLogo.swift).
// Usage: swift scripts/make-app-icon.swift
import AppKit

let folder = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("Ava/Assets.xcassets/AppIcon.appiconset")

let violet = NSColor(srgbRed: 0x5B / 255, green: 0x3F / 255, blue: 0xD9 / 255, alpha: 1)

/// macOS icon grid: the tile covers 824 of 1024 points, centred.
func render(pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let canvas = CGFloat(pixels)
    let tile = canvas * 824 / 1024
    let origin = (canvas - tile) / 2
    let unit = tile / 128
    // Flipped so the coordinates match the SVG on the design board.
    let point = { (x: CGFloat, y: CGFloat) in NSPoint(x: origin + x * unit, y: canvas - origin - y * unit) }

    violet.setFill()
    NSBezierPath(roundedRect: NSRect(x: origin, y: origin, width: tile, height: tile), xRadius: 30 * unit, yRadius: 30 * unit).fill()

    NSColor.white.setFill()
    NSColor.white.setStroke()
    for centerX in [40.0, 88.0] {
        let center = point(centerX, 50)
        NSBezierPath(ovalIn: NSRect(x: center.x - 12 * unit, y: center.y - 12 * unit, width: 24 * unit, height: 24 * unit)).fill()
    }
    let smile = NSBezierPath()
    smile.move(to: point(46, 74))
    smile.line(to: point(82, 74))
    smile.line(to: point(64, 102))
    smile.close()
    smile.lineWidth = 8 * unit
    smile.lineJoinStyle = .round
    smile.fill()
    smile.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

var images: [String] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try render(pixels: size * scale).write(to: folder.appendingPathComponent(name))
        images.append(#"    { "filename" : "\#(name)", "idiom" : "mac", "scale" : "\#(scale)x", "size" : "\#(size)x\#(size)" }"#)
    }
}
let contents = """
{
  "images" : [
\(images.joined(separator: ",\n"))
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}

"""
try contents.write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
print("Wrote \(images.count) icons to \(folder.path)")
