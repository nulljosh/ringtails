class_name Kit
# Shared meshes and materials, so a room full of raccoons stays cheap to draw.
static var mats := {}
static var meshes := {}

static func mat(c: Color, glow := 0.0, outline := false) -> StandardMaterial3D:
	var k := "%s/%s/%s" % [c.to_html(), glow, outline]
	if mats.has(k): return mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	if outline:
		var o := StandardMaterial3D.new()
		o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		o.albedo_color = Color(0.1, 0.07, 0.12)
		o.cull_mode = BaseMaterial3D.CULL_FRONT
		o.grow = true
		o.grow_amount = 0.035
		m.next_pass = o
	mats[k] = m
	return m

static func _add(parent: Node3D, mesh: Mesh, m: Material, at: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.position = at
	parent.add_child(n)
	return n

static func ball(p: Node3D, at: Vector3, r: Vector3, m: Material) -> MeshInstance3D:
	if not meshes.has("ball"):
		var s := SphereMesh.new()
		s.radial_segments = 20
		s.rings = 10
		s.radius = 1.0
		s.height = 2.0
		meshes["ball"] = s
	var n := _add(p, meshes["ball"], m, at)
	n.scale = r
	return n

static func box(p: Node3D, at: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var k := "box%s" % size
	if not meshes.has(k):
		var b := BoxMesh.new()
		b.size = size
		meshes[k] = b
	return _add(p, meshes[k], m, at)

static func tube(p: Node3D, at: Vector3, bottom: float, top: float, h: float, m: Material, sides := 24) -> MeshInstance3D:
	var k := "tube%s/%s/%s/%s" % [bottom, top, h, sides]
	if not meshes.has(k):
		var c := CylinderMesh.new()
		c.bottom_radius = bottom
		c.top_radius = top
		c.height = h
		c.radial_segments = sides
		c.rings = 1
		meshes[k] = c
	return _add(p, meshes[k], m, at)

static func ring(p: Node3D, at: Vector3, inner: float, outer: float, m: Material) -> MeshInstance3D:
	var k := "ring%s/%s" % [inner, outer]
	if not meshes.has(k):
		var t := TorusMesh.new()
		t.inner_radius = inner
		t.outer_radius = outer
		meshes[k] = t
	return _add(p, meshes[k], m, at)

static func clear() -> void:
	mats.clear()
	meshes.clear()
