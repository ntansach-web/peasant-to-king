class_name WorldArt
## Procedural scenery for map and battlefield: buildings, trees, lighting.

const ROOF_COLORS := [Color(0.88, 0.35, 0.28), Color(0.95, 0.55, 0.25), Color(0.35, 0.55, 0.85), Color(0.55, 0.40, 0.75)]


static func add_environment(parent: Node3D, sky := Color(0.55, 0.78, 0.95)) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = false
	parent.add_child(sun)


static func ground(parent: Node3D, size: Vector2, color: Color) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = Palette.mat(color)
	parent.add_child(mi)
	return mi


static func house(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator, s := 1.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rng.randf_range(-0.4, 0.4)
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	var w := rng.randf_range(1.6, 2.2)
	var d := rng.randf_range(1.4, 1.9)
	Palette.part(n, Palette.box(Vector3(w, 1.3, d)), Palette.WALL, Vector3(0, 0.65, 0))
	var roof_col: Color = ROOF_COLORS[rng.randi() % ROOF_COLORS.size()]
	Palette.part(n, Palette.prism(Vector3(w + 0.3, 1.0, d + 0.3)), roof_col, Vector3(0, 1.8, 0))
	Palette.part(n, Palette.box(Vector3(0.45, 0.75, 0.05)), Palette.WOOD, Vector3(0, 0.38, -d / 2 - 0.01))
	Palette.part(n, Palette.box(Vector3(0.35, 0.35, 0.05)), Color(0.55, 0.8, 1.0), Vector3(w * 0.28, 0.85, -d / 2 - 0.01))


static func town(parent: Node3D, pos: Vector3, seed_val: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Palette.part(n, Palette.cyl(4.6, 4.8, 0.1, 24), Palette.DIRT, Vector3(0, 0.03, 0))
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(2.4, 3.4)
		house(n, Vector3(cos(a) * r, 0, sin(a) * r), rng)
	# central tower with banner
	Palette.part(n, Palette.cyl(0.8, 0.9, 3.2), Palette.STONE, Vector3(0, 1.6, 0))
	Palette.part(n, Palette.cyl(0.0, 1.1, 1.3), Color(0.35, 0.55, 0.85), Vector3(0, 3.85, 0))
	Palette.part(n, Palette.cyl(0.04, 0.04, 1.4), Palette.WOOD, Vector3(0, 5.0, 0))
	Palette.part(n, Palette.box(Vector3(0.9, 0.5, 0.04)), Palette.GOLD, Vector3(0.45, 5.4, 0))
	return n


static func village(parent: Node3D, pos: Vector3, seed_val: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		house(n, Vector3(cos(a) * 1.8, 0, sin(a) * 1.8), rng, 0.8)
	# crop fields
	for i in 3:
		var fp := Vector3(rng.randf_range(-4, 4), 0.02, rng.randf_range(2.5, 4.5))
		Palette.part(n, Palette.box(Vector3(2.2, 0.05, 1.6)), [Palette.STRAW, Color(0.6, 0.8, 0.3), Color(0.85, 0.65, 0.35)][i], fp)
	return n


static func castle(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	var half := 3.2
	for side in 4:
		var horizontal := side % 2 == 0
		var off := half if side < 2 else -half
		var p := Vector3(0, 1.1, off) if horizontal else Vector3(off, 1.1, 0)
		var sz := Vector3(half * 2, 2.2, 0.6) if horizontal else Vector3(0.6, 2.2, half * 2)
		Palette.part(n, Palette.box(sz), Palette.STONE, p)
	for cx in [-half, half]:
		for cz in [-half, half]:
			Palette.part(n, Palette.cyl(0.9, 1.0, 3.4), Palette.STONE.darkened(0.1), Vector3(cx, 1.7, cz))
			Palette.part(n, Palette.cyl(0.0, 1.15, 1.4), Color(0.85, 0.25, 0.25), Vector3(cx, 4.1, cz))
	Palette.part(n, Palette.box(Vector3(2.6, 4.2, 2.6)), Palette.STONE.lightened(0.1), Vector3(0, 2.1, 0))
	Palette.part(n, Palette.prism(Vector3(3.0, 1.4, 3.0)), Color(0.85, 0.25, 0.25), Vector3(0, 4.9, 0))
	Palette.part(n, Palette.box(Vector3(1.2, 1.5, 0.1)), Palette.WOOD, Vector3(0, 0.75, half + 0.31))
	Palette.part(n, Palette.cyl(0.05, 0.05, 2.0), Palette.WOOD, Vector3(0, 6.4, 0))
	Palette.part(n, Palette.box(Vector3(1.2, 0.7, 0.04)), Color(0.85, 0.25, 0.25), Vector3(0.6, 7.0, 0))
	return n


static func hideout(parent: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	Palette.part(n, Palette.cyl(0.0, 1.4, 1.8, 6), Color(0.45, 0.33, 0.22), Vector3(0, 0.9, 0))
	Palette.part(n, Palette.cyl(0.0, 1.1, 1.5, 6), Color(0.5, 0.25, 0.2), Vector3(2.2, 0.75, 0.8))
	Palette.part(n, Palette.cyl(0.5, 0.6, 0.2), Color(0.3, 0.3, 0.3), Vector3(1.0, 0.1, -1.6))
	Palette.part(n, Palette.sphere(0.3), Color(1.0, 0.55, 0.15), Vector3(1.0, 0.35, -1.6), Vector3.ONE, Vector3.ZERO, true)


## Scatters round, bushy cartoon trees: a trunk plus a cloud of 3 leafy
## balls, all in two MultiMeshes (two draw calls for the whole forest).
static func forest(parent: Node3D, points: Array) -> void:
	var trunk := MultiMesh.new()
	trunk.transform_format = MultiMesh.TRANSFORM_3D
	trunk.mesh = Palette.cyl(0.16, 0.24, 1.0, 6)
	trunk.instance_count = points.size()
	var crown := MultiMesh.new()
	crown.transform_format = MultiMesh.TRANSFORM_3D
	crown.use_colors = true
	crown.mesh = Palette.sphere(0.8)
	crown.instance_count = points.size() * 3
	var blobs := [Vector3(0, 1.75, 0), Vector3(-0.5, 1.35, 0.2), Vector3(0.5, 1.4, -0.15)]
	var blob_scale := [1.0, 0.72, 0.68]
	for i in points.size():
		var p: Vector3 = points[i]
		var s: float = 0.85 + fmod(absf(p.x * 13.7 + p.z * 7.3), 0.6)
		var rot := fmod(absf(p.x * 1.3 + p.z * 2.1), TAU)
		trunk.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p + Vector3(0, 0.5 * s, 0)))
		var g := 0.5 + fmod(absf(p.x * 3.1 + p.z * 5.7), 0.2)
		for k in 3:
			var off: Vector3 = Basis(Vector3.UP, rot) * blobs[k] * s
			var bs: float = blob_scale[k] * s
			crown.set_instance_transform(i * 3 + k, Transform3D(Basis().scaled(Vector3(bs, bs * 0.9, bs)), p + off))
			crown.set_instance_color(i * 3 + k, Color(0.30 + k * 0.03, g + k * 0.05, 0.22))
	var ti := MultiMeshInstance3D.new()
	ti.multimesh = trunk
	ti.material_override = Palette.mat(Palette.WOOD)
	parent.add_child(ti)
	var ci := MultiMeshInstance3D.new()
	ci.multimesh = crown
	ci.material_override = _vc_mat()
	parent.add_child(ci)


static func _vc_mat() -> StandardMaterial3D:
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	cm.roughness = 1.0
	return cm


static func _scatter(parent: Node3D, mesh: Mesh, items: Array, mat: Material) -> void:
	# items: [[Transform3D, Color], ...]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A bright painterly meadow for battles: colour patches, dirt paths,
## grass tufts, flowers, bushes, rocks and a ring of round trees.
static func meadow(parent: Node3D, half: Vector2, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var area := half.x * half.y
	var flat := Palette.cyl(1.0, 1.0, 0.01, 12)
	var patches: Array = []
	for i in int(area / 25.0):
		var p := Vector3(rng.randf_range(-half.x - 6, half.x + 6), 0.005 + i * 0.0001, rng.randf_range(-half.y - 6, half.y + 6))
		var c := Palette.GRASS_DARK if rng.randf() < 0.5 else Color(0.56, 0.82, 0.40)
		patches.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(1.5, 4.0), 1, rng.randf_range(1.0, 2.5))), p), c])
	# winding dirt path across the field
	var x := rng.randf_range(-half.x * 0.5, half.x * 0.5)
	var z := -half.y - 4.0
	while z < half.y + 4.0:
		x += rng.randf_range(-0.9, 0.9)
		patches.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(1.6, 2.4), 1, rng.randf_range(1.2, 1.8))), Vector3(x, 0.012, z)), Color(0.80, 0.66, 0.45)])
		z += 0.9
	_scatter(parent, flat, patches, _vc_mat())
	var tuft := Palette.cyl(0.0, 0.11, 0.22, 5)
	var tufts: Array = []
	for i in int(area * 1.2):
		var p := Vector3(rng.randf_range(-half.x - 4, half.x + 4), 0.14, rng.randf_range(-half.y - 4, half.y + 4))
		var g := rng.randf_range(0.66, 0.85)
		var ts := rng.randf_range(0.7, 1.3)
		tufts.append([Transform3D(Basis().scaled(Vector3(ts * 1.4, ts, ts * 1.4)), p - Vector3(0, 0.04, 0)), Color(0.42, g, 0.30)])
	_scatter(parent, tuft, tufts, _vc_mat())
	var flowers: Array = []
	for i in int(area * 0.15):
		var p := Vector3(rng.randf_range(-half.x, half.x), 0.1, rng.randf_range(-half.y, half.y))
		var c: Color = [Color(1, 0.9, 0.3), Color(1, 0.6, 0.8), Color.WHITE, Color(0.7, 0.75, 1.0)][i % 4]
		flowers.append([Transform3D(Basis(), p), c])
	_scatter(parent, Palette.sphere(0.09), flowers, _vc_mat())
	var bushes: Array = []
	for i in int(area / 30.0):
		var c := Vector3(rng.randf_range(-half.x, half.x), 0, rng.randf_range(-half.y * 0.8, half.y * 0.8))
		for k in 3:
			var s := rng.randf_range(0.35, 0.6)
			bushes.append([Transform3D(Basis().scaled(Vector3(s, s * 0.8, s)), c + Vector3(rng.randf_range(-0.4, 0.4), s * 0.5, rng.randf_range(-0.4, 0.4))), Color(0.45, rng.randf_range(0.7, 0.82), 0.3)])
	for i in int(area / 60.0):
		var c := Vector3(rng.randf_range(-half.x, half.x), 0.15, rng.randf_range(-half.y, half.y))
		bushes.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.5, 0.9), 0.45, rng.randf_range(0.4, 0.7))), c), Color(0.66, 0.66, 0.68)])
	_scatter(parent, Palette.sphere(0.8), bushes, _vc_mat())
	var trees: Array = []
	var n := int((half.x + half.y) * 2.2)
	for i in n:
		var p := Vector3.ZERO
		match i % 4:
			0: p = Vector3(rng.randf_range(-half.x - 14, half.x + 14), 0, -half.y - rng.randf_range(3, 14))
			1: p = Vector3(rng.randf_range(-half.x - 14, half.x + 14), 0, half.y + rng.randf_range(5, 16))
			2: p = Vector3(-half.x - rng.randf_range(3, 12), 0, rng.randf_range(-half.y - 10, half.y + 10))
			3: p = Vector3(half.x + rng.randf_range(3, 12), 0, rng.randf_range(-half.y - 10, half.y + 10))
		trees.append(p)
	# a few lone trees inside the field for character
	for i in int(area / 150.0):
		trees.append(Vector3(rng.randf_range(-half.x * 0.9, half.x * 0.9), 0, rng.randf_range(-half.y * 0.5, half.y * 0.5)))
	forest(parent, trees)


static func mountain(parent: Node3D, pos: Vector3, h: float) -> void:
	Palette.part(parent, Palette.cyl(0.0, h * 0.8, h, 7), Color(0.55, 0.55, 0.6), pos + Vector3(0, h / 2, 0))
	Palette.part(parent, Palette.cyl(0.0, h * 0.25, h * 0.31, 7), Color(0.97, 0.97, 1.0), pos + Vector3(0, h * 0.85, 0))


static func road(parent: Node3D, a: Vector2, b: Vector2) -> void:
	var mid := (a + b) / 2.0
	var len := a.distance_to(b)
	var mi := Palette.part(parent, Palette.box(Vector3(1.4, 0.04, 1.0)), Palette.DIRT, Vector3(mid.x, 0.02, mid.y))
	mi.scale = Vector3(1, 1, len)
	mi.rotation.y = atan2(b.x - a.x, b.y - a.y)


static func label(parent: Node3D, text: String, pos: Vector3, size := 72, color := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.font_size = size
	l.pixel_size = 0.01
	l.outline_size = 18
	l.modulate = color
	l.outline_modulate = Color(0.15, 0.1, 0.1)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	parent.add_child(l)
	return l
