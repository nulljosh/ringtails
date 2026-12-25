extends RefCounted
# Films "How to win": Biscuit plays, talks over it and pulls faces. --guide a --from /path/to/tools/guide
# Each scene is played unseen with one seed after another until the story happens on cue, then played again for the camera.
const DT := 1 / 30.0
const HOST := 0
const PARTS := {
	a = ["cold", "hello", "buttons"], b = ["middle", "pies", "floor"], c = ["lights", "clock", "mop"],
	d = ["snacks", "soda", "heads", "rug"], e = ["friends", "last", "win", "bye"]}
var scenes := {
	cold = {game = "rumble", lines = ["cold"], skip = 5.0, tune = "music_brawl", chase = 0, cams = [[0, Vector3(1, 6.4, 8.6), Vector3(-1, 4.6, 6.4)]]},
	hello = {game = "lounge", lines = ["hello"], skip = 1.0, tune = "music_lounge", bare = true},
	buttons = {game = "lounge", lines = ["buttons"], skip = 0.0, tune = "music_lounge", bare = true, chase = 0, cams = [[0, Vector3(1.5, 4.2, 8.4), Vector3(0.5, 3.6, 7.6)]]},
	middle = {game = "rumble", lines = ["middle"], skip = 3.0, tune = "music_brawl", cams = [[0, Vector3(-3, 9.5, 11), Vector3(2, 8.5, 10)]]},
	pies = {game = "rumble", lines = ["pies"], skip = 7.0, tune = "music_brawl", cams = [[0, Vector3(2.5, 6.8, 9.8), Vector3(0, 5.6, 8.4)]]},
	floor = {game = "crumble", lines = ["floor", "pickles"], skip = 1.4, tune = "music_bounce"},
	lights = {game = "lights", lines = ["lights"], skip = 1.0, tune = "music_sneak"},
	clock = {game = "alarm", lines = ["clock", "boom"], skip = 1.5, tune = "music_brawl"},
	mop = {game = "spin", lines = ["mop"], skip = 9.0, tune = "music_bounce", chase = 0, cams = [[0, Vector3(4, 5.6, 9.6), Vector3(-2, 4.2, 8)]]},
	snacks = {game = "snacks", lines = ["snacks"], skip = 4.0, tune = "music_romp"},
	soda = {game = "doughnut", lines = ["soda"], skip = 1.0, tune = "music_romp", cams = [[0, Vector3(-2, 5.4, 9.5), Vector3(1, 4.6, 8)]]},
	heads = {game = "snacks", lines = ["heads"], skip = 5.0, tune = "music_romp", twist = "Big Heads", chase = 0, cams = [[0, Vector3(2, 4.6, 9.2), Vector3(-1, 3.8, 7.6)]]},
	rug = {game = "hide", lines = ["rug"], skip = 0.0, tune = "music_sneak"},
	friends = {game = "lounge", lines = ["friends"], skip = 2.0, tune = "music_lounge"},
	last = {game = "doughnut", lines = ["last", "mine"], skip = 3.0, tune = "music_brawl"},
	win = {game = "doughnut", lines = ["win"], skip = 3.0, tune = "music_brawl"},
	bye = {game = "podium", lines = ["bye"], skip = 0.6, tune = "music_win", bare = true, cams = [[0, Vector3(-3, 3.6, 9.4), Vector3(1.5, 4.2, 8.6)]]}}
var m
var reel: Array = []
var x := {}
var name := ""
var s := 0.0 # seconds into the scene, below zero before the camera rolls
var secs := 0.0
var hit := -1.0 # when the thing the scene is about happened
var spoilt := false
var mem := {} # what this scene remembers, wiped every take
var words := {} # times.json
var starts := {} # line to where it starts in its scene
var spoken := ""
var voice := AudioStreamPlayer.new()
var folder := ""
var bus := 0
var duck := 0.0
var level := 0.0
var clock := 0.0
var beat := DT
var cam: FaceCam
var over: Over

func begin(main) -> void:
	m = main
	var args := OS.get_cmdline_user_args()
	var part: String = args[args.find("--guide") + 1] # or the name of one scene, to rehearse it alone
	reel = PARTS.get(part, [part]).duplicate()
	folder = args[args.find("--from") + 1]
	words = JSON.parse_string(FileAccess.get_file_as_string(folder + "/times.json"))
	m.set_crowd(8)
	bus = AudioServer.bus_count # everything but the voice, so the game can step back while he talks
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, "Game")
	var squeeze := AudioEffectCompressor.new() # a brawl is much louder than a tiptoe, and he has to be heard over both
	squeeze.threshold = -24
	squeeze.ratio = 5
	squeeze.attack_us = 2000
	squeeze.release_ms = 180
	squeeze.gain = 3
	AudioServer.add_bus_effect(bus, squeeze)
	m.sound.music.bus = "Game"
	for p in m.sound.pool: p.bus = "Game"
	m.add_child(voice)
	over = Over.new()
	over.film = self
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	cam = FaceCam.new(self)
	m.hud.get_parent().add_child(cam)
	m.hud.get_parent().add_child(over)
	next()

# MARK: takes
func next() -> void:
	name = reel.pop_front()
	x = scenes[name]
	secs = 0
	starts = {}
	for l in x.lines:
		starts[l] = secs
		secs += words[l].secs
	var pick := 1
	var want := cue()
	if want >= 0:
		var best := INF
		for take in range(1, 121):
			play(take)
			while s < secs and not spoilt and not (hit >= 0 and absf(hit - want) > best): step()
			var off := INF if spoilt or hit < 0 else absf(hit - want)
			if off < best:
				best = off
				pick = take
			if best < 0.2: break
		if best == INF: print("FAIL %s: nothing good in 120 takes" % name)
		else: print("TAKE %s: %d, off by %.2f s" % [name, pick, best])
	play(pick)
	while s < -DT / 2: step()
	m.fade = 0
	m.sound.hush = false
	m.fx.words_off()
	m.hud.feed.clear()
	m.hud.visible = not x.has("bare")
	m.sound.keep = false
	m.sound.tune(x.tune)
	m.sound.keep = true
	print("SCENE %s: %.1f s" % [name, secs])
func play(take: int) -> void: # the same take number always goes the same way
	seed(take * 7919)
	mem = {}
	hit = -1
	spoilt = false
	m.sound.hush = true
	m.shot = {}
	m.paused = false
	m.round_no = m.rounds if name in ["last", "win"] else 3
	var points := [14, 12, 15, 9, 11, 8, 10, 6]
	for r in m.by_seat:
		r.points = points[r.seat] + (10 if name == "bye" and r.seat == HOST else 0)
		r.bot = r.seat != HOST or name in ["hello", "friends", "bye"]
		r.device = 0 if r.seat == HOST else -1
		r.clock = r.seat * 0.7
		r.stride = 0
		r.skill = 0.8 + r.seat * 0.02
		r.walked = 0
		r.foot = 1
	m.players = m.by_seat.duplicate()
	if name == "bye": m.players.sort_custom(func(a, b): return a.points > b.points)
	m.twisted(x.get("twist", ""))
	m.open(x.game)
	m.enter({lounge = "lounge", podium = "podium"}.get(x.game, "play"))
	m.trauma = 0
	m.rested = 9
	m.held = 0
	m.dreamy = 0
	m.fx.bits.clear()
	s = -x.skip
	setup()
func step() -> void:
	s += DT
	act()
	m.tick(DT)
	watch()
func tick(_main, _dt: float) -> void: # main plays the game on after this, once a frame, with `beat` for a time step
	if s > 0: watch()
	s += DT
	clock += DT
	if s >= secs:
		if cue() >= 0: print("%s %s: on cue at %.2f, wanted %.2f" % ["OK" if hit >= 0 and absf(hit - cue()) < 1.0 else "FAIL", name, hit, cue()])
		if reel.is_empty():
			print("GUIDE DONE")
			m.get_tree().quit()
			return
		next()
		s += DT
	act()
	frame()
	speak()
	cam.tick(DT)
	over.queue_redraw()

# MARK: the voice
func line() -> String:
	var now: String = x.lines[0]
	for l in x.lines: if s >= starts[l]: now = l
	return now
func at(part: String) -> float: # when a caption that starts like this comes up
	for l in x.lines:
		for w in words[l].says: if w[2].begins_with(part): return starts[l] + w[0]
	print("FAIL %s: nobody says %s" % [name, part])
	return 0.0
func speak() -> void:
	var l := line()
	var u: float = s - starts[l]
	if spoken != l and u >= 0.1:
		spoken = l
		voice.stream = AudioStreamMP3.load_from_file(folder + "/voice/" + l + ".mp3")
		voice.volume_db = words[l].gain
		voice.play()
	var loud: Array = words[l].loud
	var i := int((u - 0.1) / DT)
	level = loud[i] if i >= 0 and i < loud.size() else 0.0
	var talking: bool = words[l].says.any(func(w): return u > w[0] - 0.15 and u < w[1] + 0.1)
	duck = move_toward(duck, 1.0 if talking else 0.0, DT * 5)
	AudioServer.set_bus_volume_db(bus, lerpf(1, -12, duck))
func mood() -> String:
	var l := line()
	var far: float = (s - starts[l]) / words[l].secs
	var now: String = words[l].mood
	for x_ in words[l].moods: if far >= x_[0]: now = x_[1]
	return now
func caption() -> Array: # what he's saying, and for how long he has been saying it
	var l := line()
	for w in words[l].says: if s - starts[l] >= w[0] and s - starts[l] < w[1]: return [w[2], s - starts[l] - w[0]]
	return []
func big() -> bool: # his face fills the screen
	return (name == "hello" and s < secs - 0.35) or (name == "bye" and s > at("Bring snacks") - 0.1 and not ended())
func ended() -> bool: return name == "bye" and s > secs - 2.7

# MARK: the story
func who(seat: int): return m.by_seat[seat]
func cue() -> float: # when should it happen?
	match name:
		"cold": return at("completely") + 0.9
		"middle": return at("fight by")
		"pies": return at("They give") + 0.2
		"floor": return starts.pickles + 0.05
		"lights": return at("you freeze") - 0.1
		"clock": return starts.boom
		"mop": return at("what, eleven") + 0.9
		"snacks": return at("borrow") + 0.1
		"soda": return at("Okay, who") - 0.7
		"rug": return at("I am a rug") - 0.3
		"last": return starts.mine
		"win": return 0.4
	return -1.0
func watch() -> void: # did it happen, and is it still going to plan?
	var g = m.game
	var me = who(HOST)
	var now := false
	match name:
		"cold": now = me.out
		"middle":
			now = g.alive().size() <= 6
			spoilt = me.out or m.stage != "play"
		"pies":
			now = g.pies.any(func(p): return p.by == me and p.t > 0.96 and g.alive().any(func(r): return r.position.distance_to(p.to) < 1.1))
			spoilt = m.stage != "play"
		"floor":
			now = who(1).position.y < -0.4
			spoilt = me.out or m.stage != "play" or (who(1).out and s < cue() - 0.5) or g.alive().size() < 3
		"lights":
			now = g.state == 2 and s > cue() - 1.2 # not the look before
			spoilt = m.stage != "play" or me.brain.has("home") or (me.stun > 0 and s < cue()) or (s > 0 and me.position.x < -8.4)
		"clock":
			now = who(2).out
			spoilt = m.stage != "play" or me.out or g.alive().size() < 6
		"mop":
			now = me.stun > 0
			spoilt = (now and s < cue() - 0.6) or m.stage != "play"
		"snacks":
			for r in m.by_seat:
				if r != me and mem.get(r.seat, 0) >= 2 and g.carried(r) == 0 and me.hit_list.has(r) and me.cool > 0.4: now = true
				mem[r.seat] = g.carried(r)
			now = now and s > cue() - 1.0
			spoilt = m.stage != "play"
		"soda": now = mem.has("shook") and g.cans.is_empty()
		"rug":
			now = g.state == 2 and s > cue() - 1.5
			spoilt = me.brain.has("seen") or m.stage != "play" or (now and not g.hidden(me))
		"last":
			now = mem.has("mine") and g.who != me
			spoilt = m.stage != "play" or (now and s < cue() - 0.4)
		"win":
			now = g.over
			spoilt = now and not m.winners.has(me)
	if now and hit < 0: hit = s
func setup() -> void:
	var g = m.game
	match name:
		"buttons":
			g.fizzy = false
			for r in m.by_seat:
				r.brain = {wait = 1e9}
				r.fresh(Vector3((r.seat - 4.5) * 1.8, 0, -3.4))
				r.brain = {wait = 1e9}
			who(HOST).fresh(Vector3(-2.5, 0, 1.6))
			who(2).fresh(Vector3(3.6, 0, 1.6)) # somebody to shove
			who(2).brain = {wait = 1e9}
			who(3).fresh(Vector3(-7.6, 0, 1.6)) # Grandma, for one night only
			who(3).bot = false
			m.punch = 1.5
		"clock":
			while g.clocks.size() > 1: g.clocks.pop_back().node.queue_free()
			var c: Dictionary = g.clocks[0]
			c.who = who(4)
			c.full = x.skip + cue()
			c.fuse = c.full
			for i in [2, 4]: who(i).bot = false
		"floor": who(1).bot = false
		"middle": for r in m.by_seat: r.bot = false
		"soda":
			g.next_can = 99.0
			mem.can = g.soda(Vector3(0, 0, 0.6))
			g.cans = [] # nobody else can kick it until he does
			g.prize.position = Vector3(5, 6, -3)
		"last":
			who(HOST).position = Vector3(0, 0, 2.4)
			for r in m.by_seat: if r.seat != HOST: r.skill = 0.05 # hopeless, until it matters
		"rug": g.left = cue() - 0.6 # one long look, on his line
func act() -> void: # nudges from the director
	var g = m.game
	var me = who(HOST)
	match name:
		"pies":
			if s > 0.7 and not mem.has("pushed"):
				mem.pushed = true
				var out_ := Vector3(me.position.x, 0, me.position.z).normalized() if me.position.length() > 0.3 else Vector3(0, 0, 1)
				me.knock(out_ * 19 + Vector3(0, 7, 0), 1.6)
			if me.out and s < 0: spoilt = true
		"clock":
			var bird = who(2)
			if bird.out: # blown up, he hangs in the air for a moment, looking at us, and then he remembers to fall
				while g.clocks.size(): g.clocks.pop_back().node.queue_free() # nobody else gets one, this is his moment
				if not mem.has("up"):
					mem.up = Vector3(clampf(bird.position.x, -4, 4), 0, clampf(bird.position.z, -2, 2))
					mem.went = s
				var fall := maxf(0, s - at("he looks") - 1.6)
				bird.position = mem.up + Vector3(0, 3.4 * (1 - exp(-5 * (s - mem.went))) + sin(s * 5) * 0.08 - 16 * fall * fall, 0)
				bird.vel = Vector3.ZERO
				bird.stun = 0
				bird.face = 0
				bird.cheer = fall == 0 # arms going round and round
				return
			var c = g.clocks[0] if g.clocks.size() else null
			if c and c.fuse > 0.1:
				var to = {4: me, 0: who(2)}.get(c.who.seat)
				if c.who == who(2): c.wait = 9.0
				elif to == null: c.who = who(4)
				elif g.nearest(c.who, g.alive()) != to or (c.who == who(4) and s < at("hands you") - 0.3) or (c.who == me and s < at("You give")): c.wait = maxf(c.wait, 0.05)
		"last", "win":
			if s > -1 and not mem.has("mine"):
				mem.mine = true
				g.who = me
				g.prize.position = me.position + Vector3(0, 2.1, 0)
				me.score = 0.0 if name == "last" else 10 - 1.4
				me.safe = 1.0 if name == "win" else 0.0
			if name == "win" and m.stage == "end": # stay and watch him enjoy it
				m.s = minf(m.s, 1.4)
				if int(s * 1.6) != int((s - DT) * 1.6): m.fx.burst(me.position + Vector3(Same.rnd(-2, 2), 3, 0), Critter.TINTS[int(s * 1.6) % 8], 24)
			if name == "last":
				if s < 2: me.score = 0.0 # nine and a bit seconds, then
				if s > cue() - 0.8: for r in m.by_seat: if r.seat != HOST: r.skill = 3.0
				if s < cue() - 0.4: for r in m.by_seat: if r != me and r.position.distance_to(me.position) < 3: r.cool = maxf(r.cool, 0.15) # paws off, until the line
		"lights": # one look, on his line, and a long one
			if g.state == 0 and s < cue(): g.left = maxf(0, cue() - s - 0.6)
			elif g.state == 1 and s < cue(): g.left = cue() - s
			elif g.state == 2 and not mem.has("long"):
				mem.long = true
				g.left = 2.9
		"soda":
			if s > cue() - 1.25 and not mem.has("back"):
				mem.back = true
				g.cans = [mem.can]
		"floor": # a slower floor, and one tile that waits for its line
			for r in g.alive():
				var i: int = g.at(r.position)
				if i < 0 or g.life[i] <= 0: continue
				g.life[i] = minf(3, g.life[i] + DT * 3.2)
				if s > cue(): g.life[i] = maxf(g.life[i], 0.5)
				if r.seat == 1 and s > cue() - 2.0 and hit < 0: g.life[i] = 1.6 if s < cue() - 1.1 else 0.9 if s < cue() - 0.25 else 0.01
				elif r.seat == 1: g.life[i] = maxf(g.life[i], 0.6)
				g.tiles.set_instance_color(i, g.shades[ceili(g.life[i]) - 1])
		"rug":
			if g.state == 2 and not mem.has("long"):
				mem.long = true
				g.left = 3.4
		"buttons":
			if me.stun > 0 and s > 9: for r in m.by_seat: r.cheer = r != me and r.position.z < -2
func drive(r) -> void: # Biscuit's paws, and those of anyone else with a part to play
	var g = m.game
	var me = who(HOST)
	if r.out: # throwing pies from the side
		var h: Dictionary = g.sore.get(r.seat, {})
		if h.is_empty() or g.alive().is_empty(): return
		var foe = g.nearest(r, g.alive())
		var d: Vector3 = foe.position + foe.vel * 0.5 - h.at
		r.move = Vector2(d.x, d.z).limit_length(1)
		if h.wait <= 0 and Vector2(d.x, d.z).length() < 0.6: r.want_shove = true
		return
	match name:
		"buttons":
			if r == me:
				var u: float = s - at("You run")
				r.move = Vector2.ZERO
				if u > 0 and u < 0.55: g.go(r, Vector3(1.6, 0, 1.6))
				elif r.position.x > 1.9 and s < at("My grandma"): r.move = Vector2.ZERO
				elif u > 0 and r.position.x < 1.9 and s < at("That's it"): g.go(r, Vector3(2.1, 0, 1.6), 0.8)
				if absf(u - 0.5) < DT * 0.6: r.want_jump = 0.1
				if s > at("and you shove") + 0.25 and not mem.has("shoved"):
					mem.shoved = true
					r.want_shove = true
				if s > at("My grandma") and s < at("My grandma") + 0.3: g.go(r, r.position + Vector3(0, 0, 2), 0.3)
				if s > at("That's it") and s < at("My grandma") and r.grounded and int(s * 2) != int((s - DT) * 2): r.want_jump = 0.1
			else:
				r.move = Vector2.ZERO
				if s > at("and then she") - 0.9 and not mem.has("grandma"):
					g.go(r, me.position)
					if r.position.distance_to(me.position) < 2.1:
						mem.grandma = true
						r.want_shove = true
		"middle":
			if r == me: g.go(r, Vector3(cos(s * 2.2), 0, sin(s * 2.2)) * 0.9, 0.8)
			else: # out by the edge, with each other
				var foe = null
				for o in g.alive(): if o != r and o != me and (foe == null or o.position.distance_to(r.position) < foe.position.distance_to(r.position)): foe = o
				var out_ := Vector3(r.position.x, 0, r.position.z)
				if out_.length() < 0.5: out_ = Vector3(1, 0, 0.2 * r.seat)
				if out_.length() < g.r0 - 2.6: g.go(r, out_.normalized().rotated(Vector3.UP, 0.25) * (g.r0 - 1.5))
				elif foe: g.go(r, foe.position.normalized() * (g.r0 - 1.5) if foe.position.distance_to(r.position) > 1.4 else foe.position)
				if foe and s > cue() - 2.2: g.swing(r, foe, DT, 3)
		"floor":
			if r.seat == 1 and s > cue() - 1.9:
				r.move = Vector2.ZERO
				r.want_jump = 0
			else: g.think(r, DT)
		"lights":
			var wave: bool = s > at("You don't wave") - 0.05
			if g.state == 2 and not wave: r.move = Vector2.ZERO
			elif wave and not mem.has("waved"):
				r.cheer = true
				r.move = Vector2.ZERO
				if s > at("You don't wave") + 0.15:
					mem.waved = true
					r.want_jump = 0.1
			else:
				r.cheer = false
				g.go(r, r.position + Vector3(3, 0, 0), 0.6 if g.state == 0 else 0.0)
		"clock":
			var hot: bool = g.has(r)
			r.move = Vector2.ZERO
			if r.seat == 4:
				if hot and s > at("hands you") - 1.4: g.go(r, me.position)
				elif hot: g.go(r, Vector3(sin(s * 1.7) * 6, 0, -3))
				else: g.think(r, DT)
			elif r.seat == 2:
				if hot: g.go(r, Vector3(sin(s * 6) * 3, 0, cos(s * 6) * 1.5 + 1))
				elif not g.has(me): g.go(r, Vector3(5.5, 0, 2.5), 0.6)
				else: g.go(r, r.position + Vector3(r.position.x - me.position.x, 0, r.position.z - me.position.z), 0.4)
			elif hot and s > at("You give") - 0.3: g.go(r, who(2).position)
			elif hot: g.go(r, Vector3(sin(s * 7) * 1.4, 0, 1))
			else: g.go(r, Vector3(-1, 0, 1.5), 0.7)
		"mop":
			g.think(r, DT)
			if s > cue() - 1.0: r.want_jump = 0
			r.want_shove = false
		"snacks":
			var rich = null
			for o in m.by_seat: if o != r and g.carried(o) >= 2 and (rich == null or o.position.distance_to(r.position) < rich.position.distance_to(r.position)): rich = o
			if s > cue() - 2.2 and hit < 0 and rich:
				g.go(r, rich.position + rich.vel * 0.15)
				if s > cue() - 0.5: g.swing(r, rich, DT, 25)
			else:
				g.think(r, DT)
				r.want_shove = false
		"soda":
			r.move = Vector2.ZERO
			if not mem.has("shook"):
				var c: Dictionary = mem.can
				var spot: Vector3 = c.node.position + Vector3(-1.1, 0, 0)
				if s < cue() - 1.35: g.go(r, spot)
				else:
					g.go(r, c.node.position, 0.4)
					if s > cue() - 1.2: r.want_shove = true
				if c.fuse >= 0: mem.shook = true
			elif not g.cans.is_empty(): g.go(r, r.position + Vector3(-1, 0, 0), 0.5)
		"last":
			g.think(r, DT)
			if g.who == r and s > cue() - 0.4: r.move = Vector2.ZERO # just long enough to get robbed
		_: g.think(r, DT)

# MARK: the camera
func frame() -> void:
	var c := {seat = x.get("chase", -1), from = Vector3.ZERO, to = Vector3.ZERO, began = 0.0}
	for y in x.get("cams", []): if s >= y[0]: closer(c, y[0], c.seat, y[1], y[2])
	match name:
		"cold": # he's gone, so watch whoever is left
			if who(HOST).out and s > cue() + 0.8:
				if not mem.has("star") or who(mem.star).out:
					for o in m.by_seat: if not o.out: mem.star = o.seat
				if mem.has("star"): closer(c, cue() + 0.8, mem.star, Vector3(1, 5.4, 8), Vector3(0, 3.8, 6))
		"floor": closer(c, cue() - 1.5, 1, Vector3(1.5, 4.6, 6.2), Vector3(0.5, 3.8, 5.2))
		"lights": closer(c, at("You don't breathe"), 0, Vector3(-1.5, 3.4, 6.2), Vector3(-0.5, 3, 5.4))
		"clock":
			closer(c, at("hands you"), 0, Vector3(2.5, 5, 8), Vector3(1, 4.2, 7))
			closer(c, cue() - 1.0, 2, Vector3(-1, 4, 6.6), Vector3(0, 5, 8))
<<<<<<< HEAD
=======
			if mem.has("up"): closer(c, mem.went + 0.45, 2, Vector3(0.8, 0.5, 6.4), Vector3(0.2, 0.1, 4.6))
>>>>>>> two
		"snacks": closer(c, at("Or,"), 0, Vector3(2, 5.4, 8.4), Vector3(0, 4.4, 7))
		"rug": closer(c, at("you stand"), 0, Vector3(1.5, 4.6, 6.4), Vector3(0, 3.4, 5))
		"last": closer(c, at("That's fine"), 0, Vector3(2, 5, 8), Vector3(0, 4, 6.6))
		"friends":
			if s > at("That's how I met"): m.hud.visible = false # there he is
			closer(c, at("That's how I met"), 1, Vector3(1.5, 3.2, 6.4), Vector3(0.5, 2.4, 4.6))
		"win":
			if m.stage == "play": closer(c, 0, 0, Vector3(1, 4, 6.6), Vector3(1, 4, 6.6))
			else: closer(c, cue(), 0, Vector3(3, 4.4, 8), Vector3(-1.6, 2.6, 5.4))
	for r in m.by_seat: r.you.scale = Vector3.ONE * (0.001 if name == "middle" and r.seat != HOST else 1.0 if c.from == Vector3.ZERO else 0.8 if name == "middle" else 0.55)
	if c.from == Vector3.ZERO: # the camera everybody plays with
		m.shot = {}
		return
	var fresh: bool = m.shot.is_empty() or m.shot.get("from") != c.from
	if fresh: m.shot = {from = c.from, to = c.to, look = Vector3(0, 0.6, 0), secs = maxf(0.1, secs - c.began)}
	if name == "bye": m.shot.look = Vector3(0, 2.4, -0.6)
	if name == "soda": # keep an eye on that can, and on wherever it went off
		if not mem.has("back") or not m.game.cans.is_empty(): mem.eye = mem.can.node.position
		m.shot.look = m.shot.look.lerp(Vector3(mem.eye.x - 0.8, 0.8, mem.eye.z), 0.3)
	if c.seat >= 0:
		var p: Vector3 = who(c.seat).position
		# a bit to the right, clear of his face in the corner
<<<<<<< HEAD
		var on := Vector3(clampf(p.x, -9.5, 9.5) - c.from.length() * 0.12, clampf(p.y, -1.2, 2) + 0.8, clampf(p.z, -5, 5))
=======
		var on := Vector3(clampf(p.x, -9.5, 9.5) - c.from.length() * 0.12, clampf(p.y, 1.5 if mem.has("up") else -1.2, 4 if mem.has("up") else 2) + 0.8, clampf(p.z, -5, 5))
>>>>>>> two
		m.shot.look = on if fresh or m.shot.look.distance_to(on) > 6 else m.shot.look.lerp(on, 0.25)
func closer(c: Dictionary, when: float, seat: int, from: Vector3, to: Vector3) -> void: # from this moment, film them from here
	if s < when: return
	c.seat = seat
	c.began = when
	c.from = from
	c.to = to

# MARK: words on top
class Over extends Control:
	var film
	var font: Font = load("res://assets/font.ttf")
	func say(text: String, mid: Vector2, px: float, c: Color) -> void:
		var n := int(px)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
		var at_ := mid - Vector2(w / 2, -px * 0.35)
		for off in [Vector2(0, px * 0.08), Vector2.ZERO]: draw_string_outline(font, at_ + off, text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, int(px * 0.3), Hud.INK)
		draw_string(font, at_, text, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)
	func pop(t: float) -> float:
		var u := clampf(t * 6, 0, 1)
		return 1 + 2.7 * pow(u - 1, 3) + 1.7 * pow(u - 1, 2)
	func _draw() -> void:
		if film.ended():
			var t: float = film.s - (film.secs - 2.7)
			draw_rect(Rect2(Vector2.ZERO, size), Color(Hud.INK, 0.45))
			say("RINGTAILS", size / 2 - Vector2(0, 60), 190 * pop(t) + 2, Hud.GOLD)
			if t > 0.35: say("Free at ringtails.jaybulb.com", size / 2 + Vector2(0, 80), 46 * pop(t - 0.35) + 2, Hud.CREAM)
			draw_rect(Rect2(Vector2.ZERO, size), Color(Hud.INK, clampf((t - 2.3) * 3, 0, 1)))
			return
		if film.name == "hello":
			var t: float = film.s - film.at("So this is")
			if t > 0 and film.s < film.at("I have a trophy"): say("HOW TO WIN", Vector2(size.x / 2, 92), 120 * pop(t) + 2, Hud.GOLD)
		var c: Array = film.caption()
		if c.is_empty(): return
		var low: float = size.y - (64 if film.big() or film.x.has("bare") else 124)
		say(c[0], Vector2(size.x / 2 + (0 if film.big() else 70), low), 46 * (0.8 + 0.2 * pop(c[1])), Hud.CREAM)

# MARK: his face
class FaceCam extends Control:
	# lid: how shut the eyes are. brow: up or down. tilt: worried above zero, cross below. smile: corners of the mouth.
	const MOODS := {
		calm = {lid = 0.12, brow = 0.0, tilt = 0.0, smile = 0.5, eye = 1.0}, happy = {lid = 0.2, brow = 0.03, tilt = 0.12, smile = 1.2, eye = 1.0},
		smug = {lid = 0.5, brow = 0.01, tilt = -0.18, smile = 1.0, eye = 0.95, odd = 0.07}, shock = {lid = 0.0, brow = 0.09, tilt = 0.2, smile = -0.6, eye = 1.28},
		worry = {lid = 0.05, brow = 0.04, tilt = 0.4, smile = -0.8, eye = 1.08}, flat = {lid = 0.52, brow = -0.03, tilt = 0.0, smile = -0.1, eye = 1.0},
		whisper = {lid = 0.3, brow = 0.04, tilt = 0.2, smile = 0.3, eye = 1.0, lean = 1.0}}
	var film
	var port := SubViewport.new()
	var view := TextureRect.new()
	var edge := Panel.new()
	var mask := ShaderMaterial.new()
	var me: Critter
	var eyes := []
	var pupils := []
	var lids := []
	var brows := []
	var corners := []
	var mouth: MeshInstance3D
	var tongue: MeshInstance3D
	var lens := Camera3D.new()
	var now: Dictionary = MOODS.calm.duplicate()
	var wide := 0.0 # 1 when he fills the screen
	var t := 0.0
	var open := 0.0
	var jolt := 0.0
	var was := ""
	func _init(f) -> void:
		film = f
		set_anchors_preset(Control.PRESET_FULL_RECT)
		port.own_world_3d = true
		port.msaa_3d = Viewport.MSAA_4X
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		port.size = Vector2i(480, 378)
		add_child(port)
		room()
		me = Critter.new(HOST)
		me.position.y = -0.05
		port.add_child(me)
		me.you.visible = false
		me.stars.visible = false
		me.blob.visible = false
		var h := me.head
		var white := Kit.mat(Color.WHITE, 0.3)
		var dark := Kit.mat(Color("1d1722"))
		var skin := Kit.mat(Color("51475c"))
		var pale := Kit.mat(Color("f2e9df"))
		skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		var half := SphereMesh.new()
		half.radius = 1.0
		half.height = 1.0
		half.is_hemisphere = true
		half.radial_segments = 28
		half.rings = 10
		for k in [-1.0, 1.0]:
			eyes.append(Kit.ball(h, Vector3(0.17 * k, 0.05, 0.372), Vector3(0.1, 0.11, 0.065), white))
			pupils.append(Kit.ball(h, Vector3(0.16 * k, 0.045, 0.424), Vector3(0.05, 0.06, 0.03), dark))
			var lid := Node3D.new() # half a shell that turns down over the eye
			h.add_child(lid)
			lid.position = Vector3(0.17 * k, 0.05, 0.37)
			lid.scale = Vector3(0.112, 0.122, 0.092)
			var shell_ := MeshInstance3D.new()
			shell_.mesh = half
			shell_.material_override = skin
			lid.add_child(shell_)
			lids.append(shell_)
			brows.append(Kit.box(h, Vector3(0.18 * k, 0.22, 0.37), Vector3(0.18, 0.04, 0.05), pale))
			corners.append(Kit.ball(h, Vector3(0.09 * k, -0.2, 0.455), Vector3(0.018, 0.018, 0.015), dark))
		mouth = Kit.ball(h, Vector3(0, -0.205, 0.45), Vector3(0.09, 0.012, 0.035), Kit.mat(Color("3a1424")))
		tongue = Kit.ball(h, Vector3(0, -0.22, 0.462), Vector3(0.05, 0.01, 0.03), Kit.mat(Color("ff7d92")))
		var pad := Node3D.new() # his controller
		me.rig.add_child(pad)
		pad.position = Vector3(0, 0.66, 0.56)
		pad.rotation.x = 0.5
		var shell := Kit.mat(Color("fff6e6"), 0, true)
		Kit.box(pad, Vector3.ZERO, Vector3(0.36, 0.08, 0.17), shell)
		for k in [-1.0, 1.0]:
			Kit.ball(pad, Vector3(0.2 * k, -0.01, 0.03), Vector3(0.1, 0.07, 0.13), shell)
			Kit.ball(pad, Vector3(0.1 * k, 0.05, 0.0), Vector3(0.035, 0.03, 0.035), Kit.mat(Color("ff5a4d" if k > 0 else "3d9bff"), 0.4))
		lens.fov = 41
		port.add_child(lens)
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; uniform vec2 px = vec2(300.0, 236.0); uniform float r = 26.0; void fragment() { vec2 d = abs(UV - 0.5) * px - (px * 0.5 - r); float a = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r; COLOR = vec4(texture(TEXTURE, UV).rgb, 1.0 - smoothstep(-1.0, 0.5, a)); }"
		mask.shader = shader
		view.texture = port.get_texture()
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_SCALE
		view.material = mask
		add_child(view)
		var line_ := StyleBoxFlat.new()
		line_.bg_color = Color.TRANSPARENT
		line_.draw_center = false
		line_.border_color = Hud.CREAM
		line_.set_border_width_all(6)
		line_.set_corner_radius_all(28)
		edge.add_theme_stylebox_override("panel", line_)
		add_child(edge)
	func room() -> void: # somebody else's living room, late
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("2c2250")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("cfc6ff")
		env.ambient_light_energy = 0.55
		var world := WorldEnvironment.new()
		world.environment = env
		port.add_child(world)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-34, -32, 0)
		sun.light_color = Color("fff0d8")
		sun.light_energy = 0.95
		port.add_child(sun)
		Kit.box(port_root(), Vector3(0, 1.5, -3), Vector3(16, 9, 0.2), Kit.mat(Color("4b3b78")))
		Kit.box(port_root(), Vector3(0, -0.2, -2.86), Vector3(16, 1.2, 0.12), Kit.mat(Color("3a2d60")))
		Kit.box(port_root(), Vector3(1.75, 1.22, -2.6), Vector3(1.5, 0.1, 0.6), Kit.mat(Color("8a4a35"), 0, true))
		var cup := Node3D.new() # he made the trophy
		port_root().add_child(cup)
		cup.position = Vector3(1.55, 1.28, -2.5)
		cup.rotation.z = -0.1
		var gold := Kit.mat(Color("ffcf33"), 0.25, true)
		Kit.box(cup, Vector3(0, 0.1, 0), Vector3(0.42, 0.2, 0.3), Kit.mat(Color("6a4678"), 0, true))
		Kit.tube(cup, Vector3(0, 0.28, 0), 0.12, 0.06, 0.18, gold)
		Kit.tube(cup, Vector3(0, 0.56, 0), 0.12, 0.29, 0.4, gold)
		Kit.ball(cup, Vector3(0.33, 0.62, 0), Vector3(0.1, 0.14, 0.05), gold)
		Kit.ball(cup, Vector3(-0.32, 0.52, 0), Vector3(0.08, 0.12, 0.05), gold)
		var tag := Label3D.new()
		tag.font = load("res://assets/font.ttf")
		tag.text = "#1"
		tag.font_size = 80
		tag.pixel_size = 0.0036
		tag.modulate = Hud.INK
		tag.outline_size = 0
		tag.position = Vector3(0, 0.57, 0.3)
		cup.add_child(tag)
		Kit.tube(port_root(), Vector3(-1.9, 0.7, -2.5), 0.05, 0.05, 1.6, Kit.mat(Color("2b2230")))
		Kit.tube(port_root(), Vector3(-1.9, 1.7, -2.5), 0.5, 0.3, 0.55, Kit.mat(Color("ffe3a1"), 0.9))
		for i in 15: # fairy lights
			var u := (i - 7) / 7.0
			Kit.ball(port_root(), Vector3(u * 5.4, 2.62 + 0.34 * absf(sin(u * 7.5)), -2.8), Vector3.ONE * 0.07, Kit.mat(Critter.TINTS[i % 8], 1.0))
	func port_root() -> Node3D:
		if port.get_node_or_null("Set") == null:
			var n := Node3D.new()
			n.name = "Set"
			port.add_child(n)
		return port.get_node("Set")
	func tick(dt: float) -> void:
		t += dt
		var full: bool = film.big()
		visible = not film.ended()
		wide = move_toward(wide, 1.0 if full else 0.0, dt * 3.2) if film.s > DT * 1.5 or film.name == "bye" else (1.0 if full else 0.0)
		var u := smoothstep(0, 1, wide)
		var low: float = 18 if film.x.has("bare") else 92
		var a := Rect2(18, size.y - 236 - low, 300, 236)
		var box := Rect2(a.position.lerp(Vector2.ZERO, u), a.size.lerp(size, u))
		view.position = box.position
		view.size = box.size
		mask.set_shader_parameter("px", box.size)
		mask.set_shader_parameter("r", 26.0 * (1 - u) + 0.01)
		edge.position = box.position - Vector2(3, 3)
		edge.size = box.size + Vector2(6, 6)
		edge.visible = u < 0.98
		port.size = Vector2i((box.size * 1.5).round())
		# the face
		var name: String = film.mood()
		var want: Dictionary = MOODS[name]
		if name != was and name == "shock": jolt = 1.0
		was = name
		jolt = move_toward(jolt, 0, dt * 3)
		for k in ["lid", "brow", "tilt", "smile", "eye"]: now[k] = lerpf(now[k], want[k], minf(1, dt * 14))
		now["odd"] = lerpf(now.get("odd", 0.0), want.get("odd", 0.0), minf(1, dt * 14))
		now["lean"] = lerpf(now.get("lean", 0.0), want.get("lean", 0.0), minf(1, dt * 6))
		var loud: float = film.level
		open = lerpf(open, clampf(loud * 1.25, 0, 1) if loud > 0.12 else 0.0, minf(1, dt * 26))
		var blink := fmod(t, 3.3) < 0.13 or fmod(t, 7.9) < 0.12
		var shut: float = 1.0 if blink and now.lid < 0.9 else now.lid
		var glance := 0.0 if full else 0.026 if sin(t * 1.1) > -0.35 else 0.0 # at the game, and now and then at you
		for i in 2:
			var k := -1.0 if i == 0 else 1.0
			eyes[i].scale = Vector3(0.1, 0.11, 0.065) * Vector3(now.eye, now.eye, 1)
			pupils[i].position = Vector3(0.16 * k + glance, 0.045 - glance * 0.4, 0.424)
			pupils[i].scale = Vector3(0.05, 0.06, 0.03) * (0.8 if now.eye > 1.15 else 1.0)
			pupils[i].scale.z = 0.03
			lids[i].rotation.x = lerpf(-1.25, 1.3, shut)
			lids[i].get_parent().scale = Vector3(0.112, 0.122, 0.092) * maxf(1, now.eye)
			brows[i].position.y = 0.2 + now.brow + (now.odd if i == 1 else 0.0) + loud * 0.012
			brows[i].rotation.z = -now.tilt * k
			corners[i].position = Vector3((0.085 + 0.012 * absf(now.smile) - 0.02 * open) * k, -0.2 + 0.024 * now.smile, 0.452)
		mouth.scale = Vector3(0.085 - 0.012 * open, 0.012 + 0.062 * open, 0.035)
		mouth.position.y = -0.2 - 0.03 * open
		tongue.visible = open > 0.25
		tongue.scale = Vector3(0.05, 0.03 * open, 0.026)
		tongue.position.y = -0.21 - 0.065 * open
		# the rest of him
		me.head.rotation = Vector3(sin(t * 2.1) * 0.03 - loud * 0.05, sin(t * 0.9) * 0.12, sin(t * 1.5) * 0.06)
		me.head.position = Vector3(0, 1.2 + loud * 0.02 + jolt * 0.06, 0.04)
		me.rig.position = Vector3(0, sin(t * 3) * 0.008 + jolt * 0.05, now.lean * 0.3)
		me.rig.rotation.x = now.lean * 0.12
		me.rig.rotation.y = sin(t * 0.7) * 0.05
		var busy := 0.0 if full else 1.0
		for i in 2:
			var k := -1.0 if i == 0 else 1.0
			me.arms[i].rotation = Vector3(-1.25 + sin(t * (17 + i * 6)) * 0.05 * busy, 0, -0.42 * k)
		if film.name == "bye" and full and film.s > film.at("Okay, bye"): me.arms[1].rotation = Vector3(0, 0, 2.5 + sin(t * 15) * 0.4)
		for i in me.tail.size(): me.tail[i].rotation = Vector3(0.22, sin(t * 4 - i * 0.7) * 0.2, 0)
		lens.position = Vector3(0, 1.28, 2.45 - 0.12 * u)
		lens.look_at(Vector3(0, 1.2, 0))
