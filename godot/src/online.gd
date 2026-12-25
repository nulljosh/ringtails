class_name Online extends Node
# Online play, one person per computer or phone. Nobody sends the room: the host sends everyone the same random seed
# and the same button presses, sixty times a second, and every device plays the same party from them.
# Phones, computers and browsers all play together, because the sums are the same everywhere (same.gd).
# At every new game the host says exactly how the party stands. That lets friends drop in, and puts right anybody who drifted.
# Messages go through a small relay (site/room.js), so there's nothing to set up at home.
const HOME := "ringtails.jaybulb.com"
const LETTERS := "BCDFGHJKLMNPRSTVWXZ" # no vowels, so no rude words, and nothing that looks like a number
const PLAY := 2 # goes up when the games themselves change, never for looks or sound: tools/same.py checks
const READY := 8 # seen enough of the practice
const PATIENCE := 10.0 # how long an open party waits before it starts
const STEP := 1 / 60.0
const PACK := 3 # steps in one message
const SILENT := 12.0 # no word from the host for this long, and it's over
const GONE := 4 # this person left, a bot has their raccoon
var main
var on := false # everything moves by step() while this is true
var hosting := false
var sock: WebSocketPeer
var code := ""
var me := 0 # our number in the room, the host is 1
var order: Array = [] # who is in each seat, 0 once they leave
var waiting: Array = [] # host: came in the middle of a game, in for the next one
var public := false # anybody may drop in
var looking := false # asking the relay for an open party
var tries := 0
var astray := false # drifted from the host, back together at the next game
var finder := HTTPRequest.new()
var seat := -1 # ours
var want := 0 # our presses since they were last sent: 1 jump, 2 shove
var go := false # the host pressed ENTER
var moves: Array = []
var heard := {} # host: the latest from each guest, [move, presses]
var pack: Array = [] # host: steps not sent yet
var queue: Array = [] # guest: steps still to play
var told := Vector2i.ZERO
var tell := 0.0
var start := 0
var n := 0
var spare := 0.0
var quiet := 0.0 # since the host was last heard
var last := {} # host: when each guest was last heard
var tracing := false # the online test prints how things stand
var box := LineEdit.new()
var web := OS.has_feature("web")

func _init(m) -> void:
	main = m
	moves.resize(8)
	moves.fill(Vector2.ZERO)
	box.placeholder_text = "Your friend's code, then ENTER"
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.max_length = 4
	box.add_theme_font_size_override("font_size", 22)
	box.size = Vector2(410, 50)
	box.visible = false
	box.text_submitted.connect(join)
func _ready() -> void:
	main.hud.add_child(box)
	finder.timeout = 6
	finder.request_completed.connect(found)
	add_child(finder)
	if OS.has_feature("web"): # a friend's link has the code on the end
		var c := str(JavaScriptBridge.eval("location.hash.slice(1)"))
		if c: join.call_deferred(c)

func ready_to_go() -> bool: return sock != null and me > 0
func line() -> String: # under the start button
	if looking: return "Looking for a party..."
	if sock == null: return ""
	if me == 0: return "Joining..."
	if public and on: return "%s. Starting in %d" % ["Just you so far" if order.size() < 2 else "%d of you" % order.size(), ceili(maxf(0, PATIENCE - main.s))]
	if hosting: return "Party code:  %s" % code
	if not on: return "They're in the middle of a game. You're in the next one"
	return "You're in party %s. The host starts it" % code
func link() -> String: return "https://%s/play/#%s" % [HOME, code]
func share() -> void: # phones open their share sheet, computers copy
	if OS.has_feature("web"):
		var it := "const u=location.origin+'/play/#%s';" % code
		if main.touchy: JavaScriptBridge.eval(it + "navigator.share?navigator.share({title:'Ringtails',text:'Join my party in Ringtails',url:u}).catch(()=>{}):navigator.clipboard.writeText(u)")
		else: JavaScriptBridge.eval(it + "navigator.clipboard.writeText(u)")
	else: DisplayServer.clipboard_set("Join my party in Ringtails. The code is %s, or play in your browser: %s" % [code, link()])
	if not main.touchy or not web: main.hud.say("Link copied. Send it to your friends", Hud.GOLD)
func ask() -> void:
	if OS.has_feature("web"): # the browser's own box, so phones get a keyboard
		var c = JavaScriptBridge.eval("prompt('Your friend\\'s four letter code')")
		main.down.clear()
		if c: join(str(c))
		return
	box.position = Vector2(main.hud.size.x / 2 - 205, 150 if main.touchy else 390) # a phone's keyboard covers the bottom half
	box.visible = true
	box.grab_focus()
	box.edit()
func never_mind() -> void:
	box.release_focus()
	box.visible = false
	DisplayServer.virtual_keyboard_hide()
func host(open_ := false) -> void:
	var c := ""
	for i in 4: c += LETTERS[randi() % LETTERS.length()]
	dial(c, true, open_)
func at_home(kind: String) -> String: # where the relay is. The website uses its own address
	var args := OS.get_cmdline_user_args()
	var it := "wss://" + HOME
	if args.has("--relay"): it = args[args.find("--relay") + 1]
	elif web: it = str(JavaScriptBridge.eval("location.origin.replace(/^http/,'ws')"))
	return it if kind == "ws" else it.replace("ws", "http")
func quick() -> void: # play with whoever is about
	hang_up()
	tries = 0
	look()
func look() -> void:
	looking = true
	if finder.request("%s/find?v=%s" % [at_home("http"), version()]) != OK: found(1, 0, [], PackedByteArray())
func found(_result: int, status: int, _headers, body: PackedByteArray) -> void:
	if not looking: return
	looking = false
	var x = JSON.parse_string(body.get_string_from_utf8()) if status == 200 else null
	if status != 200: main.hud.say("Couldn't get online", Hud.GOLD)
	elif x is Dictionary and x.get("code"):
		dial(str(x.code), false, true)
	else: host(true)
func join(to: String) -> void:
	box.visible = false
	var c := to.strip_edges().to_upper()
	if c.length() == 4: dial(c, false)
	elif c: main.hud.say("A code is four letters", Hud.GOLD)
func dial(c: String, as_host: bool, open_ := false) -> void:
	hang_up()
	public = open_
	code = c
	sock = WebSocketPeer.new()
	sock.inbound_buffer_size = 1 << 20 # a phone that was put away has a lot to catch up on
	sock.max_queued_packets = 8192
	if sock.connect_to_url("%s/room/%s?v=%s%s%s" % [at_home("ws"), c, version(), "&host=1" if as_host else "", "&open=1" if open_ and as_host else ""]) != OK: lost("Couldn't get online")
static func version() -> String: return "play%d" % PLAY # the same number on every kind of device
func hang_up() -> void:
	if sock: sock.close()
	sock = null
	on = false
	hosting = false
	public = false
	looking = false
	astray = false
	me = 0
	seat = -1
	code = ""
	order = []
	waiting = []
	queue.clear()
	pack.clear()
	heard.clear()
	last.clear()
	want = 0
	go = false
	told = Vector2i.ZERO
	quiet = 0
	main.sound.hush = false
	if OS.has_feature("web"): JavaScriptBridge.eval("history.replaceState(null,'',location.pathname)")
func leave(why := "") -> void:
	hang_up()
	randomize()
	main.humans = []
	main.crowd = maxi(main.crowd, 6)
	main.lounge()
	if why: main.hud.say(why, Hud.GOLD)
func lost(why: String) -> void:
	if public and not hosting and tries < 3: # that party is over or full, so find another
		var was := on
		tries += 1
		if was: leave("")
		else: hang_up()
		look()
	elif on: leave(why)
	else: # never got in, so leave their own party alone
		hang_up()
		main.hud.say(why, Hud.GOLD)

# MARK: the line
func _process(dt: float) -> void:
	if sock == null: return
	sock.poll()
	quiet += minf(dt, 0.1) # waking up isn't silence
	while sock and sock.get_available_packet_count() > 0: # reading one can hang up
		var p := sock.get_packet()
		quiet = 0
		if sock.was_string_packet(): news(JSON.parse_string(p.get_string_from_utf8()))
		elif hosting: hear(p)
		else: take(bytes_to_var(p))
	if sock and sock.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		var why := sock.get_close_reason()
		if sock.get_close_code() == 4009: why = "One of you has an older version. Update, then try again"
		lost(why if why else "Lost the connection" if me else "Couldn't get online")
	elif sock and me > 0 and not hosting: # the host's phone is in a pocket, or their line is down
		if quiet > SILENT: lost("The host has gone quiet")
		elif quiet > 2 and quiet - minf(dt, 0.1) <= 2: main.hud.say("Waiting for the host", Hud.GOLD)
func news(x) -> void: # from the relay
	if not x is Dictionary: return
	if x.has("you"):
		me = int(x.you)
		hosting = me == 1
		if OS.has_feature("web"): JavaScriptBridge.eval("history.replaceState(null,'','#%s')" % code) # so the address bar is the link too
		if hosting:
			on = true
			order = [1]
			begin()
	elif hosting and x.has("in"): arrived(int(x["in"]))
	elif hosting and x.has("out"): left(int(x.out))
func post(x) -> void:
	if sock and sock.get_ready_state() == WebSocketPeer.STATE_OPEN: sock.put_packet(var_to_bytes(x))
func take(x) -> void: # guest: from the host
	if x is Dictionary:
		on = true
		queue.append(x)
	elif on and x is Array and x.size() == 2 and x[1] is Array: # what the world should look like, then what happens next
		for i in x[1].size(): queue.append([x[1][i][0], x[1][i][1], x[0] if i == 0 else null])

# MARK: the host
func arrived(id: int) -> void:
	waiting.append(id)
	if main.stage == "lounge": begin()
	else: main.hud.say("Somebody is joining at the next game", Hud.GOLD)
func left(id: int) -> void:
	waiting.erase(id)
	heard.erase(id)
	last.erase(id)
	var i := order.find(id)
	if i < 0: return
	order[i] = 0
	if main.stage == "lounge": begin()
func resize(crowd: int) -> void:
	if not hosting: return
	main.crowd = clampi(crowd, maxi(2, order.size()), 8)
	begin()
func between() -> void: # a new game: whoever is waiting takes over from a bot, and everybody starts from the same page
	flush()
	for id in waiting:
		var free := order.find(0)
		if free >= 0: order[free] = id
		elif order.size() < 8: order.append(id)
	waiting = []
	main.crowd = maxi(main.by_seat.size(), order.size())
	var b := {start = randi(), crowd = main.crowd, order = order, party = main.standing()}
	post(b)
	open(b)
func begin() -> void: # a fresh lobby, the same for everyone
	flush()
	order = (order + waiting).filter(func(id): return id != 0)
	waiting = []
	var b := {start = randi(), crowd = main.crowd, order = order}
	post(b)
	open(b)
func hear(p: PackedByteArray) -> void:
	if p.size() < 2 or not order.has(int(p[0])): return
	var x = bytes_to_var(p.slice(1))
	if not x is PackedInt32Array or x.size() != 3: return
	last[int(p[0])] = Time.get_ticks_msec()
	var old: int = heard[int(p[0])][1] if heard.has(int(p[0])) else 0
	heard[int(p[0])] = [Vector2i(x[0], x[1]).clamp(Vector2i(-100, -100), Vector2i(100, 100)), (old | x[2]) & (3 | READY)]
func flush() -> void:
	if pack.size(): post([pack[0][2], pack.map(func(x): return [x[0], x[1]])])
	pack = []

# MARK: time
func open(b: Dictionary) -> void:
	start = b.start
	n = 0
	order = b.order.duplicate()
	seat = order.find(me)
	main.humans = range(order.size()).map(func(i): return main.NET + i)
	main.crew(0) # nothing left over from before, or two computers would differ
	main.crowd = b.crowd
	main.rested = 0.0
	main.paused = false
	moves.fill(Vector2.ZERO)
	seed(start)
	astray = false
	if b.has("party"): main.carry_on(b.party)
	else:
		main.lounge()
		if order.size() > 1: main.sound.play("ding")
func step(enter: bool, ins: PackedInt32Array) -> void:
	seed(hash([start, n]))
	n += 1
	for i in order.size():
		var r = main.by_seat[i]
		var presses := ins[i * 3 + 2]
		moves[i] = Vector2(ins[i * 3], ins[i * 3 + 1]) / 100.0
		if presses & GONE:
			r.bot = true
			r.device = -1
		if presses & 1: r.want_jump = 0.13
		if presses & 2: r.want_shove = true
		if presses & READY: main.set_ready(i)
	if enter: main.advance()
	main.tick(STEP)
	if n % 60 == 0 and OS.has_feature("web"): JavaScriptBridge.eval("(window.ringtails=window.ringtails||[]).push('%d %d %s %s');ringtails.length>400&&ringtails.shift()" % [start, n, main.stage, check()])
	if n % 60 == 0 and tracing: print("STEP %d %d %s %s" % [start, n, main.stage, check()])
func check() -> int: # the same number on every computer, or they have drifted apart
	return hash([main.stage, main.s, main.crews, main.tally, main.by_seat.map(func(r): return [r.position, r.vel, r.score, r.points])])
func mine() -> Vector2i: # any keys, thumb or gamepad will do
	var v := Vector2.ZERO
	for d in [0, 1, 2, main.TOUCH] + Input.get_connected_joypads().map(func(j): return main.PADS + j):
		var x: Vector2 = main.stick(d)
		if x.length() > v.length(): v = x
	return Vector2i((v.limit_length(1) * 100).round())
func run(dt: float) -> void:
	spare += dt
	if hosting: lead()
	else: follow(dt)
func lead_for(secs: float) -> void: # for the tests
	spare = secs
	lead()
func lead() -> void:
	while spare >= STEP and on:
		spare -= STEP
		heard[1] = [mine(), want]
		want = 0
		var ins := PackedInt32Array()
		for id in order:
			var x: Array = heard.get(id, [Vector2i.ZERO, 0 if id else GONE])
			if last.has(id) and Time.get_ticks_msec() - last[id] > 3000: x = [Vector2i.ZERO, x[1]] # asleep, so they stop running
			ins.append_array([x[0].x, x[0].y, x[1]])
			if heard.has(id): heard[id] = [x[0], 0]
		var enter := go
		go = false
		var was: String = main.stage
		pack.append([enter, ins, check() if pack.is_empty() else 0])
		step(enter, ins)
		if pack.size() >= PACK: flush()
		if was != "lounge" and main.stage == "lounge": begin()
		elif was != "card" and main.stage == "card": between()
		if public and ((main.stage == "lounge" and main.s > PATIENCE) or (main.stage == "podium" and main.s > 9)): go = true
func follow(dt: float) -> void:
	var due := 0
	while spare >= STEP:
		spare -= STEP
		due += 1
	if queue.size() > PACK * 2: due += ceili((queue.size() - PACK * 2) / 8.0) # behind, so hurry
	due = mini(due, 30)
	main.sound.hush = due > 4 # or it all goes off at once
	if queue.is_empty(): main.hud.tick(dt) # still waiting, but keep the screen alive
	while due > 0 and not queue.is_empty():
		var x = queue.pop_front()
		if x is Dictionary:
			open(x)
			continue
		due -= 1
		if x[2] != null and not astray and x[2] != check():
			astray = true # carry on, close enough, until the host next says how things stand
			print("ONLINE out of step at %d" % n)
		if not x[1] is PackedInt32Array or x[1].size() < order.size() * 3: return
		step(x[0], x[1])
	var move := mine()
	tell -= dt
	if want or (move != told and tell <= 0) or tell < -1: # and once a second regardless, to show we're here
		post(PackedInt32Array([move.x, move.y, want]))
		told = move
		tell = 0.05
		want = 0
