extends MiniGame
var r0 := 7.0
var top: Node3D
func title(): return "Table Rumble"
func how(): return "Shove everybody off the table. It's getting smaller."
func teach(): return ["Be the last one on the table", "Run at somebody and shove", "The table shrinks, so stay near the middle"]
func radius() -> float: return Same.mix(r0, 2.4, clampf((t - 5) / 27, 0, 1))
func build():
	fizzy = true
	knockout = true
	kick = 6.0
	limit = 45
	room(Color("4b3b78"), Color("5a4890"), Color("3a5f8a"))
	top = Node3D.new()
	add_child(top)
	Kit.tube(top, Vector3(0, -0.2, 0), r0, r0, 0.4, Kit.mat(Color("ff7a5c")), 48)
	Kit.tube(top, Vector3(0, 0.005, 0), r0 * 0.86, r0 * 0.86, 0.02, Kit.mat(Color("ecc99a")), 48)
	Kit.tube(top, Vector3(0, 0.02, 0), r0 * 0.45, r0 * 0.45, 0.02, Kit.mat(Color("ff7a5c")), 48)
	Kit.tube(top, Vector3(0, 0.035, 0), r0 * 0.33, r0 * 0.33, 0.02, Kit.mat(Color("ecc99a")), 48)
	Kit.tube(self, Vector3(0, -2.9, 0), 1.6, 0.9, 5, Kit.mat(Color("8a4a35")))
func floor_at(p): return 0.0 if Same.size(Vector2(p.x, p.z)) < radius() else -100.0
func tick(_dt):
	kick = Same.mix(2.8, 4.6 + minf(1.6, players.size() * 0.2), minf(1, t / 9)) + t * 0.14 # gentler with few players, and it gets meaner
	var k := radius() / r0
	top.scale = Vector3(k, 1, k)
func think(r, dt):
	var here := Vector3(r.position.x, 0, r.position.z)
	var foe = nearest(r, alive())
	if Same.size(here) > radius() - 1.3: go(r, Vector3.ZERO)
	elif foe:
		var out: Vector3 = Same.unit(foe.position)
		go(r, foe.position - out * 0.7)
	var land: Vector3 = here + r.forward * 2.8
	if t > 1.5 and Same.size(land) < radius(): swing(r, foe, dt, 3) # don't dive off the edge
	if foe and foe.lunge > 0 and randf() < dt * 5: r.want_jump = 0.1
