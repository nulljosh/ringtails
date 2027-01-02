class_name Body extends Node3D
# What each animal looks like, put together from balls, boxes and tubes. How it moves is in critter.gd.
const NAMES := ["Biscuit", "Pickles", "Waffles", "Crumb", "Nacho", "Toffee", "Gherkin", "Mochi", "Peanut", "Jerky", "Truffle", "Pretzel", "Chestnut", "Dumpling", "Maple", "Pudding"]
const KINDS := ["raccoon", "penguin", "duck", "bear", "cat", "fox", "frog", "rabbit", "elephant", "crocodile", "pig", "owl", "hedgehog", "sheep", "moose", "turtle"]
const FUR := [Color("8d8795"), Color("2f3a56"), Color("ffd84a"), Color("9a6440"), Color("5b5668"), Color("f07a2c"), Color("6cc24a"), Color("f6efe9"),
	Color("8fa9c4"), Color("2f8f5b"), Color("ffa3b5"), Color("a8703f"), Color("ecc89a"), Color("544a5c"), Color("7d4e33"), Color("b5d45f")]
# Everybody is built differently, and only to look at: how wide, tall and deep the body is, then legs, head and how thick the limbs are.
const BUILD := [[0.42, 0.44, 0.38, 1.0, 1.0, 1.0], [0.47, 0.58, 0.42, 0.55, 0.9, 1.0], [0.37, 0.34, 0.42, 0.75, 0.95, 0.8], [0.58, 0.56, 0.5, 0.95, 1.1, 1.45],
	[0.32, 0.44, 0.3, 1.3, 0.94, 0.8], [0.35, 0.42, 0.33, 1.25, 0.96, 0.85], [0.5, 0.33, 0.44, 0.7, 1.12, 0.9], [0.34, 0.42, 0.33, 1.1, 0.9, 0.9],
	[0.62, 0.55, 0.54, 0.9, 1.12, 1.6], [0.41, 0.56, 0.38, 0.75, 0.95, 1.05], [0.56, 0.47, 0.5, 0.6, 1.04, 1.0], [0.47, 0.5, 0.4, 0.5, 1.08, 0.8],
	[0.42, 0.34, 0.4, 0.55, 0.85, 0.8], [0.54, 0.46, 0.48, 0.95, 0.86, 0.8], [0.46, 0.5, 0.42, 1.6, 0.95, 0.85], [0.45, 0.42, 0.4, 0.65, 0.84, 1.1]]
const WADDLES := ["penguin", "duck", "owl", "turtle", "pig"]
const HOPS := ["frog", "rabbit"]
const TINTS := [Color("ff5a4d"), Color("3d9bff"), Color("ffc52e"), Color("4fd16b"), Color("c56bff"), Color("ff8f2e"), Color("2ed6c8"), Color("ff86c0")]

var seat := 0
var rig := Node3D.new()
var head: Node3D
var big := 1.0 # the head, next to a raccoon's
var top := 2.35 # where a name goes
var tail: Array = []
var legs: Array = []
var arms: Array = []
var stars: Node3D
var lids: Array = []
var you := Label3D.new() # people get a name over their head, bots don't
var blob: MeshInstance3D
var hold: Node3D
var smears: Array = []
var animal := 0
var kind: String:
	get: return KINDS[animal]
var title: String:
	get: return NAMES[animal]
var tint: Color:
	get: return TINTS[seat]

func dress(who: int) -> void: # becomes that animal. No dice in here, or online games would drift apart
	animal = who
	for c in rig.get_children(): c.free()
	for a in [tail, legs, arms, smears, lids]: a.clear()
	head = Node3D.new()
	stars = Node3D.new()
	hold = Node3D.new()
	var is_: Array = BUILD[animal]
	var r := Vector3(is_[0], is_[1], is_[2])
	var leg: float = is_[3]
	var fat: float = is_[5]
	big = is_[4]
	var hip := 0.34 * leg
	var mid := Vector3(0, hip + r.y * 0.64, 0) # the middle of the body
	var fur := Kit.mat(FUR[animal], 0, true)
	var dark := Kit.mat(Color("2c2533"))
	var pale := Kit.mat(Color("f2e9df"))
	var beak := Kit.mat(Color("ff9d2e"), 0, true)
	var pink := Kit.mat(Color("ff9db4"))
	var tusk := Kit.mat(Color("fff3d6"), 0, true)
	var wool := Kit.mat(Color("fbf6ee"), 0, true)
	var spine := Kit.mat(Color("6b4636"), 0, true)
	var shell := Kit.mat(Color("8a5a34"), 0, true)
	Kit.ball(rig, mid, r, Kit.mat(tint, 0, true))
	Kit.ball(rig, mid + Vector3(0, -0.04, r.z * 0.42), r * Vector3(0.64, 0.68, 0.71), Kit.mat(tint.lightened(0.45)))
	head.position = Vector3(0, mid.y + r.y * 0.95 + 0.16 * big, 0.04)
	head.scale = Vector3.ONE * big
	rig.add_child(head)
	top = head.position.y + 1.15
	Kit.ball(head, Vector3.ZERO, Vector3(0.48, 0.4, 0.4), fur)
	var paw: Material = {"raccoon": dark, "fox": dark, "penguin": fur, "cat": pale, "sheep": dark, "moose": dark}.get(kind, fur)
	var wings := kind in ["penguin", "duck", "owl"]
	var foot_: Material = beak if wings else paw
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
			"elephant":
				_ear(Vector3(0.62 * m, 0.05, -0.08), Vector3(0.33, 0.38, 0.07), fur, pink).rotation.y = -0.35 * m
				Kit.tube(head, Vector3(0.2 * m, -0.28, 0.42), 0.0, 0.055, 0.28, tusk, 10).rotation.x = -0.6
				eye = Vector3(0.21, 0.08, 0.35)
			"crocodile":
				Kit.ball(head, Vector3(0.19 * m, 0.27, 0.1), Vector3(0.16, 0.17, 0.16), fur)
				for z in 3: Kit.tube(head, Vector3(0.17 * m, -0.19, 0.48 + z * 0.13), 0.0, 0.04, 0.09, tusk, 6)
				Kit.ball(head, Vector3(0.08 * m, -0.04, 0.83), Vector3(0.05, 0.04, 0.04), dark)
				eye = Vector3(0.19, 0.3, 0.2)
			"pig":
				Kit.tube(head, Vector3(0.32 * m, 0.34, 0.06), 0.17, 0.02, 0.28, fur, 4).rotation = Vector3(0.7, 0, -0.5 * m)
				Kit.ball(head, Vector3(0.07 * m, -0.09, 0.535), Vector3(0.03, 0.045, 0.02), dark)
			"owl":
				Kit.ball(head, Vector3(0.18 * m, 0.04, 0.27), Vector3(0.23, 0.24, 0.13), pale)
				Kit.tube(head, Vector3(0.33 * m, 0.38, 0.02), 0.13, 0.0, 0.36, fur, 5).rotation.z = -0.5 * m
				eye = Vector3(0.18, 0.04, 0.39)
			"hedgehog": _ear(Vector3(0.36 * m, 0.24, 0.1), Vector3(0.11, 0.11, 0.07), fur, pink)
			"sheep":
				_ear(Vector3(0.52 * m, 0.02, 0.0), Vector3(0.2, 0.09, 0.09), fur, pink).rotation.z = -0.35 * m
				for y in 2: Kit.ball(head, Vector3(0.36 * m, 0.2 + y * 0.14, -0.08 - y * 0.06), Vector3.ONE * (0.21 - y * 0.02), wool)
			"moose":
				_ear(Vector3(0.44 * m, 0.16, -0.02), Vector3(0.17, 0.08, 0.07), fur, pale).rotation.z = 0.3 * m
				Kit.ball(head, Vector3(0.58 * m, 0.48, -0.06), Vector3(0.27, 0.12, 0.07), tusk).rotation.z = 0.45 * m
				for q in 3: Kit.tube(head, Vector3((0.46 + q * 0.16) * m, 0.63 + q * 0.07, -0.06), 0.06, 0.02, 0.26, tusk, 6).rotation.z = -0.15 * q * m
				Kit.tube(head, Vector3(0.32 * m, 0.34, -0.06), 0.06, 0.06, 0.26, tusk, 8).rotation.z = -0.9 * m
				Kit.ball(head, Vector3(0.09 * m, -0.1, 0.66), Vector3(0.035, 0.03, 0.02), dark)
			"turtle": Kit.ball(head, Vector3(0.33 * m, -0.1, 0.27), Vector3(0.08, 0.05, 0.05), pink)
		Kit.ball(head, Vector3(eye.x * m, eye.y, eye.z), Vector3(0.085, 0.095, 0.06), Kit.mat(Color.WHITE, 0.25))
		Kit.ball(head, Vector3((eye.x - 0.015) * m, eye.y - 0.005, eye.z + 0.05), Vector3(0.045, 0.055, 0.03), dark)
		legs.append(_limb(Vector3(r.x * 0.43 * m, hip, 0), Vector3(0.14 * fat, 0.24 * leg, 0.15 * fat), paw, 0.18 * leg))
		if wings or kind == "frog": Kit.ball(legs[-1], Vector3(0, -0.36 * leg, 0.1), Vector3(0.18, 0.06, 0.24), foot_)
		if kind == "rabbit": Kit.ball(legs[-1], Vector3(0, -0.36 * leg, 0.1), Vector3(0.12, 0.07, 0.26), fur)
		arms.append(_limb(Vector3(r.x * 0.9 * m, mid.y + r.y * 0.41, 0.02), Vector3(0.09, 0.28, 0.17) if wings else Vector3(0.12 * fat, 0.24, 0.12 * fat), paw, 0.18))
	match kind: # noses, beaks, tails and backs
		"raccoon", "cat", "fox", "crocodile":
			if kind == "crocodile":
				Kit.ball(head, Vector3(0, -0.08, 0.52), Vector3(0.26, 0.12, 0.38), fur)
				Kit.ball(head, Vector3(0, -0.19, 0.48), Vector3(0.22, 0.07, 0.34), Kit.mat(Color("d8e8a0")))
				for i in 4: Kit.tube(head if i == 0 else rig, Vector3(0, 0.36, -0.22) if i == 0 else mid + Vector3(0, r.y * (1.0 - i * 0.42), -r.z * [0, 0.72, 1.0, 1.0][i]), 0.1, 0.0, 0.22, tusk, 4).rotation.x = -0.6 - i * 0.3
			else:
				Kit.ball(head, Vector3(0, -0.12, 0.34 if kind == "fox" else 0.3), Vector3(0.16, 0.12, 0.28) if kind == "fox" else Vector3(0.2, 0.15, 0.2), pale)
				Kit.ball(head, Vector3(0, -0.06, 0.6 if kind == "fox" else 0.5), Vector3(0.075, 0.06, 0.06), pink if kind == "cat" else dark)
			var at: Node3D = rig
			for i in 5:
				var seg := Node3D.new()
				seg.position = Vector3(0, mid.y - 0.22, -r.z * 0.8) if i == 0 else Vector3(0, 0.06 if kind != "crocodile" else -0.01, -0.2)
				at.add_child(seg)
				var thick := 0.17 + 0.05 * Same.sine(i * 0.8)
				if kind == "fox": thick = [0.12, 0.2, 0.25, 0.22, 0.14][i]
				if kind == "cat": thick = 0.085
				if kind == "crocodile": thick = 0.24 - i * 0.042
				Kit.ball(seg, Vector3(0, 0, -0.08), Vector3(thick, thick, 0.16), (dark if i % 2 else fur) if kind == "raccoon" else pale if i > 3 and kind != "crocodile" else fur)
				tail.append(seg)
				at = seg
		"penguin", "duck", "owl":
			var wide := kind == "duck"
			Kit.ball(head, Vector3(0, -0.09, 0.46), Vector3(0.21, 0.055, 0.2) if wide else Vector3(0.09, 0.07, 0.19) if kind == "penguin" else Vector3(0.07, 0.12, 0.09), beak)
			if wide: Kit.ball(head, Vector3(0, -0.15, 0.42), Vector3(0.16, 0.04, 0.16), Kit.mat(Color("e07b1c")))
			_puff(Vector3(0, mid.y - 0.12, -r.z), Vector3(0.14, 0.12, 0.2), fur)
		"bear":
			Kit.ball(head, Vector3(0, -0.11, 0.32), Vector3(0.2, 0.15, 0.17), Kit.mat(Color("d9a679")))
			Kit.ball(head, Vector3(0, -0.05, 0.48), Vector3(0.09, 0.07, 0.06), dark)
			_puff(Vector3(0, mid.y - 0.14, -r.z), Vector3.ONE * 0.13, fur)
		"frog":
			Kit.box(head, Vector3(0, -0.12, 0.385), Vector3(0.42, 0.025, 0.05), dark)
			for m in [-1.0, 1.0]: Kit.ball(head, Vector3(0.05 * m, 0.0, 0.4), Vector3(0.015, 0.02, 0.015), dark)
		"rabbit":
			Kit.ball(head, Vector3(0, -0.05, 0.42), Vector3(0.055, 0.045, 0.05), pink)
			Kit.box(head, Vector3(0, -0.23, 0.4), Vector3(0.09, 0.1, 0.04), Kit.mat(Color.WHITE))
			_puff(Vector3(0, mid.y - 0.16, -r.z), Vector3.ONE * 0.17, wool)
		"elephant":
			for i in 5: Kit.ball(head, Vector3(0, -0.08 - i * 0.105, 0.42 + [0.0, 0.08, 0.12, 0.15, 0.24][i]), Vector3(0.135 - i * 0.014, 0.11, 0.125 - i * 0.01), fur)
			_puff(Vector3(0, mid.y - 0.1, -r.z), Vector3(0.05, 0.05, 0.2), fur)
		"pig":
			Kit.tube(head, Vector3(0, -0.09, 0.44), 0.17, 0.15, 0.18, Kit.mat(Color("ff7f9c"), 0, true)).rotation.x = PI / 2
			_puff(Vector3(0, mid.y, -r.z), Vector3(0.05, 0.09, 0.14), fur)
		"hedgehog":
			Kit.ball(head, Vector3(0, -0.1, 0.4), Vector3(0.13, 0.11, 0.22), fur)
			Kit.ball(head, Vector3(0, -0.07, 0.62), Vector3.ONE * 0.07, dark)
			Kit.ball(head, Vector3(0, 0.08, -0.1), Vector3(0.49, 0.4, 0.36), spine)
			for i in 12: # a coat of spines, head and back
				var side := (i % 4 - 1.5) * 0.55
				var up := 0.9 - (i / 4) * 0.6
				var way := Vector3(Same.sine(side), up, -Same.cosine(side) * (1.3 - up)).normalized()
				for on_head in [true, false]:
					if not on_head and i < 4: continue
					var q := Kit.tube(head if on_head else rig, (Vector3(0, 0.08, -0.1) + way * Vector3(0.5, 0.44, 0.42)) if on_head else mid + way * r * 1.1, 0.1, 0.0, 0.3, spine, 5)
					q.quaternion = Quaternion(Vector3.UP, way)
		"sheep":
			Kit.ball(head, Vector3(0, -0.1, 0.33), Vector3(0.19, 0.16, 0.18), Kit.mat(Color("6b6074")))
			Kit.ball(head, Vector3(0, -0.06, 0.49), Vector3(0.06, 0.04, 0.04), pink)
			for x in 3: Kit.ball(head, Vector3((x - 1) * 0.2, 0.36, 0.13), Vector3.ONE * 0.18, wool)
			Kit.ball(head, Vector3(0, 0.3, -0.22), Vector3(0.36, 0.28, 0.24), wool)
			for i in 7: Kit.ball(rig, mid + Vector3(Same.cosine(i * TAU / 7), -0.5, Same.sine(i * TAU / 7)) * r * 0.86, Vector3.ONE * 0.19, wool)
			_puff(Vector3(0, mid.y - 0.05, -r.z), Vector3.ONE * 0.16, wool)
		"moose":
			Kit.ball(head, Vector3(0, -0.15, 0.42), Vector3(0.22, 0.18, 0.28), Kit.mat(Color("a8744e"), 0, true))
			Kit.ball(head, Vector3(0, -0.42, 0.2), Vector3(0.07, 0.16, 0.07), fur)
			_puff(Vector3(0, mid.y - 0.08, -r.z), Vector3(0.09, 0.08, 0.13), fur)
		"turtle":
			Kit.box(head, Vector3(0, -0.14, 0.385), Vector3(0.3, 0.025, 0.05), dark)
			Kit.ball(rig, mid + Vector3(0, 0.02, -r.z * 0.62), Vector3(r.x * 1.24, r.y * 1.22, 0.12), Kit.mat(Color("e9c987"), 0, true))
			Kit.ball(rig, mid + Vector3(0, 0.02, -r.z * 0.75), Vector3(r.x * 1.1, r.y * 1.08, 0.34), shell)
			for i in 6:
				var a := Vector3(Same.cosine(i * TAU / 6) * 0.26, Same.sine(i * TAU / 6) * 0.26, -r.z * 0.75 - 0.25) if i else Vector3(0, 0, -r.z * 0.75 - 0.3)
				Kit.ball(rig, mid + a, Vector3(0.11, 0.11, 0.06), Kit.mat(Color("b98348")))
			_puff(Vector3(0, hip + 0.02, -r.z), Vector3(0.06, 0.06, 0.15), fur)
	_hat()
	Kit.weld(head, "head%d/%d" % [seat, animal], true)
	Kit.weld(rig, "body%d/%d" % [seat, animal])
	for m in [-1.0, 1.0]: # eyelids, for blinking
		lids.append(Kit.ball(head, Vector3(eye.x * m, eye.y, eye.z + 0.025), Vector3(0.1, 0.11, 0.075), dark if kind == "raccoon" else Kit.mat(FUR[animal])))
		lids[-1].visible = false
	for at_ in [Vector3(0.24, 0.2, 0.3), Vector3(-0.28, -0.12, 0.28), Vector3(0.1, -0.2, 0.42), Vector3(-0.36, 0.24, 0.12)]:
		smears.append(Kit.ball(rig, mid + at_ * r / Vector3(0.42, 0.44, 0.38), Vector3(0.13, 0.1, 0.07), Kit.mat(Color("c81e4a"))))
	smears.append(Kit.ball(rig, head.position + Vector3(0.3, 0.14, 0.28) * big, Vector3(0.13, 0.1, 0.07), Kit.mat(Color("c81e4a"))))
	for b in smears: b.visible = false
	stars.position.y = head.position.y + 0.75
	rig.add_child(stars)
	for i in 4:
		Kit.ball(stars, Vector3(Same.cosine(i * PI / 2) * 0.45, 0, Same.sine(i * PI / 2) * 0.45), Vector3.ONE * 0.09, Kit.mat(Color("ffe14d"), 1.0))
	stars.visible = false
	hold.position.y = head.position.y + 0.55
	rig.add_child(hold)
	you.position.y = top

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
	match animal:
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
		8: # fez
			Kit.tube(head, top + Vector3(0, 0.14, 0), 0.24, 0.17, 0.3, c)
			Kit.ball(head, top + Vector3(0.12, 0.26, 0.1), Vector3(0.05, 0.1, 0.05), gold)
		9: # cowboy
			Kit.ball(head, top + Vector3(0, 0.03, -0.04), Vector3(0.52, 0.05, 0.36), c)
			Kit.ball(head, top + Vector3(0, 0.16, -0.04), Vector3(0.25, 0.22, 0.22), c)
			Kit.tube(head, top + Vector3(0, 0.08, -0.04), 0.26, 0.25, 0.06, gold)
		10: # flower
			for i in 5: Kit.ball(head, top + Vector3(0.14 + Same.cosine(i * TAU / 5) * 0.12, 0.02 + Same.sine(i * TAU / 5) * 0.12, 0.14), Vector3(0.09, 0.09, 0.05), c)
			Kit.ball(head, top + Vector3(0.14, 0.02, 0.18), Vector3.ONE * 0.06, gold)
		11: # graduate
			Kit.tube(head, top + Vector3(0, 0.02, 0), 0.26, 0.24, 0.16, c)
			Kit.box(head, top + Vector3(0, 0.12, 0), Vector3(0.66, 0.04, 0.66), c).rotation.y = PI / 4
			Kit.box(head, top + Vector3(0.28, 0.02, 0.18), Vector3(0.05, 0.2, 0.05), gold)
		12: # an apple, stuck on the spines
			Kit.ball(head, top + Vector3(0, 0.2, -0.08), Vector3(0.19, 0.17, 0.19), c)
			Kit.tube(head, top + Vector3(0, 0.39, -0.08), 0.02, 0.02, 0.12, Kit.mat(Color("6b4636")))
		13: # headphones
			for i in 7: Kit.ball(head, Vector3(Same.cosine(i * PI / 6) * 0.56, 0.06 + Same.sine(i * PI / 6) * 0.6, 0.04), Vector3.ONE * 0.08, c)
			for m in [-1.0, 1.0]: Kit.ball(head, Vector3(0.5 * m, 0.06, 0), Vector3(0.09, 0.17, 0.17), c)
		14: # bobble hat
			Kit.ball(head, top - Vector3(0, 0.03, 0.02), Vector3(0.27, 0.27, 0.27), c)
			Kit.ball(head, top + Vector3(0, 0.3, -0.02), Vector3.ONE * 0.11, white)
		15: # hard hat
			Kit.ball(head, top - Vector3(0, 0.1, 0.02), Vector3(0.38, 0.3, 0.36), c)
			Kit.ball(head, top + Vector3(0, -0.06, 0.24), Vector3(0.28, 0.04, 0.2), c)
			Kit.box(head, top + Vector3(0, 0.15, 0), Vector3(0.1, 0.12, 0.5), white)
