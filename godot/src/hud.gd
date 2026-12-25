class_name Hud extends Control
# Everything drawn flat on top: names, scores, title cards.
const INK := Color("1a1122")
const CREAM := Color("fff6e6")
const GOLD := Color("ffd23e")
const REACH := 85.0 # how far the thumb stick travels
const CARRY_ON := Rect2(-330, 20, 310, 90) # from the middle of the screen
const LEAVE := Rect2(20, 20, 310, 90)
var main
var font: Font = load("res://assets/font.ttf")
var feed := []
var shout := {}
var clock := 0.0
var on: CanvasItem = self # what the helpers below draw onto
var boxes := {}
var edge := Vector3.ZERO # what a phone's notch and home bar cover: left, right, bottom
var cards: Array = [] # one a raccoon, then the help panel, then the curtain
class Piece extends Control: # redrawn only when what it says changes, which is most of the speed in a browser
	var hud
	var what: Callable
	var said = null
	func says(x) -> void:
		if said == x: return
		said = x
		queue_redraw()
	func _draw() -> void:
		hud.on = self
		what.call()
		hud.on = hud

func _init(m) -> void:
	main = m
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 8: piece(card.bind(i))
	piece(help)
	piece(curtain)
	piece(thumbs)
	move_child(cards[10], 8) # under the curtain
func piece(what: Callable) -> void:
	var p := Piece.new()
	p.hud = self
	p.what = what
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.append(p)
	add_child(p)
func find_edge() -> void:
	var all := Vector2(DisplayServer.window_get_size())
	var clear := Rect2(DisplayServer.get_display_safe_area())
	if all.x > 0 and all.y > 0 and clear.has_area():
		edge = (Vector3(clear.position.x, all.x - clear.end.x, all.y - clear.end.y) * size.x / all.x).round().clamp(Vector3.ZERO, Vector3(200, 200, 60))
func place() -> void: # who shows where, and has anything changed?
	if OS.has_feature("mobile"): find_edge()
	var lobby: bool = main.stage == "lounge"
	var n: int = 8 if lobby else main.by_seat.size()
	var cw := wide(n)
	for i in 8:
		var p: Piece = cards[i]
		p.visible = lobby or (i < n and main.stage in ["learn", "play", "end", "count", "podium", "hall"])
		if not p.visible: continue
		var spot := i
		var gap := 0.0
		if main.crews.size() == n and not lobby: # crews sit together
			spot = 0
			gap = -5.0 if main.crews[i] == 0 else 5.0
			for j in n: if main.crews[j] < main.crews[i] or (main.crews[j] == main.crews[i] and j < i): spot += 1
		p.position = Vector2(size.x / 2 + (spot - (n - 1) / 2.0) * (cw + 8) - cw / 2 + gap, size.y - (84 if lobby else 72) - edge.z)
		var r = main.by_seat[i] if i < main.by_seat.size() else null
		p.says([lobby, cw, r != null, r.bot, r.device, main.net.seat, r.out, r.points, seat_note(r), main.crews] if r else [lobby, cw])
	cards[8].visible = lobby
	cards[8].says([size, main.touchy, edge])
	cards[9].says([main.paused, snappedf(main.fade, 0.01), size, main.touchy, main.upright()])
	cards[10].visible = main.touchy and main.stage in ["lounge", "learn", "count", "play", "end", "hall"]
	cards[10].says([size, edge, lobby, main.thumb, main.thumb_from.round(), main.thumb_at.round(), main.pushed.values()])
func pills() -> Array: # the buttons in the lobby: where, what they say, what they do, and is it a big one?
	var net: Online = main.net
	var keys := func(t: String, k: String) -> String: return t if main.touchy else "%s  (%s)" % [t, k]
	var mid := size.x / 2
	if net.looking: return [[Rect2(mid - 100, 338, 200, 48), "Stop looking", net.hang_up, false]]
	if net.sock == null: return [
		[Rect2(mid - 205, 218, 410, 62), keys.call("Play online", "P"), net.quick, true],
		[Rect2(mid - 205, 290, 200, 50), keys.call("With friends", "H"), net.host, false],
		[Rect2(mid + 5, 290, 200, 50), keys.call("Enter a code", "G"), net.ask, false]]
	if net.hosting and not net.public: return [
		[Rect2(mid - 205, 338, 200, 48), "Send link" if main.touchy and net.web else keys.call("Copy link", "H"), net.share, false],
		[Rect2(mid + 5, 338, 200, 48), "Leave", main.quit, false]]
	return [[Rect2(mid - 100, 338, 200, 48), "Leave", main.quit, false]]
func poke(at: Vector2) -> bool:
	if main.stage != "lounge" or main.paused: return false
	for x in pills():
		if x[0].grow(4).has_point(at):
			main.sound.play("tap")
			x[2].call()
			return true
	return false
func start_box() -> Rect2: return Rect2(size.x / 2 - 205, 350, 410, 50) if main.net.sock == null and not main.net.looking else Rect2(size.x / 2 - 205, 222, 410, 60)
func ready_box() -> Rect2: return Rect2(size.x / 2 + 236, 142, 200, 58)
func seat_at(at: Vector2) -> int: # a card along the bottom of the lobby
	if at.y < size.y - 88 - edge.z: return -1
	return clampi(int((at.x - size.x / 2) / (wide(8) + 8) + 4), 0, 7)
func spots() -> Array: return [[Vector2(size.x - 120 - edge.y, size.y - 215 - edge.z), 88.0, "Jump"], [Vector2(size.x - 305 - edge.y, size.y - 165 - edge.z), 72.0, "Shove"]]
func button_at(at: Vector2) -> int: # fat thumbs: anywhere on the right is one or the other
	if at.x < size.x * 0.6: return -1
	var p := spots()
	return 0 if at.distance_to(p[0][0]) - p[0][1] < at.distance_to(p[1][0]) - p[1][1] else 1
func thumbs() -> void: # stick, buttons and pause, for phones
	var held: bool = main.thumb != main.NOBODY
	var at: Vector2 = main.thumb_from if held else Vector2(175 + edge.x, size.y - 200 - edge.z)
	on.draw_circle(at, 100, Color(INK, 0.4 if held else 0.3))
	on.draw_circle(at + (main.thumb_at - main.thumb_from if held else Vector2.ZERO), 46, Color(CREAM, 0.85 if held else 0.5))
	if not held: words("Run", at.x, at.y, 24, INK, 0.5, 0)
	var i := 0
	for b in spots():
		var hit: bool = main.pushed.values().has(i)
		on.draw_circle(b[0], b[1], Color(INK, 0.55))
		on.draw_circle(b[0], b[1] - 7, Color(GOLD if i == 0 else Color("ff7a6e"), 1.0 if hit else 0.75))
		words(b[2], b[0].x, b[0].y, 32 if i == 0 else 27, INK, 0.5, 0)
		i += 1
	if main.stage != "lounge":
		panel(Rect2(24 + edge.x, 24, 68, 68), Color(INK, 0.5), 18)
		for x in [46, 62]: on.draw_rect(Rect2(x + edge.x, 42, 9, 32), CREAM)
func wide(n: int) -> float: return minf(150 if main.stage == "lounge" else 196, (size.x - 24 - 2 * maxf(edge.x, edge.y)) / n - 8)
func say(s: String, c: Color) -> void:
	feed.append({s = s, c = c, t = 0.0})
	if feed.size() > 4: feed.pop_front()
func big(s: String, c: Color, secs := 0.8) -> void: shout = {s = s, c = c, t = 0.0, secs = secs}
func tick(dt: float) -> void:
	clock += dt
	for f in feed: f.t += dt
	feed = feed.filter(func(f): return f.t < 2.2)
	if shout:
		shout.t += dt
		if shout.t > shout.secs: shout = {}
	place()
	queue_redraw()

func words(s: String, x: float, y: float, px: float, c: Color, align := 0.5, edge := -1.0) -> void:
	# Letters are made at a few set sizes and scaled from there: a new size every frame is slow and eats memory.
	var n := ceili(pow(1.25, ceilf(log(maxf(4, px)) / log(1.25))))
	var k := maxf(0.01, px / n)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x * k
	var line := int(n * 0.22 if edge < 0 else edge / k)
	on.draw_set_transform(Vector2(x - w * align, y + px * 0.35), 0, Vector2(k, k))
	if line > 0:
		on.draw_string_outline(font, Vector2(0, n * 0.07), s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, line, Color(INK, c.a))
		on.draw_string_outline(font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, line, Color(INK, c.a))
	on.draw_string(font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)
	on.draw_set_transform(Vector2.ZERO)
func panel(r: Rect2, c: Color, round := 16.0, edge := 0.0) -> void:
	var k := [c, int(round), int(edge)]
	if not boxes.has(k):
		if boxes.size() > 200: boxes.clear()
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(int(round))
		s.set_border_width_all(int(edge))
		s.border_color = INK
		boxes[k] = s
	on.draw_style_box(boxes[k], r)
func face(x: float, y: float, k: float, r, sad := false) -> void: # a little head: their own shape, with a ring in their colour
	var at := Vector2(x, y)
	var fur: Color = Critter.FUR[r.seat]
	var eye := Vector2(8, -2)
	for m in [-1, 1]:
		match r.kind:
			"raccoon", "bear":
				on.draw_circle(at + Vector2(15 * m, -14) * k, 8.5 * k, INK)
				on.draw_circle(at + Vector2(15 * m, -14) * k, 5.5 * k, fur)
			"cat", "fox":
				for h in 2: on.draw_colored_polygon(PackedVector2Array([at + Vector2((22 - h * 3) * m, -4) * k, at + Vector2((19 - h) * m, -27 + h * 6) * k, at + Vector2((4 + h * 3) * m, -16) * k]), fur if h else INK)
			"rabbit":
				on.draw_line(at + Vector2(8 * m, -12) * k, at + Vector2(11 * m, -33) * k, INK, 12 * k)
				on.draw_line(at + Vector2(8 * m, -12) * k, at + Vector2(11 * m, -31) * k, fur, 7 * k)
			"frog":
				eye = Vector2(11, -15)
				on.draw_circle(at + Vector2(11 * m, -15) * k, 9.5 * k, INK)
				on.draw_circle(at + Vector2(11 * m, -15) * k, 7.5 * k, fur)
	on.draw_circle(at, 22 * k, INK)
	on.draw_circle(at, 20 * k, r.tint)
	on.draw_circle(at, 16.5 * k, fur)
	if r.kind == "penguin": for m in [-1, 1]: on.draw_circle(at + Vector2(6 * m, 0) * k, 8.5 * k, CREAM)
	for m in [-1, 1]:
		var e := at + Vector2(eye.x * m, eye.y) * k
		if r.kind == "raccoon": on.draw_circle(e, 7 * k, INK)
		if sad:
			for q in [-1, 1]: on.draw_line(e + Vector2(-3, 3 * q) * k, e + Vector2(3, -3 * q) * k, CREAM if r.kind == "raccoon" else INK, 2 * k)
		else:
			on.draw_circle(e, 4 * k, CREAM)
			on.draw_circle(e, 2.2 * k, INK)
	match r.kind:
		"duck", "penguin": on.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 5) * k, at + Vector2(8, 5) * k, at + Vector2(0, 13) * k]), Color("ff9d2e"))
		"frog": on.draw_line(at + Vector2(-8, 7) * k, at + Vector2(8, 7) * k, INK, 2.2 * k)
		_: on.draw_circle(at + Vector2(0, 7) * k, 3.4 * k, Color("ff9db4") if r.kind in ["rabbit", "cat"] else INK)
func pop(t: float) -> float: # overshoot, then settle
	var u := clampf(t * 4, 0, 1)
	return 1 + 2.7 * pow(u - 1, 3) + 1.7 * pow(u - 1, 2)

func _draw() -> void:
	var w := size.x
	var h := size.y
	var s: float = main.s
	match main.stage:
		"lounge":
			var k := 1 + sin(clock * 2.4) * 0.02
			words("RINGTAILS", w / 2, 100, 128 * k, GOLD)
			words("Eight animals. Somebody else's house.", w / 2, 184, 27, CREAM)
			var glow := 0.75 + 0.25 * sin(clock * 5)
			var alone: bool = main.net.sock == null and not main.net.looking
			if not main.net.looking and not (main.net.public and main.net.hosting == false): panel(start_box(), Color(INK, 0.8) if alone else GOLD, 25 if alone else 30, 0 if alone else 4)
			var news: String = main.net.line()
			if news:
				var wide_ := font.get_string_size(news, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 48
				panel(Rect2(w / 2 - wide_ / 2, 290, wide_, 42), Color(INK, 0.8), 21)
				words(news, w / 2, 311, 24, CREAM, 0.5, 0)
			for x in pills():
				panel(x[0], GOLD if x[3] else Color(INK, 0.8), 30 if x[3] else 24, 4 if x[3] else 0)
				words(x[1], x[0].get_center().x, x[0].get_center().y, 33 if x[3] else 20, INK.lightened(1 - glow) if x[3] else GOLD, 0.5, 0)
			var go_: Vector2 = start_box().get_center()
			if alone: words("Just this device" if main.touchy else "Just this device  (ENTER)" if Input.get_connected_joypads().is_empty() else "Just this device  (ENTER or START)", go_.x, go_.y, 20, GOLD, 0.5, 0)
			elif main.net.sock and main.net.hosting: words("Start now" if main.touchy else "Start now  (ENTER)", go_.x, go_.y, 32, INK.lightened(1 - glow), 0.5, 0)
			elif main.net.sock and not main.net.public: words("Waiting for the host", go_.x, go_.y, 30, INK.lightened(1 - glow), 0.5, 0)
		"card":
			var slide := pop(s)
			draw_rect(Rect2(0, 0, w, h), Color(INK, 0.45 * minf(1, s * 4)))
			var off := (1 - slide) * w
			draw_colored_polygon(PackedVector2Array([Vector2(-20 - off, h * 0.3), Vector2(w + 20 - off, h * 0.24), Vector2(w + 20 - off, h * 0.66), Vector2(-20 - off, h * 0.7)]), Critter.TINTS[main.round_no % 8].darkened(0.1))
			words("Game %d of %d%s" % [main.round_no, main.rounds, "   DOUBLE POINTS" if main.round_no == main.rounds else ""], w / 2 - off, h * 0.33, 30, GOLD)
			words(main.game.title(), w / 2 + off, h * 0.45, 104, CREAM)
			words(main.game.how(), w / 2 - off, h * 0.585, 30, CREAM)
			if main.twist and s > 0.7:
				var k := pop(s - 0.7)
				panel(Rect2(w / 2 - 250 * k, h * 0.7, 500 * k, 66 * k), GOLD, 33, 4)
				words("Twist: %s!" % main.twist, w / 2, h * 0.7 + 33 * k, 36 * k, INK, 0.5, 0)
			elif main.crews.size() and s > 0.7:
				var k := pop(s - 0.7)
				for i in 2:
					panel(Rect2(w / 2 + (-330 if i == 0 else 40) * k, h * 0.7, 290 * k, 66 * k), main.CREWS[i][1], 33, 4)
					words(main.CREWS[i][0], w / 2 + (-185 if i == 0 else 185) * k, h * 0.7 + 33 * k, 34 * k, INK, 0.5, 0)
				words("v", w / 2, h * 0.7 + 33 * k, 34 * k, CREAM)
			elif s > 0.5: words("Get ready", w / 2, h * 0.78, 28, Color(CREAM, 0.6 + 0.4 * sin(clock * 6)))
		"learn": lesson(w)
		"hall":
			panel(Rect2(w / 2 - 330, 18, 660, 62), Color(INK, 0.85), 31)
			words("Next up: %s" % main.game.doors.filter(func(d): return d.game == main.game.pick)[0].name if main.game.pick else "Stand on a mat to pick the next game", w / 2, 49, 30, GOLD if main.game.pick else CREAM, 0.5, 0)
			if not main.game.pick: words(str(ceili(maxf(0, main.game.LONG - main.game.t))), w / 2 + 390, 49, 50, CREAM)
		"play", "end":
			var left: float = main.game.limit - main.game.t
			if main.stage == "play" and left < 100: words(str(ceili(maxf(0, left))), w / 2, 44, 58 if left > 5 else 58 + 22 * fmod(left, 1), CREAM if left > 5 else Color("ff5a4d"))
			if main.twist: words(main.twist, 112 + edge.x if main.touchy else 24.0, 58 if main.touchy else 40, 28, GOLD, 0) # clear of the pause button
			if main.stage == "end":
				var win: Array = main.winners
				var c: Color = win[0].tint if win.size() == 1 else CREAM
				var k := pop(main.real)
				var crew: bool = main.crews.size() and win.size() < main.by_seat.size()
				if crew: c = main.colour(win[0])
				words(("%s wins!" % (main.CREWS[main.crews[win[0].seat]][0] if crew else win[0].title)) if win.size() == 1 or crew else "It's a tie!", w / 2, h * 0.15, 108 * k, c.lightened(0.15))
		"count":
			var n := 3 - int(s / 0.7)
			var u := fmod(s, 0.7) / 0.7
			words(str(maxi(1, n)), w / 2, h * 0.4, 210 * (1.35 - 0.35 * minf(1, u * 4)), Color(GOLD, 1 - maxf(0, u - 0.7) * 3))
		"scores": scores(w, h, s)
		"prizes": extras(w, h, s)
		"podium":
			words("%s wins the party!" % main.players[0].title, w / 2, 76, 78 * pop(s), main.players[0].tint.lightened(0.2))
			if s > 3: words("Tap for another party" if main.touchy else "ENTER for another party" if Input.get_connected_joypads().is_empty() else "ENTER or START for another party", w / 2, 140, 28, Color(CREAM, 0.6 + 0.4 * sin(clock * 5)))
	for i in feed.size():
		var f: Dictionary = feed[i]
		words(f.s, w - 28 - edge.y + (1 - pop(f.t)) * 300, 44 + i * 36, 27, Color(f.c.lightened(0.2), clampf((2.2 - f.t) * 3, 0, 1)), 1)
	if shout: words(shout.s, w / 2, h * 0.27, 110 * pop(shout.t), shout.c)

func curtain() -> void:
	var w := size.x
	var h := size.y
	if main.paused:
		on.draw_rect(Rect2(0, 0, w, h), Color(INK, 0.7))
		words("Leave the party?" if main.net.on else "Paused", w / 2, h * 0.4, 110, CREAM)
		if main.touchy:
			for x in [[CARRY_ON, "Carry on", GOLD], [LEAVE, "Leave", CREAM]]:
				var r := Rect2(x[0].position + size / 2, x[0].size)
				panel(r, x[2], 45, 4)
				words(x[1], r.get_center().x, r.get_center().y, 36, INK, 0.5, 0)
		else:
			words("ESC carry on      BACKSPACE leave the party", w / 2, h * 0.55, 30, GOLD)
			if main.humans.any(func(d): return d >= main.PADS): words("Gamepad: START carry on      BACK leave the party", w / 2, h * 0.62, 30, GOLD)
	if main.fade > 0: on.draw_rect(Rect2(0, 0, w, h), Color(INK, main.fade))
	if main.upright():
		on.draw_rect(Rect2(0, 0, w, h), INK)
		words("RINGTAILS", w / 2, h * 0.4, 170, GOLD)
		words("Turn your phone sideways", w / 2, h * 0.52, 72, CREAM)
func card(i: int) -> void: # along the bottom: a seat in the lobby, a score in a game
	var r = main.by_seat[i] if i < main.by_seat.size() else null
	var cw := wide(8 if main.stage == "lounge" else main.by_seat.size())
	if main.stage == "lounge":
		panel(Rect2(0, 0, cw, 72), Color(Critter.TINTS[i].darkened(0.62), 0.92) if r else Color(INK, 0.5), 14)
		if r == null:
			words("Empty", cw / 2, 36, 19, Color(CREAM, 0.4), 0.5, 0)
			return
		panel(Rect2(0, 0, cw, 7), r.tint, 4)
		face(28, 40, 0.85, r)
		words(r.title, 53, 26, 18, CREAM, 0, 0)
		words("Bot" if r.bot else main.device_name(r.device), 53, 50, 16, Color(CREAM, 0.55) if r.bot else GOLD, 0, 0)
		return
	if r == null: return
	var gone: bool = r.out
	var note: String = seat_note(r)
	var c: Color = main.colour(r)
	panel(Rect2(0, 0, cw, 60), Color(c.darkened(0.6), 0.92) if not gone else Color(INK, 0.7), 14, 0)
	panel(Rect2(0, 0, cw, 7), c if not gone else c.darkened(0.6), 4)
	face(30, 35, 0.95, r, gone)
	words(r.title + ("" if r.bot else "*"), 58, 23, 19, Color(CREAM, 0.5 if gone else 1.0), 0, 0)
	words(note if note else "%d pts" % r.points, 58, 46, 21 if note.length() < 11 else 16, Color("ff8a7a") if gone or note == "CLOCK!" else GOLD, 0, 0)
func seat_note(r) -> String:
	if main.stage != "learn": return main.game.label(r)
	return "Bot" if r.bot else "Ready!" if main.ready_.has(r.seat) else "Trying it"
func lesson(w: float) -> void: # what to do, while everybody has a go at it
	var k := pop(main.real)
	var mid := w / 2
	panel(Rect2(mid - 460 * k, 16, 920 * k, 200), Color(INK, 0.9), 24, 0)
	if k < 0.9: return
	words(main.game.title(), mid - 432, 50, 40, GOLD, 0, 0)
	words("Practice. Nothing counts yet", mid + 432, 50, 20, Color(CREAM, 0.7), 1, 0)
	var y := 92
	var n := 1
	for line in main.game.teach():
		draw_circle(Vector2(mid - 418, y), 14, GOLD if n == 1 else Color(CREAM, 0.9))
		words(str(n), mid - 418, y, 19, INK, 0.5, 0)
		words(line, mid - 392, y, 23, CREAM, 0, 0)
		y += 32
		n += 1
	words(controls(), mid - 432, 194, 18, Color(CREAM, 0.7), 0, 0)
	var b := ready_box()
	var mine: bool = main.ready_.has(main.net.seat) if main.net.on else not main.ready_.is_empty()
	panel(b, Color("4fd16b") if mine else GOLD, 29, 4)
	words("Ready!" if mine else "Ready" if main.touchy else "Ready  (ENTER)" if Input.get_connected_joypads().is_empty() else "ENTER or START", b.get_center().x, b.get_center().y, 26 if main.touchy or mine else 21, INK, 0.5, 0)
	var left := clampf(1 - main.s / main.LEARN, 0, 1)
	draw_rect(Rect2(mid - 432, 212, 864 * left, 4), GOLD)
func controls() -> String:
	if main.touchy: return "Left thumb runs. Jump and Shove are on the right"
	var keys := ["WASD run     SPACE jump     F shove", "ARROWS run     PERIOD jump     SLASH shove", "IJKL run     U jump     O shove", ""]
	if main.net.on: return keys[0] if Input.get_connected_joypads().is_empty() else "STICK run     A jump     X shove"
	if main.humans.size() != 1: return "Run, jump and shove with your own keys or gamepad"
	return keys[main.humans[0]] if main.humans[0] < 4 else "STICK run     A jump     X shove"
func help() -> void:
	if main.film and "beat" in main.film: return # he's talking there
	var w := size.x
	var h := size.y
	if main.touchy:
		panel(Rect2(w / 2 - 270, h - 140 - edge.z, 540, 46), Color(INK, 0.72), 18)
		words("Tap a seat below to change how many play", w / 2, h - 117 - edge.z, 22, CREAM)
		return
	panel(Rect2(w / 2 - 590, h - 158, 1180, 68), Color(INK, 0.72), 18)
	words("Join:  WASD, jump SPACE, shove F      Arrows, jump PERIOD, shove SLASH      IJKL, jump U, shove O      Gamepad: A jump, X shove", w / 2, h - 134, 19, CREAM)
	words("- and +, or LB and RB, change the number of bots     F11 full screen      0 sound", w / 2, h - 106, 17, Color(CREAM, 0.75))
func extras(w: float, h: float, s: float) -> void: # one at a time, then who won it
	draw_rect(Rect2(0, 0, w, h), Color(INK, 0.72))
	words("Extra prizes", w / 2, 84, 80, GOLD)
	for i in main.extras.size():
		var t: float = s - 0.5 - i * 2.8
		if t < 0: continue
		var k := pop(t)
		var key: String = main.extras[i]
		var got: Array = main.prized.get(key, [])
		var y := h * (0.38 if i == 0 else 0.68)
		panel(Rect2(w / 2 - 430 * k, y - 82 * k, 860 * k, 164 * k), Color(main.by_seat[got[0]].tint.darkened(0.6), 0.95) if got.size() and t > 0.8 else Color(INK, 0.9), 28, 0)
		words(main.EXTRAS[key][0], w / 2 - 395, y - 34, 46 * k, GOLD, 0)
		if t < 0.8: continue
		var p := pop(t - 0.8)
		if got.is_empty():
			words("Nobody, this time", w / 2 - 395, y + 34, 32 * p, CREAM, 0)
			continue
		for j in mini(3, got.size()): face(w / 2 + 270 - j * 66, y - 34, 1.2 * p, main.by_seat[got[j]])
		words(" and ".join(got.slice(0, 2).map(func(q): return main.by_seat[q].title)) + (" and more" if got.size() > 2 else "") + " " + main.EXTRAS[key][1] % int(main.tally[key][got[0]]), w / 2 - 395, y + 34, 29 * p, CREAM, 0)
		words("+3", w / 2 + 398, y - 34, 44 * p, GOLD, 1)
func scores(w: float, h: float, s: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(INK, 0.62 * minf(1, s * 4)))
	words("Scores" if main.round_no < main.rounds else "Final scores", w / 2, 66, 76 * pop(s), GOLD)
	var most := 1.0
	for r in main.players: most = maxf(most, r.points)
	var grow := clampf((s - 1.1) * 1.4, 0, 1)
	grow = 1 - pow(1 - grow, 3)
	var rows: Array = main.by_seat.duplicate()
	var row_h := minf(66, (h - 160) / rows.size())
	for r in rows:
		var was: int = main.rank(r, true)
		var now: int = main.rank(r, false)
		var y := 142 + lerpf(was, now, clampf((s - 1.9) * 2, 0, 1)) * row_h
		var x := w / 2 - 440 + (1 - pop(s - was * 0.05)) * -900
		var pts := lerpf(r.points - main.gains[r.seat], r.points, grow)
		panel(Rect2(x, y - row_h / 2 + 3, 880, row_h - 6), Color(r.tint.darkened(0.68), 0.95), 14)
		panel(Rect2(x + 205, y - row_h * 0.24, 540, row_h * 0.48), Color(INK, 0.5), 10)
		if pts > 0: panel(Rect2(x + 205, y - row_h * 0.24, maxf(18, 540 * pts / most), row_h * 0.48), r.tint, 10)
		face(x + 36, y, minf(1.05, row_h / 56), r)
		words(r.title, x + 72, y, 27, CREAM, 0)
		words(str(roundi(pts)), x + 862, y, 36, CREAM, 1)
		if s > 0.6 and main.gains[r.seat] > 0: words("+%d" % main.gains[r.seat], x + 800, y, 28 * pop(s - 0.6), GOLD, 1)
