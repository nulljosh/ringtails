extends MiniGame
# Run through a puddle, then stand on a rug of the same colour before the homeowner looks.
const NX := 6
const WIDE := 2.7
const DEEP := 3.4
const LOOKS := 5
var who := Homeowner.new()
var state := 0 # 0 painting, 1 stirring, 2 looking
var left := 5.5
var grace := 0.0 # a blink to get home once the light is on
var looks := 0
var rugs := [] # a row at the back, a row at the front
var hue := [] # which colour each rug is
var pots := [] # the puddles in between
var pot_hue := []
func title(): return "Paint and Hide"
func how(): return "Run through a puddle, then hide on a rug that matches. Shoves spread your paint."
func teach(): return ["Be hidden every time the light comes on", "Run through a puddle to get painted", "Then stand on a rug of the same colour"]
func build():
	clean = true
	limit = 34 # the last look ends just before this
	view = Vector3(0, 13.5, 14.5)
	look = Vector3(0, 0, -0.6)
	room(Color("35507a"), Color("3f5d8c"), Color("3f7a78"))
	slab(Vector3(NX * WIDE + 0.5, 0.8, DEEP * 3 + 0.5), Color("dfe4ea"))
	hue = range(NX * 2).map(func(i): return i % 4)
	pot_hue = range(4)
	for i in NX * 2: rugs.append(Kit.box(self, centre(i), Vector3(WIDE - 0.1, 0.04, DEEP - 0.1), null))
	for i in 4: pots.append(Kit.tube(self, Vector3((i - 1.5) * 3.6, 0.03, 0), 0.95, 0.95, 0.06, null))
	Kit.box(self, Vector3(0, -0.4, -7), Vector3(5, 0.8, 3), Kit.mat(Color("8b9aa0")))
	who.position = Vector3(0, 0, -7)
	who.scale = Vector3.ONE * 0.8
	add_child(who)
	mix()
func start():
	for r in players: wash(r)
func centre(i: int) -> Vector3: return Vector3((i % NX - (NX - 1) / 2.0) * WIDE, 0.01, -DEEP if i < NX else DEEP)
func keep_in(p, _r): return Vector3(clampf(p.x, -8.1, 8.1), p.y, clampf(p.z, -5.1, 5.1))
func mix(): # new colours everywhere
	hue.shuffle()
	pot_hue.shuffle()
	for i in rugs.size(): rugs[i].material_override = Kit.mat(Critter.TINTS[hue[i]])
	for i in pots.size(): pots[i].material_override = Kit.mat(Critter.TINTS[pot_hue[i]], 0.3)
func wash(r):
	r.brain = {coat = -1, lag = Same.rnd(0.1, 1.2) + (1 - r.skill) * 2}
	r.paint(null)
func dye(r, c: int):
	if r.brain.get("coat", -1) == c: return
	r.brain.coat = c
	r.paint(Critter.TINTS[c])
	main.sound.play("pop", Same.rnd(0.8, 1.1))
	main.fx.burst(r.position + Vector3(0, 0.8, 0), Critter.TINTS[c], 12)
func hidden(r) -> bool:
	if absf(r.position.z) < DEEP / 2: return false
	var i: int = clampi(int(r.position.x / WIDE + NX / 2.0), 0, NX - 1) + (NX if r.position.z > 0 else 0)
	return r.brain.get("coat", -1) == hue[i]
func tick(dt):
	left -= dt
	who.tick(dt)
	who.rotation.y = Same.turn(who.rotation.y, [PI, PI / 2, 0.0][state], minf(1, dt * 14))
	for r in players:
		for i in pots.size():
			if r.grounded and Same.size(Vector2(r.position.x - pots[i].position.x, r.position.z)) < 0.95: dye(r, pot_hue[i])
	if state == 2:
		grace -= dt
		if grace <= 0:
			for r in players:
				if not r.brain.has("seen") and not hidden(r): caught(r)
	if left > 0: return
	state = (state + 1) % 3
	match state:
		0:
			who.wake(false)
			main.mood(1.0)
			for r in players:
				if r.brain.has("seen"): continue
				r.score += 1
				main.fx.text("Hidden!", r.position + Vector3(0, 2.2, 0), r.tint)
			main.sound.play("ding")
			looks += 1
			if looks == LOOKS:
				finish()
				return
			left = 5.5 - looks * 0.5
			mix()
			for r in players: wash(r)
		1:
			left = 0.6
			main.sound.play("creak")
			main.hud.big("HIDE!", Color("ffd84d"), 0.6)
		2:
			left = 1.5
			grace = 0.3
			who.wake(true)
			main.sound.play("alarm")
			main.mood(1.6)
func caught(r):
	r.brain.seen = true
	r.knock(Vector3(Same.rnd(-4, 4), 10, 0), 1.0)
	main.sound.play("bonk", 0.7)
	main.shake(0.2)
	main.fx.text("Caught!", r.position + Vector3(0, 2.2, 0), Color("ff5a4d"))
func on_hit(by, to): # a shove leaves your colour on them
	var c: int = by.brain.get("coat", -1)
	if c >= 0: dye(to, c)
func label(r): return "Hid %d of %d" % [int(r.score), LOOKS]
func think(r, dt):
	var b: Dictionary = r.brain
	b.lag = b.get("lag", 0.0) - dt
	if b.lag > 0:
		r.move = Vector2.ZERO
		return
	var coat: int = b.get("coat", -1)
	if coat < 0:
		if not b.has("pot"): b.pot = pick(r, range(pots.size()), pots.map(func(p): return p.position))
		go(r, pots[b.pot].position)
		return
	if b.get("was", -1) != coat: # fresh paint, so a new place to hide, and now and then the wrong one
		b.was = coat
		var daft: bool = randf() < 0.05 + (1 - r.skill) * 0.4
		var spots := range(rugs.size()).filter(func(i): return daft or hue[i] == coat)
		b.to = centre(pick(r, spots, range(rugs.size()).map(centre))) + Vector3(Same.rnd(-0.8, 0.8), 0, Same.rnd(-1, 1))
	go(r, b.to)
	swing(r, nearest(r, players), dt, 1.0)
func pick(r, from: Array, at: Array) -> int: # somewhere near, give or take
	var best := INF
	var found := 0
	for i in from:
		var d: float = Same.dist(r.position, at[i]) + randf() * 4
		if d < best:
			best = d
			found = i
	return found
