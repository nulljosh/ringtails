class_name Same
# Sums that come out the same on every phone, computer and browser, down to the last digit.
# Online, nobody sends the room: every device plays the party for itself from the same presses. The built-in sine, length
# and friends round differently from one chip to the next, and one crumb of difference grows until two screens disagree.
# These use only + - * / and square roots, one at a time, which every chip does alike. tools/same.py keeps the others out.
const QUARTER := PI / 4
static func rnd(a: float, b: float) -> float: return a + randf() * (b - a)
static func mix(a: float, b: float, k: float) -> float: return a + (b - a) * k
static func wrap(x: float, a: float, b: float) -> float:
	var w := b - a
	return x - w * floorf((x - a) / w)
static func sine(x: float) -> float:
	x -= TAU * floorf(x / TAU + 0.5)
	if x > PI / 2: x = PI - x
	elif x < -PI / 2: x = -PI - x
	var q := x * x
	return x * (1 + q * (-1 / 6.0 + q * (1 / 120.0 + q * (-1 / 5040.0 + q * (1 / 362880.0 - q / 39916800.0)))))
static func cosine(x: float) -> float: return sine(x + PI / 2)
static func angle(y: float, x: float) -> float: # atan2
	var a := absf(x)
	var b := absf(y)
	if a + b == 0: return 0.0
	var k := minf(a, b) / maxf(a, b)
	var add := 0.0
	if k > 0.4142:
		k = (k - 1) / (k + 1)
		add = QUARTER
	var q := k * k
	var r := add + k * (1 - q * (1 / 3.0 - q * (1 / 5.0 - q * (1 / 7.0 - q * (1 / 9.0 - q * (1 / 11.0 - q * (1 / 13.0 - q / 15.0)))))))
	if b > a: r = PI / 2 - r
	if x < 0: r = PI - r
	return -r if y < 0 else r
static func turn(a: float, b: float, k: float) -> float: return a + wrap(b - a, -PI, PI) * k # the short way round
static func dot(a: Vector3, b: Vector3) -> float: return a.x * b.x + a.y * b.y + a.z * b.z
static func size(v) -> float: return sqrt(v.x * v.x + v.y * v.y) if v is Vector2 else sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
static func dist(a: Vector3, b: Vector3) -> float:
	var x := a.x - b.x
	var y := a.y - b.y
	var z := a.z - b.z
	return sqrt(x * x + y * y + z * z)
static func unit(v): # length one, or nothing
	var n := size(v)
	return v / n if n > 0 else v
static func limit(v, most: float):
	var n := size(v)
	return v / n * most if n > most else v
static func toward(a: Vector3, b: Vector3, step: float) -> Vector3:
	var n := dist(a, b)
	return b if n <= step or n < 0.00001 else a + (b - a) / n * step
