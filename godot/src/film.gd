extends RefCounted
# Plays by itself for the QA video. --film lounge,rumble,paint shows those, in that order.
const LONG := {rumble = 24.0, crumble = 15.0, snacks = 17.0, lights = 15.0, alarm = 20.0, spin = 22.0, paint = 14.0, hide = 16.0, doughnut = 14.0}
var reel: Array = []
var held := 0.0
func begin(m) -> void:
	seed(11)
	var args := OS.get_cmdline_user_args()
	var i := args.find("--film") + 1
	reel = Array(args[i].split(",")) if i < args.size() else ["lounge"] + LONG.keys() + ["scores", "podium"]
	m.rounds = LONG.size()
	m.set_crowd(8)
	for r in m.by_seat: r.points = 0
	if reel[0] == "lounge": reel.pop_front()
	else: shoot(m)
func shoot(m) -> void: # on to the next game, or stop
	if reel.is_empty():
		m.get_tree().quit()
		return
	var x: String = reel.pop_front()
	if x == "podium": m.after_scores()
	elif LONG.has(x):
		m.round_no = LONG.keys().find(x)
		m.bag = [x]
		m.next()
		m.twisted({crumble = "Moon Gravity", snacks = "Big Heads", paint = "Slippery Paws", doughnut = "Mega Shove"}.get(x, ""))
func tick(m, dt: float) -> void:
	match m.stage:
		"lounge": if m.s > 6: shoot(m)
		"card": if m.s > 2.4: m.enter("count")
		"play": if m.game.t > LONG[m.bag_name]: m.game.finish()
		"scores":
			if not reel.is_empty() and reel[0] == "scores":
				held += dt
				if held > 4.2:
					reel.pop_front()
					shoot(m)
			else: shoot(m)
		"podium": if m.s > 7: m.get_tree().quit()
