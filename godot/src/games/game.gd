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
var clean := false # no jam here
var practice := false # a go before it counts: nobody is out for long and nobody wins
var fizzy := false # soda cans drop in
var cans: Array = [] # each: node, v, fuse, by
var next_can := 5.0
var sore := {} # knocked out, by seat: where they aim, how long until the next pie
var pies: Array = [] # in the air: node, mark, from, to, t, by

func title() -> String: return ""
func how() -> String: return ""
func teach() -> Array: return [] # three short lines: the aim, how, and what to look out for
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
	return Vector3(Same.cosine(a) * 3.8, 0, Same.sine(a) * 3.8)

func lose(r) -> void:
	if r.out: return
	if practice: # straight back in
		main.sound.play("out", 1.2)
		main.fx.burst(r.position + Vector3(0, 0.8, 0), r.tint, 14)
		r.fresh(spawn(r.seat, players.size()))
		r.position.y = 5
		r.safe = 1.5
		return
	r.out = true
	r.score = t
	r.stun = 9
	main.sound.play("out", Same.rnd(0.9, 1.1))
	main.shake(0.35)
	main.hud.say("%s is out!" % r.title, r.tint)
	if not r.bot and knockout and alive().size() > 1: main.hud.say("Run to aim, shove to throw pies", r.tint)
	main.fx.burst(r.position + Vector3(0, 0.8, 0), r.tint, 26)

func finish() -> void:
	if over or practice: return
	over = true
	for p in pies:
		p.node.queue_free()
		p.mark.queue_free()
	pies.clear()
	for h in sore.values(): h.ring.visible = false
	for r in players:
		if not r.out and knockout: r.score = t + 1

# Everything on the field moves here, whatever the game.
func physics(dt: float) -> void:
	for r in players:
		r.step(dt, self)
		if r.grounded and not r.out and r.stun <= 0: main.count("paws", r.seat, Same.size(Vector2(r.vel.x, r.vel.z)) * dt)
	var live := alive()
	for i in live.size():
		var a = live[i]
		if a.lunge > 0:
			for b in live:
				if b == a or a.hit_list.has(b) or b.safe > 0 or main.mates(a, b): continue
				var d: Vector3 = b.position - a.position
				if absf(d.y) > 1.3: continue
				d.y = 0
				if Same.size(d) < 1.35 + (main.noggin - 1) * 0.4 and (Same.size(d) < 0.5 or Same.dot(Same.unit(d), a.forward) > 0.35):
					a.hit_list.append(b)
					main.count("bully", a.seat)
					main.count("bag", b.seat)
					var dir: Vector3 = Same.unit((Same.unit(d) + a.forward)) if Same.size(d) > 0.05 else a.forward
					b.knock(dir * kick * main.punch + Vector3(0, 5.5, 0))
					main.sound.play("bonk", Same.rnd(0.85, 1.2))
					main.sound.play("cry_" + b.kind, Same.rnd(0.94, 1.08))
					if not a.bot or not b.bot: main.freeze(0.055)
					if not clean:
						b.mess(a.tint)
						if floor_at(b.position) > -50: main.fx.splat(Vector3(b.position.x, floor_at(b.position), b.position.z), a.tint, 0.7)
					main.fx.burst(b.position + Vector3(0, 1, 0), Color("fff3b0"), 10)
					main.shake(0.16)
					on_hit(a, b)
		for j in range(i + 1, live.size()):
			var o = live[j]
			var gap: Vector3 = o.position - a.position
			if absf(gap.y) > 1.2: continue
			gap.y = 0
			var len := Same.size(gap)
			if len < Critter.RADIUS * 2:
				var push: Vector3 = (gap / len if len > 0.01 else Vector3(1, 0, 0)) * (Critter.RADIUS * 2 - len) * 0.5
				a.position = keep_in(a.position - push, a)
				o.position = keep_in(o.position + push, o)
	fizz(dt)
	if knockout and not over:
		grudge(dt)
		for r in live:
			if r.position.y < -3: lose(r)
		if alive().size() <= 1: finish()
	if t >= limit: finish()

# Out of the game, not out of the party: knocked out raccoons throw pies.
func grudge(dt: float) -> void:
	var gone := players.filter(func(r): return r.out)
	for r in gone:
		if not sore.has(r.seat):
			sore[r.seat] = {at = Vector3.ZERO, wait = 1.5, ring = Kit.ring(self, Vector3.ZERO, 0.75, 1.0, Kit.mat(r.tint, 0.6))}
			sore[r.seat].ring.visible = not r.bot
			r.want_shove = false
			if r.bot: sore[r.seat].wait = Same.rnd(2, 4) * gone.size()
		var h: Dictionary = sore[r.seat]
		h.wait -= dt
		if r.bot:
			if h.wait <= 0 and alive().size() > 1:
				h.wait = Same.rnd(2, 4) * gone.size() # they take turns, more or less
				h.at = alive().pick_random().position + Vector3(Same.rnd(-1.3, 1.3), 0, Same.rnd(-1.3, 1.3))
				pie(r, h.at)
			continue
		main.steer(r)
		h.at += Vector3(r.move.x, 0, r.move.y) * 9 * dt
		h.at = Vector3(clampf(h.at.x, -8, 8), 0, clampf(h.at.z, -5.5, 5.5))
		h.ring.position = h.at + Vector3(0, 0.12, 0)
		h.ring.scale = Vector3.ONE * (0.5 if h.wait > 0 else 1.0 + Same.sine(t * 8) * 0.06)
		if r.want_shove and h.wait <= 0:
			h.wait = 2.5
			pie(r, h.at)
		r.want_shove = false
	for p in pies.duplicate():
		p.t += dt / 0.8
		p.node.position = p.from + (p.to - p.from) * p.t + Vector3(0, Same.sine(minf(1, p.t) * PI) * 3.5, 0)
		p.node.rotation.x += dt * 9
		p.mark.scale = Vector3.ONE * (0.4 + 0.6 * p.t)
		if p.t < 1: continue
		pies.erase(p)
		p.node.queue_free()
		p.mark.queue_free()
		main.sound.play("splat", 1.15)
		main.fx.burst(p.to + Vector3(0, 0.4, 0), Color("fff6e0"), 22)
		if floor_at(p.to) > -50: main.fx.splat(Vector3(p.to.x, floor_at(p.to), p.to.z), p.by.tint, 1.5)
		for r in alive():
			var d: Vector3 = r.position - p.to
			if absf(d.y) > 1.6 or r.safe > 0: continue
			d.y = 0
			if Same.size(d) < 1.3:
				r.knock((Same.unit(d) if Same.size(d) > 0.05 else r.forward) * kick * 0.6 + Vector3(0, 5, 0), 0.5)
				r.mess(p.by.tint)
				main.count("pies", p.by.seat)
				main.sound.play("cry_" + r.kind, 0.85)
				main.shake(0.2)
func pie(by, to: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	Kit.tube(n, Vector3.ZERO, 0.36, 0.5, 0.2, Kit.mat(Color("d9934e"), 0, true))
	Kit.ball(n, Vector3(0, 0.12, 0), Vector3(0.44, 0.24, 0.44), Kit.mat(Color("fff6e0")))
	Kit.ball(n, Vector3(0, 0.36, 0), Vector3.ONE * 0.11, Kit.mat(by.tint, 0.4))
	var spot := Vector3(to.x, 0.1, to.z)
	pies.append({node = n, mark = Kit.ring(self, spot, 0.95, 1.2, Kit.mat(by.tint, 0.5)), from = Vector3(to.x * 1.3, 2.0, 11), to = Vector3(to.x, 0, to.z), t = 0.0, by = by})
	n.position = pies[-1].from
	main.sound.play("whoosh", 1.2)

# Soda cans: shove one, it fizzes, it goes off.
func soda(at: Vector3) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	Kit.tube(n, Vector3(0, 0.42, 0), 0.32, 0.32, 0.72, Kit.mat(Color("ff3b6b"), 0.1, true))
	Kit.tube(n, Vector3(0, 0.42, 0), 0.33, 0.33, 0.24, Kit.mat(Color("fff6e6")))
	for y in [0.06, 0.8]: Kit.tube(n, Vector3(0, y, 0), 0.27, 0.27, 0.08, Kit.mat(Color("cfd6de")))
	cans.append({node = n, v = Vector3.ZERO, fuse = -1.0, by = null})
	return cans[-1]
func fizz(dt: float) -> void:
	next_can -= dt
	if fizzy and next_can <= 0 and cans.size() < 2:
		next_can = Same.rnd(6, 10)
		for go_ in 12:
			var at := Vector3(Same.rnd(-6, 6), 0, Same.rnd(-4, 4))
			if floor_at(at) > -50 and keep_in(at, null).is_equal_approx(at):
				soda(at + Vector3(0, 10, 0))
				break
	for c in cans.duplicate():
		var n: Node3D = c.node
		c.v.y -= 24 * dt
		var was := n.position.y
		n.position = keep_in(n.position + c.v * dt, null)
		var y := floor_at(n.position)
		if was >= y - 0.4 and n.position.y <= y:
			n.position.y = y
			c.v.y = -c.v.y * 0.4 if c.v.y < -3 else 0.0
			c.v.x *= 1 - minf(1, dt * 1.5)
			c.v.z *= 1 - minf(1, dt * 1.5)
		if n.position.y < -12:
			cans.erase(c)
			n.queue_free()
			continue
		if c.fuse < 0:
			for r in alive():
				if r.lunge > 0 and Same.dist(r.position, n.position) < 1.35 and Same.dot(Same.unit((n.position - r.position)), r.forward) > 0.2:
					c.fuse = 1.15
					c.by = r
					c.v = r.forward * 10.5 + Vector3(0, 3.5, 0)
					main.sound.play("fizz")
					break
			continue
		c.fuse -= dt
		n.rotation.x += dt * 14
		n.rotation.y += dt * 9
		n.scale = Vector3.ONE * (1.25 - c.fuse * 0.2 + Same.sine(t * 60) * 0.06)
		main.fx.burst(n.position + Vector3(0, 0.6, 0), Color("ffe9f2"), 1)
		for r in alive():
			if r != c.by and c.fuse < 1.0 and Same.dist(r.position, n.position) < 0.95: c.fuse = 0
		if c.fuse <= 0: pop_can(c)
func pop_can(c: Dictionary) -> void:
	var at: Vector3 = c.node.position
	cans.erase(c)
	c.node.queue_free()
	main.sound.play("boom", 1.35)
	main.sound.play("splat", 0.8)
	main.fx.burst(at + Vector3(0, 0.7, 0), Color("ff7aa8"), 60)
	main.shake(0.6)
	main.slowly(0.3)
	if not clean and floor_at(at) > -50: main.fx.splat(Vector3(at.x, floor_at(at), at.z), Color("ff4f86"), 2.6)
	for r in alive():
		var d: Vector3 = r.position - at
		d.y = 0
		if Same.size(d) < 3.0 and r.safe <= 0:
			r.knock((Same.unit(d) if Same.size(d) > 0.05 else Vector3.RIGHT) * kick * 1.15 + Vector3(0, 8, 0), 0.8)
			r.mess(Color("ff4f86"))
			on_hit(c.by, r)
func eye_can(r, dt: float) -> void: # bots can't resist one either
	for c in cans:
		if c.fuse >= 0 or c.node.position.y > 0.5: continue
		var d: Vector3 = c.node.position - r.position
		d.y = 0
		if Same.size(d) < 2.4:
			go(r, c.node.position)
			if Same.size(d) < 1.3 and Same.dot(Same.unit(d), r.forward) > 0.6 and randf() < dt * 6: r.want_shove = true
			return

# Bots
func go(r, to: Vector3, pace := 1.0) -> void:
	var d: Vector3 = to - r.position
	d.y = 0
	r.move = Same.limit(Vector2(d.x, d.z), 1) * pace if Same.size(d) > 0.15 else Vector2.ZERO
func nearest(r, from: Array):
	var best = null
	var far := INF
	for o in from:
		if o == r or main.mates(o, r): continue
		var d: float = Same.dist(o.position, r.position)
		if d < far:
			far = d
			best = o
	return best
func swing(r, at, dt: float, eager := 5.0) -> void: # shove if it would land
	if at == null or r.cool > 0: return
	var d: Vector3 = at.position - r.position
	d.y = 0
	if Same.size(d) < 1.5 and Same.dot(Same.unit(d), r.forward) > 0.6 and randf() < dt * eager * r.skill: r.want_shove = true

# Scenery
func room(floor_a: Color, floor_b: Color, wall: Color, y := -5.0) -> void:
	var g := Kit.box(self, Vector3(0, y - 0.5, 0), Vector3(110, 1, 70), null)
	var m := ShaderMaterial.new()
	m.shader = load("res://src/checks.gdshader")
	m.set_shader_parameter("a", floor_a)
	m.set_shader_parameter("b", floor_b)
	g.material_override = m
	var set_dressing := Node3D.new()
	add_child(set_dressing)
	Kit.box(set_dressing, Vector3(0, y + 12, -17), Vector3(110, 24, 1), Kit.mat(wall))
	Kit.box(set_dressing, Vector3(0, y + 0.6, -16.3), Vector3(110, 1.2, 0.5), Kit.mat(wall.lightened(0.35)))
	for x in [-13.0, 13.0]:
		Kit.box(set_dressing, Vector3(x, y + 9, -16.4), Vector3(7, 7, 0.4), Kit.mat(Color("f7ead2")))
		Kit.box(set_dressing, Vector3(x, y + 9, -16.2), Vector3(6, 6, 0.4), Kit.mat(Color("2b3f8f"), 0.7))
		Kit.box(set_dressing, Vector3(x, y + 9, -15.95), Vector3(0.25, 6, 0.2), Kit.mat(Color("f7ead2")))
		Kit.box(set_dressing, Vector3(x, y + 9, -15.95), Vector3(6, 0.25, 0.2), Kit.mat(Color("f7ead2")))
		Kit.ball(set_dressing, Vector3(x + 1.4, y + 10.6, -15.95), Vector3(0.7, 0.7, 0.1), Kit.mat(Color("fff6c9"), 1.2))
	furnish(set_dressing, y, wall)
	for i in 15: # fairy lights
		var x := -21.0 + i * 3.0
		Kit.ball(set_dressing, Vector3(x, y + 14.5 - absf(Same.sine(i * PI / 5)) * 1.3, -15.6), Vector3.ONE * 0.3, Kit.mat(Critter.TINTS[i % 8], 1.6))
	Kit.weld(set_dressing, "room" + get_script().resource_path, true)
func furnish(home: Node3D, y: float, wall: Color) -> void: # giant furniture along the back wall, a different line-up each room
	var pick := absi(title().hash()) % 4
	var at := [-7.0, 0.0, 7.0, 20.5, -20.5]
	for i in at.size():
		var n := Node3D.new()
		n.position = Vector3(at[i], y, -14.6)
		home.add_child(n)
		match (i + pick) % 4:
			0: # bookshelf
				var wood := Kit.mat(Color("9a5b3a"), 0, true)
				Kit.box(n, Vector3(0, 4.5, 0), Vector3(5.4, 9, 1.8), wood)
				for row in 4:
					Kit.box(n, Vector3(0, 1.35 + row * 2.1, 0.5), Vector3(4.8, 1.8, 1.2), Kit.mat(Color("4a2a22")))
					for b in 7: Kit.box(n, Vector3(-2.0 + b * 0.66, 1.2 + row * 2.1, 0.75), Vector3(0.5, 1.5, 1.0), Kit.mat(Critter.TINTS[(b * 3 + row) % 8].darkened(0.15)))
			1: # plant
				Kit.tube(n, Vector3(0, 0.9, 0), 0.9, 1.3, 1.8, Kit.mat(Color("ff8a5c"), 0, true))
				for k in 7:
					var leaf := Kit.ball(n, Vector3(Same.cosine(k * 0.9) * 1.2, 3.4 + (k % 3) * 0.9, Same.sine(k * 0.9) * 0.7), Vector3(0.65, 1.8, 0.3), Kit.mat(Color("3fbf74") if k % 2 else Color("2f9a5e"), 0, true))
					leaf.rotation.z = -Same.cosine(k * 0.9) * 0.7
			2: # armchair
				var c := Kit.mat(wall.lightened(0.2).lerp(Color("ffb03d"), 0.6), 0, true)
				Kit.box(n, Vector3(0, 1.3, 0.3), Vector3(4.2, 1.6, 3.0), c)
				Kit.box(n, Vector3(0, 3.2, -0.9), Vector3(4.2, 3.6, 0.9), c)
				for m in [-1.0, 1.0]: Kit.box(n, Vector3(2.3 * m, 1.9, 0.3), Vector3(0.9, 2.6, 3.2), c)
				Kit.box(n, Vector3(0.3, 2.7, -0.1), Vector3(1.6, 1.3, 0.5), Kit.mat(Color("ff6fae"), 0, true)).rotation.z = 0.3
			3: # a stack of presents
				for k in 3:
					var w := 3.4 - k * 0.8
					var tone: Color = Critter.TINTS[(k * 3 + pick) % 8]
					Kit.box(n, Vector3((k % 2) * 0.4, 1.1 + k * 2.0, 0.2), Vector3(w, 2.0, w * 0.7), Kit.mat(tone, 0, true)).rotation.y = k * 0.3
					Kit.box(n, Vector3((k % 2) * 0.4, 1.1 + k * 2.0, 0.2), Vector3(0.4, 2.06, w * 0.7 + 0.06), Kit.mat(Color("fff3d6"))).rotation.y = k * 0.3
func slab(size: Vector3, c: Color) -> void: # a floor with a lip, top at zero
	Kit.box(self, Vector3(0, -size.y / 2, 0), size, Kit.mat(c))
	Kit.box(self, Vector3(0, -size.y / 2 - 0.12, 0), size + Vector3(0.5, -0.1, 0.5), Kit.mat(c.darkened(0.4)))
