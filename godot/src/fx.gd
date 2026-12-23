class_name Fx extends Node3D
# Confetti and floating words. Plain objects moved by hand, so it looks the same on every graphics card.
const MAX := 220
var bits := []
var words := []
var multi := MultiMesh.new()
const STAINS := 260
var stains := [] # jam that stays where it lands
var floor_mesh := MultiMesh.new()
var turn := 0
var shown := -1 # what the floor looked like last time it was drawn
func _init() -> void:
	var m := BoxMesh.new()
	m.size = Vector3(0.16, 0.16, 0.05)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = m
	multi.instance_count = MAX
	multi.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = multi
	n.custom_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	jam_layer()
	for edge in [0, 34]: load("res://assets/font.ttf").render_range(0, Vector2i(110, edge), 32, 122) # or the first "Yours!" stutters
func jam_layer() -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.5
	m.bottom_radius = 0.5
	m.height = 0.012
	m.radial_segments = 14
	m.rings = 1
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.25
	m.material = mat
	floor_mesh.transform_format = MultiMesh.TRANSFORM_3D
	floor_mesh.use_colors = true
	floor_mesh.mesh = m
	floor_mesh.instance_count = STAINS
	floor_mesh.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = floor_mesh
	n.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 20, 60))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
func stain(at: Vector3, c: Color, wide: float) -> void:
	if stains.size() >= STAINS: stains.pop_front()
	stains.append({p = Vector3(at.x, at.y + 0.1 + (turn % 40) * 0.0006, at.z), c = c.darkened(randf_range(0.05, 0.25)), w = wide, a = randf() * TAU, s = randf_range(0.7, 1.0)})
	turn += 1
func splat(at: Vector3, c: Color, wide: float) -> void: # one big blob and a few drips
	stain(at, c, wide)
	for i in 5:
		var a := randf() * TAU
		stain(at + Vector3(cos(a), 0, sin(a)) * wide * randf_range(0.5, 1.0), c, wide * randf_range(0.15, 0.45))
func mop(game) -> void: # jam goes when the floor under it does
	for i in range(stains.size() - 1, -1, -1):
		if game.floor_at(stains[i].p) < -50: stains.remove_at(i)
	if shown == turn * 1000 + stains.size(): return
	shown = turn * 1000 + stains.size()
	floor_mesh.visible_instance_count = stains.size()
	for i in stains.size():
		var b: Dictionary = stains[i]
		floor_mesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b.a).scaled_local(Vector3(b.w, 1, b.w * b.s)), b.p))
		floor_mesh.set_instance_color(i, b.c)
func burst(at: Vector3, c: Color, n: int) -> void:
	for i in n:
		if bits.size() >= MAX: bits.pop_front()
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * randf_range(2, 8)
		d.y = absf(d.y) + 1.5
		bits.append({p = at, v = d, c = c.lightened(randf() * 0.5) if i % 3 else Raccoon.TINTS.pick_random(), life = randf_range(0.5, 1.2), spin = Vector3(randf(), randf(), randf()).normalized(), a = randf() * TAU, size = randf_range(0.6, 1.6)})
func words_off() -> void: # clean start for a new shot
	for w in words: w.node.queue_free()
	words.clear()
	bits.clear()
func text(s: String, at: Vector3, c: Color) -> void:
	var l := Label3D.new()
	l.text = s
	l.font = load("res://assets/font.ttf")
	l.font_size = 110
	l.outline_size = 34
	l.pixel_size = 0.009
	l.modulate = c.lightened(0.25)
	l.outline_modulate = Color(0.1, 0.07, 0.12)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at
	add_child(l)
	words.append({node = l, life = 0.95})
func tick(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		b.life -= dt
		b.v.y -= 14 * dt
		b.v *= 1 - dt * 1.5
		b.p += b.v * dt
		b.a += dt * 9
		if b.life <= 0: bits.remove_at(i)
	multi.visible_instance_count = bits.size()
	for i in bits.size():
		var b: Dictionary = bits[i]
		multi.set_instance_transform(i, Transform3D(Basis(b.spin, b.a).scaled(Vector3.ONE * b.size * minf(1, b.life * 4)), b.p))
		multi.set_instance_color(i, b.c)
	for i in range(words.size() - 1, -1, -1):
		var w: Dictionary = words[i]
		w.life -= dt
		w.node.position.y += dt * 1.6
		w.node.scale = Vector3.ONE * minf(1, (0.95 - w.life) * 9) * minf(1, w.life * 5 + 0.05)
		if w.life <= 0:
			w.node.queue_free()
			words.remove_at(i)
