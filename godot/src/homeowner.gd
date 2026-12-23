class_name Homeowner extends Node3D
# The person whose house it is. Big, sleepy, has a flashlight.
var lids: Array = []
var beam: MeshInstance3D
var arm := Node3D.new()
var cap := Node3D.new()
var clock := 0.0
var awake := false

func _init() -> void:
	var robe := Kit.mat(Color("8c3550"), 0, true)
	var skin := Kit.mat(Color("d99c78"), 0, true)
	var night := Kit.mat(Color("8fb3e8"), 0, true)
	var dark := Kit.mat(Color("241a22"))
	Kit.tube(self, Vector3(0, 1.5, 0), 1.15, 0.65, 3.0, robe)
	Kit.box(self, Vector3(0, 1.4, 0.88), Vector3(0.12, 2.4, 0.1), Kit.mat(Color("f0d9b8"))).rotation.x = -0.16
	Kit.ball(self, Vector3(0, 3.6, 0), Vector3(0.75, 0.8, 0.7), skin)
	Kit.ball(self, Vector3(0, 3.5, 0.72), Vector3(0.16, 0.14, 0.16), skin)
	Kit.box(self, Vector3(0, 3.22, 0.62), Vector3(0.5, 0.1, 0.12), Kit.mat(Color("6d5648")))
	for m in [-1.0, 1.0]:
		Kit.ball(self, Vector3(0.27 * m, 3.72, 0.58), Vector3(0.17, 0.19, 0.12), Kit.mat(Color.WHITE, 0.3))
		Kit.ball(self, Vector3(0.25 * m, 3.71, 0.69), Vector3(0.07, 0.08, 0.04), dark)
		lids.append(Kit.ball(self, Vector3(0.27 * m, 3.72, 0.6), Vector3(0.19, 0.21, 0.13), skin))
	cap.position = Vector3(0, 4.1, 0)
	add_child(cap)
	Kit.tube(cap, Vector3(0, 0.05, 0), 0.78, 0.72, 0.25, Kit.mat(Color("f4f1ff")))
	Kit.tube(cap, Vector3(0.12, 0.7, 0), 0.7, 0.06, 1.2, night).rotation.z = -0.3
	Kit.ball(cap, Vector3(0.36, 1.32, 0), Vector3.ONE * 0.2, Kit.mat(Color("f4f1ff")))
	arm.position = Vector3(0.7, 2.4, 0.2)
	add_child(arm)
	Kit.tube(arm, Vector3(0, 0, 0.5), 0.22, 0.26, 1.1, robe).rotation.x = PI / 2
	Kit.tube(arm, Vector3(0, 0, 1.3), 0.13, 0.22, 0.6, Kit.mat(Color("ffcc33"))).rotation.x = PI / 2
	beam = Kit.tube(arm, Vector3(0, 0, 9.5), 3.6, 0.15, 16.0, Kit.mat(Color(1, 0.93, 0.55, 0.2)))
	beam.rotation.x = -PI / 2
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake(false)

func wake(on: bool) -> void:
	awake = on
	for l in lids: l.visible = not on
	beam.visible = on

func tick(dt: float) -> void:
	clock += dt
	cap.rotation.z = sin(clock * 2) * 0.08
	arm.rotation.x = 0.12 if awake else 0.8
	arm.rotation.y = sin(clock * 5) * 0.25 if awake else 0.0
	position.y = absf(sin(clock * 9)) * 0.12 if awake else 0.0
