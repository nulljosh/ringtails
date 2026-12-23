class_name Online extends Node
# Online play, one person per computer. Nobody sends the room: the host sends everyone the same random seed
# and the same button presses, sixty times a second, and every computer plays the same party from them.
const PORT := 24680
const STEP := 1 / 60.0
const GONE := 4 # this person left, a bot has their raccoon
var main
var on := false # everything moves by step() while this is true
var hosting := false
var order: Array = [] # who is in each seat, 0 once they leave
var seat := -1 # ours
var want := 0 # our presses since they were last sent: 1 jump, 2 shove
var go := false # the host pressed ENTER
var moves: Array = []
var heard := {} # host: the latest from each guest, [move, presses]
var queue: Array = [] # guest: steps still to play
var told := Vector2i.ZERO
var start := 0
var n := 0
var spare := 0.0
var address := ""
var box := LineEdit.new()

func _init(m) -> void:
	main = m
	name = "Online" # messages find each other by name
	moves.resize(8)
	moves.fill(Vector2.ZERO)
	box.placeholder_text = "Your friend's address, then ENTER"
	box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_theme_font_size_override("font_size", 22)
	box.size = Vector2(410, 50)
	box.visible = false
	box.text_submitted.connect(join)
func _ready() -> void:
	main.hud.add_child(box)
	multiplayer.peer_connected.connect(arrived)
	multiplayer.peer_disconnected.connect(left)
	multiplayer.connection_failed.connect(lost.bind("Couldn't join. Check the address, and that they're in the lobby"))
	multiplayer.server_disconnected.connect(lost.bind("The host has gone"))

func can() -> bool: return ClassDB.class_exists("ENetMultiplayerPeer") and not OS.has_feature("web") and not OS.has_feature("mobile")
func line() -> String: # under the start button
	if not on: return "Play online:  H to host      G to join a friend"
	return "Friends on your network can join at %s" % address if hosting else "You're in. The host starts the party."
func ask() -> void:
	box.position = Vector2(main.hud.size.x / 2 - 205, 330)
	box.visible = true
	box.grab_focus()
	box.edit()
func host() -> void:
	hang_up()
	var peer = ClassDB.instantiate("ENetMultiplayerPeer") # by name, as browsers don't have it
	if peer.create_server(PORT, 7) != OK:
		main.hud.say("Couldn't host. Is another copy hosting?", Hud.GOLD)
		return
	multiplayer.multiplayer_peer = peer
	address = here()
	on = true
	hosting = true
	order = [1]
	begin()
func here() -> String:
	for head in ["192.168.", "10.", "172."]:
		for a in IP.get_local_addresses():
			if a.begins_with(head): return a
	return "127.0.0.1"
func join(to: String) -> void:
	box.visible = false
	if to.strip_edges() == "": return
	hang_up()
	var peer = ClassDB.instantiate("ENetMultiplayerPeer")
	if peer.create_client(to.strip_edges(), PORT) != OK:
		main.hud.say("That address doesn't work", Hud.GOLD)
		return
	multiplayer.multiplayer_peer = peer
	main.hud.say("Joining...", Hud.GOLD)
func hang_up() -> void:
	on = false
	hosting = false
	seat = -1
	queue.clear()
	heard.clear()
	want = 0
	go = false
	told = Vector2i.ZERO
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
func leave(why := "") -> void:
	hang_up()
	randomize()
	main.humans = []
	main.lounge()
	if why: main.hud.say(why, Hud.GOLD)
func lost(why: String) -> void:
	if on: leave(why)
	else: # never got in, so leave their own party alone
		hang_up()
		main.hud.say(why, Hud.GOLD)

# MARK: the host
func arrived(id: int) -> void:
	if not hosting: return
	if main.stage != "lounge" or order.size() >= 8:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	order.append(id)
	begin()
func left(id: int) -> void:
	var i := order.find(id)
	if not hosting or i < 0: return
	order[i] = 0
	heard.erase(id)
	if main.stage == "lounge": begin()
func resize(crowd: int) -> void:
	if not hosting: return
	main.crowd = clampi(crowd, maxi(2, order.size()), 8)
	begin()
func begin() -> void: # a fresh lobby, the same for everyone
	order = order.filter(func(id): return id != 0)
	var b := {start = randi(), crowd = main.crowd, order = order}
	opened.rpc(b)
	open(b)

# MARK: messages
@rpc("authority", "call_remote", "reliable")
func opened(b: Dictionary) -> void:
	on = true
	queue.append(b)
@rpc("authority", "call_remote", "reliable")
func frame(enter: bool, ins: PackedInt32Array, sum: int) -> void:
	if on: queue.append([enter, ins, sum])
@rpc("any_peer", "call_remote", "reliable")
func hear(move: Vector2i, presses: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not hosting or not order.has(id): return
	var old: int = heard[id][1] if heard.has(id) else 0
	heard[id] = [move.clamp(Vector2i(-100, -100), Vector2i(100, 100)), (old | presses) & 3]

# MARK: time
func open(b: Dictionary) -> void:
	start = b.start
	n = 0
	order = b.order.duplicate()
	seat = order.find(multiplayer.get_unique_id())
	main.humans = range(order.size()).map(func(i): return main.NET + i)
	main.crew(0) # nothing left over from before, or two computers would differ
	main.crowd = b.crowd
	main.rested = 0.0
	seed(start)
	main.lounge()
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
	if enter: main.advance()
	main.tick(STEP)
func check() -> int: # the same number on every computer, or they have drifted apart
	return hash([main.stage, main.s, main.by_seat.map(func(r): return r.position)])
func mine() -> Vector2i: # any keys or gamepad will do
	var v := Vector2.ZERO
	for d in [0, 1, 2] + Input.get_connected_joypads().map(func(j): return main.PADS + j):
		var x: Vector2 = main.stick(d)
		if x.length() > v.length(): v = x
	return Vector2i((v.limit_length(1) * 100).round())
func run(dt: float) -> void:
	if hosting: lead(dt)
	else: follow(dt)
func lead(dt: float) -> void:
	spare += dt
	while spare >= STEP:
		spare -= STEP
		heard[1] = [mine(), want]
		want = 0
		var ins := PackedInt32Array()
		for id in order:
			var x: Array = heard.get(id, [Vector2i.ZERO, 0 if id else GONE])
			ins.append_array([x[0].x, x[0].y, x[1]])
			if heard.has(id): heard[id] = [x[0], 0]
		var enter := go
		go = false
		var was: String = main.stage
		multiplayer.multiplayer_peer.refuse_new_connections = was != "lounge"
		frame.rpc(enter, ins, check())
		step(enter, ins)
		if was != "lounge" and main.stage == "lounge": begin()
func follow(dt: float) -> void:
	if queue.is_empty(): main.hud.tick(dt) # still waiting, but keep the screen alive
	for i in clampi(ceili(queue.size() / 3.0), 0, 30): # one a frame, more to catch up
		var x = queue.pop_front()
		if x is Dictionary:
			open(x)
			continue
		if x[2] != check():
			leave("Lost step with the host. Join again")
			return
		step(x[0], x[1])
	var move := mine()
	if move != told or want:
		hear.rpc_id(1, move, want)
		told = move
		want = 0
