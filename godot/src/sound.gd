class_name Sound extends Node
var pool: Array = []
var bank := {}
var music := AudioStreamPlayer.new()
var turn := 0
var song := ""
var log := {} # how often each sound was asked for
func _init() -> void:
	for n in ["jump", "whoosh", "bonk", "out", "pop", "ding", "tick", "boom", "splat", "creak", "alarm", "crack", "squeak", "count", "go", "win", "music_lounge", "music_game"]:
		bank[n] = load("res://assets/%s.ogg" % n)
		if n.begins_with("music"): bank[n].loop = true
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.volume_db = -5
		pool.append(p)
		add_child(p)
	music.volume_db = -11
	add_child(music)
func play(n: String, pitch := 1.0) -> void:
	log[n] = log.get(n, 0) + 1
	if not is_inside_tree(): return
	var p: AudioStreamPlayer = pool[turn]
	turn = (turn + 1) % pool.size()
	p.stream = bank[n]
	p.pitch_scale = pitch
	p.play()
func tune(n: String, pitch := 1.0) -> void:
	music.pitch_scale = pitch
	if song == n: return
	song = n
	music.stream = bank[n]
	music.play()
