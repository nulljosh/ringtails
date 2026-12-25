extends RefCounted
# Headless checks: godot --headless --path godot -- --qa rules   (or: --qa party 6, one whole party of six)
var bad := 0
var good := 0
var m
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1
	print("PASS " if c else "FAIL ", what)
func key(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = on
	m._input(e)
func pad(b: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	m._input(e)
func poke(i: int, at: Vector2, on := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at
	e.pressed = on
	m._input(e)
func drag(i: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = at
	m._input(e)
func thumbs() -> void: # a phone, held sideways, then upright
	m.humans = []
	m.lounge()
	m.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	m.hud.size = Vector2(1558, 720)
	poke(0, m.hud.start_box().get_center())
	poke(0, Vector2.ZERO, false)
	ok(m.touchy and m.humans == [m.TOUCH] and m.stage == "card", "one tap joins and starts")
	run_for(0.6)
	poke(0, Vector2(700, 300))
	poke(0, Vector2(700, 300), false)
	ok(m.stage == "learn", "a tap skips the title card")
	poke(0, m.hud.ready_box().get_center())
	poke(0, Vector2.ZERO, false)
	run_for(0.7)
	ok(m.stage == "count" and not m.game.practice, "tapping ready ends the practice")
	m.set_crowd(2)
	play("rumble")
	still()
	var r = m.by_seat[0]
	r.fresh(Vector3(-2, 0, 0))
	m.by_seat[1].fresh(Vector3(0, 0, 4))
	poke(3, Vector2(200, 500))
	drag(3, Vector2(300, 500))
	run_for(0.3)
	ok(r.position.x > -1.6 and absf(r.position.z) < 0.2, "the thumb stick runs right")
	poke(4, m.hud.spots()[0][0])
	run_for(0.15)
	ok(r.position.y > 0.3 and m.thumb == 3, "jumping with one thumb while running with the other")
	poke(4, Vector2.ZERO, false)
	poke(3, Vector2.ZERO, false)
	run_for(1.0)
	var was: float = r.position.x
	run_for(0.3)
	ok(absf(r.position.x - was) < 0.1, "letting go stops")
	r.fresh(Vector3(-2, 0, 0))
	poke(-1730182309, Vector2(200, 500))
	drag(-1730182309, Vector2(300, 500))
	run_for(0.3)
	ok(r.position.x > -1.6, "an iPhone's finger, numbered below zero, runs too")
	poke(9, Vector2(300, 500))
	drag(9, Vector2(200, 500))
	run_for(0.5)
	ok(m.stick(m.TOUCH).x < -0.9, "a new finger takes over from one that never left")
	poke(-1730182309, Vector2.ZERO, false)
	ok(m.stick(m.TOUCH).x < -0.9, "and keeps it")
	poke(9, Vector2.ZERO, false)
	ok(m.stick(m.TOUCH) == Vector2.ZERO, "until it lifts")
	poke(5, m.hud.spots()[1][0])
	ok(r.want_shove, "the other button shoves")
	poke(5, Vector2.ZERO, false)
	poke(6, Vector2(50, 50))
	ok(m.paused, "the corner pauses")
	poke(6, m.hud.size / 2 + m.hud.CARRY_ON.get_center())
	ok(not m.paused, "and carries on")
	m.hud.edge = Vector3(100, 100, 34) # an iPhone's notch
	poke(7, Vector2(175, 50))
	ok(m.paused, "the corner pauses beside a notch too")
	m.paused = false
	m.hud.edge = Vector3.ZERO
	m.hud.size = Vector2(1280, 2770)
	var t: float = m.s
	run_for(0.5)
	ok(m.upright() and m.s == t, "held upright, the game waits")
	key(KEY_W, true)
	key(KEY_W, false)
	ok(not m.touchy, "a key puts the thumbs away")
	poke(0, Vector2(700, 300))
	ok(m.touchy, "a tap brings them back")
	poke(0, Vector2(700, 300), false)
	pad(JOY_BUTTON_A)
	ok(not m.touchy, "a gamepad button puts them away too")
func run_for(secs: float) -> void:
	for i in int(secs * 60): m.tick(1 / 60.0)
func play(file: String) -> void:
	m.players = m.by_seat.duplicate()
	m.open(file)
	m.enter("play")
func still() -> void: # two people, no bots, so nothing moves by itself
	for r in m.by_seat: r.bot = false
func run(main, args) -> void:
	m = main
	seed(7)
	var i: int = args.find("--qa") + 1
	if args.size() > i + 1 and args[i] == "party":
		party(int(args[i + 1]))
		balance(int(args[i + 1]), m.GAMES)
	elif args.size() > i and args[i] == "speed": speed()
	elif args.size() > i + 2 and args[i] == "balance": balance(int(args[i + 1]), args[i + 2].split(","))
	else:
		rules()
		thumbs()
		ok(m.sound.log.has("land") and (m.sound.log.has("step") or m.sound.log.has("step2")), "people hear their own feet")
		online()
	finish()
func online() -> void: # two computers given the same presses must play the same party
	var ends := []
	for again in 2:
		run_for(0.5 + again) # a different past each time
		m.net.on = true
		m.net.open({start = 99, crowd = 4, order = [1, 2]})
		for i in 5400:
			var way: int = 100 if i % 120 < 60 else -100
			m.net.step(i in [60, 150], PackedInt32Array([0, way, int(i % 90 == 0), way, 0, 2 * int(i % 70 == 0)]))
			if i == 50 and again == 0: ok(m.by_seat[1].position.x > m.game.spawn(1, 4).x + 0.5, "a friend online can run")
		if again == 0: ok(m.round_no > 1, "an online party gets past its first game")
		ends.append(m.net.check())
		m.net.leave()
	ok(ends[0] == ends[1], "the same presses give the same party on every computer")
	m.net.on = true
	m.net.open({start = 99, crowd = 4, order = [1, 2]})
	m.net.step(false, PackedInt32Array([0, 0, 0, 0, 0, m.net.GONE]))
	ok(m.by_seat[1].bot and not m.by_seat[0].bot, "a bot takes over when somebody leaves")
	m.net.queue = [[false, PackedInt32Array([0, 0, 0, 0, 0, 0]), m.net.check() + 1]]
	m.net.run(0.02)
	ok(m.net.on and m.net.astray, "drifting apart from the host is noticed, and doesn't end the party")
	var page := {start = 5, crowd = 4, order = [1, 2], party = {no = 2, rounds = 5, bag = ["rumble", "spin"], game = "crumble", twist = "", points = [9, 4, 12, 6]}}
	ends = []
	for again in 2: # two devices that don't agree, sent the same page by the host
		run_for(0.5 + again)
		m.net.queue = [page.duplicate(true)]
		m.net.run(0.02)
		if again == 0: ok(not m.net.astray and m.stage == "card" and m.round_no == 2 and m.by_seat.map(func(r): return int(r.points)) == [9, 4, 12, 6], "the next game puts a drifted device right")
		for i in 2400: m.net.step(false, PackedInt32Array([100, 0, int(i % 90 == 0), 0, 100, m.net.READY if i == 200 else 0]))
		ends.append(m.net.check())
	ok(ends[0] == ends[1] and m.round_no >= 2, "and from there they play the same party again")
	m.net.leave()
	m.net.me = 1 # now as the host, with nobody on the line
	m.net.hosting = true
	m.net.on = true
	m.net.order = [1]
	m.net.begin()
	m.net.arrived(2)
	ok(m.net.order == [1, 2] and not m.by_seat[1].bot, "a friend who turns up in the lobby gets a seat")
	m.net.hear(PackedByteArray([2]) + var_to_bytes(PackedInt32Array([100, 0, 2])))
	m.net.hear(PackedByteArray([2]) + PackedByteArray([0, 0, 0, 0]))
	m.net.hear(PackedByteArray([7]) + var_to_bytes(PackedInt32Array([100, 0, 2])))
	m.net.lead_for(0.1)
	ok(m.by_seat[1].vel.x > 1 and m.by_seat[1].cool > 0, "the host hears them run and shove, and ignores rubbish")
	m.net.go = true
	m.net.lead_for(0.1)
	m.net.arrived(3)
	ok(m.stage == "card" and m.net.order == [1, 2] and m.net.waiting == [3], "turning up late means waiting")
	m.net.left(2)
	m.net.lead_for(0.1)
	ok(m.by_seat[1].bot, "a bot takes over from a friend who goes")
	m.enter("podium")
	m.s = 3
	m.net.go = true
	m.net.lead_for(0.1)
	ok(m.stage == "lounge" and m.net.order == [1, 3], "the next party lets the late one in")
	m.net.leave()
func speed() -> void: # how long one frame of thinking takes, and how much there is to draw
	m.set_crowd(8)
	for g in m.GAMES:
		play(g)
		var all := 0
		var worst := 0
		var n := 0
		while n < 1200 and m.stage == "play":
			var was := Time.get_ticks_usec()
			m.tick(1 / 60.0)
			var took := Time.get_ticks_usec() - was
			all += took
			worst = maxi(worst, took)
			n += 1
		var parts: int = m.find_children("*", "GeometryInstance3D", true, false).filter(func(x): return x.is_visible_in_tree()).size()
		print("%-9s %.2f ms a frame, worst %.1f, %d things to draw" % [g, all / 1000.0 / n, worst / 1000.0, parts])
		ok(all / 1000.0 / n < 6, "%s thinks fast enough" % g)
func rules() -> void:
	key(KEY_W, true)
	key(KEY_W, false)
	key(KEY_UP, true)
	key(KEY_UP, false)
	pad(JOY_BUTTON_A)
	ok(m.humans == [0, 1, 10], "two keyboards and a gamepad join")
	m.set_crowd(3)
	ok(m.by_seat.size() == 3 and not m.by_seat[2].bot, "crowd shrinks to the people")
	for r in m.by_seat: r.fresh(Vector3(r.seat * 3 - 3, 0, 0))
	var a = m.by_seat[0]
	var b = m.by_seat[1]
	var c = m.by_seat[2]
	key(KEY_D, true)
	run_for(0.2)
	key(KEY_D, false)
	ok(a.position.x > -2.6, "D runs right")
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	run_for(0.2)
	ok(a.position.y > 0.8, "SPACE jumps")
	run_for(1)
	ok(a.grounded and a.position.y == 0, "lands")
	a.fresh(Vector3(-1.1, 0, 0))
	b.fresh(Vector3.ZERO)
	a.face = PI / 2
	key(KEY_F, true)
	key(KEY_F, false)
	run_for(0.32)
	ok(b.stun > 0 and b.position.x > 0.5, "F shoves")
	ok(m.fx.stains.size() > 3 and b.jam > 0 and b.smears[0].visible, "a shove leaves jam on the floor and on you")
	run_for(1)
	a.fresh(Vector3(-4, 0, 0))
	b.fresh(Vector3(1.5, 0, 0))
	c.fresh(Vector3(6, 0, 3))
	a.face = PI / 2
	var soda: Dictionary = m.game.soda(Vector3(-3, 0, 0))
	run_for(0.1)
	key(KEY_F, true)
	key(KEY_F, false)
	run_for(0.2)
	ok(soda.fuse > 0, "a shove sets the can fizzing")
	run_for(1.2)
	ok(not m.game.cans.has(soda) and b.jam > 0 and c.jam <= 0, "the can goes off and only catches who is near")
	key(KEY_ESCAPE, true)
	ok(not m.paused, "ESC does nothing in the lobby")

	play("rumble")
	b.position = Vector3(30, 0, 0)
	run_for(1)
	ok(b.out and not a.out, "off the table is out")
	a.fresh(Vector3(2, 0, 0))
	c.fresh(Vector3(-3, 0, 0))
	key(KEY_RIGHT, true)
	run_for(0.23)
	key(KEY_RIGHT, false)
	run_for(1.4)
	key(KEY_SLASH, true)
	key(KEY_SLASH, false)
	run_for(0.95)
	ok(a.jam > 0 and c.jam <= 0 and not a.out, "once you're out you can aim and throw a pie")
	c.position = Vector3(30, 0, 0)
	run_for(1)
	ok(m.stage == "end" and m.winners == [a] and a.points == 5 and c.points == 3 and b.points == 2, "last one standing wins 5, 3, 2")
	play("crumble")
	a.position = m.game.centre(0)
	run_for(3.5)
	ok(a.out, "standing still drops you")
	play("snacks")
	for i in 3:
		m.game.drop(a.position + Vector3(0, 1, 0))
		m.game.loose[-1].v = Vector3.ZERO
	run_for(1.5)
	ok(m.game.carried(a) >= 3, "picks up snacks")
	var had: int = m.game.carried(a)
	m.game.on_hit(b, a)
	ok(m.game.carried(a) == 0 and m.game.loose.size() >= had, "a shove spills them")
	a.brain.load = 4
	a.position = m.game.exit.position
	run_for(0.1)
	ok(a.score >= 4, "the window banks them")
	play("lights")
	m.game.state = 1
	m.game.left = 0
	a.position.x = 0
	b.position.x = 0
	key(KEY_D, true)
	run_for(0.7)
	key(KEY_D, false)
	ok(a.position.x < 0 and absf(b.position.x) < 0.1, "moving in the light sends you back, standing still is safe")
	a.position.x = 9
	run_for(0.1)
	ok(a.score > 900, "reaching the fridge scores")
	play("alarm")
	var k: Dictionary = m.game.clocks[0]
	k.who = a
	k.wait = 0
	b.position = a.position + Vector3(1, 0, 0)
	c.position = a.position + Vector3(-6, 0, 0)
	run_for(0.05)
	ok(k.who == b, "touching passes the clock")
	c.position = Vector3(7, 0, 5)
	a.position = Vector3(-7, 0, -5)
	k.fuse = 0.05
	run_for(0.2)
	ok(b.out and not a.out, "the clock blows")
	play("spin")
	a.position = Vector3(4, 0, 0)
	b.position = Vector3(4, 1.6, 0.1)
	m.game.mops[0].a = -0.05
	run_for(0.08)
	ok(a.stun > 0 and b.stun <= 0, "the mop hits feet, not jumpers")
	play("paint")
	var first: float = a.score
	key(KEY_D, true)
	run_for(0.8)
	key(KEY_D, false)
	ok(a.score > first + 2, "running paints")
	m.game.live_can = true
	m.game.can.position = b.position
	var pre: float = b.score
	run_for(0.05)
	ok(b.score > pre + 10, "the can splats")
	var sum := 0.0
	for r in m.by_seat: sum += r.score
	ok(int(sum) == m.game.owner_of.filter(func(o): return o >= 0).size(), "scores match the floor")
	play("doughnut")
	m.game.who = a
	run_for(2)
	ok(a.score > 1.9 and b.score == 0, "holding scores")
	m.game.on_hit(b, a)
	ok(m.game.who == null, "a shove drops the doughnut")
	play("hide")
	a.position = Vector3(m.game.pots[0].position.x, 0, 0)
	run_for(0.05)
	var coat: int = a.brain.coat
	ok(coat == m.game.pot_hue[0], "a puddle paints you")
	a.position = m.game.centre(m.game.hue.find(coat))
	b.position = Vector3.ZERO
	m.game.dye(c, (coat + 1) % 4)
	c.position = m.game.centre(m.game.hue.rfind(coat))
	m.game.state = 1
	m.game.left = 0
	run_for(0.6)
	ok(not a.brain.has("seen") and b.brain.has("seen") and c.brain.has("seen"), "only the right colour on the right rug hides you")
	c.position = Vector3.ZERO # or it might tumble into a
	run_for(1.2)
	ok(a.score == 1 and b.score == 0 and a.brain.coat == -1, "hiding scores, then the paint washes off")
	m.game.dye(a, 2)
	m.game.on_hit(a, b)
	ok(b.brain.coat == 2, "a shove spreads your paint")
	for x in m.TWISTS:
		play("paint")
		m.twisted(x)
		a.position = Vector3(-4, 0, 0)
		key(KEY_D, true)
		key(KEY_SPACE, true)
		run_for(0.33)
		key(KEY_SPACE, false)
		key(KEY_D, false)
		var says: Dictionary = {"Moon Gravity": a.position.y > 2.2, "Zoomies": a.vel.x > 8, "Slippery Paws": a.vel.x < 4, "Mega Shove": m.punch > 1, "Big Heads": a.head.scale.x > 1.4}
		ok(says[x], "twist %s works" % x)
	m.twisted("")
	evening()
	play("rumble")
	key(KEY_ESCAPE, true)
	ok(m.paused, "ESC pauses")
	key(KEY_BACKSPACE, true)
	ok(m.stage == "lounge" and not m.paused, "BACKSPACE leaves")
	m.humans = []
	m.set_crowd(4)
	m.onward()
	ok(m.stage == "card" and m.humans == [0] and not m.by_seat[0].bot, "ENTER alone puts you in the game")
	m.lounge()
	m.humans = []
	m.set_crowd(4)
	pad(JOY_BUTTON_RIGHT_SHOULDER)
	ok(m.crowd == 5 and m.humans.is_empty(), "RB adds a bot")
	pad(JOY_BUTTON_START)
	ok(m.stage == "card" and m.humans == [10], "START alone puts the gamepad in the game")
	m.enter("play")
	pad(JOY_BUTTON_START)
	ok(m.paused, "START pauses")
	pad(JOY_BUTTON_START)
	ok(not m.paused, "and carries on")
	m.unplugged(0, false)
	ok(m.paused, "a gamepad that drops out pauses")
	pad(JOY_BUTTON_BACK)
	ok(m.stage == "lounge" and not m.paused, "BACK leaves")
	ok(m.humans.is_empty() and m.by_seat[0].bot, "a gamepad that never came back loses its seat to a bot")
	pad(JOY_BUTTON_A)
	m.unplugged(0, false)
	ok(m.humans.is_empty() and m.by_seat[0].bot and m.crowd == 5, "so does one that drops out in the lobby")
	pad(JOY_BUTTON_START)
	m.unplugged(0, false)
	ok(m.stage == "card" and m.paused, "one that drops out on the title card pauses")
	pad(JOY_BUTTON_START)
	ok(m.stage == "card" and not m.paused, "and START carries on from there")
	m.lounge()

func evening() -> void: # the hallway, crews and extra prizes
	var was: int = m.crowd
	m.set_crowd(4)
	m.rounds = 5
	m.party()
	ok(m.extras.size() == 2 and m.crew_round > 1 and m.crew_round < 5 and m.bag.size() == 8, "a party picks its extra prizes and its crew round")
	still()
	for r in m.by_seat: r.points = [9, 7, 5, 2][r.seat]
	m.crew_round = 4
	m.round_no = 1
	m.enter("scores")
	m.after_scores()
	ok(m.stage == "hall" and m.game.doors.size() == 3, "after the scores comes the hallway")
	var a = m.by_seat[0]
	var b = m.by_seat[1]
	m.by_seat[2].bot = true
	m.by_seat[2].brain = {to = 0, off = Vector3.ZERO, lag = 99.0}
	m.by_seat[2].position = m.game.doors[2].at
	a.position = m.game.doors[0].at
	b.position = m.game.doors[1].at
	ok(m.game.votes(0) == 3 and m.game.votes(2) == 1 and m.game.votes(1) == 3, "a person counts for three bots")
	var want: String = m.game.doors[1].game
	m.game.t = m.game.LONG - 0.05
	run_for(0.2)
	ok(m.game.pick == want, "a tie goes to whoever is behind")
	run_for(1.5)
	ok(m.stage == "card" and m.bag_name == want and not m.bag.has(want) and m.round_no == 2, "and that game is next")
	m.crew_round = 3
	m.enter("scores")
	m.after_scores()
	ok(m.stage == "card" and m.bag_name in ["snacks", "paint"] and m.crews == [0, 1, 1, 0] and m.twist == "", "the crew round puts first and fourth against second and third")
	still()
	var page: Dictionary = m.standing()
	m.crews = []
	m.carry_on(page.duplicate(true))
	ok(m.crews == [0, 1, 1, 0] and m.extras == page.extras, "a friend who drops in gets the same crews and prizes")
	still()
	m.crowd = 5
	m.carry_on(page.duplicate(true))
	ok(m.crews == [] and m.by_seat.size() == 5, "unless they make it uneven")
	m.crowd = 4
	m.carry_on(page.duplicate(true))
	still()
	a = m.by_seat[0]
	b = m.by_seat[1]
	m.enter("play")
	var d = m.by_seat[3]
	for r in m.by_seat: r.fresh(Vector3(-6 + r.seat * 4, 0, 4))
	a.fresh(Vector3(0, 0, 0))
	d.fresh(Vector3(1.1, 0, 0))
	a.face = PI / 2
	a.want_shove = true
	run_for(0.3)
	ok(d.stun <= 0 and m.tally.bully[0] == 0, "you can't shove your own crew")
	a.fresh(Vector3(0, 0, 0))
	d.fresh(Vector3(0, 0, -4))
	b.fresh(Vector3(1.1, 0, 0))
	a.face = PI / 2
	a.want_shove = true
	run_for(0.3)
	ok(b.stun > 0 and m.tally.bully[0] == 1 and m.tally.bag[1] == 1 and m.tally.paws[0] > 0, "but the others are fair game, and it's counted")
	for r in m.by_seat: r.score = [8, 6, 5, 1][r.seat]
	for r in m.by_seat: r.points = 0
	m.award()
	ok(m.by_seat.map(func(r): return int(r.points)) == [1, 3, 3, 1], "the crew with the most between them wins 3 each")
	m.round_no = m.rounds
	m.extras = ["bully", "pies"]
	m.tally.bully = [4.0, 6.0, 6.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	m.enter("scores")
	m.after_scores()
	ok(m.stage == "prizes" and m.prized.bully == [1, 2] and m.prized.pies == [] and int(b.points) == 6, "extra prizes go to whoever did it most, shared if level")
	run_for(7)
	ok(m.stage == "podium" and m.players[0].points == 6, "then the podium")
	m.crews = []
	m.humans = [0, 1, 10]
	m.set_crowd(was)

func party(n: int) -> void: # whole parties, all bots
	var wins := {}
	var times := {}
	var runs := {}
	var best := {}
	var t0 := Time.get_ticks_msec()
	var frames := 0
	for again in 2:
		seed(n * 10 + again)
		m.lounge()
		m.set_crowd(n)
		m.rounds = m.GAMES.size()
		m.party()
		var clock := 0.0
		var was := ""
		while m.stage != "podium" and clock < 900:
			m.tick(1 / 60.0)
			clock += 1 / 60.0
			frames += 1
			if m.stage == "end" and was == "play":
				var g: String = m.game.title()
				times[g] = times.get(g, 0.0) + m.game.t
				runs[g] = runs.get(g, 0) + 1
				best[g] = best.get(g, []) + [roundi(m.placed()[0].score)]
				for r in m.winners: wins[r.seat] = wins.get(r.seat, 0) + 1
			was = m.stage
			for r in m.by_seat:
				if not r.position.is_finite():
					ok(false, "a raccoon left the universe in %s" % m.game.title())
					return
		ok(m.stage == "podium" and m.players[0].points >= m.players[-1].points, "%d raccoons finish a party in %d s" % [n, clock])
	ok(best["Golden Doughnut"].max() >= 4, "somebody can hold the doughnut, best %s" % best["Golden Doughnut"].max())
	if n == 8:
		for x in m.sound.bank:
			if not x.begins_with("music") and not x in ["step", "step2", "land", "sad", "tap"]: ok(m.sound.log.get(x, 0) > 0, "sound %s is used" % x) # those five are only for people, never bots
	print("TOP SCORES ", best)
	print("TIMES ", times.keys().map(func(g): return "%s %.0f" % [g, times[g] / runs[g]]))
	print("BENCH %.2f ms a tick, wins by seat %s" % [(Time.get_ticks_msec() - t0) / float(frames), wins])
func balance(n: int, games) -> void: # each game many times over: long enough, and no seat always wins
	var rounds := 20 if n == 2 else 8 # with two, eight in a row is only a coin landing the same way up
	m.humans = []
	m.lounge()
	m.set_crowd(n)
	for g in games:
		var secs := 0.0
		var wins := {}
		for k in rounds:
			seed(n * 100 + k)
			m.twisted("")
			for r in m.by_seat: r.skill = randf_range(0.65, 1.0)
			play(g)
			while m.stage == "play": m.tick(1 / 60.0)
			secs += m.game.t / rounds
			for r in m.winners: wins[r.seat] = wins.get(r.seat, 0) + 1
		ok(secs >= 9 and secs < 50 and (wins.size() > 1), "%s, %d raccoons: %.0f s, won by %d different seats" % [m.game.title(), n, secs, wins.size()])
func finish() -> void:
	m.finished = true
	print("QA %s: %d passed, %d failed" % ["ALL GOOD" if bad == 0 else "FAILED", good, bad])
	m.get_tree().quit(1 if bad else 0)
