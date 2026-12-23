extends RefCounted
# Who's in the shirt: one animal a seat, so you can pick yourself out by shape and not just colour.
const KINDS := ["raccoon", "skunk", "fox", "duck", "possum", "hedgehog", "frog", "rabbit"]
const FUR := [Color("8d8795"), Color("3b3546"), Color("f07c38"), Color("fff0c2"), Color("cfc9d6"), Color("8a6248"), Color("62b84f"), Color("f6ecf2")]
const PAWS := [Color("2c2533"), Color("2a2434"), Color("3f2830"), Color("ff962b"), Color("f0a9b4"), Color("5e4232"), Color("4a9a3c"), Color("e9d7e2")]
const PALE := [Color("f2e9df"), Color("ffffff"), Color("fff4e6"), Color("fff8e4"), Color("fbf7f4"), Color("f5dcb8"), Color("d9f0a8"), Color("ffc4d6")]
const DARK := Color("2c2533")
const PINK := Color("ff8fa6")

static func both(p: Node3D, at: Vector3, r: Vector3, m: Material, tilt := 0.0) -> void: # the same thing on each side
	for s in [-1.0, 1.0]:
		var b := Kit.ball(p, Vector3(at.x * s, at.y, at.z), r, m)
		b.rotation.z = tilt * s

static func eyes(h: Node3D, at := Vector3(0.17, 0.05, 0.37)) -> void:
	both(h, at, Vector3(0.085, 0.095, 0.06), Kit.mat(Color.WHITE, 0.25))
	both(h, at + Vector3(-0.015, -0.005, 0.05), Vector3(0.045, 0.055, 0.03), Kit.mat(DARK))

static func spike(p: Node3D, mid: Vector3, dir: Vector3, r: Vector3, m: Material) -> void:
	var c := Kit.tube(p, mid + dir * r, 0.1, 0.0, 0.3, m, 6)
	c.quaternion = Quaternion(Vector3.UP, dir)

# A chain of balls down the back. The last `tip` of them are in the second colour.
static func tail(r, sizes: Array, m: Material, m2: Material, tip: int, striped := false) -> void:
	var at: Node3D = r.rig
	for i in sizes.size():
		var seg := Node3D.new()
		seg.position = Vector3(0, 0.4, -0.3) if i == 0 else Vector3(0, 0.06, -0.2)
		at.add_child(seg)
		var second: bool = i % 2 == 1 if striped else i >= sizes.size() - tip
		Kit.ball(seg, Vector3(0, 0, -0.08), Vector3(sizes[i], sizes[i], maxf(0.16, sizes[i] * 0.8)), m2 if second else m)
		r.tail.append(seg)
		at = seg

static func build(r) -> void:
	var h: Node3D = r.head
	var fur := Kit.mat(FUR[r.seat], 0, true)
	var flat := Kit.mat(FUR[r.seat])
	var paws := Kit.mat(PAWS[r.seat])
	var pale := Kit.mat(PALE[r.seat])
	var dark := Kit.mat(DARK)
	var pink := Kit.mat(PINK)
	Kit.ball(h, Vector3.ZERO, Vector3(0.48, 0.4, 0.4), fur)
	for m in [-1.0, 1.0]:
		r.legs.append(r._limb(Vector3(0.18 * m, 0.34, 0), Vector3(0.14, 0.24, 0.15), paws, 0.18))
		r.arms.append(r._limb(Vector3(0.38 * m, 0.8, 0.02), Vector3(0.12, 0.24, 0.12), fur if r.seat == 3 else paws, 0.18))
	match KINDS[r.seat]:
		"raccoon":
			both(h, Vector3(0.2, 0.03, 0.27), Vector3(0.2, 0.13, 0.13), dark, -0.35)
			eyes(h)
			Kit.ball(h, Vector3(0, -0.12, 0.3), Vector3(0.2, 0.15, 0.2), pale)
			Kit.ball(h, Vector3(0, -0.06, 0.5), Vector3(0.075, 0.06, 0.06), dark)
			both(h, Vector3(0.33, 0.33, -0.02), Vector3(0.15, 0.17, 0.08), fur)
			both(h, Vector3(0.33, 0.33, 0.04), Vector3(0.09, 0.11, 0.06), pale)
			tail(r, [0.17, 0.21, 0.22, 0.2, 0.17], fur, dark, 0, true)
		"skunk": # one white stripe, nose to tail
			Kit.ball(h, Vector3(0, 0.02, 0), Vector3(0.12, 0.41, 0.42), pale)
			eyes(h, Vector3(0.2, 0.05, 0.36))
			Kit.ball(h, Vector3(0, -0.13, 0.32), Vector3(0.17, 0.12, 0.17), pale)
			Kit.ball(h, Vector3(0, -0.08, 0.49), Vector3(0.07, 0.055, 0.05), pink)
			both(h, Vector3(0.4, 0.24, -0.02), Vector3(0.12, 0.12, 0.08), fur)
			tail(r, [0.2, 0.26, 0.31, 0.3, 0.22], fur, pale, 0)
			for i in r.tail.size(): Kit.ball(r.tail[i], Vector3(0, 0.1, -0.08), Vector3(0.12, 0.2, 0.2), pale)
		"fox":
			both(h, Vector3(0.24, -0.13, 0.17), Vector3(0.23, 0.17, 0.21), pale)
			eyes(h, Vector3(0.17, 0.07, 0.36))
			Kit.ball(h, Vector3(0, -0.11, 0.42), Vector3(0.14, 0.11, 0.24), pale)
			Kit.ball(h, Vector3(0, -0.06, 0.65), Vector3(0.065, 0.055, 0.05), dark)
			for m in [-1.0, 1.0]:
				var ear := Kit.tube(h, Vector3(0.38 * m, 0.38, 0), 0.18, 0.0, 0.42, fur, 12)
				ear.rotation.z = -0.4 * m
				var inner := Kit.tube(h, Vector3(0.38 * m, 0.36, 0.09), 0.1, 0.0, 0.28, dark, 12)
				inner.rotation.z = -0.4 * m
			tail(r, [0.14, 0.2, 0.25, 0.25, 0.17], fur, pale, 2)
		"duck":
			eyes(h, Vector3(0.19, 0.08, 0.35))
			Kit.ball(h, Vector3(0, -0.06, 0.48), Vector3(0.22, 0.055, 0.22), paws)
			Kit.ball(h, Vector3(0, -0.14, 0.43), Vector3(0.17, 0.045, 0.18), Kit.mat(PAWS[3].darkened(0.2)))
			both(h, Vector3(0.33, -0.09, 0.24), Vector3(0.08, 0.06, 0.06), pink)
			tail(r, [0.17, 0.12], fur, fur, 0)
		"possum": # pointy pink nose, bare pink tail
			both(h, Vector3(0.19, 0.04, 0.29), Vector3(0.14, 0.12, 0.1), Kit.mat(Color("6e6478")))
			eyes(h)
			Kit.ball(h, Vector3(0, -0.12, 0.4), Vector3(0.15, 0.12, 0.27), pale)
			Kit.ball(h, Vector3(0, -0.09, 0.66), Vector3(0.075, 0.065, 0.06), pink)
			both(h, Vector3(0.46, 0.2, -0.02), Vector3(0.16, 0.17, 0.06), dark)
			both(h, Vector3(0.46, 0.2, 0.03), Vector3(0.1, 0.11, 0.04), pink)
			tail(r, [0.075, 0.07, 0.065, 0.06, 0.05], paws, paws, 0)
		"hedgehog":
			Kit.ball(h, Vector3(0, -0.05, 0.1), Vector3(0.39, 0.32, 0.335), pale)
			eyes(h, Vector3(0.16, 0.03, 0.37))
			Kit.ball(h, Vector3(0, -0.1, 0.42), Vector3(0.12, 0.1, 0.16), pale)
			Kit.ball(h, Vector3(0, -0.06, 0.58), Vector3(0.075, 0.065, 0.06), dark)
			for up in [-0.4, 0.1, 0.6]:
				for i in 6:
					var a := PI * (i + 0.5) / 6.0
					var dir := Vector3(cos(a), up, -sin(a) * 0.95).normalized()
					spike(h, Vector3.ZERO, dir, Vector3(0.48, 0.4, 0.4), flat)
					if up < 0.5 and i > 0 and i < 5: spike(r.rig, Vector3(0, 0.62, 0), dir, Vector3(0.42, 0.44, 0.38), flat)
		"frog": # eyes on top, and a very wide mouth
			both(h, Vector3(0.27, 0.23, 0.22), Vector3(0.17, 0.18, 0.16), fur)
			both(h, Vector3(0.275, 0.25, 0.33), Vector3(0.115, 0.12, 0.08), Kit.mat(Color.WHITE, 0.25))
			both(h, Vector3(0.265, 0.245, 0.4), Vector3(0.055, 0.065, 0.03), dark)
			Kit.ball(h, Vector3(0, -0.17, 0.1), Vector3(0.4, 0.22, 0.31), pale)
			Kit.ball(h, Vector3(0, -0.075, 0.2), Vector3(0.35, 0.025, 0.22), dark)
			both(h, Vector3(0.36, -0.02, 0.22), Vector3(0.07, 0.055, 0.06), pink)
		"rabbit":
			eyes(h)
			both(h, Vector3(0.075, -0.13, 0.37), Vector3(0.11, 0.085, 0.1), Kit.mat(Color.WHITE))
			Kit.ball(h, Vector3(0, -0.06, 0.45), Vector3(0.06, 0.045, 0.05), pink)
			Kit.box(h, Vector3(0, -0.23, 0.41), Vector3(0.1, 0.1, 0.03), Kit.mat(Color.WHITE, 0.25))
			both(h, Vector3(0.23, 0.68, -0.1), Vector3(0.115, 0.4, 0.07), fur, -0.18)
			both(h, Vector3(0.23, 0.68, -0.05), Vector3(0.06, 0.3, 0.04), pale, -0.18)
			tail(r, [0.19], fur, fur, 0)

# The same animals as small flat faces, for the score cards. `k` is the size.
static func badge(c: CanvasItem, x: float, y: float, k: float, r, sad: bool, ink: Color, cream: Color) -> void:
	var o := Vector2(x, y)
	var kind: String = KINDS[r.seat]
	for m in [-1.0, 1.0]:
		match kind:
			"fox": c.draw_colored_polygon(PackedVector2Array([o + Vector2(5 * m, -16) * k, o + Vector2(21 * m, -30) * k, o + Vector2(22 * m, -6) * k]), ink)
			"rabbit":
				c.draw_line(o + Vector2(8 * m, -14) * k, o + Vector2(12 * m, -33) * k, ink, 11 * k)
				c.draw_line(o + Vector2(8 * m, -14) * k, o + Vector2(11.5 * m, -31) * k, r.tint, 6 * k)
			"possum": c.draw_circle(o + Vector2(20 * m, -10) * k, 9 * k, ink)
			"skunk": c.draw_circle(o + Vector2(18 * m, -12) * k, 6 * k, ink)
			"raccoon": c.draw_circle(o + Vector2(15 * m, -14) * k, 8 * k, ink)
			"frog": c.draw_circle(o + Vector2(11 * m, -16) * k, 10 * k, ink)
	if kind == "hedgehog":
		for i in 9:
			var a := PI + PI * i / 8.0
			c.draw_colored_polygon(PackedVector2Array([o + Vector2.from_angle(a - 0.2) * 20 * k, o + Vector2.from_angle(a) * 30 * k, o + Vector2.from_angle(a + 0.2) * 20 * k]), ink)
	c.draw_circle(o, 22 * k, ink)
	c.draw_circle(o, 19.5 * k, r.tint)
	if kind == "skunk": c.draw_line(o + Vector2(0, -18) * k, o + Vector2(0, 4) * k, cream, 7 * k)
	var ey := -12.0 if kind == "frog" else -1.0
	for m in [-1.0, 1.0]:
		var e := o + Vector2(8 * m, ey) * k
		c.draw_circle(e, 7.5 * k, ink)
		if sad:
			for q in [-1.0, 1.0]: c.draw_line(e + Vector2(-3, -3 * q) * k, e + Vector2(3, 3 * q) * k, cream, 2 * k)
		else: c.draw_circle(e, 3.4 * k, cream)
	match kind:
		"duck": c.draw_rect(Rect2(o + Vector2(-9, 6) * k, Vector2(18, 7) * k), Color("ffd070"))
		"frog": c.draw_line(o + Vector2(-11, 7) * k, o + Vector2(11, 7) * k, ink, 3 * k)
		_: c.draw_circle(o + Vector2(0, 9) * k, 4 * k, ink)
