// Drawing the board and the five minigames.
import AppKit

extension Party {
    // MARK: drawing
    func rect(_ i: Int) -> CGRect { let (x, y) = i < 7 ? (i, 0) : i < 9 ? (6, i - 6) : i < 16 ? (15 - i, 3) : (0, 18 - i); return CGRect(x: 75 + CGFloat(x) * 150, y: 60 + CGFloat(y) * 150, width: 150, height: 150) }
    func spot(_ p: Raccoon) -> CGPoint { let r = rect(p.room), i = all.firstIndex { $0 === p } ?? 0; return CGPoint(x: r.minX + 30 + CGFloat(i % 4) * 30, y: r.minY + 62 + CGFloat(i / 4) * 40) }
    func seatRect(_ i: Int) -> CGRect { CGRect(x: 110 + CGFloat(i % 4) * 250, y: 220 + CGFloat(i / 4) * 230, width: 230, height: 210) }
    func rac(_ c: CGContext, _ m: Coon, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, turn: CGFloat = 0, pose: Int = 0) { c.saveGState(); c.translateBy(x: x, y: y); c.scaleBy(x: k, y: k); m.rot = turn; m.pose = pose; m.draw(c, 3 - m.phase, lively: false); c.restoreGState() }
    func face(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ k: CGFloat, awake: Bool) {
        c.saveGState(); c.translateBy(x: x, y: y); c.scaleBy(x: k, y: k); dot(c, 0, 62, 62, 34, col(0x6b2f3a)); dot(c, 0, 8, 38, 42, col(0xc98f6b))
        for m in [-1, 1] as [CGFloat] { if awake { dot(c, 15 * m, 4, 10, 11, col(0xffffff)); dot(c, 13 * m, 5, 4, 5, col(0x20160c)) } else { box(c, 15 * m - 9, 5, 18, 3, col(0x20160c), 1) } }
        dot(c, 0, 18, 7, 6, col(0xb0745a)); box(c, -11, 32, 22, 4, col(0x20160c), 2); c.setFillColor(col(0x8c9bb0)); c.move(to: CGPoint(x: -42, y: -12)); c.addQuadCurve(to: CGPoint(x: -70, y: 8), control: CGPoint(x: -52, y: -82)); c.addQuadCurve(to: CGPoint(x: 42, y: -12), control: CGPoint(x: 40, y: -110)); c.fillPath()
        box(c, -46, -20, 92, 15, col(0xd8dde6), 7); dot(c, -70, 12, 10, 10, col(0xd8dde6)); c.restoreGState()
    }
    func icon(_ c: CGContext, _ k: Kind, _ x: CGFloat, _ y: CGFloat) {
        switch k {
        case .snack: dot(c, x, y, 13, 13, col(0xd9a05b)); for (a, b) in [(-5, -3), (4, -5), (2, 5)] as [(CGFloat, CGFloat)] { dot(c, x + a, y + b, 2.6, 2.6, col(0x4a2a1a)) }
        case .feast: for a in [-9, 9] as [CGFloat] { icon(c, .snack, x + a, y + 3) }; icon(c, .snack, x, y - 8)
        case .item: box(c, x - 13, y - 10, 26, 23, col(0x9a5bb5), 3); box(c, x - 3, y - 10, 6, 23, col(0xffd36b)); box(c, x - 13, y - 1, 26, 5, col(0xffd36b))
        case .trap: box(c, x - 16, y - 8, 32, 17, col(0xc9a06a), 2); c.setStrokeColor(col(0xb03a2e)); c.setLineWidth(3); c.stroke(CGRect(x: x - 10, y: y - 5, width: 14, height: 11))
        case .plain: break }
    }
    func draw(_ c: CGContext) {
        box(c, 0, 0, W, H + BAR, ink); let foot = H + 40
        switch stage {
        case .setup:
            g.text("Who's coming?", 600, 80, 60, cream, serif: true); g.text("Press your key to join, or click a seat to switch between player, bot and empty.", 600, 146, 19, cream)
            for i in 0..<8 { let r = seatRect(i), on = seats[i] > 0; box(c, r.minX, r.minY, r.width, r.height, on ? col(seatTints[i], 0.28) : col(0x2a2430), 18)
                if on { rac(c, coats[i], r.midX, r.minY + 78, 1) }; g.text(on ? seatNames[i] : "Empty", r.midX, r.maxY - 56, 22, on ? cream : col(0xf3e4c4, 0.5)); g.text(seats[i] == 2 ? "Bot" : "Key  \(seatKeys[i].uppercased())", r.midX, r.maxY - 26, 17, seats[i] == 1 ? amber : col(0xf3e4c4, 0.6)) }
            g.text(msg, 110, foot, 17, amber, 0)
        case .turn, .move, .event, .stroll: board(c)
        case .intro:
            backdrop(c, 0.72); g.text(games[mg].name, 600, 170, 84, cream, serif: true); g.text(games[mg].how, 600, 262, 23, cream); row(c, 450, 1.0); g.text("Starting in \(max(1, Int(6.99 - s)))", 600, foot, 20, cream)
        case .play: stagePlay(c); g.text(games[mg].how, 600, foot, 20, cream)
        case .score:
            backdrop(c, 0.8); g.text(games[mg].name, 600, 70, 48, cream, serif: true)
            for (i, p) in all.sorted(by: { $0.score > $1.score }).enumerated() { let y = 150 + CGFloat(i) * 68; box(c, 300, y - 29, 600, 58, col(seatTints[p.seat], 0.3), 14); rac(c, p.coat, 350, y, 0.42); g.text(p.name, 410, y, 23, cream, 0); g.text(result(p), 640, y, 19, cream); g.text("+\(p.prize)", 870, y, 26, amber, 1) }
        case .over:
            backdrop(c, 0.75); let w = all[0]; g.text("\(w.name) wins", 600, 70, 64, cream, serif: true); rac(c, w.coat, 330, 370, 2.6, turn: CGFloat(sin(g.clock * 4)) * 0.12)
            for (i, p) in all.enumerated() { let y = 160 + CGFloat(i) * 66; box(c, 610, y - 28, 480, 56, col(seatTints[p.seat], 0.3), 14); g.text("\(i + 1)   \(p.name)", 635, y, 22, cream, 0); g.text("\(p.stash) stash\(p.stash == 1 ? "" : "es"), \(p.snacks) snacks", 1065, y, 19, cream, 1) } }
    }
    func result(_ p: Raccoon) -> String { switch mg { case 0: return p.done ? String(format: "%.1f s", 100 - p.score) : "\(Int(p.x * 100))% there"; case 1: return p.out ? "Caught in the door" : "\(Int(p.score)) bites"; case 2: return String(format: "%.1f s", p.score); case 3: return "\(Int(p.score * 100))% match"; default: return p.done ? "Open!" : "\(Int(p.x / 30 * 100))% open" } }
    func backdrop(_ c: CGContext, _ dark: CGFloat) { c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: W, height: H)); blit(g.roomImage, CGRect(x: 0, y: 0, width: W, height: H), c); c.restoreGState(); box(c, 0, 0, W, H, col(0x17131a, dark)) }
    func tag(_ c: CGContext, _ p: Raccoon, _ x: CGFloat, _ y: CGFloat) { let w: CGFloat = p.human ? 34 : 44; box(c, x - w / 2, y - 14, w, 28, p.human ? amber : col(0x3a3140), 8); g.text(p.human ? seatKeys[p.seat].uppercased() : "bot", x, y, p.human ? 19 : 14, p.human ? ink : cream) }
    func row(_ c: CGContext, _ y: CGFloat, _ k: CGFloat) { for (i, p) in all.enumerated() { let x = CGFloat(laneX(i)); rac(c, p.coat, x, y, k * (all.count > 6 ? 0.72 : 0.85)); tag(c, p, x, y + 76); g.text(p.name, x, y + 108, 17, cream) } }
    func board(_ c: CGContext) {
        for i in house.indices { let r = rect(i), h = house[i]; box(c, r.minX + 3, r.minY + 3, 144, 144, col(h.tint), 10); box(c, r.minX + 14, r.minY + 34, 122, 78, col(0, 0.16), 10); g.text(h.name, r.midX, r.minY + 19, 14, cream); icon(c, h.kind, r.midX, r.maxY - 20)
            if i == window { c.setStrokeColor(amber); c.setLineWidth(5); c.addPath(CGPath(roundedRect: r.insetBy(dx: 4, dy: 4), cornerWidth: 10, cornerHeight: 10, transform: nil)); c.strokePath(); box(c, r.minX + 8, r.maxY - 38, 34, 30, amber, 3); box(c, r.minX + 11, r.maxY - 35, 28, 24, col(0x27406b)); box(c, r.minX + 24, r.maxY - 35, 2, 24, amber); dot(c, r.minX + 33, r.maxY - 29, 3, 3, cream) }
            if i == owner { dot(c, r.midX, r.midY + 4, 66, 58, col(0xffd890, 0.45)); face(c, r.maxX - 32, r.maxY - 42, 0.5, awake: true) } }
        for p in all where p !== now { rac(c, p.coat, p.show.x, p.show.y, 0.36) }; rac(c, now.coat, now.show.x, now.show.y - (stage == .move ? CGFloat(abs(sin(s * 13))) * 12 : 0), 0.5)
        box(c, 240, 222, 720, 276, col(0x241e29), 20); g.text("Round \(round) of \(rounds)", 270, 250, 17, amber, 0); g.text("\(windowPrice) snacks at the open window = 1 stash. First to 3.", 930, 250, 16, cream, 1)
        for (i, p) in all.enumerated() { let x = 262 + CGFloat(i / 4) * 340, y = 292 + CGFloat(i % 4) * 36, me = p === now && stage != .stroll; box(c, x, y - 16, 330, 32, col(seatTints[p.seat], me ? 0.75 : 0.25), 9); g.text(p.name + (p.mitt ? " (mitt)" : ""), x + 12, y, 17, cream, 0); if let t = p.item { g.text(t.name, x + 185, y, 13, cream) }; g.text("\(p.snacks) snacks", x + 285, y, 14, cream, 1); g.text("\(p.stash)", x + 316, y, 20, amber, 1) }
        g.text(msg, 600, 468, msg.count > 62 ? 15 : 20, cream)
        if stage == .turn || stage == .move { let d = stage == .turn ? 1 + Int(s * 14) % 6 : dice, x: CGFloat = all.count > 4 ? 906 : 780, y: CGFloat = all.count > 4 ? 444 : 350, k: CGFloat = all.count > 4 ? 40 : 96; box(c, x - k / 2, y - k / 2, k, k, cream, k / 5); g.text("\(d)", x, y, k * 0.62, ink, serif: true) }
        let p = now; if stage == .turn { g.text(p.human ? "\(p.name): tap \(seatKeys[p.seat].uppercased()) to scurry" + (p.item.map { ", hold it to use the \($0.name)" } ?? "") : "\(p.name) is thinking", 40, H + 40, 20, cream, 0) }
    }
    func stagePlay(_ c: CGContext) {
        let n = CGFloat(all.count)
        switch mg {
        case 0:
            backdrop(c, lit ? 0.15 : 0.7); let h = min(90, 640 / n), top = 380 - h * n / 2, creak = !lit && flip - t < warn
            box(c, 1010, 60, 150, 640, col(0xdfe6e4), 14); box(c, 1010, 270, 150, 5, col(0x9aa6a6)); box(c, 1024, 150, 9, 90, col(0x8a9696), 4); box(c, 1024, 310, 9, 130, col(0x8a9696), 4)
            for (i, p) in all.enumerated() { let y = top + h * (CGFloat(i) + 0.5); box(c, 60, y - h / 2 + 3, 940, h - 6, col(seatTints[p.seat], 0.28), 12); tag(c, p, 90, y); rac(c, p.coat, 160 + CGFloat(min(1, p.x)) * 800, y, h / 130, turn: p.held ? CGFloat(sin(t * 22)) * 0.12 : 0) }
            face(c, 1085, 170, 1, awake: lit); box(c, 490, 8, 220, 50, col(0x17131a, 0.9), 25); g.text(lit ? "Freeze!" : creak ? "Creak..." : "Shh. Go.", 600, 33, 32, lit ? col(0xff8a70) : creak ? amber : cream, serif: true)
        case 1:
            backdrop(c, 0.6); let open = t < shut, w = CGFloat(sin(t * 9) * (sin(t * 1.7) > 0.4 ? 9 : 1)); box(c, 480, 40, 240, 350, col(0xdfe6e4), 14)
            if open { box(c, 496, 56, 208, 318, col(0xfff3cf), 8); for i in 0..<3 { box(c, 496, 150 + CGFloat(i) * 84, 208, 5, col(0xb8c4c2)); for j in 0..<4 { dot(c, 525 + CGFloat(j) * 50, 132 + CGFloat(i) * 84, 17, 17, col([0xe2604a, 0x5fb36a, 0xf0b429, 0xc06bd6][(i + j) % 4])) } }; box(c, 724, 40, 100 + w, 350, col(0xc9d3d1), 14) } else { box(c, 500, 100, 9, 200, col(0x8a9696), 4); g.text("SLAM", 600, 215, 60, col(0xb03a2e), serif: true) }
            for (i, p) in all.enumerated() { let x = CGFloat(laneX(i)); for k in 0..<min(40, Int(p.score / 2)) { dot(c, x - 28 + CGFloat(k % 5) * 14, 500 - CGFloat(k / 5) * 13, 6, 6, col([0xe2604a, 0x5fb36a, 0xf0b429][k % 3])) }; rac(c, p.coat, x, 570, 0.72, turn: p.out ? 3.1 : 0, pose: p.done && !p.out ? 1 : 0); tag(c, p, x, 650); g.text(p.out ? "Caught" : p.done ? "Safe: \(Int(p.score))" : "\(Int(p.score))", x, 684, 18, p.out ? amber : cream) }
        case 2:
            backdrop(c, 0.45); box(c, 0, 560, W, 160, col(0x4a3226)); box(c, 0, 556, W, 8, col(0x8a5638))
            for (i, p) in all.enumerated() { let x = CGFloat(laneX(i)); rac(c, p.coat, x, (p.out ? 590 : 520) - CGFloat(p.y), 0.66, turn: p.out ? 1.6 : 0); tag(c, p, x, 660) }
            for x in lids { c.saveGState(); c.translateBy(x: x, y: 530); c.rotate(by: x / 30); dot(c, 0, 0, 30, 30, col(0x7e8a90)); dot(c, 0, 0, 23, 23, col(0xa9b5ba)); box(c, -11, -4, 22, 8, col(0x59636b), 4); c.restoreGState() }
        case 3:
            func shade(_ h: Double, _ b: CGFloat) -> CGColor { NSColor(colorSpace: .sRGB, hue: h, saturation: 0.55, brightness: b, alpha: 1).cgColor }
            box(c, 0, 0, W, H, shade(hue, 0.7)); c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: W, height: H)); for i in 0..<20 { for j in 0..<13 where (i + j) % 2 == 0 { c.setStrokeColor(shade(hue, 0.6)); c.setLineWidth(5); c.strokeEllipse(in: CGRect(x: CGFloat(i) * 62 - 6, y: CGFloat(j) * 62 - 20, width: 40, height: 40)) } }; c.restoreGState()
            for (i, p) in all.enumerated() { let q = NSColor(colorSpace: .sRGB, hue: furHue(p), saturation: 0.55, brightness: 0.7, alpha: 1), cols = min(4, all.count), a = CGFloat(i % cols), lines = (all.count + 3) / 4, x = 600 + (a - CGFloat(cols - 1) / 2) * 270, y: CGFloat = lines == 1 ? 340 : 190 + CGFloat(i / 4) * 310
                p.wet.fill(RGB(q.redComponent, q.greenComponent, q.blueComponent)); rac(c, p.wet, x, y, 1.45); tag(c, p, x, y + 108); if p.done { g.text("\(Int(p.score * 100))%", x, y + 142, 24, ink) } }
        default:
            backdrop(c, 0.55)
            for (i, p) in all.enumerated() { let x = CGFloat(laneX(i)), f = CGFloat(min(1, p.x / 30)), j = p.done ? 0 : CGFloat(Int(p.x) % 2) * 6 - 3; box(c, x - 38, 270, 76, 110, col(0xb0304a), 14); box(c, x - 30, 280, 10, 86, col(0xffffff, 0.3), 5); box(c, x - 24, 310, 48, 34, cream, 4); box(c, x - 42 + j, 252 - f * 26 - (p.done ? 70 : 0), 84, 24, amber, 6)
                rac(c, p.coat, x, 470, 0.75, turn: j * 0.03); box(c, x - 45, 540, 90, 12, col(0xf3e4c4, 0.25), 6); box(c, x - 45, 540, max(6, 90 * f), 12, col(seatTints[p.seat]), 6); tag(c, p, x, 590) } }
    }
}
