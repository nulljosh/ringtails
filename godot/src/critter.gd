class_name Critter extends Node3D
# One animal: how it moves, and how it wobbles. They all play the same, only the looks and the voice differ.
const NAMES := ["Biscuit", "Pickles", "Waffles", "Crumb", "Nacho", "Toffee", "Gherkin", "Mochi"]
const KINDS := ["raccoon", "penguin", "duck", "bear", "cat", "fox", "frog", "rabbit"]
const FUR := [Color("8d8795"), Color("2f3a56"), Color("ffd84a"), Color("9a6440"), Color("5b5668"), Color("f07a2c"), Color("6cc24a"), Color("f6efe9")]
const TINTS := [Color("ff5a4d"), Color("3d9bff"), Color("ffc52e"), Color("4fd16b"), Color("c56bff"), Color("ff8f2e"), Color("2ed6c8"), Color("ff86c0")]
const SPEED := 6.8
const JUMP := 9.6
const GRAVITY := 27.0
const RADIUS := 0.45

var seat := 0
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
var rig := Node3D.new()
var head := Node3D.new()
var tail: Array = []
var legs: Array = []
var arms: Array = []
var stars := Node3D.new()
var you := Label3D.new() # people get a name over their head, bots don't
var blob: MeshInstance3D
var band: MeshInstance3D # which crew, in a crew round
var hold := Node3D.new()
var stride := 0.0
var smears: Array = []
var jam := 0.0 # seconds of sticky feet left
var jam_c := Color.WHITE
var walked := 0.0
var foot := 1.0
var squash := 0.0
var squash_v := 0.0
var clock := 0.0

var kind: String:
	get: return KINDS[seat]
var title: String:
	get: return NAMES[seat]
var tint: Color:
	get: return TINTS[seat]
var forward: Vector3:
	get: return Vector3(Same.sine(face), 0, Same.cosine(face))

func _init(s: int) -> void:
	seat = s
	clock = s * 0.7
	skill = Same.rnd(0.65, 1.0)
	add_child(rig)
	var fur := Kit.mat(FUR[seat], 0, true)
	var dark := Kit.mat(Color("2c2533"))
	var pale := Kit.mat(Color("f2e9df"))
	var beak := Kit.mat(Color("ff9d2e"), 0, true)
	var pink := Kit.mat(Color("ff9db4"))
	var shirt := Kit.mat(tint, 0, true)
	Kit.ball(rig, Vector3(0, 0.62, 0), Vector3(0.42, 0.44, 0.38), shirt)
	Kit.ball(rig, Vector3(0, 0.58, 0.16), Vector3(0.27, 0.3, 0.27), Kit.mat(tint.lightened(0.45)))
	head.position = Vector3(0, 1.2, 0.04)
	rig.add_child(head)
	Kit.ball(head, Vector3.ZERO, Vector3(0.48, 0.4, 0.4), fur)
	var paw: Material = {"raccoon": dark, "fox": dark, "penguin": fur, "cat": pale}.get(kind, fur)
	var foot_: Material = beak if kind in ["penguin", "duck"] else paw
	var eye := Vector3(0.17, 0.05, 0.37)
	for m in [-1.0, 1.0]:
		match kind:
			"raccoon":
				var patch := Kit.ball(head, Vector3(0.2 * m, 0.03, 0.27), Vector3(0.2, 0.13, 0.13), dark)
				patch.rotation.z = -0.35 * m
				_ear(Vector3(0.33 * m, 0.33, -0.02), Vector3(0.15, 0.17, 0.08), fur, pale)
			"penguin": Kit.ball(head, Vector3(0.15 * m, 0.0, 0.24), Vector3(0.2, 0.23, 0.17), pale)
			"bear": _ear(Vector3(0.36 * m, 0.3, -0.02), Vector3(0.16, 0.16, 0.1), fur, Kit.mat(Color("d9a679")))
			"cat":
				for h in 2: Kit.tube(head, Vector3(0.36 * m, 0.4 + h * 0.01, h * 0.05), 0.17 - h * 0.06, 0.0, 0.42 - h * 0.14, pink if h else fur, 4).rotation.z = -0.35 * m
				for w in [-0.03, 0.05]: Kit.box(head, Vector3(0.38 * m, -0.1 + w, 0.32), Vector3(0.3, 0.018, 0.018), pale).rotation.z = (w * 3) * m
			"fox":
				for h in 2: Kit.tube(head, Vector3(0.35 * m, 0.42, h * 0.05), 0.18 - h * 0.07, 0.0, 0.5 - h * 0.18, dark if h else fur, 4).rotation.z = -0.3 * m
				Kit.ball(head, Vector3(0.25 * m, -0.13, 0.2), Vector3(0.22, 0.16, 0.2), pale)
			"frog":
				Kit.ball(head, Vector3(0.24 * m, 0.3, 0.12), Vector3(0.19, 0.19, 0.17), fur)
				Kit.ball(head, Vector3(0.3 * m, -0.1, 0.33), Vector3(0.08, 0.05, 0.04), pink)
				eye = Vector3(0.24, 0.33, 0.24)
			"rabbit":
				_ear(Vector3(0.2 * m, 0.62, -0.04), Vector3(0.11, 0.36, 0.07), fur, pink).rotation.z = -0.16 * m
				Kit.ball(head, Vector3(0.09 * m, -0.13, 0.36), Vector3(0.12, 0.1, 0.1), Kit.mat(Color.WHITE))
		Kit.ball(head, Vector3(eye.x * m, eye.y, eye.z), Vector3(0.085, 0.095, 0.06), Kit.mat(Color.WHITE, 0.25))
		Kit.ball(head, Vector3((eye.x - 0.015) * m, eye.y - 0.005, eye.z + 0.05), Vector3(0.045, 0.055, 0.03), dark)
		legs.append(_limb(Vector3(0.18 * m, 0.34, 0), Vector3(0.14, 0.24, 0.15), paw, 0.18))
		if kind in ["penguin", "duck", "frog"]: Kit.ball(legs[-1], Vector3(0, -0.36, 0.1), Vector3(0.18, 0.06, 0.24), foot_)
		arms.append(_limb(Vector3(0.38 * m, 0.8, 0.02), Vector3(0.09, 0.28, 0.17) if kind in ["penguin", "duck"] else Vector3(0.12, 0.24, 0.12), paw, 0.18))
	match kind: # noses, beaks and tails
		"raccoon", "cat", "fox":
			var snout := kind == "fox"
			Kit.ball(head, Vector3(0, -0.12, 0.34 if snout else 0.3), Vector3(0.16, 0.12, 0.28) if snout else Vector3(0.2, 0.15, 0.2), pale)
			Kit.ball(head, Vector3(0, -0.06, 0.6 if snout else 0.5), Vector3(0.075, 0.06, 0.06), pink if kind == "cat" else dark)
			var at: Node3D = rig
			for i in 5:
				var seg := Node3D.new()
				seg.position = Vector3(0, 0.4, -0.3) if i == 0 else Vector3(0, 0.06, -0.2)
				at.add_child(seg)
				var fat := 0.17 + 0.05 * Same.sine(i * 0.8)
				if snout: fat = [0.12, 0.2, 0.25, 0.22, 0.14][i]
				if kind == "cat": fat = 0.085
				Kit.ball(seg, Vector3(0, 0, -0.08), Vector3(fat, fat, 0.16), (pale if i > 3 else fur) if kind != "raccoon" else fur if i % 2 == 0 else dark)
				tail.append(seg)
				at = seg
		"penguin", "duck":
			var wide := kind == "duck"
			Kit.ball(head, Vector3(0, -0.09, 0.46), Vector3(0.21, 0.055, 0.2) if wide else Vector3(0.09, 0.07, 0.19), beak)
			if wide: Kit.ball(head, Vector3(0, -0.15, 0.42), Vector3(0.16, 0.04, 0.16), Kit.mat(Color("e07b1c")))
			_puff(Vector3(0, 0.5, -0.38), Vector3(0.14, 0.12, 0.2), fur)
		"bear":
			Kit.ball(head, Vector3(0, -0.11, 0.32), Vector3(0.2, 0.15, 0.17), Kit.mat(Color("d9a679")))
			Kit.ball(head, Vector3(0, -0.05, 0.48), Vector3(0.09, 0.07, 0.06), dark)
			_puff(Vector3(0, 0.48, -0.38), Vector3.ONE * 0.13, fur)
		"frog":
			Kit.box(head, Vector3(0, -0.12, 0.385), Vector3(0.42, 0.025, 0.05), dark)
			for m in [-1.0, 1.0]: Kit.ball(head, Vector3(0.05 * m, 0.0, 0.4), Vector3(0.015, 0.02, 0.015), dark)
		"rabbit":
			Kit.ball(head, Vector3(0, -0.05, 0.42), Vector3(0.055, 0.045, 0.05), pink)
			Kit.box(head, Vector3(0, -0.23, 0.4), Vector3(0.09, 0.1, 0.04), Kit.mat(Color.WHITE))
			_puff(Vector3(0, 0.46, -0.4), Vector3.ONE * 0.17, Kit.mat(Color.WHITE, 0, true))
	_hat()
	Kit.weld(head, "head%d" % seat, true)
	Kit.weld(rig, "body%d" % seat)
	for at_ in [Vector3(0.24, 0.82, 0.3), Vector3(-0.28, 0.5, 0.28), Vector3(0.1, 0.42, 0.42), Vector3(-0.36, 0.86, 0.12), Vector3(0.3, 1.34, 0.32)]:
		var b := Kit.ball(rig, at_, Vector3(0.13, 0.1, 0.07), Kit.mat(Color("c81e4a")))
		b.visible = false
		smears.append(b)
	stars.position.y = 1.95
	rig.add_child(stars)
	for i in 4:
		Kit.ball(stars, Vector3(Same.cosine(i * PI / 2) * 0.45, 0, Same.sine(i * PI / 2) * 0.45), Vector3.ONE * 0.09, Kit.mat(Color("ffe14d"), 1.0))
	stars.visible = false
	you.font = load("res://assets/font.ttf")
	you.font_size = 90
	you.outline_size = 30
	you.pixel_size = 0.0065
	you.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	you.no_depth_test = true
	you.modulate = tint.lightened(0.35)
	you.outline_modulate = Color(0.1, 0.07, 0.12)
	you.position.y = 2.35
	add_child(you)
	hold.position.y = 1.75
	rig.add_child(hold)
	blob = Kit.tube(self, Vector3.ZERO, 0.42, 0.42, 0.01, Kit.mat(Color(0, 0, 0, 0.35)), 16)
	band = Kit.ring(self, Vector3.ZERO, 0.62, 0.86, Kit.mat(Color.WHITE))
	band.visible = false
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ear(at: Vector3, r: Vector3, out_: Material, in_: Material) -> Node3D: # welded into the head, so the two parts turn together
	var n := Node3D.new()
	n.position = at
	head.add_child(n)
	Kit.ball(n, Vector3.ZERO, r, out_)
	Kit.ball(n, Vector3(0, 0, r.z * 0.7), Vector3(r.x * 0.6, r.y * 0.68, r.z * 0.7), in_)
	return n
func _puff(at: Vector3, r: Vector3, m: Material) -> void: # a short tail
	var n := Node3D.new()
	n.position = at
	rig.add_child(n)
	Kit.ball(n, Vector3.ZERO, r, m)
	tail.append(n)
func _limb(at: Vector3, r: Vector3, m: Material, drop: float) -> Node3D:
	var j := Node3D.new()
	j.position = at
	rig.add_child(j)
	Kit.ball(j, Vector3(0, -drop, 0), r, m)
	return j

func _hat() -> void:
	var c := Kit.mat(tint, 0, true)
	var gold := Kit.mat(Color("ffd23e"), 0.3)
	var white := Kit.mat(Color("fbf6ee"), 0, true)
	var top := Vector3(0, 0.38, 0)
	match seat:
		0: # party cone
			Kit.tube(head, top + Vector3(0, 0.24, 0), 0.24, 0.0, 0.55, c)
			Kit.ball(head, top + Vector3(0, 0.54, 0), Vector3.ONE * 0.09, gold)
		1: # top hat
			Kit.tube(head, top, 0.4, 0.4, 0.05, c)
			Kit.tube(head, top + Vector3(0, 0.22, 0), 0.25, 0.28, 0.42, c)
		2: # crown
			Kit.tube(head, top + Vector3(0, 0.06, 0), 0.28, 0.32, 0.18, gold)
			for i in 6: Kit.tube(head, top + Vector3(Same.cosine(i * TAU / 6) * 0.29, 0.22, Same.sine(i * TAU / 6) * 0.29), 0.08, 0.0, 0.18, gold)
		3: # chef
			Kit.tube(head, top + Vector3(0, 0.1, 0), 0.25, 0.27, 0.25, white)
			for i in 5: Kit.ball(head, top + Vector3(Same.cosine(i * TAU / 5) * 0.17, 0.32, Same.sine(i * TAU / 5) * 0.17), Vector3.ONE * 0.19, white)
		4: # beret, tipped over one ear
			Kit.ball(head, top + Vector3(0.05, 0.04, 0), Vector3(0.3, 0.1, 0.28), c)
			Kit.tube(head, top + Vector3(0.05, 0.16, 0), 0.03, 0.03, 0.1, c)
		5: # beanie with a propeller
			Kit.ball(head, top - Vector3(0, 0.04, 0), Vector3(0.25, 0.2, 0.25), c)
			Kit.box(head, top + Vector3(0, 0.22, 0), Vector3(0.6, 0.03, 0.11), white)
		6: # a tiny lampshade between the eyes
			Kit.tube(head, top + Vector3(0, 0.17, -0.06), 0.24, 0.12, 0.28, c)
		7: # bow
			for m in [-1.0, 1.0]: Kit.ball(head, top + Vector3(0.16 * m, 0.0, 0.14), Vector3(0.16, 0.12, 0.08), c)
			Kit.ball(head, top + Vector3(0, 0.0, 0.18), Vector3.ONE * 0.07, white)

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
	rig.position.y = absf(cos(stride)) * 0.1 * minf(1, run / 4) if grounded else 0.0
	for i in 2:
		var m := -1.0 if i == 0 else 1.0
		legs[i].rotation.x = swing * m * 1.1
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
	head.scale = head.scale.lerp(Vector3.ONE * game.main.noggin, minf(1, dt * 6))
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
	band.visible = seat < game.main.crews.size() and blob.visible
	if band.visible:
		band.material_override = Kit.mat(game.main.colour(self), 0.7)
		band.position.y = blob.position.y + 0.06
	var far := clampf(1 - (position.y - y) * 0.2, 0.3, 1)
	blob.scale = Vector3(far, 1, far)
	visible = position.y > -20 if out else not (safe > 0 and fmod(clock, 0.16) < 0.06)
