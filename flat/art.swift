// Bitmaps, colours and the three painted rooms.
import AppKit

let W: CGFloat = 1200, H: CGFloat = 720, BAR: CGFloat = 80, S: CGFloat = 2, MW: CGFloat = 160, MH: CGFloat = 120
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
typealias RGB = SIMD3<Double>
func col(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: rgb, components: [CGFloat(hex >> 16 & 255) / 255, CGFloat(hex >> 8 & 255) / 255, CGFloat(hex & 255) / 255, a])!
}
func cg(_ c: RGB) -> CGColor { CGColor(colorSpace: rgb, components: [c.x, c.y, c.z, 1])! }
struct Seeded: RandomNumberGenerator {
    var s: UInt64
    mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
}

/// A bitmap whose logical coordinates run top-left down, S pixels to the point.
final class Bitmap {
    let ctx: CGContext, w: Int, h: Int
    init(_ lw: CGFloat, _ lh: CGFloat) {
        w = Int(lw * S); h = Int(lh * S)
        ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: S, y: -S); ctx.translateBy(x: 0, y: -lh)
    }
    var image: CGImage { ctx.makeImage()! }
    func at(_ p: CGPoint) -> RGB {
        let x = min(max(Int(p.x * S), 0), w - 1), y = min(max(Int(p.y * S), 0), h - 1)
        let d = ctx.data!.assumingMemoryBound(to: UInt8.self) + (y * w + x) * 4
        return RGB(Double(d[0]), Double(d[1]), Double(d[2])) / 255
    }
}
func blit(_ i: CGImage, _ r: CGRect, _ c: CGContext) {
    c.saveGState(); c.translateBy(x: r.minX, y: r.maxY); c.scaleBy(x: 1, y: -1)
    c.draw(i, in: CGRect(origin: .zero, size: r.size)); c.restoreGState()
}
func box(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ f: CGColor, _ r: CGFloat = 0) {
    c.setFillColor(f); let q = CGRect(x: x, y: y, width: w, height: h)
    c.addPath(CGPath(roundedRect: q, cornerWidth: min(r, w / 2, h / 2), cornerHeight: min(r, w / 2, h / 2), transform: nil)); c.fillPath()
}
func dot(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ f: CGColor) {
    c.setFillColor(f); c.fillEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
}

// MARK: rooms
let roomNames = ["The parlour", "The library", "The kitchen"]
func makeRoom(_ kind: Int, _ seed: UInt64) -> Bitmap {
    let b = Bitmap(W, H), c = b.ctx; var g = Seeded(s: seed)
    func r(_ a: CGFloat, _ z: CGFloat) -> CGFloat { .random(in: a...z, using: &g) }
    switch kind {
    case 0:
        box(c, 0, 0, W, H, col(0x274b4a))
        for i in 0..<15 { box(c, CGFloat(i) * 80, 0, 40, H, col(0x2f5a55)) }
        for i in 0..<16 { for j in 0..<8 {
            let x = CGFloat(i) * 80 + 20, y = CGFloat(j) * 76 + (i % 2 == 0 ? 20 : 58)
            for k in -1...1 { c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: CGFloat(k) * 0.8); dot(c, 0, -13, 5, 13, col(k == 0 ? 0xd08a4e : 0x7fa07a)); c.restoreGState() }
            dot(c, x, y + 3, 4, 4, col(0xe8c77d)) } }
        box(c, 0, 560, W, 160, col(0x5b3425)); box(c, 0, 552, W, 14, col(0x8a5638))
        for i in 0..<8 { box(c, CGFloat(i) * 150 + 18, 590, 114, 100, col(0x6d4230), 4); box(c, CGFloat(i) * 150 + 28, 600, 94, 80, col(0x54301f), 3) }
        for (x, y, w, h) in [(150, 110, 220, 160), (520, 70, 150, 210), (850, 150, 240, 170)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            box(c, x - 14, y - 14, w + 28, h + 28, col(0xb98a45), 4); box(c, x, y, w, h, col(0x8fb0b0))
            c.saveGState(); c.clip(to: CGRect(x: x, y: y, width: w, height: h))
            dot(c, x + w * r(0.2, 0.8), y + h * 0.35, 20, 20, col(0xf0d9a0))
            for k in 0..<4 { dot(c, x + r(0, w), y + h * (0.75 + CGFloat(k) * 0.1), w * r(0.35, 0.6), h * 0.22, col([0x6f8f86, 0x4f7468, 0x8c7a4c, 0x3c5a4a][k])) }
            c.restoreGState() }
    case 1:
        box(c, 0, 0, W, H, col(0x2b1b14)); let cs = [0x7c2f2b, 0x2f4a5c, 0x8a6a2f, 0x3f5a3c, 0x5a3550, 0xa5774a, 0x24383a, 0x93503a]
        for row in 0..<5 {
            let base = CGFloat(row + 1) * 144 - 16; var x: CGFloat = 12
            while x < W - 40 {
                if r(0, 1) < 0.06 { x += r(20, 50); continue }
                let w = r(16, 40), h = r(84, 120), f = cs.randomElement(using: &g)!
                box(c, x, base - h, w, h, col(f), 3); box(c, x, base - h, 3, h, col(0xffffff, 0.12)); box(c, x + w - 4, base - h, 4, h, col(0, 0.25))
                box(c, x, base - h + 12, w, 4, col(0xd9b36a, 0.8)); box(c, x, base - 20, w, 4, col(0xd9b36a, 0.8))
                if w > 26 { box(c, x + 7, base - h + 26, w - 14, 28, col(0xe3cfa0, 0.75), 2) }
                x += w + 1 }
            box(c, 0, base, W, 16, col(0x6a4228)); box(c, 0, base, W, 4, col(0x94633f)) }
        for i in 0..<3 { box(c, CGFloat(i) * 592 , 0, 16, H, col(0x7a4d30)) }
    default:
        box(c, 0, 0, W, H, col(0x9a8a6a)); let cs = [0x3d7f86, 0xc9963f, 0x4f938f, 0xb5613f, 0x2f666f]
        for i in 0..<20 { for j in 0..<12 {
            let x = CGFloat(i) * 60, y = CGFloat(j) * 60, f = cs[(i * 2 + j * 3 + Int(r(0, 1.3))) % 5]
            box(c, x + 2, y + 2, 56, 56, col(f), 4)
            c.setStrokeColor(col(0xf0dfb4, 0.55)); c.setLineWidth(4); let q = (i + j) % 2 == 0
            c.addArc(center: CGPoint(x: q ? x + 2 : x + 58, y: y + 2), radius: 34, startAngle: q ? 0 : .pi / 2, endAngle: q ? .pi / 2 : .pi, clockwise: false); c.strokePath() } }
        for y in [250, 520] as [CGFloat] {
            box(c, 60, y, W - 120, 18, col(0x8b5a35)); box(c, 60, y + 18, W - 120, 6, col(0, 0.3)); var x: CGFloat = 90
            while x < W - 160 {
                let w = r(50, 84), h = r(60, 110), f = [0x8c3b2a, 0xd8b25a, 0x5c7a45, 0x6b4a6a, 0x40606e].randomElement(using: &g)!
                box(c, x, y - h, w, h, col(f), 14); box(c, x + 6, y - h - 10, w - 12, 14, col(0x5a3a24), 4); box(c, x + 8, y - h * 0.65, w - 16, h * 0.35, col(0xe6d3a3), 3); box(c, x + 6, y - h + 8, 5, h - 22, col(0xffffff, 0.22), 3)
                x += w + r(12, 60) } }
    }
    return b
}
