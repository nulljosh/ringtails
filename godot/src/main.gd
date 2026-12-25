extends Node3D
# Runs the party: lobby, title card, countdown, game, scores, podium.
const GAMES := ["rumble", "crumble", "snacks", "lights", "alarm", "spin", "paint", "doughnut", "hide"]
const TUNES := {rumble = "music_brawl", alarm = "music_brawl", doughnut = "music_brawl", crumble = "music_bounce", spin = "music_bounce", snacks = "music_romp", paint = "music_romp", lights = "music_sneak", hide = "music_sneak"}
const LEARN := 20.0 # the longest a practice lasts
const PRIZES := [5, 3, 2, 1, 1, 0, 0, 0]
const CREWS := [["Red crew", Color("ff5a4d")], ["Blue crew", Color("3d9bff")]]
const EXTRAS := { # little prizes at the very end, for things nobody was keeping score of
	bully = ["Biggest Bully", "landed %d shoves"], paws = ["Busiest Paws", "ran %d metres"],
	bag = ["Punching Bag", "got shoved %d times"], pies = ["Best Shot", "hit somebody with %d pies"]}
const TOUCH := 3 # one player on a phone's screen
const NOBODY := 1 << 40 # no finger. Not -1: iPhones number fingers how they like, below zero too
const PADS := 10 # device numbers from here up are gamepads
const NET := 100 # and from here up, people playing online, by seat
const KEYS := [
	[KEY_W, KEY_S, KEY_A, KEY_D, KEY_SPACE, KEY_F],
	[KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_PERIOD, KEY_SLASH],
	[KEY_I, KEY_K, KEY_J, KEY_L, KEY_U, KEY_O]]
# Now and then a round gets one of these. The list after each says which games it would ruin.
const TWISTS := {
	"Moon Gravity": [], "Big Heads": [], "Zoomies": ["lights"], "Slippery Paws": ["lights", "crumble", "rumble", "hide"], "Mega Shove": ["rumble", "spin"]}
var twist := ""
var pull := 1.0 # gravity
var pace := 1.0 # running speed
var grip := 1.0
var punch := 1.0 # shoves
var noggin := 1.0 # head size
var stage := ""
var s := 0.0 # time in this stage
var real := 0.0
var game
var players: Array = [] # best first once scored
var by_seat: Array = []
var ready_ := {} # who has seen enough of the practice, by seat
var winners: Array = []
var gains := {}
var before := {} # rank before the last game
var bag: Array = []
var bag_name := ""
var crews: Array = [] # in a crew round, which crew each seat is in. Empty the rest of the time
var crew_round := 0 # which game of the party that is
var extras: Array = [] # tonight's two
var tally := {} # what each seat has done so far
var prized := {} # extra prize to the seats that won it
var rounds := 5
var round_no := 0
var paused := false
var fade := 0.0
var crowd := 6
var humans: Array = [] # devices, in seat order
var down := {}
var touchy := false # thumbs, not keys
var thumb := NOBODY # the finger running
var thumb_from := Vector2.ZERO
var thumb_at := Vector2.ZERO
var pushed := {} # finger to button
var trauma := 0.0
var slow := 1.0
var held := 0.0 # a hit just landed: everything stops for a blink
var dreamy := 0.0 # slow motion left
var rested := 0.0 # since the last slow motion
var shot := {} # the trailer's camera
var light := DirectionalLight3D.new()
var glow := 1.0
var env := Environment.new()
var cam := Camera3D.new()
var gaze := Vector3.ZERO
var sound: Sound
var fx: Fx
var hud: Hud
var net: Online
var finished := false
var driven := false # tests and films call tick themselves
var film
var crown := Node3D.new()

func _ready() -> void:
	sound = Sound.new()
	add_child(sound)
	fx = Fx.new()
	add_child(fx)
	light.rotation_degrees = Vector3(-58, -28, 0)
	light.light_color = Color("fff0d8")
	light.light_energy = 0.95
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 45
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(light)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("171126")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9b4ff")
	env.ambient_light_energy = 0.42
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	cam.fov = 44
	cam.far = 120
	add_child(cam)
	add_child(crown) # hovers over whoever is winning the party
	Kit.tube(crown, Vector3.ZERO, 0.26, 0.32, 0.2, Kit.mat(Color("ffcf33"), 0.5, true))
	for i in 6: Kit.tube(crown, Vector3(cos(i * TAU / 6) * 0.29, 0.2, sin(i * TAU / 6) * 0.29), 0.1, 0.0, 0.24, Kit.mat(Color("ffcf33"), 0.5))
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new(self)
	layer.add_child(hud)
	net = Online.new(self)
	add_child(net)
	# An iPad says it's a Mac, but no real Mac has a touchscreen.
	set_touchy(OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android") or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available()))
	Input.joy_connection_changed.connect(unplugged)
	lounge()
	var args := OS.get_cmdline_user_args()
	if args.has("--qa"):
		driven = true
		load("res://src/qa.gd").new().run(self, args)
	elif args.has("--trailer"):
		film = load("res://src/trailer.gd").new()
		film.begin(self)
	elif args.has("--demo") or args.has("--store") or args.has("--looks"):
		film = load("res://src/store.gd").new()
		film.begin(self)
	elif args.has("--netqa"): add_child(load("res://src/netqa.gd").new(self, args))
	elif args.has("--guide"):
		film = load("res://src/guide.gd").new()
		film.begin(self)
	elif args.has("--film"):
		film = load("res://src/film.gd").new()
		film.begin(self)

func _process(dt: float) -> void:
	if finished: return
	if driven: # the tests run in one go, so a second frame means one of them crashed
		print("QA FAILED: a test crashed")
		get_tree().quit(1)
		return
	dt = minf(dt, 0.05)
	if film and "beat" in film: dt = film.beat # to the last decimal, or a crowd goes another way than it did in rehearsal
	if film: film.tick(self, dt)
	if net.on: net.run(dt)
	else: tick(dt)

# MARK: people
func device_name(d: int) -> String:
	if d >= NET: return "You" if d - NET == net.seat else "Online"
	return ["WASD", "Arrows", "IJKL", "Touch"][d] if d < PADS else "Gamepad %d" % (d - PADS + 1)
func crew(seats: int) -> void: # raccoons for the lobby, people first
	for r in by_seat: r.free()
	by_seat = []
	for i in seats:
		var r := Critter.new(i)
		if i < humans.size():
			r.bot = false
			r.device = humans[i]
		by_seat.append(r)
		add_child(r)
	players = by_seat.duplicate()
func set_crowd(n: int) -> void:
	crowd = clampi(n, maxi(2, humans.size()), 8)
	var at := {}
	for r in by_seat: at[r.seat] = [r.position, r.vel, r.face]
	crew(crowd)
	for i in by_seat.size():
		var r = by_seat[i]
		r.fresh(game.spawn(i, crowd))
		if at.has(i):
			r.position = at[i][0]
			r.vel = at[i][1]
			r.face = at[i][2]
		else: r.position.y = 6 # new arrivals drop in
	game.players = players
func join(d: int) -> void:
	if humans.has(d) or humans.size() >= 8: return
	humans.append(d)
	set_crowd(maxi(crowd, humans.size()))
	sound.play("ding")
	var r = by_seat[humans.size() - 1]
	hud.say("%s joined" % r.title, r.tint)
	fx.burst(r.position + Vector3(0, 1, 0), r.tint, 30)
func press(d: int, jump: bool, shove: bool) -> void:
	if net.on:
		net.want |= int(jump) + 2 * int(shove)
		return
	if stage == "lounge" and not humans.has(d):
		join(d)
		return
	for r in by_seat:
		if r.device == d:
			if jump: r.want_jump = 0.13
			if shove: r.want_shove = true
func set_ready(seat: int) -> void:
	if stage != "learn" or ready_.has(seat): return
	ready_[seat] = true
	sound.play("ding", 1.0 + ready_.size() * 0.08)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: # or a held key sticks
		down.clear()
		let_go()
func unplugged(d: int, on: bool) -> void: # a flat battery shouldn't cost you the round
	if on or not humans.has(PADS + d): return
	if stage == "lounge":
		humans.erase(PADS + d)
		set_crowd(crowd) # a bot takes the seat
	elif stage != "podium": paused = true
func set_touchy(x: bool) -> void:
	touchy = x
	get_viewport().scaling_3d_scale = 0.7 if x else 1.0 # phone screens have far more dots than they need
	if not x: let_go()
func let_go() -> void:
	thumb = NOBODY
	pushed.clear()
func upright() -> bool: return touchy and hud.size.y > hud.size.x
func finger(i: int, at: Vector2) -> void:
	set_touchy(true)
	if upright(): return
	if paused:
		if hud.CARRY_ON.has_point(at - hud.size / 2): paused = false
		elif hud.LEAVE.has_point(at - hud.size / 2): quit()
		return
	if hud.poke(at): return
	match stage:
		"card", "podium":
			onward()
			return
		"learn":
			if hud.ready_box().grow(16).has_point(at):
				onward()
				return
		"scores":
			if s > 1.8: onward() # not by accident, still mashing
			return
		"lounge":
			var seat: int = hud.seat_at(at)
			if hud.start_box().grow(6).has_point(at) and not net.looking:
				if not net.on: join(TOUCH)
				onward()
				return
			if seat >= 0:
				if net.on or humans.has(TOUCH): resize(seat + 1)
				else: join(TOUCH)
				return
	if stage != "lounge" and at.x < 120 + hud.edge.x and at.y < 120:
		paused = true
		let_go()
		return
	var b: int = hud.button_at(at)
	if b >= 0:
		pushed[i] = b
		press(TOUCH, b == 0, b == 1)
	elif at.x < hud.size.x * 0.5: # the newest finger runs, in case the phone never said the last one left
		thumb = i
		thumb_from = at
		thumb_at = at
		if stage == "lounge" and not net.on: join(TOUCH)
func quit() -> void:
	if net.sock or net.looking: net.leave()
	else: lounge()
func _input(e: InputEvent) -> void:
	if net.box.visible: # typing an address
		if e is InputEventScreenTouch and e.pressed and not net.box.get_rect().grow(20).has_point(e.position): net.never_mind()
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: net.box.visible = false
		return
	if e is InputEventKey:
		if e.echo: return
		down[e.physical_keycode] = e.pressed
		if not e.pressed: return
		if touchy: set_touchy(false)
		for d in 3:
			var i: int = KEYS[d].find(e.physical_keycode)
			if i >= 0: press(d, i == 4, i == 5)
		match e.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER: onward()
			KEY_ESCAPE: if stage != "lounge" or net.on: paused = not paused
			KEY_BACKSPACE:
				if paused: quit()
			KEY_MINUS: if stage == "lounge": resize(crowd - 1)
			KEY_EQUAL: if stage == "lounge": resize(crowd + 1)
			KEY_P: if stage == "lounge" and net.sock == null and not net.looking: net.quick()
			KEY_H:
				if stage == "lounge" and net.sock == null: net.host()
				elif net.hosting: net.share()
			KEY_G:
				if stage == "lounge" and net.sock == null:
					down.clear() # the box gets the keys from here, letting go included
					net.ask()
					get_viewport().set_input_as_handled() # or the box starts with a G in it
			KEY_0: AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
			KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not touchy: hud.poke(e.position)
	elif e is InputEventScreenTouch:
		if e.pressed: finger(e.index, e.position)
		else:
			pushed.erase(e.index)
			if e.index == thumb: thumb = NOBODY
	elif e is InputEventScreenDrag:
		if e.index == thumb:
			thumb_at = e.position
			var far := thumb_at - thumb_from
			if far.length() > Hud.REACH: thumb_from = thumb_at - far.normalized() * Hud.REACH # the stick follows a wandering thumb
	elif e is InputEventJoypadButton and e.pressed:
		if touchy: set_touchy(false)
		if e.button_index == JOY_BUTTON_START:
			if stage == "lounge" and not net.on: join(PADS + e.device) # or START alone would seat you at the keyboard
			if stage in ["count", "play", "end", "hall"] or (stage == "learn" and paused): paused = not paused
			else: onward()
		elif e.button_index == JOY_BUTTON_BACK:
			if paused: quit()
		elif stage == "lounge" and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			resize(crowd + (1 if e.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1))
		else: press(PADS + e.device, e.button_index == JOY_BUTTON_A, e.button_index in [JOY_BUTTON_X, JOY_BUTTON_B])
func onward() -> void:
	if paused: paused = false
	elif stage == "learn":
		if net.on: net.want |= Online.READY
		else: for r in by_seat: set_ready(r.seat) # one screen, one answer
	elif net.on: net.go = true # goes out with the host's next step, a guest's is ignored
	else: advance()
func resize(n: int) -> void:
	if net.on: net.resize(n)
	else: set_crowd(n)
func advance() -> void:
	if stage == "lounge":
		if humans.is_empty(): join(0) # nobody wants to watch bots by accident
		party()
	elif stage == "card" and s > 0.5: enter("learn")
	elif stage == "scores" and s > 1: after_scores()
	elif stage == "podium" and s > 2: lounge()
func steer(r) -> void:
	if film and film.has_method("drive"):
		film.drive(r)
		return
	if r.device >= 0: r.move = net.moves[r.device - NET] if r.device >= NET else stick(r.device)
func stick(device: int) -> Vector2:
	var v := Vector2.ZERO
	if device == TOUCH:
		if thumb != NOBODY: v = (thumb_at - thumb_from) / (Hud.REACH * 0.7)
		if v.length() < 0.2: v = Vector2.ZERO
	elif device < PADS:
		var k: Array = KEYS[device]
		v = Vector2(int(down.get(k[3], false)) - int(down.get(k[2], false)), int(down.get(k[1], false)) - int(down.get(k[0], false)))
	else:
		var d := device - PADS
		v = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if v.length() < 0.2: v = Vector2.ZERO
		v += Vector2(int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)), int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)) - int(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)))
	return v.limit_length(1)

# MARK: the party
func enter(x: String) -> void:
	if x == "learn":
		ready_ = {}
		game.practice = true
	stage = x
	s = 0
	real = 0
func open(file: String) -> void:
	if game: game.free()
	game = load("res://src/games/%s.gd" % file).new()
	game.main = self
	game.players = players
	add_child(game)
	game.build()
	for i in players.size(): players[i].fresh(game.spawn(i, players.size()))
	game.start()
	fx.stains.clear()
	held = 0
	dreamy = 0
	gaze = game.look
	glow = 1.0
	fade = 1.0
	slow = 1.0
func twisted(x: String) -> void:
	twist = x
	pull = 0.5 if x == "Moon Gravity" else 1.0
	pace = 1.35 if x == "Zoomies" else 1.0
	grip = 0.14 if x == "Slippery Paws" else 1.0
	punch = 1.5 if x == "Mega Shove" else 1.0
	noggin = 1.75 if x == "Big Heads" else 1.0
func lounge() -> void:
	paused = false
	crews = []
	twisted("")
	open("lounge")
	var pads := Input.get_connected_joypads() # one that never came back doesn't keep its seat
	humans = humans.filter(func(d): return d < PADS or d >= NET or pads.has(d - PADS))
	set_crowd(crowd)
	fade = 0
	sound.tune("music_lounge")
	enter("lounge")
func mates(a, b) -> bool: return a.seat != b.seat and same_side(a.seat, b.seat)
func same_side(a: int, b: int) -> bool: return a == b or (maxi(a, b) < crews.size() and mini(a, b) >= 0 and crews[a] == crews[b])
func colour(r) -> Color: return CREWS[crews[r.seat]][1] if r.seat < crews.size() else r.tint
func together(r) -> float: # the crew's score, or just theirs
	var sum := 0.0
	for o in by_seat: if same_side(o.seat, r.seat): sum += o.score
	return sum
func count(what: String, seat: int, by := 1.0) -> void:
	if stage == "play" and tally.has(what): tally[what][seat] += by
func fresh_party() -> void:
	crews = []
	prized = {}
	tally = {}
	for k in EXTRAS: tally[k] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	extras = [["bully", "paws"].pick_random(), ["bag", "pies"].pick_random()]
	crew_round = randi_range(2, rounds - 1) if rounds > 2 else 0
func party() -> void:
	players = by_seat.duplicate()
	for r in players: r.points = 0
	round_no = 0
	fresh_party()
	bag = GAMES.duplicate()
	bag.shuffle()
	sound.play("go")
	next()
func next(chosen := "") -> void:
	round_no += 1
	if bag.is_empty():
		bag = GAMES.duplicate()
		bag.shuffle()
	players = by_seat.duplicate()
	crews = []
	if round_no == crew_round and by_seat.size() >= 4 and by_seat.size() % 2 == 0:
		var fit := ["snacks", "paint"].filter(func(x): return bag.has(x)) # these two keep a running score and knock nobody out
		bag_name = (fit if fit.size() else ["snacks", "paint"]).pick_random()
		crews.resize(by_seat.size())
		for r in by_seat: crews[r.seat] = 0 if rank(r, false) % 4 in [0, 3] else 1 # first and fourth against second and third, so it's even
	else: bag_name = chosen if chosen else bag.back()
	bag.erase(bag_name)
	var odd: Array = TWISTS.keys().filter(func(x): return not TWISTS[x].has(bag_name) and x != twist)
	twisted(odd.pick_random() if round_no > 1 and randf() < 0.5 and crews.is_empty() else "")
	show_game()
func standing() -> Dictionary: # everything another device needs to be exactly here
	return {no = round_no, rounds = rounds, bag = bag, game = bag_name, twist = twist, points = by_seat.map(func(r): return r.points),
		crews = crews, crew_round = crew_round, extras = extras, tally = tally}
func carry_on(p: Dictionary) -> void:
	crew(crowd)
	var pts: Array = p.points
	for i in by_seat.size():
		by_seat[i].points = pts[i] if i < pts.size() else 0
		if i < net.order.size() and net.order[i] == 0:
			by_seat[i].bot = true
			by_seat[i].device = -1
	fresh_party()
	crews = p.get("crews", []).duplicate()
	crew_round = p.get("crew_round", 0)
	extras = p.get("extras", extras).duplicate()
	tally = p.get("tally", tally).duplicate(true)
	if crews.size() != by_seat.size(): crews = [] # somebody new made it uneven, so everyone for themselves
	round_no = p.no
	rounds = p.rounds
	bag = p.bag.duplicate()
	bag_name = p.game
	before = {}
	gains = {}
	winners = []
	twisted(p.twist)
	show_game()
	enter("card")
func show_game() -> void:
	open(bag_name)
	sound.tune(TUNES[bag_name], 1.1 if round_no == rounds else 1.0)
	sound.play("whoosh", 0.6)
	sound.play("card")
	enter("card")
func placed() -> Array:
	var p := by_seat.duplicate()
	p.sort_custom(func(a, b): return a.score > b.score)
	return p
func award() -> void:
	for r in by_seat: before[r.seat] = rank(r, false)
	if crews.size():
		var sums := [0.0, 0.0]
		for r in by_seat: sums[crews[r.seat]] += r.score
		var level := is_equal_approx(sums[0], sums[1])
		winners = by_seat.filter(func(r): return level or sums[crews[r.seat]] > sums[1 - crews[r.seat]])
		for r in by_seat:
			gains[r.seat] = 2 if level else 3 if winners.has(r) else 1
			r.points += gains[r.seat]
		return
	var p := placed()
	winners = p.filter(func(r): return is_equal_approx(r.score, p[0].score))
	for r in p:
		var place: int = p.filter(func(o): return o.score > r.score and not is_equal_approx(o.score, r.score)).size()
		gains[r.seat] = PRIZES[place] * (2 if round_no == rounds else 1)
		r.points += gains[r.seat]
func note() -> void: # a line a game, kept on this computer only, so real play can guide the tuning
	if driven or film or humans.is_empty(): return
	var f := FileAccess.open("user://plays.log", FileAccess.READ_WRITE if FileAccess.file_exists("user://plays.log") else FileAccess.WRITE)
	if f == null: return
	f.seek_end()
	var places := {}
	for r in by_seat: places["%s%s" % [r.title, "" if r.bot else "*"]] = [snappedf(r.score, 0.1), gains[r.seat]]
	f.store_line(JSON.stringify({game = game.title(), twist = twist, secs = snappedf(game.t, 0.1), fps = Engine.get_frames_per_second(), score_and_points = places}))
func rank(r, old: bool) -> int:
	if old: return before.get(r.seat, r.seat)
	return by_seat.filter(func(o): return o.points > r.points or (o.points == r.points and o.seat < r.seat)).size()
func leader(): # only when somebody is clearly ahead
	var best = null
	var tie := false
	for r in by_seat:
		if best == null or r.points > best.points:
			best = r
			tie = false
		elif r.points == best.points: tie = true
	return null if tie else best
func after_scores() -> void:
	if round_no < rounds:
		if round_no + 1 != crew_round and bag.size() > 1: hall()
		else: next()
		return
	if stage == "scores" and extras.size():
		prizes()
		return
	players = by_seat.duplicate()
	players.sort_custom(func(a, b): return rank(a, false) < rank(b, false))
	twisted("")
	open("podium")
	sound.play("win")
	sound.play("cheer")
	sound.tune("music_win")
	enter("podium")
func hall() -> void: # everybody runs to a door to pick the next game
	players = by_seat.duplicate()
	crews = []
	twisted("")
	open("hall")
	sound.tune("music_lounge")
	enter("hall")
func prizes() -> void:
	for k in extras:
		var most: float = floorf(tally[k].max())
		prized[k] = by_seat.filter(func(r): return most > 0 and floorf(tally[k][r.seat]) == most).map(func(r): return r.seat)
		for seat in prized[k]: by_seat[seat].points += 3
	enter("prizes")
func freeze(secs: float) -> void: held = maxf(held, secs)
func slowly(secs: float) -> void:
	if rested > 3:
		dreamy = secs
		rested = 0
func shake(k: float) -> void: trauma = minf(1, trauma + k)
func mood(k: float) -> void: glow = k

# MARK: time
func tick(dt: float) -> void:
	hud.tick(dt)
	if (paused or upright()) and not net.on: return # nobody can stop the clock for everyone online
	real += dt
	s += dt
	fade = maxf(0, fade - dt * 3)
	var d := dt * slow
	rested += dt
	if held > 0:
		held -= dt
		d *= 0.04
	elif dreamy > 0:
		dreamy -= dt
		d *= 0.3
	match stage:
		"lounge", "learn", "play", "podium", "hall":
			if stage != "podium":
				for r in players:
					if r.out: continue
					if r.bot:
						game.think(r, d)
						game.eye_can(r, d)
					else: steer(r)
			game.t += d
			if stage == "play" and game.limit - game.t < 10: sound.tune(sound.song, 1.12) # hurry up
			game.tick(d)
			game.physics(d)
			if stage == "play" and game.over:
				award()
				for r in winners: r.cheer = true
				sound.play("sad" if winners.all(func(r): return r.bot) and not humans.is_empty() else "win")
				sound.play("cheer")
				note()
				slow = 0.3
				enter("end")
		"card": if s > 2.2: enter("learn")
		"count":
			if int((s - dt) / 0.7) != int(s / 0.7) or s == dt: sound.play("count")
			if s >= 2.1:
				sound.play("go")
				hud.big("GO!", Hud.GOLD, 0.7)
				enter("play")
		"end":
			if s > 0.9: slow = 1.0
			for r in by_seat:
				r.move = Vector2.ZERO
				if r.cheer and r.grounded and s > 0.5: r.want_jump = 0.1
				r.step(d, game)
				if winners.has(r) and game.floor_at(r.position) < -50: # won in mid-air: bring them home
					r.vel = Vector3.ZERO
					r.position = Same.toward(r.position, game.rest(r) + Vector3(0, 0.6, 0), dt * 12)
					r.position.y = maxf(r.position.y, 0.3)
			if winners.size() and randf() < dt * 5: fx.burst(winners[0].position + Vector3(randf_range(-2, 2), 3, 0), winners[0].tint, 20)
			if s > 2.6: enter("scores")
		"scores": if s > 5 and not film: after_scores()
		"prizes":
			for i in extras.size():
				if s >= 0.5 + i * 2.8 and s - dt < 0.5 + i * 2.8: sound.play("card")
				if s >= 1.3 + i * 2.8 and s - dt < 1.3 + i * 2.8: sound.play("win" if prized[extras[i]].size() else "sad")
			if s > 0.7 + extras.size() * 2.8: after_scores()
	if stage == "hall" and game.shut > 1.3: next(game.pick)
	if stage == "learn" and (s > LEARN or by_seat.all(func(r): return r.bot or ready_.has(r.seat)) and s > (0.6 if by_seat.any(func(r): return not r.bot) else 5.0)):
		open(bag_name) # everybody back to their places, and this one counts
		enter("count")
	for r in by_seat: r.animate(d, game)
	fx.tick(d)
	fx.mop(game)
	var top = leader()
	crown.visible = top != null and top.visible and stage in ["play", "count", "end"]
	if crown.visible:
		crown.position = crown.position.lerp(top.position + Vector3(0, 2.55 + sin(real * 4) * 0.1, 0), minf(1, dt * 14))
		crown.rotation.y += dt * 2
	trauma = maxf(0, trauma - dt * 1.8)
	aim(dt)
func aim(dt: float) -> void:
	if shot:
		shot.t = shot.get("t", 0.0) + dt
		var u: float = shot.t / shot.secs
		var on: Vector3 = shot.look
		if shot.has("who") and is_instance_valid(shot.who): on += shot.who.position
		gaze = gaze.lerp(on, 1.0 if shot.t <= dt * 1.5 else minf(1, dt * 7))
		cam.position = gaze + shot.from.lerp(shot.to, u) + Vector3(sin(real * 71), sin(real * 83), 0) * trauma * trauma * 0.4
		cam.look_at(gaze)
		return
	var near := Vector3.ZERO
	var live: Array = winners if stage == "end" else by_seat.filter(func(r): return not r.out)
	for r in live: near += Vector3(r.position.x, 0, r.position.z) / live.size()
	var to: Vector3 = near + Vector3(0, 1.6, 0) if stage == "end" else game.look + near * 0.22
	gaze = gaze.lerp(to, minf(1, dt * (5 if stage == "end" else 2)))
	var seat: Vector3 = game.view * (0.62 if stage == "end" else 1.1 if touchy and stage != "lounge" else 1.0)
	if stage == "card": seat = seat.rotated(Vector3.UP, (1 - minf(1, s / 2.2)) * 0.5)
	cam.position = cam.position.lerp(gaze + seat, minf(1, dt * 4)) if fade <= 0.6 else gaze + seat
	cam.look_at(gaze)
	cam.v_offset = 1.5 if stage == "learn" else -0.9 if touchy and stage != "lounge" else 0.0 # below the lesson, or above the thumbs
	var j := trauma * trauma * 0.45
	cam.position += Vector3(sin(real * 71), sin(real * 83), 0) * j
	light.light_energy = lerpf(light.light_energy, 0.95 * glow, minf(1, dt * 10))
