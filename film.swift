// A scripted player. It sends real mouse and key events to GameView, for --qa and for the videos (--film <folder>).
import AppKit

final class Player {
    let v = GameView(frame: CGRect(x: 0, y: 0, width: W, height: H + BAR)), win: NSWindow
    var out: FileHandle?, ff: Process?, bmp = Bitmap(960, 540), t = 0.0, limit = Double.infinity, log = "", shot: ((CGContext) -> Void)?, cursor = CGPoint(x: 700, y: 640)
    var g: Game { v.g }
    init() {
        _ = NSApplication.shared
        win = NSWindow(contentRect: v.frame, styleMask: [.titled], backing: .buffered, defer: true); win.contentView = v
        g.onSound = { [unowned self] s in log += "\(t) \(s)\n" }
    }
    func open(_ path: String) {
        let p = Process(), pipe = Pipe(); p.executableURL = URL(fileURLWithPath: ["/opt/homebrew/bin/ffmpeg", "/usr/local/bin/ffmpeg"].first { FileManager.default.fileExists(atPath: $0) } ?? "/usr/bin/ffmpeg")
        p.arguments = "-y -loglevel error -f rawvideo -pix_fmt rgba -s 1920x1080 -r 30 -i - -c:v libx264 -crf 17 -preset fast -pix_fmt yuv420p".split(separator: " ").map(String.init) + [path + ".silent.mp4"]
        p.standardInput = pipe; try! p.run(); ff = p; out = pipe.fileHandleForWriting; t = 0; log = ""
    }
    func close(_ path: String) { out!.closeFile(); ff!.waitUntilExit(); out = nil; try! "\(t) end\n\(log)".write(toFile: path + ".txt", atomically: true, encoding: .utf8) }
    func frame(_ n: Int = 1) {
        for _ in 0..<n {
            g.tick(1 / 30); guard out != nil, t < limit - 0.001 else { continue }
            autoreleasepool {
                let c = bmp.ctx; NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: true); c.saveGState(); box(c, 0, 0, 960, 540, col(0x17131a))
                if let f = shot { f(c) } else {
                    c.translateBy(x: 75, y: 0); c.scaleBy(x: 0.675, y: 0.675); g.draw(c)
                    let p = CGMutablePath(); p.addLines(between: [(0, 0), (0, 24), (6, 19), (10, 28), (14, 26), (10, 17), (18, 17)].map { CGPoint(x: cursor.x + $0.0, y: cursor.y + $0.1) }); p.closeSubpath()
                    c.addPath(p); c.setFillColor(col(0xffffff)); c.setStrokeColor(col(0)); c.setLineWidth(1.5); c.drawPath(using: .fillStroke) }
                c.restoreGState(); out!.write(Data(bytes: c.data!, count: bmp.w * bmp.h * 4)) }
            t += 1 / 30 }
    }
    func hold(until e: Double) { while t < e - 0.001 { frame() } }
    // events
    func ev(_ k: NSEvent.EventType, _ p: CGPoint) -> NSEvent {
        let q = v.convert(CGPoint(x: p.x * v.k + v.off.x, y: p.y * v.k + v.off.y), to: nil)
        return NSEvent.mouseEvent(with: k, location: q, modifierFlags: [], timestamp: 0, windowNumber: win.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }
    func key(_ s: String, held: Bool = false) { v.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: win.windowNumber, context: nil, characters: s, charactersIgnoringModifiers: s, isARepeat: held, keyCode: 0)!) }
    func glide(_ p: CGPoint, _ sec: Double, drag: Bool = false) {
        let a = cursor, n = max(1, Int(sec * 30))
        for i in 1...n { let f = CGFloat(i) / CGFloat(n), k = f * f * (3 - 2 * f); cursor = CGPoint(x: a.x + (p.x - a.x) * k, y: a.y + (p.y - a.y) * k)
            if drag { v.mouseDragged(with: ev(.leftMouseDragged, cursor)) } else { v.mouseMoved(with: ev(.mouseMoved, cursor)) }; frame() }
    }
    func tap(_ p: CGPoint, _ sec: Double = 0.4, right: Bool = false) {
        glide(p, sec); if right { v.rightMouseDown(with: ev(.rightMouseDown, p)) } else { v.mouseDown(with: ev(.leftMouseDown, p)); v.mouseUp(with: ev(.leftMouseUp, p)) }; frame(4)
    }
    func up(_ s: String) { v.keyUp(with: NSEvent.keyEvent(with: .keyUp, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: win.windowNumber, context: nil, characters: s, charactersIgnoringModifiers: s, isARepeat: false, keyCode: 0)!) }
    func button(_ label: String, _ sec: Double = 0.5) { let b = g.buttons.first { $0.label.hasPrefix(label) }!; tap(CGPoint(x: b.rect.midX, y: b.rect.midY), sec) }
    func start(_ label: String, room: Int) { repeat { if g.phase != .menu { key("\u{1b}") }; let b = g.buttons.first { $0.label.hasPrefix(label) }!; key(b.key) } while g.kind != room }
    func carry(to p: CGPoint, _ sec: Double) { glide(g.me.pos, 0.5); v.mouseDown(with: ev(.leftMouseDown, cursor)); glide(p, sec, drag: true); v.mouseUp(with: ev(.leftMouseUp, cursor)) }
    /// Paints the way a patient person would: fill with the main colour, then dab in each other colour.
    func paint(perFrame: Int) {
        typealias Run = (a: CGPoint, b: CGPoint); let m = g.me; var cells: [(CGPoint, RGB)] = [], pal: [(RGB, Int)] = []
        for y in stride(from: -58.0, through: 60, by: 3.5) { for x in stride(from: -78.0, through: 78, by: 2) { let p = m.toRoom(CGPoint(x: x, y: y)); if m.hit(p, slack: 3) { cells.append((p, g.room.at(p))) } } }
        func near(_ a: RGB, _ b: RGB) -> Double { let d = a - b; return (d * d).sum() }
        for c in cells { if let i = pal.firstIndex(where: { near($0.0, c.1) < 0.0009 }) { pal[i].1 += 1 } else { pal.append((c.1, 1)) } }
        pal = pal.filter { $0.1 > 6 }.sorted { $0.1 > $1.1 }; var runs = Array(repeating: [Run](), count: pal.count), prev = -1
        for (i, c) in cells.enumerated() {
            let k = pal.indices.min { near(pal[$0].0, c.1) < near(pal[$1].0, c.1) }!
            if k == prev, cells[i - 1].0.y == c.0.y, c.0.x - cells[i - 1].0.x < 3 { runs[k][runs[k].count - 1].b = c.0 } else { runs[k].append((c.0, c.0)) }; prev = k }
        func s(_ p: CGPoint) -> CGPoint { p.applying(g.view) }
        func source(_ k: Int) -> CGPoint { s(cells.min { near($0.1, pal[k].0) < near($1.1, pal[k].0) }!.0) }
        tap(source(0), 0.4, right: true); key("f"); frame(6); while g.brush > 4 { key("-") }
        for k in pal.indices.dropFirst() {
            tap(source(k), 0.15, right: true)
            for (i, r) in runs[k].enumerated() { cursor = s(r.a); v.mouseDown(with: ev(.leftMouseDown, cursor)); cursor = s(r.b); v.mouseDragged(with: ev(.leftMouseDragged, cursor)); v.mouseUp(with: ev(.leftMouseUp, cursor)); if i % perFrame == 0 { frame() } } }
    }
}

func qa() {
    let p = Player(), g = p.g; var n = 0; func ok(_ c: Bool, _ s: String) { n += 1; if !c { print("QA FAIL:", s); exit(1) } }
    for size in [CGSize(width: 1200, height: 800), CGSize(width: 1500, height: 700), CGSize(width: 720, height: 480)] {
        p.v.setFrameSize(size); p.win.setContentSize(size); p.start("Hide", room: 0); ok(g.phase == .hide, "menu key starts")
        p.carry(to: CGPoint(x: 440, y: 420), 0.3); ok(hypot(g.me.pos.x - 440, g.me.pos.y - 420) < 2, "drag moves the raccoon at \(size), got \(g.me.pos)")
        p.carry(to: CGPoint(x: -500, y: 3000), 0.3); ok(g.me.pos.x >= 60 && g.me.pos.y <= H - 50, "cannot leave the wall"); p.carry(to: CGPoint(x: 440, y: 420), 0.3)
        p.button("Pose"); ok(g.me.pose == 1, "pose"); p.key("p"); p.key("p"); ok(g.me.pose == 0, "pose wraps"); p.button("Zoom"); ok(g.zoom, "zoom")
        let before = g.match; p.paint(perFrame: 9); ok(g.match > 90 && g.match > before, "painting matches the wall: \(before) to \(g.match)")
        p.button("Undo"); ok(g.phase == .hide, "undo"); for _ in 0..<60 { p.key("=") }; ok(g.brush == 40, "brush top"); for _ in 0..<60 { p.key("-") }; ok(g.brush == 2, "brush bottom")
        p.key("\r"); ok(g.phase == .gaze, "done"); p.key("\r"); p.frame(300); ok(g.phase == .result, "the homeowner finishes"); if !g.over { p.key("\r", held: true); ok(g.phase == .result, "held Return ignored"); p.key("\r"); ok(g.night == 2 && g.phase == .hide, "next night") } }
    p.start("Find", room: 1); let l = g.left; p.tap(CGPoint(x: 5, y: 5), 0.1); ok(l - g.left > 4, "a miss costs time"); for m in g.coons { p.tap(m.pos, 0.1) }; ok(g.phase == .result && g.score == g.coons.count, "find all"); p.button("Next"); ok(g.phase == .seek && g.night == 2, "next hunt"); p.frame(1500); ok(g.phase == .result && g.over, "time runs out"); p.button("Menu"); ok(g.phase == .menu, "menu")
    p.start("Two", room: 2); p.button("Done"); ok(g.phase == .pass, "hand over"); p.button("I'm"); p.tap(g.me.pos, 0.2); ok(g.duo == [0, 1], "seeker scores"); p.button("Next"); ok(g.hider == 1, "swap"); p.key("\r"); p.key("\r"); p.frame(1400); ok(g.duo == [0, 2], "hider scores when time runs out"); p.key("\u{1b}"); ok(g.phase == .menu, "escape")
    // the party, played with two real keys, Q and P
    p.button("Party"); let y = g.party; ok(g.phase == .party && y.stage == .setup, "party opens"); y.seats = [1, 2, 0, 0, 0, 0, 0, 0]; p.key("p"); ok(y.seats[1] == 1, "key joins"); p.tap(CGPoint(x: 700, y: 300), 0.1); ok(y.seats[2] == 1, "click adds a seat"); p.tap(CGPoint(x: 700, y: 300), 0.1); p.key("\r"); ok(y.stage == .turn && y.all.count == 3, "party starts")
    y.all[0].item = .mitt; p.key("q"); p.frame(20); ok(y.all[0].mitt && y.stage == .turn, "holding uses the item"); p.up("q"); ok(y.stage == .turn, "letting go after a hold does not roll"); p.key("p"); p.up("p"); ok(y.stage == .turn, "cannot roll for someone else"); p.key("q"); p.up("q"); ok(y.stage == .move, "tap rolls"); while y.who == 0 { p.frame() }; p.button("Scurry"); ok(y.stage == .move, "mouse rolls")
    func game(_ m: Int) { y.mg = m; y.play() }; let a = y.all[0], b = y.all[1]
    game(0); y.flip = 2; p.key("q"); p.frame(30); ok(a.x > 0.09 && b.x == 0, "holding sneaks"); p.frame(45); ok(a.x < 0.01, "caught in the light goes back"); p.up("q")
    game(1); y.shut = 3; p.key("q"); p.key("p"); p.frame(45); p.up("q"); p.frame(60); ok(a.score > 0 && !a.out && b.out && b.score == 0, "let go in time or lose it"); p.up("p")
    game(2); y.nextLid = 99; p.key("q"); p.up("q"); p.frame(5); ok(a.y > 40 && b.y == 0, "tap jumps"); y.lids = [y.laneX(1) + 20]; p.frame(3); ok(b.out && !a.out, "a lid knocks you over")
    game(3); p.frame(20); p.key("q"); p.up("q"); ok(a.done && !b.done && a.score > 0, "tap locks the coat"); game(4); y.all[2].r = 0; for _ in 0..<30 { p.key("q"); p.key("q", held: true); p.up("q") }; ok(a.done && a.x == 30, "hammering opens the jar"); p.frame(40); ok(y.stage == .score && a.prize == 6, "first place pays 6")
    p.key("\r"); ok(y.stage == .turn && y.round == 2, "next round"); p.key("\u{1b}"); ok(g.phase == .menu, "escape leaves the party")
    print("qa ok, \(n) checks")
}

func film(_ dir: String) {
    let p = Player(), g = p.g
    // gameplay
    var path = dir + "/gameplay"; p.open(path); p.frame(60); p.glide(CGPoint(x: 600, y: 431), 0.8); p.start("Hide", room: 0); p.frame(24)
    p.carry(to: CGPoint(x: 440, y: 420), 1.2); for _ in 0..<3 { p.button("Pose", 0.35); p.frame(8) }; p.button("Zoom"); p.frame(8); p.paint(perFrame: 1); p.frame(12); p.button("Zoom"); p.frame(30); p.button("Done")
    while g.phase == .gaze { p.frame() }; p.frame(75); print("gameplay hide:", g.title, g.note); p.button("Menu"); p.frame(10); p.glide(CGPoint(x: 600, y: 497), 0.5); p.start("Find", room: 1)
    for (i, m) in g.coons.enumerated() { p.glide(CGPoint(x: .random(in: 150...1050), y: .random(in: 120...600)), 0.9); if i == 1 { p.tap(CGPoint(x: 600, y: 8), 0.7) }; p.glide(CGPoint(x: m.pos.x + 60, y: m.pos.y - 40), 0.9); p.tap(m.pos, 0.5); p.frame(12) }
    p.frame(75); p.close(path)
    // trailer: 24 seconds, cuts on two-second bars
    path = dir + "/trailer"; var cut = 0.0
    func say(_ c: CGContext, _ s: String) { let a = CGFloat(min(1, max(0, (p.t - cut) * 4))); let y: CGFloat = g.phase == .gaze ? 60 : 470; g.text(s, 482, y + 2, 40, col(0, 0.6 * a), serif: true); g.text(s, 480, y, 40, col(0xf3e4c4, a), serif: true) }
    func full(_ s: String) { cut = p.t; p.shot = { c in c.saveGState(); c.scaleBy(x: 0.8, y: 0.8); c.translateBy(x: 0, y: -45); g.draw(c); c.restoreGState(); say(c, s) } }
    func close(_ s: String, _ z0: CGFloat, _ dz: CGFloat, dark: Bool) { cut = p.t; p.shot = { c in
        let z = z0 + dz * CGFloat(p.t - cut), m = g.me.pos; c.saveGState(); c.translateBy(x: 480, y: 235); c.scaleBy(x: z, y: z); c.translateBy(x: -m.x, y: -m.y)
        blit(g.roomImage, CGRect(x: 0, y: 0, width: W, height: H), c); g.me.draw(c, g.clock, lively: false); if dark { g.torch(c, m, 150, 0.92) }; c.restoreGState(); say(c, s) } }
    p.open(path); p.start("Hide", room: 0); g.me.pos = CGPoint(x: 440, y: 420); let me = g.me
    cut = 0; p.shot = { c in c.saveGState(); c.scaleBy(x: 0.8, y: 0.8); c.translateBy(x: 0, y: -45); blit(g.roomImage, CGRect(x: 0, y: 0, width: W, height: H), c); g.torch(c, CGPoint(x: 1150 - p.t * 260, y: 260 + sin(p.t * 3) * 60), 190, 0.93); c.restoreGState(); say(c, "Somebody is in the house.") }; p.hold(until: 2)
    g.phase = .gaze; g.leg = 0; g.gaze = [(1000, 200), (850, 420), (700, 180), (900, 300), (1000, 200)].map { CGPoint(x: $0.0, y: $0.1) }; full("The homeowner heard it too."); p.hold(until: 4)
    g.phase = .hide; g.left = 90; close("It's you.", 2.2, 0.25, dark: true); p.hold(until: 6)
    close("Paint yourself to match the wall.", 2.7, 0, dark: false); g.zoom = true; p.limit = 12; p.paint(perFrame: 1); p.limit = .infinity; p.hold(until: 12)
    g.zoom = false; g.phase = .gaze; g.leg = 0; g.gaze = [CGPoint(x: 1000, y: 250), CGPoint(x: me.pos.x + 12, y: me.pos.y - 10), CGPoint(x: me.pos.x - 20, y: me.pos.y + 8), CGPoint(x: 120, y: 200), CGPoint(x: 100, y: 200)]; full("Hold still."); p.hold(until: 16)
    g.mode = .seek; for (i, s) in ["Or take the flashlight.", "And find them first."].enumerated() {
        g.night = 1; g.next(); let m = g.coons.min { abs($0.pos.x - 600) + abs($0.pos.y - 330) < abs($1.pos.x - 600) + abs($1.pos.y - 330) }!; p.cursor = CGPoint(x: m.pos.x > 600 ? 200 : 1000, y: 250); full(s); p.glide(m.pos, 1.2); p.tap(m.pos, 0.05); p.hold(until: 18 + Double(i) * 2) }
    g.phase = .menu; cut = p.t; let hero = Coon(.zero); p.shot = { c in
        let u = p.t - cut, a = CGFloat(min(1, u * 2)); blit(g.roomImage, CGRect(x: 0, y: -18, width: 960, height: 576), c); c.saveGState(); c.translateBy(x: 480, y: 170); c.scaleBy(x: 2, y: 2); hero.draw(c, 3, lively: false); c.restoreGState()
        c.saveGState(); c.scaleBy(x: 0.8, y: 0.8); g.torch(c, CGPoint(x: 600, y: 215), 120 + 160 * a, 0.95); c.restoreGState(); c.saveGState(); c.scaleBy(x: 1, y: 1); g.text("Ringtails", 480, 385, 92, col(0xf3e4c4, a), serif: true); g.text("In the making, for Mac", 480, 462, 22, col(0xffc65c, a)); c.restoreGState() }
    p.hold(until: 24); p.close(path)
}
