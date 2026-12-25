class_name Sound extends Node
const NAMES := ["jump", "land", "whoosh", "bonk", "bonk2", "bonk3", "out", "pop", "ding", "tick", "boom", "splat", "creak", "alarm", "crack", "squeak", "count", "go", "win", "sad", "card", "cheer", "fizz", "step", "step2", "tap",
	"cry_raccoon", "cry_penguin", "cry_duck", "cry_bear", "cry_cat", "cry_fox", "cry_frog", "cry_rabbit",
	"music_lounge", "music_brawl", "music_bounce", "music_romp", "music_sneak", "music_win"]
const ALSO := {"bonk": ["bonk", "bonk2", "bonk3"], "step": ["step", "step2"]} # one of these, at random
var pool: Array = []
var bank := {}
var music := AudioStreamPlayer.new()
var turn := 0
var song := ""
var hush := false
var keep := false # the trailer keeps its tune
var log := {} # how often each sound was asked for
func _init() -> void:
	for n in NAMES:
		bank[n] = load("res://assets/%s.ogg" % n)
		if n.begins_with("music"): bank[n].loop = true
	for i in 18:
		var p := AudioStreamPlayer.new()
		pool.append(p)
		add_child(p)
	music.volume_db = -8
	add_child(music)
func play(n: String, pitch := 1.0, db := -5.0) -> void:
	var x: String = ALSO[n].pick_random() if ALSO.has(n) else n # picked even when quiet, or online games would drift apart
	if hush: return
	log[x] = log.get(x, 0) + 1
	if not is_inside_tree(): return
	var p: AudioStreamPlayer = pool[turn]
	turn = (turn + 1) % pool.size()
	p.stream = bank[x]
	p.pitch_scale = pitch
	p.volume_db = db
	p.play()
func tune(n: String, pitch := 1.0) -> void:
	if keep: return
	music.pitch_scale = pitch
	if song == n: return
	song = n
	music.stream = bank[n]
	music.play()
