extends MiniGame
# Between games: everybody runs to a door, and the door with the most votes is the next game. People count for more than bots.
const LONG := 9.0
var doors := [] # each: game, at, node, tag, mat
var pick := "" # decided
var shut := 0.0 # since then
var agreed := 0.0 # everybody who is a person has been at the same door this long
func title(): return "The Hallway"
func how(): return "Stand on a mat to pick the next game."
func build():
	clean = true
	limit = INF
	kick = 8.0
	view = Vector3(0, 9.5, 12.5)
	look = Vector3(0, 1.2, -1.2)
	room(Color("5a3a4a"), Color("6a4658"), Color("2f6d7a"))
	slab(Vector3(17, 0.8, 11), Color("d9764a"))
	Kit.box(self, Vector3(0, 0.01, 0.6), Vector3(15.6, 0.03, 7.6), Kit.mat(Color("ffd9a0")))
	Kit.box(self, Vector3(0, 0.03, 0.6), Vector3(14.8, 0.03, 6.8), Kit.mat(Color("d9764a")))
	var offer: Array = main.bag.slice(0, 3)
	for i in offer.size():
		var at := Vector3((i - (offer.size() - 1) / 2.0) * 5.4, 0, -3.0)
		var c: Color = Critter.TINTS[[1, 2, 3][i]]
		var frame := Kit.mat(Color("fffaf0"), 0, true)
		for m in [-1.0, 1.0]: Kit.box(self, at + Vector3(1.35 * m, 1.9, -2.0), Vector3(0.3, 3.8, 0.4), frame)
		Kit.box(self, at + Vector3(0, 3.8, -2.0), Vector3(3.0, 0.3, 0.4), frame)
		Kit.box(self, at + Vector3(0, 1.8, -2.15), Vector3(2.5, 3.6, 0.1), Kit.mat(Color("ffe9a8"), 0.8)) # light in the next room
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = at + Vector3(-1.2, 0, -1.9)
		Kit.box(hinge, Vector3(1.2, 1.8, 0), Vector3(2.4, 3.6, 0.16), Kit.mat(c, 0, true))
		for y in [1.0, 2.6]: Kit.box(hinge, Vector3(1.2, y, 0.1), Vector3(1.7, 1.2, 0.06), Kit.mat(c.darkened(0.15)))
		Kit.ball(hinge, Vector3(2.1, 1.75, 0.18), Vector3.ONE * 0.13, Kit.mat(Color("ffd23e"), 0.4))
		Kit.tube(self, at + Vector3(0, 0.05, 0), 1.7, 1.7, 0.06, Kit.mat(c, 0.15), 32)
		Kit.tube(self, at + Vector3(0, 0.07, 0), 1.35, 1.35, 0.06, Kit.mat(c.lightened(0.55)), 32)
		var tag := Label3D.new()
		tag.font = load("res://assets/font.ttf")
		tag.font_size = 96
		tag.outline_size = 34
		tag.pixel_size = 0.0074
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.outline_modulate = Hud.INK
		tag.position = at + Vector3(0, 4.75, -2.0)
		add_child(tag)
		doors.append({game = offer[i], at = at, hinge = hinge, tag = tag, name = load("res://src/games/%s.gd" % offer[i]).new()})
		var other: MiniGame = doors[-1].name # only wanted for its title
		doors[-1].name = other.title()
		other.free()
func spawn(i, n): return Vector3((i - (n - 1) / 2.0) * 1.6, 0, 3.4)
func floor_at(_p): return 0.0
func keep_in(p, _r): return Vector3(clampf(p.x, -8, 8), p.y, clampf(p.z, -4.2, 5.0))
func door_of(r) -> int:
	for i in doors.size():
		if Same.size(Vector2(r.position.x - doors[i].at.x, r.position.z - doors[i].at.z)) < 1.8: return i
	return -1
func votes(i: int) -> int:
	var n := 0
	for r in players:
		if door_of(r) == i: n += 1 if r.bot else 3
	return n
func tick(dt):
	for i in doors.size():
		var d: Dictionary = doors[i]
		var v := votes(i)
		d.tag.text = "%s\n%s" % [d.name, "Next!" if pick == d.game else "" if pick else str(v)]
		d.tag.modulate = Color("ffd23e") if pick == d.game else Color("fff6e6")
		if pick == d.game: d.hinge.rotation.y = Same.turn(d.hinge.rotation.y, 1.9, minf(1, dt * 9))
	if pick:
		shut += dt
		return
	var where := {}
	for r in players:
		if not r.bot: where[door_of(r)] = true
	agreed = agreed + dt if where.size() == 1 and not where.has(-1) else 0.0
	var left := LONG - t
	if left < 3 and int(left) != int(left + dt): main.sound.play("count")
	if left <= 0 or (agreed > 1.6 and t > 3): choose()
func choose():
	var most := 0
	for i in doors.size(): most = maxi(most, votes(i))
	var tied := range(doors.size()).filter(func(i): return votes(i) == most)
	var win: int = tied.pick_random()
	if most > 0 and tied.size() > 1: # whoever is furthest behind settles it
		var last = null
		for r in players:
			if tied.has(door_of(r)) and (last == null or r.points < last.points): last = r
		win = door_of(last)
	pick = doors[win].game
	main.sound.play("ding")
	main.sound.play("creak")
	main.fx.burst(doors[win].at + Vector3(0, 2, 0), Critter.TINTS[[1, 2, 3][win]], 50)
	for r in players: r.cheer = door_of(r) == win
func label(r):
	var i := door_of(r)
	return doors[i].name if i >= 0 else ""
func think(r, dt):
	var b: Dictionary = r.brain
	if pick:
		r.move = Vector2.ZERO
		return
	if not b.has("to"):
		b.to = randi() % doors.size()
		b.off = Vector3(Same.rnd(-0.9, 0.9), 0, Same.rnd(-0.9, 0.9))
		b.lag = Same.rnd(0.2, 1.2)
	b.lag -= dt
	if b.lag > 0: return
	go(r, doors[b.to].at + b.off)
	swing(r, nearest(r, players), dt, 0.8)
