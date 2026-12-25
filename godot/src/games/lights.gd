extends MiniGame
var who := Homeowner.new()
var state := 0 # 0 asleep, 1 stirring, 2 looking
var left := 2.5
var done := 0
var sun: OmniLight3D
func title(): return "Lights On"
func how(): return "Tiptoe to the fridge. When the light comes on, don't move a whisker."
func teach(): return ["Get to the fridge on the right", "Run while the light is off", "Light on? Let go of everything"]
func build():
	limit = 45
	view = Vector3(0, 13.5, 14)
	look = Vector3(1.6, 0.4, 0.4)
	room(Color("3c5a4c"), Color("476a5a"), Color("5b4a86"))
	slab(Vector3(23, 0.8, 11), Color("4f8fa8"))
	for i in 8: Kit.box(self, Vector3(-0.5, 0.01, -4.55 + i * 1.3), Vector3(19, 0.03, 1.15), Kit.mat(Critter.TINTS[i].lerp(Color("4f8fa8"), 0.55)))
	Kit.box(self, Vector3(8.4, 0.03, 0), Vector3(0.4, 0.04, 10.6), Kit.mat(Color("ffffff"), 0.6))
	Kit.box(self, Vector3(10.4, 2.2, -3.2), Vector3(1.8, 4.6, 2.8), Kit.mat(Color("eef5f5"), 0, true))
	Kit.box(self, Vector3(9.45, 2.4, -2.2), Vector3(0.12, 1.4, 0.12), Kit.mat(Color("8b9aa0")))
	who.position = Vector3(10.2, 0, 1.6)
	who.scale = Vector3.ONE * 0.95
	add_child(who)
func start():
	for r in players:
		r.face = PI / 2
		r.boost = 0.5 # tiptoe
func spawn(i, n): return Vector3(-9.6, 0, -4.55 + (i + (8 - n) / 2.0) * 1.3)
func floor_at(_p): return 0.0
func keep_in(p, _r): return Vector3(clampf(p.x, -10.6, 9.3), p.y, clampf(p.z, -5.1, 5.1))
func tick(dt):
	left -= dt
	who.tick(dt)
	who.rotation.y = Same.turn(who.rotation.y, -PI / 2 if state == 2 else (0.6 if state == 1 else PI / 2), minf(1, dt * 14))
	if left <= 0:
		state = (state + 1) % 3
		match state:
			0:
				left = Same.rnd(1.2, 3.0)
				who.wake(false)
				main.mood(1.0)
			1:
				left = Same.rnd(0.35, 0.8)
				main.sound.play("creak")
				main.hud.big("...", Color("ffd84d"), 0.5)
			2:
				left = Same.rnd(1.2, 1.9)
				who.wake(true)
				main.sound.play("alarm")
				main.hud.big("FREEZE!", Color("ff5a4d"), 0.9)
				main.mood(1.6)
				for r in players: r.brain.grace = 0.3
	for r in players:
		r.brain.grace = r.brain.get("grace", 0.0) - dt
		if r.brain.has("home"): continue
		if state == 2 and r.brain.grace <= 0 and r.stun <= 0 and r.safe <= 0 and r.position.x > -9 and (Same.size(Vector2(r.vel.x, r.vel.z)) > 0.8 or not r.grounded):
			r.knock(Vector3(-8, 9, 0), 1.1)
			r.safe = 1.1
			main.sound.play("bonk", 0.7)
			main.shake(0.2)
			main.fx.text("Caught!", r.position + Vector3(0, 2.2, 0), Color("ff5a4d"))
		if r.position.x >= 8.4:
			r.brain.home = true
			r.cheer = true
			done += 1
			r.score = 1000 - t
			r.move = Vector2.ZERO
			main.sound.play("ding")
			main.fx.burst(r.position + Vector3(0, 1.5, 0), r.tint, 24)
			main.hud.say("%s made it!" % r.title, r.tint)
			if done == 1: limit = minf(limit, t + 7)
		else: r.score = r.position.x + 11
	if done == players.size(): finish()
func label(r): return "Made it!" if r.brain.has("home") else "%d%%" % int(clampf((r.position.x + 9.6) / 18 * 100, 0, 99))
func think(r, dt):
	var b: Dictionary = r.brain
	if b.has("home"):
		r.move = Vector2.ZERO
		return
	if state == 0:
		b.nerve = randf()
		b.lag = Same.rnd(0.05, 0.42) + (1 - r.skill) * 0.15
		if t > b.get("react", 0.3): go(r, r.position + Vector3(3, 0, 0))
		swing(r, nearest(r, players), dt, 0.25)
	elif state == 1:
		if b.get("nerve", 1.0) < 0.45 * r.skill: r.move = Vector2.ZERO
	else:
		b.lag = b.get("lag", 0.2) - dt
		b.react = t + Same.rnd(0.1, 0.3)
		if b.lag <= 0: r.move = Vector2.ZERO
