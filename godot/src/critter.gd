class_name Critter extends Body
# One animal: how it moves, and how it wobbles. They all play the same, only the looks (body.gd) and the voice differ.
const SPEED := 6.8
const JUMP := 9.6
const GRAVITY := 27.0
const RADIUS := 0.45

var bot := true
var device := -1
var skill := 0.8
var brain := {}
var points := 0
# this game only
var score := 0.0
var out := false
var boost := 1.0
var safe := 0.0
# body
var vel := Vector3.ZERO
var move := Vector2.ZERO
var want_jump := 0.0
var want_shove := false
var grounded := true
var stun := 0.0
var lunge := 0.0
var cool := 0.0
var face := 0.0
var hit_list: Array = []
var cheer := false
# looks
var stride := 0.0
var jam := 0.0 # seconds of sticky feet left
var jam_c := Color.WHITE
var walked := 0.0
var foot := 1.0
var squash := 0.0
var squash_v := 0.0
var clock := 0.0

var forward: Vector3:
	get: return Vector3(Same.sine(face), 0, Same.cosine(face))

func _init(s: int, who: int) -> void:
	seat = s
	clock = s * 0.7
	skill = Same.rnd(0.65, 1.0)
	add_child(rig)
	you.font = load("res://assets/font.ttf")
	you.font_size = 90
	you.outline_size = 30
	you.pixel_size = 0.0065
	you.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	you.no_depth_test = true
	you.modulate = tint.lightened(0.35)
	you.outline_modulate = Color(0.1, 0.07, 0.12)
	add_child(you)
	blob = Kit.tube(self, Vector3.ZERO, 0.42, 0.42, 0.01, Kit.mat(Color(0, 0, 0, 0.35)), 16)
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dress(who)
func fresh(at: Vector3) -> void:
	position = at
	vel = Vector3.ZERO
	move = Vector2.ZERO
	score = 0
	out = false
	stun = 0
	lunge = 0
	cool = 0
	want_jump = 0
	want_shove = false
	boost = 1.0
	safe = 0
	face = 0
	cheer = false
	brain = {}
	visible = true
	grounded = true
	rig.rotation = Vector3.ZERO
	for c in hold.get_children(): c.queue_free()
	for b in smears: b.visible = false
	jam = 0
	paint(null)

func paint(c) -> void: # a coat of paint from hat to tail, or null to wash it off. Eyes and outlines stay clean
	var coat: StandardMaterial3D = null
	if c != null:
		coat = StandardMaterial3D.new()
		coat.albedo_color = Color(c, 0.8)
		coat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		coat.roughness = 0.85
	for n in rig.find_children("*", "MeshInstance3D", true, false):
		var m: StandardMaterial3D = n.material_override
		if m and not m.emission_enabled and m.cull_mode != BaseMaterial3D.CULL_FRONT: n.material_overlay = coat
func mess(c: Color) -> void: # splattered: one more smear, and sticky feet
	jam = 3.5
	jam_c = c
	for b in smears:
		if not b.visible:
			b.visible = true
			b.material_override = Kit.mat(c)
			break
func knock(push: Vector3, secs := 0.55) -> void:
	vel = push
	stun = maxf(stun, secs)
	lunge = 0
	grounded = false
	squash_v = 9

# Moves one step. `game` says where the floor is.
func step(dt: float, game) -> void:
	if out: # tumbling out of the picture
		vel.y -= GRAVITY * dt
		position += vel * dt
		return
	safe = maxf(0, safe - dt)
	cool = maxf(0, cool - dt)
	want_jump = maxf(0, want_jump - dt)
	stun = maxf(0, stun - dt)
	if lunge > 0 and lunge <= dt: # the lunge runs out of puff
		vel.x *= 0.35
		vel.z *= 0.35
	lunge = maxf(0, lunge - dt)
	var free := stun <= 0 and lunge <= 0
	if free:
		var aim: Vector3 = Same.limit(Vector3(move.x, 0, move.y), 1.0)
		var grip: float = (60.0 if grounded else 26.0) * game.main.grip
		var flat := Same.toward(Vector3(vel.x, 0, vel.z), aim * SPEED * boost * game.main.pace, grip * dt)
		vel.x = flat.x
		vel.z = flat.z
		if Same.size(aim) > 0.15: face = Same.turn(face, Same.angle(aim.x, aim.z), minf(1, dt * 16))
		if want_jump > 0 and grounded:
			vel.y = JUMP
			grounded = false
			want_jump = 0
			squash_v = 7
			game.main.sound.play("jump", Same.rnd(0.9, 1.15))
		if want_shove and cool <= 0:
			lunge = 0.2
			cool = 0.75
			hit_list = []
			vel.x = forward.x * 12.5
			vel.z = forward.z * 12.5
			game.main.sound.play("whoosh", Same.rnd(0.9, 1.1))
	elif grounded and lunge <= 0:
		vel.x = move_toward(vel.x, 0, 16 * dt)
		vel.z = move_toward(vel.z, 0, 16 * dt)
	want_shove = false
	vel.y -= GRAVITY * game.main.pull * dt
	var was := position.y
	position += vel * dt
	position = game.keep_in(position, self)
	var floor_y: float = game.floor_at(position)
	if vel.y <= 0 and was >= floor_y - 0.35 and position.y <= floor_y:
		if not grounded and vel.y < -4:
			squash_v = -8
			if not bot: game.main.sound.play("land", 1.0, -10)
			if stun > 0 and vel.y < -7: vel.y = -vel.y * 0.35
			else: vel.y = 0
		else: vel.y = 0
		position.y = floor_y
		grounded = vel.y <= 0
	elif position.y > floor_y + 0.05 or floor_y < -50: grounded = false

func animate(dt: float, game) -> void:
	clock += dt
	var run := Vector2(vel.x, vel.z).length()
	stride += dt * run * 2.4
	squash_v += (-squash * 260 - squash_v * 14) * dt
	squash = clampf(squash + squash_v * dt, -0.35, 0.35)
	rig.scale = Vector3(1 - squash * 0.6, 1 + squash, 1 - squash * 0.6)
	rig.rotation.y = face
	var tilt := 0.0
	if lunge > 0: tilt = 0.8
	elif stun > 0: tilt = -0.9
	else: tilt = clampf(run * 0.025, 0, 0.22)
	rig.rotation.x = lerpf(rig.rotation.x, tilt, minf(1, dt * 18))
	var swing := sin(stride) * minf(1, run / 4)
	var idle := sin(clock * 3.2)
	var going := minf(1, run / 4) if grounded else 0.0
	var hops := HOPS.has(kind)
	rig.position.y = absf(cos(stride * (0.6 if hops else 1.0))) * (0.3 if hops else 0.1) * going
	rig.rotation.z = lerpf(rig.rotation.z, sin(stride) * 0.2 * going if WADDLES.has(kind) else 0.0, minf(1, dt * 18))
	for l in lids: l.visible = not out and (stun > 0.15 or fmod(clock, 2.6 + seat * 0.37) < 0.11)
	for i in 2:
		var m := -1.0 if i == 0 else 1.0
		legs[i].rotation.x = absf(swing) * 1.0 if hops else swing * m * 1.1 # hoppers push off with both feet
		var arm_x := -swing * m * 1.2
		var arm_z := 0.35 * m
		if cheer or hold.get_child_count() > 0 or not grounded or stun > 0:
			arm_z = (2.6 + sin(clock * 14 + i) * (0.35 if cheer or stun > 0 else 0.06)) * m
			arm_x = 0
		if lunge > 0:
			arm_x = -1.6
			arm_z = 0
		arms[i].rotation.x = lerpf(arms[i].rotation.x, arm_x, minf(1, dt * 20))
		arms[i].rotation.z = lerpf(arms[i].rotation.z, arm_z, minf(1, dt * 20))
	jam = maxf(0, jam - dt)
	walked += run * dt
	if walked > 0.6:
		walked = 0
		foot = -foot
		if grounded and not out:
			if jam > 0 and not game.clean: game.main.fx.stain(position + forward.rotated(Vector3.UP, PI / 2) * 0.16 * foot, jam_c, 0.24)
			if not bot: game.main.sound.play("step", randf_range(0.9, 1.15), -12)
	head.rotation.z = idle * 0.05 + (sin(clock * 9) * 0.2 if cheer else 0.0)
	head.scale = head.scale.lerp(Vector3.ONE * big * game.main.noggin, minf(1, dt * 6))
	head.rotation.x = sin(clock * 2.1) * 0.04
	for i in tail.size():
		tail[i].rotation.y = sin(clock * (4 + run) - i * 0.7) * (0.16 + run * 0.012)
		tail[i].rotation.x = 0.22 + idle * 0.03
	you.visible = not bot and not out
	you.text = ("YOU" if game.main.net.on and game.main.net.seat == seat else title) + "\nV"
	stars.visible = stun > 0.15
	stars.rotation.y += dt * 9
	var y: float = game.floor_at(position)
	blob.visible = y > -50 and position.y >= y - 0.2 and not out
	blob.position.y = y - position.y + 0.02
	var far := clampf(1 - (position.y - y) * 0.2, 0.3, 1)
	blob.scale = Vector3(far, 1, far)
	visible = position.y > -20 if out else not (safe > 0 and fmod(clock, 0.16) < 0.06)
