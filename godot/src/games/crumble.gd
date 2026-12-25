extends MiniGame
const NX := 13
const NZ := 9
const SIZE := 1.25
var life := []
var tiles := MultiMesh.new() # drawn as one
var drop := []
var shades := [Color("e8524f"), Color("ffb13d"), Color("5fd0c5")]
func title(): return "Crumbly Floor"
func how(): return "Tiles crack, then drop. Keep moving, and jump the gaps."
func teach(): return ["Be the last one standing", "Keep moving. Red tiles are about to drop", "Jump the gaps before they get wide"]
func build():
	knockout = true
	limit = 60
	room(Color("2d4d63"), Color("365b74"), Color("7a4468"))
	var b := BoxMesh.new()
	b.size = Vector3(SIZE - 0.07, 0.4, SIZE - 0.07)
	b.material = Kit._inked(false)
	tiles.transform_format = MultiMesh.TRANSFORM_3D
	tiles.use_colors = true
	tiles.mesh = b
	tiles.instance_count = NX * NZ
	var n := MultiMeshInstance3D.new()
	n.multimesh = tiles
	n.custom_aabb = AABB(Vector3(-10, -32, -8), Vector3(20, 34, 16))
	add_child(n)
	for i in NX * NZ:
		life.append(3.0)
		drop.append(0.0)
		tiles.set_instance_transform(i, Transform3D(Basis(), centre(i) - Vector3(0, 0.2, 0)))
		tiles.set_instance_color(i, shades[2] if (i % 2) == 0 else shades[2].lightened(0.2))
func centre(i: int) -> Vector3: return Vector3((i % NX - (NX - 1) / 2.0) * SIZE, 0, (i / NX - (NZ - 1) / 2.0) * SIZE)
func at(p: Vector3) -> int:
	var x := floori(p.x / SIZE + NX / 2.0)
	var z := floori(p.z / SIZE + NZ / 2.0)
	return z * NX + x if x >= 0 and x < NX and z >= 0 and z < NZ else -1
func floor_at(p):
	var i := at(p)
	return 0.0 if i >= 0 and life[i] > 0 else -100.0
func tick(dt):
	for r in alive():
		var i := at(r.position)
		if t > 1 and r.grounded and i >= 0 and life[i] > 0:
			var was := ceili(life[i])
			life[i] -= dt * (4.2 + t * 0.12)
			if life[i] <= 0: main.sound.play("crack", Same.rnd(0.8, 1.2))
			elif ceili(life[i]) != was: tiles.set_instance_color(i, shades[ceili(life[i]) - 1])
	for i in life.size():
		if life[i] <= 0 and drop[i] > -30:
			life[i] -= dt
			drop[i] += life[i] * dt * 22
			tiles.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -life[i] * 2), centre(i) + Vector3(0, drop[i] - 0.2, 0)))
func rest(r):
	var best: Vector3 = Vector3.ZERO
	var far := INF
	for i in life.size():
		var d: float = Same.dist(centre(i), r.position)
		if life[i] > 0 and d < far:
			far = d
			best = centre(i)
	return best
func think(r, dt):
	var b: Dictionary = r.brain
	b.wait = b.get("wait", 0.0) - dt
	var mine := at(r.position)
	if b.wait <= 0 or not b.has("to") or life[b.to] <= 0:
		b.wait = 0.22 + (1 - r.skill) * 0.4
		var best := -INF
		for i in life.size():
			if life[i] <= 0 or i == mine: continue
			var d: float = Same.dist(centre(i), Vector3(r.position.x, 0, r.position.z))
			if d > 5: continue
			var good: float = life[i] - d * 1.1 + randf()
			for o in [-1, 1, -NX, NX]:
				if i + o >= 0 and i + o < life.size() and life[i + o] > 0: good += 0.5
			if good > best:
				best = good
				b.to = i
	if b.has("to"): go(r, centre(b.to))
	var ahead: Vector3 = r.position + Vector3(r.vel.x, 0, r.vel.z) * 0.13
	if r.grounded and floor_at(ahead) < -50 and randf() < 0.4 + r.skill * 0.5: r.want_jump = 0.1
