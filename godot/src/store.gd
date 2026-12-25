extends RefCounted
# Plays by itself. --demo keeps a party going and prints the clock, so a check can tell the app really runs.
# --store DIR saves the App Store pictures, with --thumbs for a phone or tablet and --notch for an iPhone.
const PICTURES := [["rumble", 9.0, 0.0], ["paint", 15.0, 0.0], ["doughnut", 7.0, 0.0], ["lights", 6.0, 0.0], ["crumble", 8.0, 0.0], ["snacks", 9.0, 0.0], ["hide", 7.0, 0.0]]
var dir := ""
var played := 0.0
var said := 0.0
func begin(m) -> void:
	var args := OS.get_cmdline_user_args()
	m.set_crowd(8)
	if args.has("--looks"):
		dir = args[args.find("--looks") + 1]
		m.set_process(false)
		looks(m)
		return
	if args.has("--store"):
		dir = args[args.find("--store") + 1]
		m.set_process(false)
		if args.has("--thumbs"): m.set_touchy(true)
		pictures(m, args.has("--notch"))
func tick(m, dt: float) -> void:
	played += dt
	said += dt
	if said > 3:
		said = 0
		var look: Image = m.get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
		if look: look.resize(8, 8, Image.INTERPOLATE_BILINEAR)
		print("DEMO %.1f seconds in, %d frames a second, %s %s, drawn in %s" % [played, Engine.get_frames_per_second(), m.stage, m.bag_name, [look.get_pixel(4, 4).to_html(), look.get_pixel(1, 1).to_html()] if look else "nothing"]) # a black one draws nothing
	match m.stage:
		"lounge": if m.s > 2: m.party()
		"scores": if m.s > 4: m.after_scores()
		"podium": if m.s > 5: m.lounge()
func go(m, secs: float) -> void:
	for i in int(secs * 60): m.tick(1 / 60.0)
func snap(m, name: String) -> void:
	if DisplayServer.get_name() == "headless": return print("no window, so no picture of %s: %s %s" % [name, m.stage, m.bag_name])
	for i in 3: await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("picture %s: %s %s" % [name, m.stage, m.bag_name])
func pictures(m, notch: bool) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await m.get_tree().process_frame
	seed(11)
	if notch: m.hud.edge = Vector3(100, 100, 34)
	go(m, 3)
	await snap(m, "0_lounge")
	m.rounds = 9
	for n in PICTURES.size():
		var x: Array = PICTURES[n]
		m.round_no = n
		m.bag = [x[0]]
		m.next()
		m.twisted("")
		for i in m.by_seat.size(): m.by_seat[i].points = [9, 4, 12, 6, 3, 8, 5, 7][i] * (n + 1) / 2
		for i in 1200:
			if m.stage == "play" and m.game.t >= x[1]: break
			if m.stage == "end": break
			m.tick(1 / 60.0)
		await snap(m, "%d_%s" % [n + 1, x[0]])
	m.round_no = m.rounds
	m.after_scores()
	go(m, 2.5)
	await snap(m, "8_podium")
	print("STORE DONE")
	m.get_tree().quit()

func looks(m) -> void: # the screens between games, on a computer and on a phone, to look over before a release. --looks DIR
	DirAccess.make_dir_recursive_absolute(dir)
	await m.get_tree().process_frame
	for thumbs in [false, true]:
		var k := "phone" if thumbs else "computer"
		seed(5)
		m.humans = []
		m.lounge()
		m.set_crowd(8)
		m.set_touchy(thumbs)
		m.hud.edge = Vector3(100, 100, 34) if thumbs else Vector3.ZERO
		go(m, 3)
		await snap(m, k + "_1_lobby")
		m.join(m.TOUCH if thumbs else 0)
		m.party()
		m.crew_round = 3
		m.hud.feed.clear()
		while m.stage == "card": m.tick(1 / 60.0)
		go(m, 2.5)
		await snap(m, k + "_2_practice")
		for i in m.by_seat.size(): m.by_seat[i].points = [9, 4, 12, 6, 3, 8, 5, 7][i]
		m.enter("scores")
		m.after_scores()
		go(m, 4)
		await snap(m, k + "_3_hall")
		while m.game.pick == "": m.tick(1 / 60.0)
		go(m, 0.8)
		await snap(m, k + "_4_hall_picked")
		for g in ["snacks", "paint"]:
			m.round_no = 2
			m.bag = [g]
			m.next()
			go(m, 1.4)
			if g == "snacks": await snap(m, k + "_5_crew_card")
			m.open(m.bag_name)
			m.enter("play")
			go(m, 9)
			await snap(m, k + "_6_crew_" + g)
		m.game.finish()
		go(m, 1.2)
		await snap(m, k + "_7_crew_wins")
		m.round_no = m.rounds
		m.extras = ["bully", "bag"]
		m.enter("scores")
		m.after_scores()
		go(m, 2.2)
		await snap(m, k + "_8_prize")
		go(m, 3)
		await snap(m, k + "_9_prizes")
	print("LOOKS DONE")
	m.get_tree().quit()
