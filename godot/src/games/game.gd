class_name MiniGame extends Node3D
# What every minigame shares: a floor, a clock, a winner.
var main
var players: Array = []
var t := 0.0
var limit := 40.0
var over := false
var kick := 9.0 # how hard a shove lands
var knockout := false # last one standing wins
var view := Vector3(0, 13, 12.5) # camera seat, looking at `look`
var look := Vector3(0, 0, 0.6)

func title() -> String: return ""
func how() -> String: return ""
func build() -> void: pass
func start() -> void: pass
func tick(_dt: float) -> void: pass
func think(_r, _dt: float) -> void: pass
func floor_at(_p: Vector3) -> float: return 0.0
func keep_in(p: Vector3, _r) -> Vector3: return p
func on_hit(_by, _to) -> void: pass
func rest(_r) -> Vector3: return Vector3.ZERO # somewhere solid for the winner to dance
func label(r) -> String: return "Out" if r.out else ""
func alive() -> Array: return players.filter(func(r): return not r.out)
func spawn(i: int, n: int) -> Vector3:
	var a: float = TAU * i / n + PI / 2
	return Vector3(cos(a) * 3.8, 0, sin(a) * 3.8)

func lose(r) -> void:
	if r.out: return
	r.out = true
	r.score = t
	r.stun = 9
	main.sound.play("out", randf_range(0.9, 1.1))
	main.shake(0.35)
	main.hud.say("%s is out!" % r.title, r.tint)
	main.fx.burst(r.position + Vector3(0, 0.8, 0), r.tint, 26)

func finish() -> void:
	if over: return
	over = true
	for r in players:
		if not r.out and knockout: r.score = t + 1

# Everything on the field moves here, whatever the game.
func physics(dt: float) -> void:
	for r in players: r.step(dt, self)
	var live := alive()
	for i in live.size():
		var a = live[i]
		if a.lunge > 0:
			for b in live:
				if b == a or a.hit_list.has(b) or b.safe > 0: continue
				var d: Vector3 = b.position - a.position
				if absf(d.y) > 1.3: continue
				d.y = 0
				if d.length() < 1.35 + (main.noggin - 1) * 0.4 and (d.length() < 0.5 or d.normalized().dot(a.forward) > 0.35):
					a.hit_list.append(b)
					var dir: Vector3 = (d.normalized() + a.forward).normalized() if d.length() > 0.05 else a.forward
					b.knock(dir * kick * main.punch + Vector3(0, 5.5, 0))
					main.sound.play("bonk", randf_range(0.85, 1.2))
					main.fx.burst(b.position + Vector3(0, 1, 0), Color("fff3b0"), 10)
					main.shake(0.16)
					on_hit(a, b)
		for j in range(i + 1, live.size()):
			var o = live[j]
			var gap: Vector3 = o.position - a.position
			if absf(gap.y) > 1.2: continue
			gap.y = 0
			var len := gap.length()
			if len < Raccoon.RADIUS * 2:
				var push: Vector3 = (gap / len if len > 0.01 else Vector3(1, 0, 0)) * (Raccoon.RADIUS * 2 - len) * 0.5
				a.position = keep_in(a.position - push, a)
				o.position = keep_in(o.position + push, o)
	if knockout:
		for r in live:
			if r.position.y < -3: lose(r)
		if alive().size() <= 1: finish()
	if t >= limit: finish()

# Bots
func go(r, to: Vector3, pace := 1.0) -> void:
	var d: Vector3 = to - r.position
	d.y = 0
	r.move = Vector2(d.x, d.z).limit_length(1) * pace if d.length() > 0.15 else Vector2.ZERO
func nearest(r, from: Array):
	var best = null
	var far := INF
	for o in from:
		if o == r: continue
		var d: float = o.position.distance_squared_to(r.position)
		if d < far:
			far = d
			best = o
	return best
func swing(r, at, dt: float, eager := 5.0) -> void: # shove if it would land
	if at == null or r.cool > 0: return
	var d: Vector3 = at.position - r.position
	d.y = 0
	if d.length() < 1.5 and d.normalized().dot(r.forward) > 0.6 and randf() < dt * eager * r.skill: r.want_shove = true

# Scenery
func room(floor_a: Color, floor_b: Color, wall: Color, y := -5.0) -> void:
	var g := Kit.box(self, Vector3(0, y - 0.5, 0), Vector3(110, 1, 70), null)
	var m := ShaderMaterial.new()
	m.shader = load("res://src/checks.gdshader")
	m.set_shader_parameter("a", floor_a)
	m.set_shader_parameter("b", floor_b)
	g.material_override = m
	Kit.box(self, Vector3(0, y + 12, -17), Vector3(110, 24, 1), Kit.mat(wall))
	Kit.box(self, Vector3(0, y + 0.6, -16.3), Vector3(110, 1.2, 0.5), Kit.mat(wall.lightened(0.35)))
	for x in [-13.0, 13.0]:
		Kit.box(self, Vector3(x, y + 9, -16.4), Vector3(7, 7, 0.4), Kit.mat(Color("f7ead2")))
		Kit.box(self, Vector3(x, y + 9, -16.2), Vector3(6, 6, 0.4), Kit.mat(Color("2b3f8f"), 0.7))
		Kit.box(self, Vector3(x, y + 9, -15.95), Vector3(0.25, 6, 0.2), Kit.mat(Color("f7ead2")))
		Kit.box(self, Vector3(x, y + 9, -15.95), Vector3(6, 0.25, 0.2), Kit.mat(Color("f7ead2")))
		Kit.ball(self, Vector3(x + 1.4, y + 10.6, -15.95), Vector3(0.7, 0.7, 0.1), Kit.mat(Color("fff6c9"), 1.2))
	furnish(y, wall)
	for i in 15: # fairy lights
		var x := -21.0 + i * 3.0
		Kit.ball(self, Vector3(x, y + 14.5 - absf(sin(i * PI / 5)) * 1.3, -15.6), Vector3.ONE * 0.3, Kit.mat(Raccoon.TINTS[i % 8], 1.6))
func furnish(y: float, wall: Color) -> void: # giant furniture along the back wall, a different line-up each room
	var pick := absi(title().hash()) % 4
	var at := [-7.0, 0.0, 7.0, 20.5, -20.5]
	for i in at.size():
		var n := Node3D.new()
		n.position = Vector3(at[i], y, -14.6)
		add_child(n)
		match (i + pick) % 4:
			0: # bookshelf
				var wood := Kit.mat(Color("9a5b3a"), 0, true)
				Kit.box(n, Vector3(0, 4.5, 0), Vector3(5.4, 9, 1.8), wood)
				for row in 4:
					Kit.box(n, Vector3(0, 1.35 + row * 2.1, 0.5), Vector3(4.8, 1.8, 1.2), Kit.mat(Color("4a2a22")))
					for b in 7: Kit.box(n, Vector3(-2.0 + b * 0.66, 1.2 + row * 2.1, 0.75), Vector3(0.5, 1.5, 1.0), Kit.mat(Raccoon.TINTS[(b * 3 + row) % 8].darkened(0.15)))
			1: # plant
				Kit.tube(n, Vector3(0, 0.9, 0), 0.9, 1.3, 1.8, Kit.mat(Color("ff8a5c"), 0, true))
				for k in 7:
					var leaf := Kit.ball(n, Vector3(cos(k * 0.9) * 1.2, 3.4 + (k % 3) * 0.9, sin(k * 0.9) * 0.7), Vector3(0.65, 1.8, 0.3), Kit.mat(Color("3fbf74") if k % 2 else Color("2f9a5e"), 0, true))
					leaf.rotation.z = -cos(k * 0.9) * 0.7
			2: # armchair
				var c := Kit.mat(wall.lightened(0.2).lerp(Color("ffb03d"), 0.6), 0, true)
				Kit.box(n, Vector3(0, 1.3, 0.3), Vector3(4.2, 1.6, 3.0), c)
				Kit.box(n, Vector3(0, 3.2, -0.9), Vector3(4.2, 3.6, 0.9), c)
				for m in [-1.0, 1.0]: Kit.box(n, Vector3(2.3 * m, 1.9, 0.3), Vector3(0.9, 2.6, 3.2), c)
				Kit.box(n, Vector3(0.3, 2.7, -0.1), Vector3(1.6, 1.3, 0.5), Kit.mat(Color("ff6fae"), 0, true)).rotation.z = 0.3
			3: # a stack of presents
				for k in 3:
					var w := 3.4 - k * 0.8
					var tone: Color = Raccoon.TINTS[(k * 3 + pick) % 8]
					Kit.box(n, Vector3((k % 2) * 0.4, 1.1 + k * 2.0, 0.2), Vector3(w, 2.0, w * 0.7), Kit.mat(tone, 0, true)).rotation.y = k * 0.3
					Kit.box(n, Vector3((k % 2) * 0.4, 1.1 + k * 2.0, 0.2), Vector3(0.4, 2.06, w * 0.7 + 0.06), Kit.mat(Color("fff3d6"))).rotation.y = k * 0.3
func slab(size: Vector3, c: Color) -> void: # a floor with a lip, top at zero
	Kit.box(self, Vector3(0, -size.y / 2, 0), size, Kit.mat(c))
	Kit.box(self, Vector3(0, -size.y / 2 - 0.12, 0), size + Vector3(0.5, -0.1, 0.5), Kit.mat(c.darkened(0.4)))
