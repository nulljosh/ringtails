class_name Hud extends Control
# Everything drawn flat on top: names, scores, title cards.
const INK := Color("1a1122")
const CREAM := Color("fff6e6")
const GOLD := Color("ffd23e")
var main
var font: Font = load("res://assets/font.ttf")
var feed := []
var shout := {}
var clock := 0.0

func _init(m) -> void:
	main = m
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	queue_redraw()

func words(s: String, x: float, y: float, px: float, c: Color, align := 0.5, edge := -1.0) -> void:
	# Letters are made at a few set sizes and scaled from there: a new size every frame is slow and eats memory.
	var n := ceili(pow(1.25, ceilf(log(maxf(4, px)) / log(1.25))))
	var k := maxf(0.01, px / n)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x * k
	var line := int(n * 0.22 if edge < 0 else edge / k)
	draw_set_transform(Vector2(x - w * align, y + px * 0.35), 0, Vector2(k, k))
	if line > 0:
		draw_string_outline(font, Vector2(0, n * 0.07), s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, line, Color(INK, c.a))
		draw_string_outline(font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, line, Color(INK, c.a))
	draw_string(font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)
	draw_set_transform(Vector2.ZERO)
func panel(r: Rect2, c: Color, round := 16.0, edge := 0.0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(round))
	s.set_border_width_all(int(edge))
	s.border_color = INK
	draw_style_box(s, r)
func face(x: float, y: float, k: float, r, sad := false) -> void: # a little raccoon head
	for m in [-1, 1]: draw_circle(Vector2(x + 15 * m * k, y - 14 * k), 8 * k, INK)
	draw_circle(Vector2(x, y), 22 * k, INK)
	draw_circle(Vector2(x, y), 19.5 * k, r.tint)
	for m in [-1, 1]:
		draw_circle(Vector2(x + 8 * m * k, y - 1 * k), 7.5 * k, INK)
		if sad:
			for q in [-1, 1]: draw_line(Vector2(x + (8 * m - 3) * k, y - (1 + 3 * q) * k), Vector2(x + (8 * m + 3) * k, y - (1 - 3 * q) * k), CREAM, 2 * k)
		else: draw_circle(Vector2(x + 8 * m * k, y - 1 * k), 3.4 * k, CREAM)
	draw_circle(Vector2(x, y + 9 * k), 4 * k, INK)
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
			words("A party for raccoons. In somebody else's house.", w / 2, 184, 27, CREAM)
			seats(w, h)
			var on := 0.75 + 0.25 * sin(clock * 5)
			panel(Rect2(w / 2 - 205, 222, 410, 60), Color(GOLD, 1), 30, 4)
			words("ENTER to start" if Input.get_connected_joypads().is_empty() else "ENTER or START", w / 2, 252, 32, INK.lightened(1 - on), 0.5, 0)
		"card":
			var slide := pop(s)
			draw_rect(Rect2(0, 0, w, h), Color(INK, 0.45 * minf(1, s * 4)))
			var off := (1 - slide) * w
			draw_colored_polygon(PackedVector2Array([Vector2(-20 - off, h * 0.3), Vector2(w + 20 - off, h * 0.24), Vector2(w + 20 - off, h * 0.66), Vector2(-20 - off, h * 0.7)]), Raccoon.TINTS[main.round_no % 8].darkened(0.1))
			words("Game %d of %d%s" % [main.round_no, main.rounds, "   DOUBLE POINTS" if main.round_no == main.rounds else ""], w / 2 - off, h * 0.33, 30, GOLD)
			words(main.game.title(), w / 2 + off, h * 0.45, 104, CREAM)
			words(main.game.how(), w / 2 - off, h * 0.585, 30, CREAM)
			var keys := ["WASD run     SPACE jump     F shove", "ARROWS run     PERIOD jump     SLASH shove", "IJKL run     U jump     O shove"]
			if main.humans.size() == 1: words(keys[main.humans[0]] if main.humans[0] < 3 else "STICK run     A jump     X shove", w / 2, h * 0.87, 26, CREAM)
			if main.twist and s > 0.7:
				var k := pop(s - 0.7)
				panel(Rect2(w / 2 - 250 * k, h * 0.7, 500 * k, 66 * k), GOLD, 33, 4)
				words("Twist: %s!" % main.twist, w / 2, h * 0.7 + 33 * k, 36 * k, INK, 0.5, 0)
			elif s > 0.5: words("Get ready", w / 2, h * 0.78, 28, Color(CREAM, 0.6 + 0.4 * sin(clock * 6)))
		"play", "end":
			bar(w, h)
			var left: float = main.game.limit - main.game.t
			if main.stage == "play" and left < 100: words(str(ceili(maxf(0, left))), w / 2, 44, 58 if left > 5 else 58 + 22 * fmod(left, 1), CREAM if left > 5 else Color("ff5a4d"))
			if main.twist: words(main.twist, 24, 40, 28, GOLD, 0)
			if main.stage == "end":
				var win: Array = main.winners
				var c: Color = win[0].tint if win.size() == 1 else CREAM
				var k := pop(main.real)
				words(("%s wins!" % win[0].title) if win.size() == 1 else "It's a tie!", w / 2, h * 0.15, 108 * k, c.lightened(0.15))
		"count":
			bar(w, h)
			var n := 3 - int(s / 0.7)
			var u := fmod(s, 0.7) / 0.7
			words(str(maxi(1, n)), w / 2, h * 0.4, 210 * (1.35 - 0.35 * minf(1, u * 4)), Color(GOLD, 1 - maxf(0, u - 0.7) * 3))
		"scores": scores(w, h, s)
		"podium":
			words("%s wins the party!" % main.players[0].title, w / 2, 76, 78 * pop(s), main.players[0].tint.lightened(0.2))
			bar(w, h)
			if s > 3: words("ENTER for another party", w / 2, 140, 28, Color(CREAM, 0.6 + 0.4 * sin(clock * 5)))
	for i in feed.size():
		var f: Dictionary = feed[i]
		words(f.s, w - 28 + (1 - pop(f.t)) * 300, 44 + i * 36, 27, Color(f.c.lightened(0.2), clampf((2.2 - f.t) * 3, 0, 1)), 1)
	if shout: words(shout.s, w / 2, h * 0.27, 110 * pop(shout.t), shout.c)
	if main.paused:
		draw_rect(Rect2(0, 0, w, h), Color(INK, 0.7))
		words("Paused", w / 2, h * 0.4, 110, CREAM)
		words("ESC carry on      BACKSPACE leave the party", w / 2, h * 0.55, 30, GOLD)
	if main.fade > 0: draw_rect(Rect2(0, 0, w, h), Color(INK, main.fade))

func bar(w: float, h: float) -> void: # one card a raccoon along the bottom
	var n: int = main.players.size()
	var cw := minf(196, (w - 24) / n - 8)
	for i in n:
		var r = main.by_seat[i]
		var x := w / 2 + (i - (n - 1) / 2.0) * (cw + 8) - cw / 2
		var gone: bool = r.out
		var note: String = main.game.label(r)
		var hot := note == "CLOCK!"
		panel(Rect2(x, h - 72, cw, 60), Color(r.tint.darkened(0.6), 0.92) if not gone else Color(INK, 0.7), 14, 0)
		panel(Rect2(x, h - 72, cw, 7), r.tint if not gone else r.tint.darkened(0.6), 4)
		face(x + 30, h - 37, 0.95, r, gone)
		words(r.title + ("" if r.bot else "*"), x + 58, h - 49, 19, Color(CREAM, 0.5 if gone else 1.0), 0, 0)
		words(note if note else "%d pts" % r.points, x + 58, h - 26, 21, Color("ff8a7a") if gone or hot else GOLD, 0, 0)
func seats(w: float, h: float) -> void:
	var n := 8
	var cw := minf(150, (w - 24) / n - 8)
	for i in n:
		var r = main.by_seat[i] if i < main.by_seat.size() else null
		var x := w / 2 + (i - 3.5) * (cw + 8) - cw / 2
		panel(Rect2(x, h - 84, cw, 72), Color(Raccoon.TINTS[i].darkened(0.62), 0.92) if r else Color(INK, 0.5), 14)
		if r == null:
			words("Empty", x + cw / 2, h - 48, 19, Color(CREAM, 0.4), 0.5, 0)
			continue
		panel(Rect2(x, h - 84, cw, 7), r.tint, 4)
		face(x + 28, h - 44, 0.85, r)
		words(r.title, x + 53, h - 58, 18, CREAM, 0, 0)
		words("Bot" if r.bot else main.device_name(r.device), x + 53, h - 34, 16, Color(CREAM, 0.55) if r.bot else GOLD, 0, 0)
	panel(Rect2(w / 2 - 590, h - 158, 1180, 68), Color(INK, 0.72), 18)
	words("Join:  WASD, jump SPACE, shove F      Arrows, jump PERIOD, shove SLASH      IJKL, jump U, shove O      Gamepad: A jump, X shove", w / 2, h - 134, 19, CREAM)
	words("- and + change the number of bots      F11 full screen      0 sound", w / 2, h - 106, 17, Color(CREAM, 0.75))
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
