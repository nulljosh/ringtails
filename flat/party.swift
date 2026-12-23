// The party: a house for a board, five one-key minigames, 2 to 8 raccoons, bots in the empty seats.
import AppKit

enum Item: Int, CaseIterable { case blower, toy, mitt, magnet
    var name: String { ["leaf blower", "squeaky toy", "oven mitt", "snack magnet"][rawValue] } }
enum Kind { case snack, feast, item, trap, plain }
let house: [(name: String, kind: Kind, tint: Int)] = [
    ("Porch", .plain, 0x6f7f5a), ("Hall", .snack, 0x8a5a3c), ("Kitchen", .feast, 0x3d7f86), ("Pantry", .item, 0xa9793a), ("Laundry", .trap, 0x5f7f95), ("Den", .snack, 0x7c4a35), ("Study", .item, 0x4f5f45),
    ("Library", .snack, 0x6b3a2f), ("Parlour", .trap, 0x2f5a55), ("Attic", .item, 0x75614a), ("Bathroom", .snack, 0x4f938f), ("Guest room", .feast, 0x7a5470), ("Closet", .trap, 0x5a4a62), ("Stairs", .snack, 0x8a6a45),
    ("Garage", .item, 0x5b6168), ("Cellar", .feast, 0x4a4238), ("Sunroom", .snack, 0xb08a45), ("Shed", .trap, 0x66503a)]
let seatKeys = Array("qpzmtbal").map(String.init), seatNames = ["Biscuit", "Pickles", "Waffles", "Crumb", "Nacho", "Toffee", "Gherkin", "Mochi"]
let seatTints = [0xe2604a, 0x4a90d9, 0xf0b429, 0x5fb36a, 0xc06bd6, 0xf08a3c, 0x3fc1b8, 0xf29ab8]
let games: [(name: String, how: String)] = [
    ("Lights on", "Hold your key to sneak to the fridge. Let go before the light comes on."),
    ("Fridge raid", "Hold your key to grab food. Let go before the door slams, or lose the lot."),
    ("Bin lids", "Tap your key to jump the rolling lids. Last one standing wins."),
    ("Quick coat", "Your fur keeps changing colour. Tap when it matches the wall."),
    ("Jam jar", "Hammer your key to get the lid off first.")]
let windowPrice = 8, rounds = 8

final class Raccoon {
    let seat: Int, human: Bool, coat: Coon, wet = Coon(.zero)
    var room = 0, snacks = 4, stash = 0, item: Item?, mitt = false, show = CGPoint(x: 150, y: 135)
    var held = false, heldFor = 0.0, armed = false, x = 0.0, y = 0.0, v = 0.0, r = 0.0, score = 0.0, done = false, out = false, prize = 0
    var name: String { seatNames[seat] }
    init(_ s: Int, human h: Bool) { seat = s; human = h; coat = Coon(.zero); box(coat.paint.ctx, 0, 0, MW, MH, col(seatTints[s], 0.5)) }
}

final class Party {
    enum Stage { case setup, turn, move, event, stroll, intro, play, score, over }
    unowned let g: Game
    var stage = Stage.setup, s = 0.0, seats = [1, 2, 2, 2, 0, 0, 0, 0], all: [Raccoon] = [], who = 0, round = 1, window = 9, owner = 13, dice = 1, steps = 0, msg = "", order: [Int] = []
    var mg = 0, t = 0.0, lit = false, flip = 0.0, warn = 0.45, shut = 0.0, lids: [Double] = [], nextLid = 0.0, hue = 0.0, finish = 0.0
    init(_ g: Game) { self.g = g }
    var now: Raccoon { all[who] }
    func go(_ x: Stage) { stage = x; s = 0 }
    func rnd(_ a: Double, _ b: Double) -> Double { .random(in: a...b) }
    func far(from r: Int) -> Int { (r + .random(in: 5...13)) % house.count }

    func begin() {
        all = seats.enumerated().filter { $1 > 0 }.map { Raccoon($0, human: $1 == 1) }; guard all.count > 1 else { msg = "You need at least two raccoons."; return }
        who = 0; round = 1; window = .random(in: 6...12); owner = 14; order = []; msg = "\(now.name) goes first."; go(.turn)
    }
    // MARK: board
    func roll() { guard stage == .turn else { return }; dice = .random(in: 1...6); steps = dice; msg = "\(now.name) scurries \(dice)."; g.sound("Pop"); go(.move) }
    func bust(_ p: Raccoon) -> String {
        if p.mitt { p.mitt = false; return "\(p.name) was spotted, but the oven mitt saved the snacks." }
        let n = (p.snacks + 1) / 2; p.snacks -= n; g.sound("Basso"); return "The homeowner caught \(p.name). \(n) snack\(n == 1 ? "" : "s") dropped."
    }
    func use() {
        guard stage == .turn, let i = now.item else { return }; let p = now; p.item = nil; s = 0
        let rival = all.filter { $0 !== p }.max { ($0.stash, $0.snacks) < ($1.stash, $1.snacks) }!
        switch i {
        case .blower: rival.room = (rival.room + house.count - 4) % house.count; msg = "\(p.name) blew \(rival.name) back four rooms."
        case .toy: owner = rival.room; msg = "Squeak! " + bust(rival)
        case .mitt: p.mitt = true; msg = "\(p.name) put on the oven mitt."
        case .magnet: let r = all.filter { $0 !== p }.max { $0.snacks < $1.snacks }!, n = min(4, r.snacks); r.snacks -= n; p.snacks += n; msg = "\(p.name) pulled \(n) snacks off \(r.name)." }
        g.sound("Tink")
    }
    func step() {
        let p = now; p.room = (p.room + 1) % house.count; steps -= 1; s = 0; var sold = false
        if p.room == window, p.snacks >= windowPrice {
            p.snacks -= windowPrice; p.stash += 1; window = far(from: window); sold = true; msg = "\(p.name) got a stash out the window!"; g.sound("Glass")
            if p.stash == 3 { finale(); return } }
        guard steps == 0 else { return }
        if owner == p.room { msg = bust(p) } else {
            var m = ""
            switch house[p.room].kind {
            case .snack: p.snacks += 3; m = "\(p.name) found 3 snacks."
            case .feast: p.snacks += 5; m = "\(p.name) found a feast: 5 snacks."
            case .item: if p.item == nil { p.item = Item.allCases.randomElement()!; m = "\(p.name) found a \(p.item!.name)." } else { p.snacks += 2; m = "Paws full, so \(p.name) took 2 snacks." }
            case .trap: let n = min(3, p.snacks); p.snacks -= n; m = "Crash! \(p.name) dropped \(n) snacks."
            case .plain: m = "\(p.name) catches a breath." }
            if !sold { msg = m } }
        go(.event)
    }
    func finale() { all.sort { ($0.stash, $0.snacks) > ($1.stash, $1.snacks) }; g.sound("Glass"); go(.over) }
    func stroll() {
        owner = far(from: owner); let c = all.filter { $0.room == owner }; msg = c.isEmpty ? "The homeowner wanders into the \(house[owner].name.lowercased())." : c.map(bust).joined(separator: " "); go(.stroll)
    }
    // MARK: input
    func key(_ k: String, down: Bool) -> Bool {
        guard let seat = seatKeys.firstIndex(of: k) else { return false }
        if stage == .setup { if down { seats[seat] = seats[seat] == 1 ? 0 : 1; msg = ""; g.sound("Pop") }; return true }
        guard let p = all.first(where: { $0.seat == seat && $0.human }) else { return true }
        p.held = down; p.heldFor = 0
        if stage == .turn, p === now { if down { p.armed = true } else if p.armed { p.armed = false; roll() } } else if stage == .play, down { tap(p) }
        return true
    }
    func click(_ p: CGPoint) { if stage == .setup, let i = (0..<8).first(where: { seatRect($0).contains(p) }) { seats[i] = (seats[i] + 1) % 3; msg = ""; g.sound("Pop") } }
    func skip() { switch stage { case .intro: play(); case .score: nextRound(); default: break } }
    var buttons: [Button] {
        func b(_ l: String, _ k: String, _ x: CGFloat, _ w: CGFloat, _ on: Bool, _ a: @escaping () -> Void) -> Button { Button(label: l, key: k, rect: CGRect(x: x, y: H + 16, width: w, height: 48), on: on, act: a) }
        switch stage {
        case .setup: return [b("Start the party", "\r", 390, 240, true, begin), b("Menu", "\u{1b}", 640, 170, false) { self.g.phase = .menu }]
        case .turn where now.human: return [b("Scurry", " ", 880, 130, true, roll)] + (now.item == nil ? [] : [b("Use it", "\t", 1020, 150, false, use)])
        case .intro, .score: return [b(stage == .intro ? "Go" : "Next", "\r", 1040, 130, true, skip)]
        case .over: return [b("Play again", "\r", 390, 200, true, begin), b("Menu", "\u{1b}", 600, 200, false) { self.go(.setup); self.g.phase = .menu }]
        default: return [] }
    }
    // MARK: time
    func tick(_ dt: Double) {
        s += dt; for p in all { p.heldFor += dt; let q = spot(p), k = CGFloat(min(1, dt * 12)); p.show.x += (q.x - p.show.x) * k; p.show.y += (q.y - p.show.y) * k }
        switch stage {
        case .turn:
            if now.human { if now.armed, now.held, now.heldFor > 0.45, now.item != nil { now.armed = false; use() }; if s > 20 { roll() } }
            else if s > 0.8 { if now.item != nil, Double.random(in: 0...1) < 0.6 { use() } else { roll() } }
        case .move: if s > 0.24 { step() }
        case .event: if s > 1.5 { who += 1; if who == all.count { who = 0; stroll() } else { msg = "\(now.name)'s turn."; go(.turn) } }
        case .stroll: if s > 2 { if order.isEmpty { order = Array(0..<games.count).shuffled() }; mg = order.removeLast(); g.room = makeRoom(.random(in: 0...2), .random(in: 0...UInt64.max)); g.roomImage = g.room.image; go(.intro) }
        case .intro: if s > 6 { play() }
        case .play: tickPlay(dt)
        case .score: if s > 6 { nextRound() }
        default: break }
    }
    func nextRound() { round += 1; if round > rounds { finale() } else { msg = "Round \(round). \(now.name)'s turn."; go(.turn) } }
    func play() {
        t = 0; lit = false; warn = 0.45; flip = rnd(1.5, 3); shut = rnd(4.5, 11); lids = []; nextLid = 0.6; hue = rnd(0, 1); finish = .infinity
        for (i, p) in all.enumerated() { p.x = 0; p.y = 0; p.v = 0; p.score = 0; p.done = false; p.out = false; p.armed = false; p.r = [rnd(0.2, 0.6), rnd(2.5, 10), rnd(0.15, 0.4), rnd(0.01, 0.1), rnd(5, 7.5)][mg]; if !p.human { p.held = false }; if mg == 3 { p.x = Double(i) / Double(all.count) } }
        go(.play)
    }
    func furHue(_ p: Raccoon) -> Double { (p.done ? p.y : p.x + t * 0.2).truncatingRemainder(dividingBy: 1) }
    func miss(_ p: Raccoon) -> Double { let d = abs(furHue(p) - hue); return min(d, 1 - d) }
    func tap(_ p: Raccoon) {
        guard !p.out, !p.done else { return }
        switch mg {
        case 2: if p.y == 0 { p.v = 640; p.y = 0.1 }
        case 3: if t > 0.5 { p.y = furHue(p); p.done = true; p.score = max(0.01, 1 - miss(p) * 2); g.sound("Pop") }
        case 4: p.x += 1; p.score = p.x; if p.x >= 30 { p.done = true; finish = min(finish, t + 1); g.sound("Glass") }
        default: break }
    }
    func laneX(_ i: Int) -> Double { 600 + (Double(i) - Double(all.count - 1) / 2) * min(140, 1040 / Double(all.count)) }
    var lidSpeed: Double { min(1000, 430 + t * 16) }
    func tickPlay(_ dt: Double) {
        t += dt
        switch mg {
        case 0: // the light: dark, a creak, then on
            if t > flip { lit.toggle(); flip = t + (lit ? 1.1 : rnd(1.3, 3.4)); if lit { g.sound("Tink") } else { for p in all { p.r = rnd(0.12, 0.62) } } }
            let creak = !lit && flip - t < warn
            for p in all where !p.done {
                if !p.human { p.held = lit ? t - (flip - 1.1) < p.r - warn : !creak || flip - t > warn - p.r }
                if p.held { if lit, t - (flip - 1.1) > 0.15 { if p.x > 0 { g.sound("Basso") }; p.x = max(0, p.x - 0.3); p.held = false } else { p.x += dt * 0.1 } }
                p.score = p.x; if p.x >= 1 { p.done = true; p.score = 100 - t; finish = min(finish, t + 5) } }
            if all.allSatisfy(\.done) || t > min(finish, 45) { settle() }
        case 1:
            for p in all where !p.done {
                if !p.human { p.held = t > 0.3 && t < p.r }
                if t >= shut { p.done = true; p.out = p.held; if p.held { p.score = 0 } } else if p.held { p.x = 1; p.score += dt * (2 + t) } else if p.x > 0 { p.done = true } }
            if t >= shut, finish == .infinity { finish = t + 1.6; g.sound("Basso") }; if t > finish { settle() }
        case 2:
            if t > nextLid { lids.append(1240); nextLid = t + max(0.8, rnd(1.0, 1.9) - t * 0.012) }
            lids = lids.map { $0 - lidSpeed * dt }.filter { $0 > -60 }
            for (i, p) in all.enumerated() where !p.out {
                if p.y > 0 { p.v -= 1900 * dt; p.y = max(0, p.y + p.v * dt) }
                let ahead = lids.map { $0 - laneX(i) }.filter { $0 > -40 }.min() ?? 9999
                if !p.human, p.y == 0, ahead > 0, ahead / lidSpeed < p.r { tap(p); p.r = rnd(0, 1) < 0.07 + t * 0.006 ? 0.02 : rnd(0.17, 0.4) }
                if abs(ahead) < 34, p.y < 26 { p.out = true; g.sound("Basso") } else { p.score = t } }
            let left = all.filter { !$0.out }.count; if left <= 1 || t > 60 { finish = min(finish, t + 1) }; if t > finish { settle() }
        case 3:
            for p in all where !p.human && !p.done && t > 1.2 && miss(p) < p.r { tap(p) }
            if all.allSatisfy(\.done) || t > 12 { finish = min(finish, t + 2) }; if t > finish { settle() }
        default:
            for p in all where !p.human { p.y += dt * p.r; if p.y > 1 { p.y -= 1; tap(p) } }
            if t > min(finish, 25) { settle() } }
    }
    func settle() {
        for p in all { let place = all.filter { $0.score > p.score }.count; p.prize = p.score <= 0 ? 0 : place < 3 ? [6, 4, 2][place] : 1; p.snacks += p.prize; p.held = false }
        g.sound("Glass"); go(.score)
    }
    let cream = col(0xf3e4c4), amber = col(0xffc65c), ink = col(0x17131a)
    lazy var coats: [Coon] = (0..<8).map { Raccoon($0, human: false).coat }
}

func partyTest() {
    var wins = [Int](repeating: 0, count: 8), time = 0.0, stashes = 0, early = 0; let runs = 70
    for i in 0..<runs { let g = Game(); g.onSound = { _ in }; g.phase = .party; let p = g.party, n = 2 + i % 7; p.seats = (0..<8).map { $0 < n ? 2 : 0 }; p.begin(); var k = 0.0
        while p.stage != .over { p.tick(1 / 30); k += 1 / 30; precondition(k < 3600, "stuck in \(p.stage) \(p.mg)"); precondition(p.all.allSatisfy { $0.snacks >= 0 }) }
        if n == 4 { time += k }; wins[p.all[0].seat] += 1; stashes += p.all.map(\.stash).reduce(0, +); if p.all[0].stash == 3 { early += 1 } }
    print("party ok: wins by seat \(wins), stashes a match \(Double(stashes) / Double(runs)), won early \(early)/\(runs), 4 bots take \(Int(time / 10 / 6) ) tenths of a minute")
}
