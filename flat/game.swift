// The menu and paint and hide: solo, hunting, and two players on one Mac.
import AppKit

// MARK: game
enum Phase { case party, menu, hide, pass, seek, gaze, result }
enum Mode { case hide, seek, duo }
enum Tool { case paint, move, pick }
struct Button { let label: String, key: String, rect: CGRect, on: Bool, act: () -> Void }

final class Game {
    var phase = Phase.menu, mode = Mode.hide, tool = Tool.move, kind = 0, room = makeRoom(0, 1), coons: [Coon] = []
    lazy var roomImage = room.image
    var clock = 0.0, left = 0.0, night = 1, score = 0, duo = [0, 0], hider = 0, colour = RGB(0.8, 0.55, 0.3), brush: CGFloat = 8, zoom = false
    var mouse = CGPoint(x: 600, y: 360), last: CGPoint?, title = "", note = "", gaze: [CGPoint] = [], leg = 0.0, caught = false, over = false
    var best: Int { get { UserDefaults.standard.integer(forKey: "best\(mode)") } set { UserDefaults.standard.set(newValue, forKey: "best\(mode)") } }
    lazy var party = Party(self)
    var me: Coon { coons[0] }
    var onSound: ((String) -> Void)?
    func sound(_ s: String) { if let f = onSound { f(s) } else { NSSound(named: s)?.play() } }

    func begin(_ m: Mode) { mode = m; night = 1; score = 0; duo = [0, 0]; hider = 0; kind = Int.random(in: 0...2); next() }
    func next() {
        kind = (kind + 1) % 3; room = makeRoom(kind, .random(in: 0...UInt64.max)); roomImage = room.image; caught = false; over = false; zoom = false; note = ""
        if mode == .seek {
            coons = []; let e = max(0.12, 0.62 - CGFloat(night) * 0.08), want = min(3 + night / 2, 6)
            while coons.count < want {
                let p = CGPoint(x: .random(in: 90...W - 90), y: .random(in: 110...H - 80)); if coons.contains(where: { hypot($0.pos.x - p.x, $0.pos.y - p.y) < 170 }) { continue }
                let m = Coon(p); m.rot = .random(in: 0...(2 * .pi)); m.pose = .random(in: 0...2); m.autopaint(room, error: e); coons.append(m) }
            phase = .seek; left = 45
        } else { coons = [Coon(CGPoint(x: 600, y: 330))]; tool = .move; phase = .hide; left = mode == .duo ? 90 : max(45, 95 - Double(night) * 5) }
    }
    func ready() {
        zoom = false
        if mode == .duo { phase = .pass; return }
        let far = { CGPoint(x: .random(in: 100...W - 100), y: .random(in: 80...H - 80)) }
        gaze = [far(), far(), me.pos, far(), me.pos, far(), me.pos]; leg = 0; phase = .gaze
    }
    func end(_ t: String, _ n: String, over o: Bool = false) { title = t; note = n; over = o; phase = .result; if score > best { best = score } }
    func tick(_ dt: Double) {
        clock += dt
        switch phase {
        case .party: party.tick(dt)
        case .hide: left -= dt; if left <= 0 { ready() }
        case .seek:
            left -= dt
            if left <= 0 {
                if mode == .duo { duo[hider] += 1; coons[0].found = true; end("Player \(hider + 1) stayed hidden", "Point to player \(hider + 1).") }
                else { let n = coons.filter { !$0.found }.count; coons.forEach { $0.found = true }; end("Lights out", "\(n) got away. You found \(score) in all.", over: true) } }
        case .gaze:
            let was = Int(leg); leg += dt / 1.2
            if Int(leg) > was, Int(leg) < gaze.count {
                let i = Int(leg); if gaze[i] == me.pos, Double.random(in: 0...1) < chance(me.contrast(room)) { caught = true; me.found = true; sound("Basso"); end("Busted", "\(match)% match. You lasted \(score) night\(score == 1 ? "" : "s").", over: true); return } }
            if leg >= Double(gaze.count) { score += 1; sound("Glass"); end("They went back to bed", "\(match)% match. Night \(night) survived.") }
        default: break
        }
    }
    var match: Int { Int((100 * (1 - me.contrast(room))).rounded()) }
    func chance(_ d: Double) -> Double { min(0.95, max(0.02, d * (2.2 + 0.3 * Double(night)) - 0.12)) }
    var eye: CGPoint { // where the homeowner is looking
        let i = min(Int(leg), gaze.count - 1), j = min(i + 1, gaze.count - 1), f = leg - Double(i), k = CGFloat(f * f * (3 - 2 * f)); return CGPoint(x: gaze[i].x + (gaze[j].x - gaze[i].x) * k, y: gaze[i].y + (gaze[j].y - gaze[i].y) * k)
    }
    var view: CGAffineTransform { // room to screen
        guard zoom, phase == .hide else { return .identity }
        let z: CGFloat = 3, x = min(max(me.pos.x, W / 2 / z), W - W / 2 / z), y = min(max(me.pos.y, H / 2 / z), H - H / 2 / z)
        return CGAffineTransform(translationX: W / 2 - x * z, y: H / 2 - y * z).scaledBy(x: z, y: z)
    }
    var buttons: [Button] {
        var x: CGFloat = 0; var out: [Button] = []
        func add(_ l: String, _ k: String, _ w: CGFloat, on: Bool = false, _ a: @escaping () -> Void) { out.append(Button(label: l, key: k, rect: CGRect(x: x, y: H + 16, width: w, height: 48), on: on, act: a)); x += w + 8 }
        switch phase {
        case .party: return party.buttons
        case .menu:
            out.append(Button(label: "Party, 2 to 8 raccoons", key: "4", rect: CGRect(x: 420, y: 326, width: 360, height: 64), on: true) { self.party.go(.setup); self.phase = .party })
            for (i, (l, m)) in [("Hide from the homeowner", Mode.hide), ("Find the raccoons", .seek), ("Two players, one Mac", .duo)].enumerated() { out.append(Button(label: l, key: "\(i + 1)", rect: CGRect(x: 420, y: 404 + CGFloat(i) * 66, width: 360, height: 54), on: false) { self.begin(m) }) }
        case .hide:
            x = 150
            add("Move", "v", 84, on: tool == .move) { self.tool = .move }; add("Paint", "b", 84, on: tool == .paint) { self.tool = .paint }; add("Pick colour", "i", 122, on: tool == .pick) { self.tool = .pick }
            add("Fill", "f", 70) { self.me.snap(); self.me.fill(self.colour) }; add("Pose", "p", 78) { self.me.pose = (self.me.pose + 1) % 3 }; add("Turn", "r", 74) { self.me.rot += .pi / 12 }
            add("–", "-", 44) { self.brush = max(2, self.brush - 2) }; add("+", "=", 44) { self.brush = min(40, self.brush + 2) }
            add("Zoom", "z", 80, on: zoom) { self.zoom.toggle() }; add("Undo", "u", 80) { self.me.revert() }; add("Done", "\r", 100, on: true) { self.ready() }
        case .pass: x = 460; add("I'm player \(2 - hider), let me look", "\r", 280, on: true) { self.phase = .seek; self.left = 45 }
        case .result:
            x = 390; add(over ? "Play again" : "Next", "\r", 200, on: true) { if self.over { self.begin(self.mode) } else { self.night += 1; self.hider = 1 - self.hider; self.next() } }; add("Menu", "\u{1b}", 200) { self.phase = .menu }
        default: break
        }
        return out
    }
    func press(_ p: CGPoint, pick: Bool) {
        if let b = buttons.first(where: { $0.rect.contains(p) }) { b.act(); return }
        if phase == .party { party.click(p); return }
        guard p.y < H else { return }; let q = p.applying(view.inverted())
        if phase == .hide {
            if pick || tool == .pick { colour = room.at(q); tool = .paint; sound("Pop") } else if tool == .paint { me.snap(); me.stroke(q, q, brush, colour); last = q } else { last = q }
        } else if phase == .seek {
            if let m = coons.first(where: { !$0.found && $0.hit(p, slack: 8) }) {
                m.found = true; sound("Pop"); if mode == .duo { duo[1 - hider] += 1; end("Player \(2 - hider) found the raccoon", "With \(Int(left)) seconds to spare.") } else { score += 1; if coons.allSatisfy(\.found) { end("Found them all", "The next lot are better painters.") } }
            } else if !coons.contains(where: { $0.hit(p) }) { left -= 4; note = "Just wall. Four seconds gone."; sound("Tink") }
        }
    }
    func drag(_ p: CGPoint) {
        mouse = p; guard phase == .hide, let l = last else { return }; let q = p.applying(view.inverted())
        if tool == .paint { me.stroke(l, q, brush, colour) } else { me.pos = CGPoint(x: min(max(me.pos.x + q.x - l.x, 60), W - 60), y: min(max(me.pos.y + q.y - l.y, 50), H - 50)) }
        // moving the raccoon moves the zoomed view too, so re-read the point under the mouse
        last = tool == .paint ? q : p.applying(view.inverted())
    }

    // MARK: drawing
    func text(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ c: CGColor, _ align: CGFloat = 0.5, serif: Bool = false) {
        var f = NSFont.systemFont(ofSize: size, weight: .semibold); if serif, let d = f.fontDescriptor.withDesign(.serif) { f = NSFont(descriptor: d, size: size)! }
        let a = NSAttributedString(string: s, attributes: [.font: f, .foregroundColor: NSColor(cgColor: c)!]), z = a.size(); a.draw(at: CGPoint(x: x - z.width * align, y: y - z.height / 2))
    }
    func torch(_ c: CGContext, _ p: CGPoint, _ r: CGFloat, _ dark: CGFloat) {
        let g = CGGradient(colorsSpace: rgb, colors: [col(0xffd890, 0.08), col(0x0b0a12, 0.1), col(0x0b0a12, dark)] as CFArray, locations: [0, 0.6, 1])!
        c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: W, height: H)); c.drawRadialGradient(g, startCenter: p, startRadius: 0, endCenter: p, endRadius: r, options: .drawsAfterEndLocation); c.restoreGState()
    }
    func drawButtons(_ c: CGContext) { for b in buttons { box(c, b.rect.minX, b.rect.minY, b.rect.width, b.rect.height, b.on ? col(0xffc65c) : col(0x3a3140), 12); text(b.label, b.rect.midX, b.rect.midY, 17, b.on ? col(0x20160c) : col(0xf3e4c4)) } }
    func draw(_ c: CGContext) {
        if phase == .party { party.draw(c); drawButtons(c); return }
        let cream = col(0xf3e4c4), amber = col(0xffc65c)
        c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: W, height: H)); c.concatenate(view); c.interpolationQuality = .high
        blit(roomImage, CGRect(x: 0, y: 0, width: W, height: H), c)
        if phase != .menu, phase != .pass { coons.forEach { $0.draw(c, clock, lively: phase == .seek) } }
        c.restoreGState()
        box(c, 0, H, W, BAR, col(0x17131a))
        switch phase {
        case .party: break
        case .menu:
            torch(c, CGPoint(x: 600 + cos(clock * 0.5) * 300, y: 250 + sin(clock * 0.8) * 90), 380, 0.9)
            text("Ringtails", 600, 180, 96, cream, serif: true); text("You are a raccoon in somebody else's house. Match the wall before the light comes round.", 600, 270, 20, cream)
        case .hide:
            box(c, 26, H + 16, 48, 48, cg(colour), 10); c.setStrokeColor(cream); c.setLineWidth(2); c.stroke(CGRect(x: 26, y: H + 16, width: 48, height: 48)); dot(c, 112, H + 40, brush / 2, brush / 2, cream)
            box(c, 330, 12, 540, 40, col(0x17131a, 0.85), 20); let who = mode == .duo ? "Player \(hider + 1), hide. Player \(2 - hider), look away." : "Night \(night). \(roomNames[kind])."
            text("\(who)  \(Int(left.rounded(.up)))s", 600, 32, 18, left < 10 ? amber : cream)
            if tool == .paint, mouse.y < H { c.setStrokeColor(cream); c.setLineWidth(1.5); let r = brush / 2 * view.a; c.strokeEllipse(in: CGRect(x: mouse.x - r, y: mouse.y - r, width: r * 2, height: r * 2)) }
        case .pass:
            box(c, 0, 0, W, H, col(0x17131a)); text("Hand over the Mac", 600, 320, 54, cream, serif: true); text("Find the painted raccoon with the flashlight. A wrong click costs four seconds.", 600, 390, 20, cream)
        case .seek:
            torch(c, mouse, 190, 0.94); text(mode == .duo ? "Find the raccoon" : "Night \(night)   \(coons.filter(\.found).count) of \(coons.count) found", 30, H + 40, 22, cream, 0); text(note, 600, H + 40, 17, col(0xf3e4c4, 0.75)); text("\(max(0, Int(left.rounded(.up))))s", W - 30, H + 40, 28, left < 10 ? amber : cream, 1)
        case .gaze:
            torch(c, eye, 170, 0.9); let robe = col(0x6b2f3a), cap = col(0x8c9bb0), lean = (eye.x - 600) / 40
            let hand = CGPoint(x: 700 + (eye.x - 600) / 14, y: 640 + (eye.y - 360) / 20), aim = atan2(eye.y - hand.y, eye.x - hand.x)
            c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: W, height: H)); dot(c, 600, 770, 150, 100, robe); dot(c, 600 + lean, 640, 40, 46, col(0x5a4034)); box(c, 562 + lean, 676, 76, 22, col(0x8a4150), 11)
            c.setFillColor(cap); c.move(to: CGPoint(x: 556 + lean, y: 630)); c.addQuadCurve(to: CGPoint(x: 520 + lean, y: 600), control: CGPoint(x: 560 + lean, y: 540)); c.addQuadCurve(to: CGPoint(x: 644 + lean, y: 630), control: CGPoint(x: 640 + lean, y: 540)); c.fillPath()
            box(c, 552 + lean, 620, 96, 16, col(0xd8dde6), 8); dot(c, 518 + lean, 604, 11, 11, col(0xd8dde6))
            c.setStrokeColor(robe); c.setLineWidth(38); c.setLineCap(.round); c.move(to: CGPoint(x: 690, y: 730)); c.addLine(to: hand); c.strokePath(); dot(c, hand.x, hand.y, 17, 17, col(0xc98f6b))
            c.translateBy(x: hand.x, y: hand.y); c.rotate(by: aim); box(c, -14, -9, 52, 18, col(0x2c2f36), 5); box(c, 34, -13, 16, 26, col(0xffc65c), 4); c.restoreGState()
            box(c, 0, H, W, BAR, col(0x17131a)); text("Hold still.", 600, H + 40, 22, cream)
        case .result:
            box(c, 300, 24, 600, 118, col(0x17131a, 0.93), 18); text(title, 600, 66, 38, cream, serif: true); text(note, 600, 112, 18, cream)
            text(mode == .duo ? "Player 1: \(duo[0])   Player 2: \(duo[1])" : "Score \(score)   Best \(best)", 30, H + 40, 18, cream, 0)
        }
        drawButtons(c)
    }
}
