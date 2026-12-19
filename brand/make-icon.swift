// Draws brand/app-icon-1024.png: a closed MacBook, white on amber.
// Run: swift brand/make-icon.swift, then brand/make-icns.sh
import AppKit

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext
let rgb = CGColorSpaceCreateDeviceRGB()
func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}
/// A polygon with rounded corners, moved down by `drop`.
func rounded(_ points: [CGPoint], radius: CGFloat, drop: CGFloat = 0) -> CGPath {
    let p = points.map { CGPoint(x: $0.x, y: $0.y - drop) }
    let path = CGMutablePath()
    path.move(to: CGPoint(x: (p[p.count - 1].x + p[0].x) / 2, y: (p[p.count - 1].y + p[0].y) / 2))
    for i in p.indices { path.addArc(tangent1End: p[i], tangent2End: p[(i + 1) % p.count], radius: radius) }
    path.closeSubpath()
    return path
}

// Plate: the macOS rounded square, amber.
ctx.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil))
ctx.clip()
ctx.drawLinearGradient(
    CGGradient(colorsSpace: rgb, colors: [color(0xFFC24F), color(0xFF7A1A)] as CFArray, locations: [0, 1])!,
    start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

// The closed MacBook from above and in front: lid, a gap, the base, the thumb scoop.
let lid = [CGPoint(x: 252, y: 672), CGPoint(x: 772, y: 672), CGPoint(x: 852, y: 424), CGPoint(x: 172, y: 424)]
let scoop = CGPath(roundedRect: CGRect(x: 446, y: 396, width: 132, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil)
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 36, color: color(0x8A3A00, 0.35))
ctx.beginTransparencyLayer(auxiliaryInfo: nil)
ctx.setFillColor(color(0xFFFFFF))
ctx.addPath(rounded(lid, radius: 46, drop: 52))
ctx.fillPath()
ctx.setBlendMode(.clear)
ctx.addPath(rounded(lid, radius: 46, drop: 18))
ctx.fillPath()
ctx.addPath(scoop)
ctx.fillPath()
ctx.setBlendMode(.normal)
ctx.addPath(rounded(lid, radius: 46))
ctx.fillPath()
ctx.endTransparencyLayer()

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "brand/app-icon-1024.png")
try! rep.representation(using: .png, properties: [:])!.write(to: out)
print("Wrote \(out.path)")
