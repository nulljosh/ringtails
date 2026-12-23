extends RefCounted
# Films the trailer: real games, played by the bots, cut on the beat. --trailer
const BAR := 4 * 60.0 / 164.0 # one bar of music_game
# Each shot plays its game unseen until the good bit is about to happen, then films it.
var shots := [
	{game = "lounge", bars = 2, skip = 1.0, from = Vector3(-5, 2.6, 8), to = Vector3(3.5, 2.2, 6.6), look = Vector3(0, 1.1, 0.8), say = "Eight raccoons broke in."},
	{game = "rumble", bars = 2, skip = 6.0, when = "hit", from = Vector3(4, 7.5, 10), to = Vector3(-2, 6, 9), look = Vector3(0, 0.2, 0), say = "Shove your friends."},
	{game = "crumble", bars = 1, skip = 7.0, from = Vector3(-7, 8, 8), to = Vector3(-4, 7, 9), look = Vector3(0, -0.5, 0), say = "Don't fall."},
	{game = "spin", bars = 1, skip = 17.0, from = Vector3(6, 3.4, 8.5), to = Vector3(3, 3, 9), look = Vector3(0, 0.6, 0), say = "Jump the mop."},
	{game = "snacks", bars = 2, skip = 5.5, from = Vector3(-4, 7, 11), to = Vector3(2, 6, 9.5), look = Vector3(0, 0.6, -0.8), say = "Steal the snacks."},
	{game = "lights", bars = 2, skip = 2.0, when = "stir", from = Vector3(0.5, 5.6, 10.5), to = Vector3(1, 4.4, 9.5), look = Vector3(6.0, 1.3, 0.2), say = "Freeze when they wake up."},
	{game = "alarm", bars = 2, skip = 2.0, when = "blow", from = Vector3(3, 5.5, 9), to = Vector3(-1, 4.2, 7), look = Vector3(0, 1, 0), chase = "clock", say = "Get rid of the clock."},
	{game = "doughnut", bars = 2, skip = 3.0, when = "soda", from = Vector3(-3, 4.5, 8), to = Vector3(1, 4, 7), look = Vector3(0, 0.6, 0), chase = "can", say = "Never shake the soda."},
	{game = "rumble", bars = 2, skip = 9.0, when = "pie", from = Vector3(3, 5.5, 9.5), to = Vector3(0, 4.6, 8.4), look = Vector3(0, 0.5, 0), say = "Knocked out? Throw pies."},
	{game = "paint", bars = 1, skip = 14.0, from = Vector3(0, 14, 6), to = Vector3(1, 12.5, 5), look = Vector3(0, 0, 0), say = "Paint the floor."},
	{game = "doughnut", bars = 1, skip = 4.0, when = "held", from = Vector3(4, 4.5, 7), to = Vector3(1, 3.6, 6), look = Vector3(0, 1, 0), chase = "doughnut", say = "Guard the doughnut."},
	{game = "snacks", bars = 1, skip = 4.0, twist = "Big Heads", from = Vector3(2, 3.4, 7), to = Vector3(0, 3, 6), look = Vector3(0, 1, 0), chase = "leader", say = "Big heads."},
	{game = "crumble", bars = 1, skip = 6.0, twist = "Moon Gravity", from = Vector3(-6, 4, 9), to = Vector3(-3, 3.6, 9), look = Vector3(0, 1, 0), say = "Moon gravity."},
	{game = "podium", bars = 2, skip = 0.6, from = Vector3(-3, 3.4, 9), to = Vector3(1.5, 4, 8), look = Vector3(0, 2.6, -0.6), high = true, say = "One raccoon wins."},
	{game = "lounge", bars = 3, skip = 3.0, from = Vector3(0, 6, 13), to = Vector3(0, 5.4, 11.5), look = Vector3(0, 2.6, 0), last = true}]
var n := -1
var t := 0.0
var left := 0.0
var hits := 0
class Card extends Control: # the only words on screen
	var film
	var font: Font = load("res://assets/font.ttf")
	func _process(_dt: float) -> void: queue_redraw()
	func line(s: String, y: float, big: float, c: Color) -> void:
		var px := maxf(2, big)
		var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
		var at := Vector2((size.x - w) / 2, y)
		for off in [Vector2(0, px * 0.07), Vector2.ZERO]: draw_string_outline(font, at + off, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px), int(px * 0.24), Hud.INK)
		draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px), c)
	func _draw() -> void:
		var x: Dictionary = film.shots[film.n]
		var u := clampf(film.t * 5, 0, 1)
		var k := 1 + 2.7 * pow(u - 1, 3) + 1.7 * pow(u - 1, 2)
		if x.has("last"):
			line("RINGTAILS", size.y * 0.34, size.y * 0.24 * k, Hud.GOLD)
			if film.t > BAR * 0.5: line("A party game for 1 to 8 players", size.y * 0.46, size.y * 0.055, Hud.CREAM)
			if film.t > BAR: line("github.com/nulljosh/ringtails", size.y * 0.92, size.y * 0.045, Hud.CREAM)
			var gone: float = 1 - clampf(film.left * 1.6, 0, 1)
			if gone > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(Hud.INK, gone))
		else: line(x.say, size.y * (0.16 if x.has("high") else 0.92), size.y * 0.1 * k, Hud.CREAM)
func begin(m) -> void:
	seed(21)
	m.set_crowd(8)
	m.hud.visible = false
	var card := Card.new()
	card.film = self
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.hud.get_parent().add_child(card)
	m.sound.tune("music_game")
	m.sound.keep = true # one tune all the way through, whatever the games ask for
	cut(m)
func cut(m) -> void:
	n += 1
	var x: Dictionary = shots[n]
	t = 0
	left = x.bars * BAR
	m.shot = {}
	m.sound.hush = true
	m.players = m.by_seat.duplicate()
	for r in m.by_seat: r.score = 0
	m.twisted(x.get("twist", ""))
	m.open(x.game)
	m.enter("podium" if x.game == "podium" else ("lounge" if x.game == "lounge" else "play"))
	m.trauma = 0
	for i in int(x.skip * 60): m.tick(1 / 60.0)
	if x.has("when"):
		for i in 1800:
			if m.stage != "play" or ready(m, x.when): break
			m.tick(1 / 60.0)
	print("shot %d %s: filmed from %.1f s, %s, %d still in" % [n + 1, x.game, m.game.t, m.stage, m.by_seat.filter(func(r): return not r.out).size()])
	m.sound.hush = false
	m.fx.words_off()
	m.shot = {from = x.from, to = x.to, look = x.look, secs = left}
func ready(m, what: String) -> bool: # is it about to get good?
	var g = m.game
	match what:
		"hit": return g.alive().any(func(r): return r.lunge > 0 and g.nearest(r, g.alive()).position.distance_to(r.position) < 1.6)
		"stir": return g.state == 1 and g.players.any(func(r): return r.position.x > 0)
		"blow": return g.clocks.any(func(c): return c.fuse < 1.1)
		"soda": return g.cans.any(func(c): return c.fuse > 0.9)
		"pie": return g.pies.any(func(p): return p.t > 0.35 and g.alive().any(func(r): return r.position.distance_to(p.to) < 1.2))
		"held": return g.who != null
	return true
func tick(m, dt: float) -> void:
	t += dt
	left -= dt
	if left <= 0:
		if n + 1 == shots.size():
			m.get_tree().quit()
			return
		cut(m)
	var on = null
	match shots[n].get("chase", ""):
		"clock": if m.game.clocks.size(): on = m.game.clocks.reduce(func(a, b): return a if a.fuse < b.fuse else b).who
		"can":
			for c in m.game.cans: if c.fuse > 0: on = c.node
		"doughnut": on = m.game.prize
		"leader": on = m.placed()[0]
	if on: m.shot.look = Vector3(on.position.x, 0.9, on.position.z)
