// One raccoon: its shape, its fur, and how well it matches the wall.
import AppKit

// MARK: raccoon
let poses: [CGPath] = {
    let P = { (x: CGFloat, y: CGFloat) in CGPoint(x: x, y: y) }
    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2), transform: nil) }
    func limb(_ a: CGPoint, _ b: CGPoint, _ w: CGFloat, bend: CGPoint? = nil) -> CGPath {
        let p = CGMutablePath(); p.move(to: a); p.addQuadCurve(to: b, control: bend ?? P((a.x + b.x) / 2, (a.y + b.y) / 2))
        return p.copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 1)
    }
    let head = [oval(-19, -48, 9, 10), oval(19, -48, 9, 10), oval(0, -32, 28, 20)]
    let sets: [[CGPath]] = [
        [oval(0, 12, 25, 33), limb(P(-14, -4), P(-54, -18), 16), limb(P(14, -4), P(54, -18), 16), limb(P(-13, 34), P(-32, 49), 17), limb(P(13, 34), P(32, 49), 17), limb(P(16, 26), P(68, 14), 18, bend: P(52, 44))],
        [oval(0, 12, 42, 34), limb(P(30, 26), P(64, -14), 20, bend: P(74, 34))],
        [oval(0, 14, 17, 36), limb(P(-8, 34), P(-10, 50), 14), limb(P(8, 34), P(10, 50), 14), limb(P(10, 30), P(32, -2), 15, bend: P(34, 34))]]
    return sets.map { ($0 + head).reduce(CGMutablePath() as CGPath) { $0.union($1) } }
}()
final class Coon {
    var pos: CGPoint, rot: CGFloat = 0, pose = 0, found = false, phase = Double.random(in: 0...7)
    var paint = Bitmap(MW, MH), undo: [CGImage] = []
    init(_ p: CGPoint) { // plain fur, until you paint over it
        pos = p; fill(RGB(0.71, 0.68, 0.65)); let c = paint.ctx, dark = col(0x3a3336); c.saveGState(); c.translateBy(x: MW / 2, y: MH / 2)
        dot(c, 0, 16, 15, 22, col(0xd9d0c4)); for x in [40, 54, 68] as [CGFloat] { box(c, x, 0, 7, 60, dark); box(c, x, -16, 7, 18, dark) }
        for m in [-1, 1] as [CGFloat] { dot(c, 56 * m, -18, 9, 10, dark); dot(c, 34 * m, 51, 10, 9, dark); dot(c, 12 * m, -33, 13, 8, dark) }
        dot(c, 0, -22, 10, 7, col(0xeee6da)); c.restoreGState()
    }
    func fill(_ c: RGB) { box(paint.ctx, 0, 0, MW, MH, cg(c)) }
    func toLocal(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x - pos.x, y: p.y - pos.y).applying(CGAffineTransform(rotationAngle: -rot)) }
    func toRoom(_ p: CGPoint) -> CGPoint { let q = p.applying(CGAffineTransform(rotationAngle: rot)); return CGPoint(x: q.x + pos.x, y: q.y + pos.y) }
    func hit(_ p: CGPoint, slack: CGFloat = 0) -> Bool {
        let l = toLocal(p); return poses[pose].contains(l) || slack > 0 && poses[pose].copy(strokingWithWidth: slack * 2, lineCap: .round, lineJoin: .round, miterLimit: 1).contains(l)
    }
    func snap() { undo.append(paint.image); if undo.count > 30 { undo.removeFirst() } }
    func revert() { if let i = undo.popLast() { blit(i, CGRect(x: 0, y: 0, width: MW, height: MH), paint.ctx) } }
    func stroke(_ a: CGPoint, _ b: CGPoint, _ size: CGFloat, _ c: RGB) {
        let g = paint.ctx, p = toLocal(a), q = toLocal(b); g.setStrokeColor(cg(c)); g.setLineWidth(size); g.setLineCap(.round)
        g.move(to: CGPoint(x: p.x + MW / 2, y: p.y + MH / 2)); g.addLine(to: CGPoint(x: q.x + MW / 2 + 0.01, y: q.y + MH / 2)); g.strokePath()
    }
    /// The house's raccoons copy the wall behind them, a bit off. Smaller error is harder to spot.
    func autopaint(_ room: Bitmap, error e: CGFloat) {
        let g = paint.ctx, a = CGFloat.random(in: 0...(2 * .pi)); g.saveGState(); g.translateBy(x: MW / 2, y: MH / 2); g.rotate(by: -rot)
        g.translateBy(x: -pos.x + cos(a) * e * 40, y: -pos.y + sin(a) * e * 40); blit(room.image, CGRect(x: 0, y: 0, width: W, height: H), g); g.restoreGState()
        box(g, 0, 0, MW, MH, col([0xf0e0c0, 0x201510, 0x8a5a3a].randomElement()!, e * 0.4))
    }
    /// 0 is a perfect match with the wall behind, 1 is black on white.
    func contrast(_ room: Bitmap) -> Double {
        var sum = 0.0, n = 0.0
        for y in stride(from: -MH / 2, to: MH / 2, by: 3) { for x in stride(from: -MW / 2, to: MW / 2, by: 3) where poses[pose].contains(CGPoint(x: x, y: y)) {
            let d = paint.at(CGPoint(x: x + MW / 2, y: y + MH / 2)) - room.at(toRoom(CGPoint(x: x, y: y))); sum += ((d * d).sum() / 3).squareRoot(); n += 1 } }
        return sum / n
    }
    func draw(_ c: CGContext, _ t: Double, lively: Bool) {
        let k = (t + phase).truncatingRemainder(dividingBy: 7), tw = lively && k < 0.4 ? CGFloat(sin(k * 48)) * 0.1 : 0
        c.saveGState(); c.translateBy(x: pos.x, y: pos.y); c.rotate(by: rot + tw)
        c.saveGState(); c.setShadow(offset: CGSize(width: 1, height: -2), blur: 5, color: col(0, 0.45)); c.setFillColor(col(0x555555)); c.addPath(poses[pose]); c.fillPath(); c.restoreGState()
        c.saveGState(); c.addPath(poses[pose]); c.clip(); blit(paint.image, CGRect(x: -MW / 2, y: -MH / 2, width: MW, height: MH), c); c.restoreGState()
        c.setStrokeColor(col(0x1a1210, 0.25)); c.setLineWidth(1.2); c.strokeEllipse(in: CGRect(x: -28, y: -52, width: 56, height: 40))
        for m in [-1, 1] as [CGFloat] { c.strokeEllipse(in: CGRect(x: 19 * m - 4, y: -53, width: 8, height: 8)); dot(c, 11 * m, -34, 3.4, 3.8, col(0x140d0b)); dot(c, 11 * m + 1, -35.4, 1.1, 1.1, col(0xffffff, 0.9)) }
        dot(c, 0, -25, 3.6, 2.5, col(0x140d0b))
        if found { c.setStrokeColor(col(0xffd36b)); c.setLineWidth(4); c.strokeEllipse(in: CGRect(x: -74, y: -62, width: 148, height: 124)) }
        c.restoreGState()
    }
}
