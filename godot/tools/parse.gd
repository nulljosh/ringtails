extends SceneTree
# Loads every script, so a typo shows up in seconds: godot --headless --path godot -s res://tools/parse.gd
func _init() -> void:
	var bad := 0
	for dir in ["res://src/", "res://src/games/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s = load(dir + f)
				if s == null or not s.can_instantiate(): bad += 1
	print("PARSE ", "FAILED %d" % bad if bad else "OK")
	quit(1 if bad else 0)
