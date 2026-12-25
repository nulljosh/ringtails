extends MiniGame
const R := 6.6
var mops := [] # each: node, angle, way
func title(): return "Mop Spin"
func how(): return "Jump the mops. They only get faster."
func teach(): return ["Stay on the drum the longest", "Jump as the mop reaches your feet", "A second mop comes the other way"]
func build():
	knockout = true
	limit = 55
	kick = 7.0
	room(Color("5a3a66"), Color("6a4678"), Color("2f7d8c"))
	Kit.tube(self, Vector3(0, -0.3, 0), R - 0.5, R, 0.6, Kit.mat(Color("58c4dd")), 48)
	Kit.tube(self, Vector3(0, 0.01, 0), R - 0.5, R - 0.5, 0.03, Kit.mat(Color("a9d8e6")), 48)
	Kit.tube(self, Vector3(0, 0.03, 0), 3.2, 3.2, 0.03, Kit.mat(Color("8cc8da")), 48)
	Kit.tube(self, Vector3(0, 0.6, 0), 0.9, 0.6, 1.3, Kit.mat(Color("ffcc33"), 0, true))
	mop(1.0)
func mop(way: float):
	var n := Node3D.new()
	add_child(n)
	Kit.tube(n, Vector3(R / 2, 0.42, 0), 0.13, 0.13, R, Kit.mat(Color("d98b4a"), 0, true)).rotation.z = PI / 2
	for i in 7: Kit.ball(n, Vector3(R - 0.2 - i * 0.2, 0.36, 0), Vector3(0.2, 0.32, 0.34 + (i % 2) * 0.08), Kit.mat(Color("fff3f0" if way > 0 else "ff86c0"), 0, true))
	mops.append({node = n, a = 0.0 if mops.is_empty() else mops[0].a + PI * 0.9, way = way})
func speed() -> float: return minf(4.3, 1.5 + t * 0.075)
func spawn(i, n):
	var a: float = TAU * (i + 0.7) / n
	return Vector3(Same.cosine(a) * 4.4, 0, Same.sine(a) * 4.4)
func floor_at(p): return 0.0 if Same.size(Vector2(p.x, p.z)) < R else -100.0
func keep_in(p, _r):
	var f := Vector2(p.x, p.z)
	if Same.size(f) < 1.3 and p.y > -0.5:
		f = (Same.unit(f) if Same.size(f) > 0.01 else Vector2.RIGHT) * 1.3
		return Vector3(f.x, p.y, f.y)
	return p
func gap(r, m) -> float: # seconds until this mop gets here
	var a := Same.angle(r.position.z, r.position.x)
	return fposmod((a - m.a) * m.way, TAU) / speed()
func tick(dt):
	if mops.size() == 1 and t > 13:
		mop(-1.0)
		main.hud.say("Second mop!", Color("ff86c0"))
		main.sound.play("creak")
	for m in mops:
		m.a = Same.wrap(m.a + m.way * speed() * dt, -PI, PI)
		m.node.rotation.y = -m.a
		for r in alive():
			var reach := Same.size(Vector2(r.position.x, r.position.z))
			var side: float = Same.wrap(Same.angle(r.position.z, r.position.x) - m.a, -PI, PI) * reach
			if absf(side) < 0.42 and r.position.y < 0.62 and r.position.y > -0.5 and r.stun <= 0.2 and r.safe <= 0:
				var a: float = m.a + m.way * PI / 2
				r.knock(Vector3(Same.cosine(a), 0, Same.sine(a)) * (4.5 + speed() * 1.6) + Same.unit(Vector3(r.position.x, 0, r.position.z)) * 6 + Vector3(0, 7, 0), 0.7)
				main.sound.play("bonk", 0.8)
				main.shake(0.25)
				main.fx.burst(r.position + Vector3(0, 0.6, 0), Color("bff0ff"), 14)
func think(r, dt):
	var b: Dictionary = r.brain
	var soon := INF
	for m in mops: soon = minf(soon, gap(r, m))
	if not b.has("when"): b.when = Same.rnd(0.17, 0.27)
	if r.grounded and soon < b.when:
		r.want_jump = 0.05
		b.when = 0.02 if randf() < 0.03 + t * 0.0045 + (1 - r.skill) * 0.08 else Same.rnd(0.14, 0.28)
	var home: Vector3 = Same.unit(Vector3(r.position.x, 0, r.position.z)) * 3.9
	if not r.grounded: r.move = Vector2.ZERO
	else: go(r, home, 0.5)
	swing(r, nearest(r, alive()), dt, 0.5)
