extends MiniGame
const NX := 17
const NZ := 11
const SIZE := 0.98
var cells := MultiMesh.new() # one object, not 187
var owner_of := []
var can := Node3D.new()
var next := 4.0
var live_can := false
func title(): return "Paint the Floor"
func how(): return "Your feet are wet paint. Cover the most floor. Grab the can for a big splat."
func teach(): return ["Cover the most floor in your colour", "Just run. Your feet are wet paint", "Grab the can for one big splat"]
func build():
	clean = true
	limit = 35
	room(Color("35507a"), Color("3f5d8c"), Color("a8543f"))
	slab(Vector3(NX * SIZE + 0.5, 0.8, NZ * SIZE + 0.5), Color("d9cfe6"))
	var tile := BoxMesh.new()
	tile.size = Vector3(SIZE - 0.05, 0.05, SIZE - 0.05)
	var wet := StandardMaterial3D.new()
	wet.vertex_color_use_as_albedo = true
	wet.vertex_color_is_srgb = true
	wet.roughness = 0.85
	tile.material = wet
	cells.transform_format = MultiMesh.TRANSFORM_3D
	cells.use_colors = true
	cells.mesh = tile
	cells.instance_count = NX * NZ
	for i in NX * NZ:
		owner_of.append(-1)
		cells.set_instance_transform(i, Transform3D(Basis(), centre(i)))
		cells.set_instance_color(i, Color("dcd3e8"))
	var tiles := MultiMeshInstance3D.new()
	tiles.multimesh = cells
	add_child(tiles)
	add_child(can)
	Kit.tube(can, Vector3(0, 0.5, 0), 0.42, 0.42, 0.8, Kit.mat(Color("e9eef2"), 0, true))
	Kit.tube(can, Vector3(0, 0.92, 0), 0.36, 0.36, 0.06, Kit.mat(Color("ff4fa0"), 0.6))
	can.visible = false
func centre(i: int) -> Vector3: return Vector3((i % NX - (NX - 1) / 2.0) * SIZE, 0, (i / NX - (NZ - 1) / 2.0) * SIZE)
func spawn(i, n):
	var a: float = TAU * i / n
	return Vector3(Same.cosine(a) * 6.5, 0, Same.sine(a) * 4)
func keep_in(p, _r): return Vector3(clampf(p.x, -8.1, 8.1), p.y, clampf(p.z, -5.1, 5.1))
func daub(i: int, r):
	if owner_of[i] >= 0 and main.same_side(owner_of[i], r.seat): return
	for o in players:
		if o.seat == owner_of[i]: o.score -= 1
	owner_of[i] = r.seat
	r.score += 1
	cells.set_instance_color(i, main.colour(r))
func splat(r, at: Vector3, wide: float):
	for i in owner_of.size():
		if Same.dist(centre(i), Vector3(at.x, 0, at.z)) < wide: daub(i, r)
func tick(dt):
	for r in players:
		if r.grounded and r.stun <= 0: splat(r, r.position, 0.72)
	next -= dt
	if next <= 0 and not live_can:
		live_can = true
		can.visible = true
		can.position = Vector3(Same.rnd(-6, 6), 0, Same.rnd(-4, 4))
		main.sound.play("ding", 0.7)
	can.rotation.y += dt * 3
	if live_can:
		for r in players:
			if r.stun <= 0 and Same.dist(r.position, can.position) < 1.1:
				live_can = false
				can.visible = false
				next = 4.5
				splat(r, can.position, 2.9)
				main.fx.burst(can.position + Vector3(0, 0.6, 0), r.tint, 60)
				main.sound.play("splat")
				main.shake(0.4)
				main.hud.say("%s: SPLAT!" % r.title, r.tint)
				break
func on_hit(by, to): splat(by, to.position, 1.5)
func label(r): return "%d%%" % roundi(main.together(r) * 100.0 / owner_of.size())
func think(r, dt):
	var b: Dictionary = r.brain
	b.wait = b.get("wait", 0.0) - dt
	if live_can and Same.dist(can.position, r.position) < 3 + r.skill * 4:
		go(r, can.position)
		return
	if b.wait <= 0 or not b.has("to") or Same.dist(r.position, centre(b.to)) < 0.6:
		b.wait = 1.2
		var best := INF
		for i in owner_of.size():
			if owner_of[i] >= 0 and main.same_side(owner_of[i], r.seat): continue
			var d: float = Same.dist(centre(i), r.position) + randf() * 2.5 - (0.8 if owner_of[i] >= 0 else 0.0)
			if d > 1 and d < best:
				best = d
				b.to = i
	if b.has("to"): go(r, centre(b.to))
	swing(r, nearest(r, players), dt, 1.2)
