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
	if args.has("--store"):
		dir = args[args.find("--store") + 1]
		m.set_process(false)
		if args.has("--thumbs"): m.set_touchy(true)
		pictures(m, args.has("--notch"))
func tick(m, dt: float) -> void:
	played += dt
	var now := Time.get_ticks_msec() / 1000.0 # real time: a test machine with no graphics chip needs seconds for a frame
	if now - said > 3:
		said = now
		print("DEMO %.2f seconds in after %.0f real ones, %d frames, %s %s" % [played, now, Engine.get_frames_drawn(), m.stage, m.bag_name])
	match m.stage:
		"lounge": if m.s > 2: m.party()
		"scores": if m.s > 4: m.after_scores()
		"podium": if m.s > 5: m.lounge()
func go(m, secs: float) -> void:
	for i in int(secs * 60): m.tick(1 / 60.0)
func snap(m, name: String) -> void:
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
