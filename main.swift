// Ringtails: raccoons in somebody else's house, painting themselves to match the wall. Build with ./build.sh
import AppKit

// MARK: window
final class GameView: NSView {
    let g = Game(); var then = CACurrentMediaTime()
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    var k: CGFloat { min(bounds.width / W, bounds.height / (H + BAR)) }
    var off: CGPoint { CGPoint(x: (bounds.width - W * k) / 2, y: (bounds.height - (H + BAR) * k) / 2) }
    func at(_ e: NSEvent) -> CGPoint { let p = convert(e.locationInWindow, from: nil); return CGPoint(x: (p.x - off.x) / k, y: (p.y - off.y) / k) }
    override func draw(_ r: NSRect) { let c = NSGraphicsContext.current!.cgContext; c.setFillColor(col(0x17131a)); c.fill(bounds); c.translateBy(x: off.x, y: off.y); c.scaleBy(x: k, y: k); g.draw(c) }
    override func updateTrackingAreas() { trackingAreas.forEach(removeTrackingArea); addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self)) }
    override func mouseMoved(with e: NSEvent) { g.mouse = at(e) }
    override func mouseDown(with e: NSEvent) { g.press(at(e), pick: e.modifierFlags.contains(.option)) }
    override func rightMouseDown(with e: NSEvent) { if g.phase == .hide { g.press(at(e), pick: true) } }
    override func mouseDragged(with e: NSEvent) { g.drag(at(e)) }
    override func mouseUp(with e: NSEvent) { g.last = nil }
    override func scrollWheel(with e: NSEvent) { guard g.phase == .hide else { return }; if g.tool == .move { g.me.rot += e.scrollingDeltaY * 0.01 } else { g.brush = min(40, max(2, g.brush + e.scrollingDeltaY * 0.1)) } }
    override func keyDown(with e: NSEvent) {
        let c = e.charactersIgnoringModifiers?.lowercased() ?? ""
        if g.phase == .party, !e.isARepeat, g.party.key(c, down: true) { return }
        if e.isARepeat, !["-", "=", "r"].contains(c) { return } // a held Return must not skip through screens
        if let b = g.buttons.first(where: { $0.key == c }) { b.act() } else if c == "\u{1b}" { g.phase = .menu }
    }
    override func keyUp(with e: NSEvent) { if g.phase == .party { _ = g.party.key(e.charactersIgnoringModifiers?.lowercased() ?? "", down: false) } }
    @objc func undo(_ s: Any?) { if g.phase == .hide { g.me.revert() } }
    func run() { let t = Timer(timeInterval: 1 / 60, repeats: true) { _ in let n = CACurrentMediaTime(); self.g.tick(min(n - self.then, 0.1)); self.then = n; self.needsDisplay = true }; RunLoop.main.add(t, forMode: .common) }
}
final class Delegate: NSObject, NSApplicationDelegate {
    var win: NSWindow!
    func applicationDidFinishLaunching(_ n: Notification) {
        let v = GameView(frame: CGRect(x: 0, y: 0, width: W, height: H + BAR))
        win = NSWindow(contentRect: v.frame, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        win.title = "Ringtails"; win.contentAspectRatio = v.frame.size; win.contentMinSize = CGSize(width: 720, height: 480); win.collectionBehavior = .fullScreenPrimary; win.contentView = v; win.center(); win.makeKeyAndOrderFront(nil); win.makeFirstResponder(v)
        let bar = NSMenu(), app = NSMenu(), edit = NSMenu(title: "Edit"), view = NSMenu(title: "View")
        app.addItem(withTitle: "Quit Ringtails", action: #selector(NSApplication.terminate), keyEquivalent: "q"); edit.addItem(withTitle: "Undo", action: #selector(GameView.undo), keyEquivalent: "z")
        let full = view.addItem(withTitle: "Full Screen", action: #selector(NSWindow.toggleFullScreen), keyEquivalent: "f"); full.keyEquivalentModifierMask = [.command, .control]
        for m in [app, edit, view] { let i = NSMenuItem(); i.submenu = m; bar.addItem(i) }; NSApp.mainMenu = bar; NSApp.activate(ignoringOtherApps: true); v.run()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { true }
}

func png(_ b: Bitmap, _ path: String) { try! NSBitmapImageRep(cgImage: b.image).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)) }
func offscreen(_ w: CGFloat, _ h: CGFloat, _ f: (CGContext) -> Void) -> Bitmap { let b = Bitmap(w, h); NSGraphicsContext.current = NSGraphicsContext(cgContext: b.ctx, flipped: true); f(b.ctx); return b }
let args = CommandLine.arguments
if args.contains("--test") {
    for k in 0..<3 {
        let r = makeRoom(k, 7), m = Coon(CGPoint(x: 400, y: 300)); m.rot = 0.7; let white = m.contrast(r) // unpainted
        m.autopaint(r, error: 0); let exact = m.contrast(r); m.autopaint(r, error: 0.5); let rough = m.contrast(r)
        print(roomNames[k], "fur", white, "exact", exact, "rough", rough); precondition(exact < 0.03 && rough > exact && rough < white)
        let p = CGPoint(x: 13, y: -9), q = m.toLocal(m.toRoom(p)); precondition(hypot(p.x - q.x, p.y - q.y) < 0.001)
    }
    let g = Game(); g.begin(.hide); g.press(CGPoint(x: 50, y: 50), pick: true); precondition(g.colour == g.room.at(CGPoint(x: 50, y: 50)) && g.tool == .paint)
    let fur = g.me.paint.at(CGPoint(x: MW / 2, y: MH / 2)); g.press(g.me.pos, pick: false); let d = g.me.paint.at(CGPoint(x: MW / 2, y: MH / 2)) - g.colour; precondition((d * d).sum() < 0.001); g.me.revert(); precondition(g.me.paint.at(CGPoint(x: MW / 2, y: MH / 2)) == fur)
    g.ready(); for _ in 0..<900 { g.tick(1 / 60) }; precondition(g.phase == .result)
    g.begin(.duo); g.ready(); g.buttons[0].act(); precondition(g.phase == .seek); g.press(g.me.pos, pick: false); precondition(g.duo == [0, 1])
    g.begin(.seek); for m in g.coons { g.press(m.pos, pick: false) }; precondition(g.phase == .result && !g.over); precondition(poses.allSatisfy { p in stride(from: -18, through: 22, by: 4).allSatisfy { p.contains(CGPoint(x: 3, y: $0)) && p.contains(CGPoint(x: -3, y: $0)) } }) // no holes in the body
    partyTest(); print("ok"); exit(0)
}
if let i = args.firstIndex(of: "--shots") {
    let d = args[i + 1], g = Game(); g.clock = 1; func shot(_ n: String) { png(offscreen(W, H + BAR, g.draw), "\(d)/\(n).png") }
    shot("menu"); g.kind = 2; g.mode = .hide; g.next(); shot("hide"); g.me.autopaint(g.room, error: 0.2); g.ready(); g.leg = 3.6; shot("gaze"); g.mode = .seek; g.next(); g.mouse = g.coons[0].pos; shot("seek"); g.next(); g.coons.forEach { $0.found = true }; g.end("Found them all", "The next lot are better painters."); shot("result")
    let p = g.party; g.phase = .party; g.onSound = { _ in }; p.seats = [1, 1, 2, 2, 2, 2, 0, 0]; shot("p-setup"); p.begin(); p.all[0].item = .blower; for _ in 0..<9 { p.tick(1 / 30) }; shot("p-board")
    for m in 0..<5 { p.mg = m; p.play(); for _ in 0..<(m == 1 ? 120 : 95) { p.tick(1 / 30) }; shot("p-\(m)") }; p.settle(); shot("p-score"); p.finale(); shot("p-over"); exit(0)
}
if let i = args.firstIndex(of: "--icon") {
    png(offscreen(512, 512) { c in box(c, 50, 50, 412, 412, col(0x274b4a), 92); dot(c, 256, 256, 150, 150, col(0xffc65c)); let m = Coon(CGPoint(x: 0, y: 0)); m.fill(RGB(0.97, 0.93, 0.83)); c.translateBy(x: 256, y: 262); c.scaleBy(x: 2.5, y: 2.5); m.draw(c, 3, lively: false) }, args[i + 1]); exit(0)
}
if args.contains("--qa") { qa(); exit(0) }
if let i = args.firstIndex(of: "--film") { film(args[i + 1]); exit(0) }
let app = NSApplication.shared, delegate = Delegate(); app.delegate = delegate; app.setActivationPolicy(.regular); app.run()
