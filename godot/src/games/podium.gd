extends MiniGame
# The end: the winner dances, everyone else watches.
var ranks := []
func build():
	limit = INF
	view = Vector3(0, 5.5, 13)
	look = Vector3(0, 2.4, 0)
	room(Color("6a3f8a"), Color("7a4c9c"), Color("d9568a"), -0.4)
	Kit.box(self, Vector3(0, -0.2, 0), Vector3(20, 0.4, 9), Kit.mat(Color("c987b8")))
	for i in 3:
		var s := step_of(i)
		Kit.box(self, Vector3(s.x, s.y / 2, s.z), Vector3(2.7, s.y, 2.7), Kit.mat([Color("ffcf33"), Color("cfd8e6"), Color("e0935a")][i], 0.15, true))
func step_of(i: int) -> Vector3: return [Vector3(0, 2.6, -1), Vector3(-3, 1.7, -0.8), Vector3(3, 1.1, -0.8)][i]
func spawn(i, _n): return step_of(i) if i < 3 else Vector3((i - 5) * 2.2, 0, 2.6)
func floor_at(p):
	for i in 3:
		var s := step_of(i)
		if absf(p.x - s.x) < 1.35 and absf(p.z - s.z) < 1.35: return s.y
	return 0.0
func start():
	for i in players.size(): players[i].cheer = i < 3
func tick(dt):
	if randf() < dt * 3: main.fx.burst(Vector3(randf_range(-8, 8), randf_range(5, 8), randf_range(-3, 1)), Raccoon.TINTS.pick_random(), 30)
	for i in players.size():
		var r = players[i]
		r.move = Vector2.ZERO
		if i == 0: r.face += dt * 5
		if i < 3 and r.grounded and randf() < dt * (3 - i): r.want_jump = 0.1
