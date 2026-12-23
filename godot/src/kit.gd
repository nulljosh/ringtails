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

# Melts the still pieces under a node into a few big ones, colours and outlines baked in. Drawing one
# thing with a thousand corners is far cheaper than drawing forty things, above all in a browser.
static func weld(p: Node3D, key: String, deep := false) -> void:
	var parts := []
	_gather(p, Transform3D(), deep, parts)
	if not meshes.has(key):
		var piles := {}
		for x in parts:
			var glows: bool = x.m.emission_enabled
			_melt(piles, x.m if glows else "solid", x, 0.0)
			if x.m.next_pass: _melt(piles, "line", x, x.m.next_pass.grow_amount)
		var made := []
		for k in piles:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = piles[k].v
			a[Mesh.ARRAY_NORMAL] = piles[k].n
			a[Mesh.ARRAY_COLOR] = piles[k].c
			a[Mesh.ARRAY_INDEX] = piles[k].i
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			made.append([mesh, k if k is Material else _inked(k == "line"), k is String and k == "line"])
		meshes[key] = made
	for x in parts: x.node.free()
	for x in meshes[key]:
		var n := _add(p, x[0], x[1], Vector3.ZERO)
		if x[2]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
static func _gather(p: Node3D, at: Transform3D, deep: bool, parts: Array) -> void:
	for c in p.get_children():
		if c is MeshInstance3D and c.mesh is PrimitiveMesh and c.material_override is StandardMaterial3D and c.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			parts.append({node = c, at = at * c.transform, m = c.material_override})
		elif deep and c.get_class() == "Node3D": _gather(c, at * c.transform, true, parts)
static func _melt(piles: Dictionary, k, x: Dictionary, grow: float) -> void:
	if not piles.has(k): piles[k] = {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), i = PackedInt32Array()}
	var pile: Dictionary = piles[k]
	var a: Array = x.node.mesh.get_mesh_arrays()
	var first: int = pile.v.size()
	var turn: Basis = x.at.basis.inverse().transposed()
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var corners: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in corners.size():
		pile.v.append(x.at * (corners[i] + normals[i] * grow))
		pile.n.append((turn * normals[i]).normalized())
		pile.c.append(x.m.albedo_color)
	for i in a[Mesh.ARRAY_INDEX]: pile.i.append(first + i)
static func _inked(line: bool) -> StandardMaterial3D:
	var k := "welded%s" % line
	if not mats.has(k):
		var m := StandardMaterial3D.new()
		if line:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.1, 0.07, 0.12)
			m.cull_mode = BaseMaterial3D.CULL_FRONT
		else:
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 0.85
		mats[k] = m
	return mats[k]

static func clear() -> void:
	mats.clear()
	meshes.clear()
