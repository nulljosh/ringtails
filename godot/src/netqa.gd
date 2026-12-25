extends Node
# A stand-in for a person playing online, for tests: it joins, runs about, shoves and says how things stand once a second.
# --netqa host|guest|open CODE --people 4 --after 0 --for 200 [--relay ws://127.0.0.1:8787]
var m
var role := ""
var code := ""
var people := 2
var after := 0.0
var secs := 200.0
var t := 0.0
var again := 0.0
var twitch := 0.0
var was := false
var dice := RandomNumberGenerator.new() # its own, since the game's must match on every device
func _init(main, args: PackedStringArray) -> void:
	m = main
	role = args[args.find("--netqa") + 1]
	code = args[args.find("--netqa") + 2]
	for x in ["people", "after", "secs"]:
		var i := args.find("--" + x)
		if i >= 0: set(x, float(args[i + 1]))
	dice.randomize()
	m.net.tracing = true
func _process(dt: float) -> void:
	t += dt
	if t < after: return
	if t > after + secs:
		print("NETQA DONE")
		m.net.leave()
		get_tree().quit()
		return
	var net = m.net
	if net.on != was:
		was = net.on
		print("NETQA %s at %.0f s, code %s, %s" % ["IN" if was else "OUT", t, net.code, m.hud.feed.map(func(f): return f.s)])
	again -= dt
	if net.sock == null and not net.looking and again <= 0:
		again = 4
		if role == "open": net.quick()
		else: net.dial(code, role == "host")
	if not net.on: return
	if net.hosting and m.stage == "lounge" and not net.public and m.s > 2 and net.order.size() >= people: net.go = true
	twitch -= dt
	if twitch > 0: return
	twitch = dice.randf_range(0.1, 0.5)
	for k in 4: m.down[m.KEYS[0][k]] = dice.randf() < 0.4
	if dice.randf() < 0.4: net.want |= 1
	if dice.randf() < 0.5: net.want |= 2
	if m.stage == "learn" and m.s > 3: net.want |= Online.READY
