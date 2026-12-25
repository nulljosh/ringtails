extends MiniGame
var last := 0.0
var clocks := [] # each: node, who, fuse, full, wait, beep
func title(): return "Hot Alarm"
func how(): return "Got the clock? Touch somebody, quick. It's going to blow."
func teach(): return ["Don't be holding the clock when it blows", "Got it? Touch somebody to pass it on", "Haven't got it? Stay away from whoever does"]
func build():
	fizzy = true
	knockout = true
	limit = 75
	room(Color("7a5a2e"), Color("8a6838"), Color("4a3f7d"))
	slab(Vector3(16, 0.8, 11), Color("6fbf73"))
	Kit.tube(self, Vector3(0, 0.02, 0), 4.2, 4.2, 0.04, Kit.mat(Color("f7f0c8")), 48)
	Kit.tube(self, Vector3(0, 0.04, 0), 3.7, 3.7, 0.04, Kit.mat(Color("6fbf73")), 48)
func start():
	arm()
	if players.size() > 5: arm()
func arm():
	var free := alive().filter(func(r): return not clocks.any(func(c): return c.who == r))
	if free.is_empty(): return
	var n := Node3D.new()
	add_child(n)
	Kit.tube(n, Vector3(0, 0.35, 0), 0.42, 0.42, 0.25, Kit.mat(Color("ff3b3b"), 0.2, true)).rotation.x = PI / 2
	Kit.tube(n, Vector3(0, 0.35, 0.1), 0.33, 0.33, 0.1, Kit.mat(Color("fffbe8"))).rotation.x = PI / 2
	for m in [-1.0, 1.0]: Kit.ball(n, Vector3(0.27 * m, 0.8, 0), Vector3.ONE * 0.17, Kit.mat(Color("ffd23e"), 0.2))
	Kit.box(n, Vector3(0, 0.45, 0.17), Vector3(0.05, 0.24, 0.03), Kit.mat(Color("222222")))
	var full := Same.rnd(5.0, 8.5) + (4.0 if alive().size() < 4 else 0.0)
	clocks.append({node = n, who = free.pick_random(), fuse = full, full = full, wait = 0.5, beep = 0.0})
func floor_at(_p): return 0.0
func keep_in(p, r): return p if r and r.out else Vector3(clampf(p.x, -7.6, 7.6), p.y, clampf(p.z, -5.1, 5.1))
func has(r) -> bool: return clocks.any(func(c): return c.who == r)
func tick(dt):
	for r in players: r.boost = 1.16 if has(r) else 1.0
	for c in clocks.duplicate():
		c.fuse -= dt
		c.wait -= dt
		c.beep -= dt
		var hot: float = 1 - c.fuse / c.full
		if c.beep <= 0:
			c.beep = Same.mix(0.6, 0.09, hot)
			main.sound.play("tick", 1 + hot * 0.7)
		c.node.position = c.who.position + Vector3(0, 1.95, 0)
		c.node.scale = Vector3.ONE * (1 + hot * 0.5 + Same.sine(t * (20 + hot * 40)) * 0.1)
		c.node.rotation.z = Same.sine(t * 35) * 0.2 * hot
		if c.wait <= 0 and c.who.stun <= 0:
			for o in alive():
				if o != c.who and not has(o) and Same.dist(o.position, c.who.position) < 1.15:
					main.sound.play("pop", 0.7)
					if not o.bot or t - last > 1.6: # not a wall of words
						last = t
						main.fx.text("Yours!", o.position + Vector3(0, 2.8, 0), o.tint)
					c.who = o
					c.wait = 0.8
					break
		if c.fuse <= 0: boom(c)
func boom(c):
	var r = c.who
	clocks.erase(c)
	c.node.queue_free()
	main.sound.play("boom")
	main.fx.burst(r.position + Vector3(0, 1, 0), Color("ff9a2e"), 60)
	main.shake(0.8)
	main.slowly(0.35)
	main.fx.splat(Vector3(r.position.x, 0, r.position.z), Color("5a3a2a"), 2.2)
	for o in alive():
		var d: Vector3 = o.position - r.position
		if o != r and Same.size(d) < 3.5: o.knock(Same.unit(d) * 8 + Vector3(0, 6, 0))
	lose(r)
	r.vel = Vector3(Same.rnd(-6, 6), 19, Same.rnd(3, 7))
	var n := alive().size()
	if n > 1 and clocks.size() < (2 if n > 4 else 1): arm()
func label(r): return "Out" if r.out else ("CLOCK!" if has(r) else "")
func think(r, dt):
	if has(r):
		go(r, nearest(r, alive().filter(func(o): return not has(o) or o == r)).position if alive().size() > clocks.size() else Vector3.ZERO)
		return
	var run := Vector3.ZERO
	for c in clocks:
		var d: Vector3 = r.position - c.who.position
		d.y = 0
		if Same.size(d) < 5: run += Same.unit(d) * (5.5 - Same.size(d))
	if Same.size(run) < 0.3:
		if not r.brain.has("to") or randf() < dt * 0.7: r.brain.to = Vector3(Same.rnd(-6, 6), 0, Same.rnd(-4, 4))
		go(r, r.brain.to, 0.6)
		return
	run += Vector3(-r.position.x / 7.6, 0, -r.position.z / 5.1) * 2.6
	run += Same.unit(Vector3(-r.position.z, 0, r.position.x)) * 0.8
	go(r, r.position + Same.unit(run) * 3, 0.75 + r.skill * 0.25)
	swing(r, nearest(r, alive()), dt, 1.5)
