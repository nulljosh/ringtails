class_name Faces extends Control
# Each animal's little head, for the cards and the scores.
const INK := Color("1a1122")
const CREAM := Color("fff6e6")
var on: CanvasItem = self # what gets drawn onto
func face(x: float, y: float, k: float, r, sad := false) -> void: # a little head: their own shape, with a ring in their colour
	var at := Vector2(x, y)
	var fur: Color = Critter.FUR[r.animal]
	var eye := Vector2(8, -2)
	for m in [-1, 1]:
		match r.kind:
			"raccoon", "bear":
				on.draw_circle(at + Vector2(15 * m, -14) * k, 8.5 * k, INK)
				on.draw_circle(at + Vector2(15 * m, -14) * k, 5.5 * k, fur)
			"cat", "fox":
				for h in 2: on.draw_colored_polygon(PackedVector2Array([at + Vector2((22 - h * 3) * m, -4) * k, at + Vector2((19 - h) * m, -27 + h * 6) * k, at + Vector2((4 + h * 3) * m, -16) * k]), fur if h else INK)
			"rabbit":
				on.draw_line(at + Vector2(8 * m, -12) * k, at + Vector2(11 * m, -33) * k, INK, 12 * k)
				on.draw_line(at + Vector2(8 * m, -12) * k, at + Vector2(11 * m, -31) * k, fur, 7 * k)
			"frog":
				eye = Vector2(11, -15)
				on.draw_circle(at + Vector2(11 * m, -15) * k, 9.5 * k, INK)
				on.draw_circle(at + Vector2(11 * m, -15) * k, 7.5 * k, fur)
			"elephant":
				on.draw_circle(at + Vector2(18 * m, -5) * k, 13 * k, INK)
				on.draw_circle(at + Vector2(18 * m, -5) * k, 10.5 * k, fur)
			"pig", "owl":
				for h in 2: on.draw_colored_polygon(PackedVector2Array([at + Vector2((21 - h * 3) * m, -7) * k, at + Vector2((20 - h * 2) * m, -25 + h * 5) * k, at + Vector2((6 + h * 2) * m, -17) * k]), fur if h else INK)
			"crocodile":
				eye = Vector2(9, -13)
				on.draw_circle(at + Vector2(9 * m, -15) * k, 9 * k, INK)
				on.draw_circle(at + Vector2(9 * m, -15) * k, 7 * k, fur)
			"hedgehog":
				for q in 4:
					var way := Vector2(0, -1).rotated((0.25 + q * 0.42) * m)
					on.draw_colored_polygon(PackedVector2Array([at + (way * 18 + way.orthogonal() * 6) * k, at + way * 31 * k, at + (way * 18 - way.orthogonal() * 6) * k]), Color("6b4636"))
			"sheep":
				for q in [Vector2(6, -21), Vector2(17, -14)]:
					on.draw_circle(at + q * Vector2(m, 1) * k, 9.5 * k, INK)
					on.draw_circle(at + q * Vector2(m, 1) * k, 7.5 * k, CREAM)
			"moose":
				for h in 2:
					var c := CREAM if h else INK
					on.draw_line(at + Vector2(10 * m, -14) * k, at + Vector2(25 * m, -24) * k, c, (9 - h * 4) * k)
					for q in [Vector2(17, -31), Vector2(28, -33)]: on.draw_line(at + Vector2(20 * m, -20) * k, at + q * Vector2(m, 1) * k, c, (7 - h * 4) * k)
	on.draw_circle(at, 22 * k, INK)
	on.draw_circle(at, 20 * k, r.tint)
	on.draw_circle(at, 16.5 * k, fur)
	if r.kind in ["penguin", "owl"]: for m in [-1, 1]: on.draw_circle(at + Vector2(6 * m, 0) * k, 8.5 * k, CREAM)
	for m in [-1, 1]:
		var e := at + Vector2(eye.x * m, eye.y) * k
		if r.kind == "raccoon": on.draw_circle(e, 7 * k, INK)
		if sad:
			for q in [-1, 1]: on.draw_line(e + Vector2(-3, 3 * q) * k, e + Vector2(3, -3 * q) * k, CREAM if r.kind == "raccoon" else INK, 2 * k)
		else:
			on.draw_circle(e, 4 * k, CREAM)
			on.draw_circle(e, 2.2 * k, INK)
	match r.kind:
		"duck", "penguin", "owl": on.draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 5) * k, at + Vector2(8, 5) * k, at + Vector2(0, 13) * k]), Color("ff9d2e"))
		"frog": on.draw_line(at + Vector2(-8, 7) * k, at + Vector2(8, 7) * k, INK, 2.2 * k)
		"turtle": on.draw_line(at + Vector2(-6, 8) * k, at + Vector2(6, 8) * k, INK, 2.2 * k)
		"elephant":
			on.draw_line(at + Vector2(0, 2) * k, at + Vector2(0, 20) * k, INK, 10 * k)
			on.draw_line(at + Vector2(0, 2) * k, at + Vector2(0, 19) * k, fur.lightened(0.15), 6.5 * k)
		"pig", "moose", "crocodile":
			var c := Color("ff7f9c") if r.kind == "pig" else fur.lightened(0.25)
			for m in [-1, 1]: on.draw_circle(at + Vector2(4 * m, 8) * k, 6.5 * k, c)
			for m in [-1, 1]: on.draw_circle(at + Vector2(3.5 * m, 8) * k, 1.7 * k, INK)
		_: on.draw_circle(at + Vector2(0, 7) * k, 3.4 * k, Color("ff9db4") if r.kind in ["rabbit", "cat", "sheep"] else INK)
