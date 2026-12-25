extends MiniGame
var prize := Node3D.new()
var who = null
var v := Vector3.ZERO
var wait := 0.0
const GOAL := 10.0
func title(): return "Golden Doughnut"
func how(): return "Hold the doughnut for %d seconds. Shove whoever has it." % int(GOAL)
func teach(): return ["Hold the doughnut for ten seconds in all", "Touch it to pick it up, then run", "Somebody has it? Shove them"]
func build():
	fizzy = true
	limit = 40
	room(Color("2c5f5a"), Color("35706a"), Color("8a3f5f"))
	slab(Vector3(17, 0.8, 11.5), Color("b98cf0"))
	Kit.tube(self, Vector3(0, 0.02, 0), 2.4, 2.4, 0.04, Kit.mat(Color("ffe07a")), 40)
	for m in [-1.0, 1.0]:
		for z in [-2.6, 2.6]: Kit.tube(self, Vector3(4.6 * m, 0.7, z), 0.75, 0.75, 1.5, Kit.mat(Color("ff7fb0"), 0, true))
	add_child(prize)
	Kit.ring(prize, Vector3.ZERO, 0.2, 0.62, Kit.mat(Color("ffcf33"), 0.7, true))
	for i in 7: Kit.ball(prize, Vector3(Same.cosine(i * TAU / 7) * 0.41, 0.2, Same.sine(i * TAU / 7) * 0.41), Vector3.ONE * 0.06, Kit.mat(Critter.TINTS[i], 0.5))
	prize.position = Vector3(0, 6, 0)
func spawn(i, n):
	var a: float = TAU * i / n
	return Vector3(Same.cosine(a) * 6.8, 0, Same.sine(a) * 4.4)
func keep_in(p, _r):
	var q := Vector3(clampf(p.x, -8.1, 8.1), p.y, clampf(p.z, -5.3, 5.3))
	for m in [-1.0, 1.0]:
		for z in [-2.6, 2.6]:
			var d := Vector2(q.x - 4.6 * m, q.z - z)
			if Same.size(d) < 1.2 and q.y < 1.4:
				d = (Same.unit(d) if Same.size(d) > 0.01 else Vector2.RIGHT) * 1.2
				q.x = 4.6 * m + d.x
				q.z = z + d.y
	return q
func tick(dt):
	wait -= dt
	for r in players: r.boost = 1.06 if r == who else 1.0
	prize.rotation.y += dt * 3
	if who:
		prize.position += (who.position + Vector3(0, 2.1, 0) - prize.position) * minf(1, dt * 22)
		var was := int(who.score)
		who.score = minf(GOAL, who.score + dt)
		if int(who.score) != was: main.sound.play("tick", 0.8 + who.score / GOAL)
		if who.score >= GOAL: finish()
		return
	v.y -= 22 * dt
	prize.position += v * dt
	prize.position = keep_in(prize.position, null)
	if prize.position.y < 0.4:
		prize.position.y = 0.4
		v = Vector3.ZERO
	if wait <= 0:
		var near := players.duplicate() # closest paws first
		near.sort_custom(func(a, b): return Same.dist(a.position, prize.position) < Same.dist(b.position, prize.position))
		for r in near:
			if r.stun <= 0 and Same.dist(prize.position, r.position + Vector3(0, 0.7, 0)) < 1.15:
				who = r
				r.safe = 1.3 # a head start
				main.sound.play("ding")
				main.hud.say("%s has the doughnut!" % r.title, r.tint)
				break
func on_hit(_by, to):
	if to != who: return
	who = null
	wait = 0.35 # it bounces off towards the open floor
	var a := randf() * TAU
	var land := Vector3(Same.cosine(a) * 5.0, 0, Same.sine(a) * 3.2)
	v = (land - to.position) * 0.85 + Vector3(0, 10, 0)
	v.x = clampf(v.x, -9, 9)
	v.z = clampf(v.z, -7, 7)
	main.sound.play("squeak")
func cube(x: float) -> float: return x * x * x
func label(r): return "%.0f / %d" % [floorf(r.score), int(GOAL)]
func think(r, dt):
	if who == r:
		var run := Vector3(-cube(r.position.x / 8), 0, -cube(r.position.z / 5)) * 7.0
		for o in players:
			var d: Vector3 = r.position - o.position
			d.y = 0
			if o != r and Same.size(d) < 5: run += Same.unit(d) * (5.2 - Same.size(d)) * 0.6
		run += Same.unit(Vector3(-r.position.z, 0, r.position.x)) * 0.9
		go(r, r.position + Same.unit(run) * 3)
		swing(r, nearest(r, players), dt, 1.0)
	elif who:
		# half chase, half cut the corner, so it never turns into one big pile
		if r.seat % 2 == 0 or players.size() < 4 or Same.dist(r.position, who.position) < 3.2: go(r, who.position + who.vel * 0.2 * r.skill)
		else: go(r, (who.position + who.vel * 0.6) * 0.72 + Vector3(Same.cosine(r.seat * 1.7), 0, Same.sine(r.seat * 1.7)) * 1.4)
		swing(r, who, dt, 3.5)
		swing(r, nearest(r, players), dt, 0.6)
	else: go(r, prize.position + Vector3(v.x, 0, v.z) * 0.35)
