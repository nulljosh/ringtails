extends MiniGame
# The lobby: nothing to win, plenty to shove.
func build():
	fizzy = true
	limit = INF
	view = Vector3(0, 8.2, 12.5)
	look = Vector3(0, 1.7, 0)
	room(Color("4a3470"), Color("573f82"), Color("2f5a86"))
	slab(Vector3(17, 0.8, 9), Color("e8604f"))
	Kit.box(self, Vector3(0, 0.01, 0), Vector3(15.6, 0.03, 7.6), Kit.mat(Color("ffd9a0")))
	Kit.box(self, Vector3(0, 0.03, 0), Vector3(14.6, 0.03, 6.6), Kit.mat(Color("e8604f")))
	var sofa := Kit.mat(Color("3fae9c"), 0, true)
	Kit.box(self, Vector3(0, 0.6, -6.6), Vector3(11, 1.4, 2.4), sofa)
	Kit.box(self, Vector3(0, 1.6, -7.6), Vector3(11, 2.8, 0.9), sofa)
	for m in [-1.0, 1.0]:
		Kit.box(self, Vector3(5.9 * m, 1.0, -6.7), Vector3(1.2, 2.2, 2.8), sofa)
		Kit.box(self, Vector3(1.9 * m, 1.6, -7.0), Vector3(1.6, 1.3, 0.5), Kit.mat(Color("ffd23e"), 0, true)).rotation.z = 0.15 * m
		Kit.tube(self, Vector3(9.8 * m, 2.0, -5.5), 0.12, 0.12, 5.6, Kit.mat(Color("2b2230")))
		Kit.tube(self, Vector3(9.8 * m, 5.2, -5.5), 1.2, 0.7, 1.5, Kit.mat(Color("ffe3a1"), 0.9))
func spawn(i, n): return Vector3((i - (n - 1) / 2.0) * 1.7, 0, 1.2 + (i % 2) * 0.8)
func keep_in(p, _r): return Vector3(clampf(p.x, -8, 8), p.y, clampf(p.z, -4.0, 4.0))
func think(r, dt):
	var b: Dictionary = r.brain
	b.wait = b.get("wait", randf() * 3) - dt
	if b.wait <= 0:
		b.wait = randf_range(1, 3.5)
		b.to = Vector3(randf_range(-7.5, 7.5), 0, randf_range(-2, 3.6)) if randf() < 0.6 else r.position
		if randf() < 0.4: r.want_jump = 0.1
	if b.has("to"): go(r, b.to, 0.6)
	swing(r, nearest(r, players), dt, 0.8)
