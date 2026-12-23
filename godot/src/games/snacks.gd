extends MiniGame
var loose := []
var next := 0.0
var spots := [Vector3(0, 0, -4.6), Vector3(7.2, 0, 0.5), Vector3(-7.2, 0, 0.5)]
var spot := 0
var exit := Node3D.new()
func title(): return "Snack Grab"
func how(): return "Grab snacks, run them to the glowing window. Shove thieves to spill theirs."
func build():
	limit = 40
	room(Color("6b3f4d"), Color("7c4b5a"), Color("2f6d6a"))
	slab(Vector3(18, 0.8, 12), Color("f0b45a"))
	Kit.box(self, Vector3(0, 0.01, 0), Vector3(12, 0.03, 7), Kit.mat(Color("d8564e")))
	Kit.box(self, Vector3(0, 0.03, 0), Vector3(11, 0.03, 6), Kit.mat(Color("f7dfb8")))
	add_child(exit)
	Kit.tube(exit, Vector3(0, 0.05, 0), 1.6, 1.6, 0.06, Kit.mat(Color("8effa0"), 1.0), 32)
	Kit.tube(exit, Vector3(0, 1.6, 0), 1.6, 1.6, 3.2, Kit.mat(Color(0.5, 1, 0.6, 0.16)), 32)
	for k in 10: drop()
func start(): exit.position = spots[0]
func drop(from = null):
	var n := Node3D.new()
	add_child(n)
	snack(n, Vector3.ZERO, loose.size())
	n.position = Vector3(randf_range(-8, 8), randf_range(7, 11), randf_range(-5, 5)) if from == null else from
	loose.append({node = n, v = Vector3.ZERO if from == null else Vector3(randf_range(-4, 4), 7, randf_range(-4, 4)), wait = 0.0 if from == null else 0.6})
func snack(n: Node3D, p: Vector3, k: int):
	match k % 3:
		0: Kit.ball(n, p, Vector3(0.28, 0.12, 0.28), Kit.mat(Color("c9863f"), 0, true))
		1: Kit.ball(n, p, Vector3(0.22, 0.24, 0.22), Kit.mat(Color("ff4f4f"), 0, true))
		2: Kit.box(n, p, Vector3(0.42, 0.18, 0.32), Kit.mat(Color("ffd84d"), 0, true))
func floor_at(_p): return 0.0
func keep_in(p, _r): return Vector3(clampf(p.x, -8.6, 8.6), p.y, clampf(p.z, -5.6, 5.6))
func carried(r) -> int: return r.brain.get("load", 0)
func tick(dt):
	next -= dt
	if next <= 0 and loose.size() < 16:
		next = 0.45
		drop()
	var s := int(t / 10) % 3
	if s != spot:
		spot = s
		exit.position = spots[s]
		main.sound.play("ding")
		main.hud.say("New window!", Color("8effa0"))
	exit.rotation.y += dt
	for i in range(loose.size() - 1, -1, -1):
		var l: Dictionary = loose[i]
		l.wait -= dt
		l.v.y -= 20 * dt
		l.node.position += l.v * dt
		l.node.rotation.y += dt * 2
		if l.node.position.y < 0.25:
			l.node.position.y = 0.25
			l.v = Vector3.ZERO
		l.node.position = keep_in(l.node.position, null)
		if l.wait > 0 or l.node.position.y > 1.6: continue
		for r in players:
			if r.stun <= 0 and carried(r) < 5 and l.node.position.distance_to(r.position + Vector3(0, 0.5, 0)) < 0.95:
				r.brain.load = carried(r) + 1
				l.node.queue_free()
				loose.remove_at(i)
				snack(r.hold, Vector3(0, carried(r) * 0.27, 0), carried(r))
				r.boost = 1.0 - carried(r) * 0.05
				main.sound.play("pop", 0.9 + carried(r) * 0.12)
				break
	for r in players:
		if carried(r) > 0 and Vector2(r.position.x - exit.position.x, r.position.z - exit.position.z).length() < 1.7:
			r.score += carried(r)
			main.fx.text("+%d" % carried(r), r.position + Vector3(0, 2.4, 0), r.tint)
			main.fx.burst(r.position + Vector3(0, 1.5, 0), Color("8effa0"), 14)
			main.sound.play("ding", 0.9 + carried(r) * 0.08)
			empty(r)
func empty(r):
	r.brain.load = 0
	r.boost = 1
	for c in r.hold.get_children(): c.free()
func on_hit(_by, to):
	for k in carried(to): drop(to.position + Vector3(0, 1.6 + k * 0.2, 0))
	empty(to)
func label(r): return str(int(r.score))
func think(r, dt):
	var b: Dictionary = r.brain
	if not b.has("greed"): b.greed = randi_range(2, 5)
	var rich = null
	for o in players:
		if o != r and carried(o) >= 2 and o.position.distance_to(r.position) < 2.6: rich = o
	if carried(r) >= b.greed or (carried(r) > 0 and limit - t < 4): go(r, exit.position)
	elif rich and carried(r) < 2:
		go(r, rich.position)
		swing(r, rich, dt, 6)
	else:
		var best = null
		var far := INF
		for l in loose:
			var d: float = Vector2(l.node.position.x - r.position.x, l.node.position.z - r.position.z).length() + maxf(0, l.node.position.y - 1) * 0.6 + (int(l.node.get_instance_id()) + r.seat) % 5 * 0.4
			if d < far:
				far = d
				best = l
		if best: go(r, best.node.position)
