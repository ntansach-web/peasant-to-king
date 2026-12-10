class_name WorldArt
## Procedural scenery for map and battlefield: buildings, trees, lighting.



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


# ------------------------------------------------------------------ map locations
# Styled after docs/concept/map_icons_v1.png: each place sits on its own little
# grassy island. All solid parts are baked into ONE vertex-coloured mesh per
# place (cached across scenes), so the whole map stays a handful of draw calls.
# Only glowing bits (fires, torches) and the windmill sails stay separate.

const THATCH := Color(0.98, 0.80, 0.32)
const THATCH_DARK := Color(0.86, 0.64, 0.24)
const BEAM := Color(0.47, 0.29, 0.16)
const WINDOW := Color(1.0, 0.86, 0.42)
const LEAF := Color(0.42, 0.66, 0.26)
const BANNER_RED := Color(0.78, 0.18, 0.18)
const ISLAND_GRASS := Color(0.55, 0.78, 0.34)
const ISLAND_EDGE := Color(0.80, 0.62, 0.38)

static var _bake_cache := {}


## Returns the place's root node. `build` fills a Node3D with solid parts.
static func _place(parent: Node3D, pos: Vector3, key: String, build: Callable) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	if not _bake_cache.has(key):
		var solid := Node3D.new()
		build.call(solid)
		_bake_cache[key] = ChibiFactory._merge(solid, [])
		solid.free()
	var mi := MeshInstance3D.new()
	mi.mesh = _bake_cache[key]
	mi.material_override = ChibiFactory.crowd_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n


static func _p(s: Node3D, mesh: Mesh, c: Color, pos: Vector3, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	return Palette.part(s, mesh, c, pos, scl, rot)


static func _island(s: Node3D, r: float, rng: RandomNumberGenerator, top := ISLAND_GRASS) -> void:
	var blobs: Array = [[Vector2.ZERO, r]]
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf_range(-0.3, 0.3)
		blobs.append([Vector2(cos(a), sin(a)) * r * 0.42, r * snappedf(rng.randf_range(0.56, 0.66), 0.02)])
	for b in blobs:
		var c: Vector2 = b[0]
		var br: float = b[1]
		_p(s, Palette.cyl(br * 1.03, br * 1.1, 0.3, 18), ISLAND_EDGE, Vector3(c.x, -0.1, c.y))
		_p(s, Palette.cyl(br, br, 0.04, 18), top, Vector3(c.x, 0.07, c.y))


static func _tree(s: Node3D, pos: Vector3, sc := 1.0) -> void:
	_p(s, Palette.cyl(0.14, 0.2, 1.0, 6), Palette.WOOD, pos + Vector3(0, 0.5, 0) * sc, Vector3.ONE * sc)
	var blobs := [Vector3(0, 1.55, 0), Vector3(-0.45, 1.2, 0.15), Vector3(0.45, 1.25, -0.1), Vector3(0.05, 1.15, 0.4)]
	for i in blobs.size():
		var bs: float = [0.75, 0.55, 0.55, 0.5][i] * sc
		_p(s, Palette.ball(1.0), LEAF.lightened(0.04 * i), pos + blobs[i] * sc, Vector3(bs, bs * 0.9, bs))


static func _bush(s: Node3D, pos: Vector3, sc := 0.45) -> void:
	_p(s, Palette.ball(1.0), LEAF.lightened(0.08), pos + Vector3(0, sc * 0.5, 0), Vector3(sc, sc * 0.8, sc))
	_p(s, Palette.ball(1.0), LEAF, pos + Vector3(sc * 0.7, sc * 0.4, 0.1), Vector3(sc, sc * 0.75, sc) * 0.75)


static func _rock(s: Node3D, pos: Vector3, sc := 0.4) -> void:
	_p(s, Palette.ball(1.0), Color(0.66, 0.66, 0.68), pos + Vector3(0, sc * 0.3, 0), Vector3(sc * 1.2, sc * 0.75, sc))


static func _barrel(s: Node3D, pos: Vector3) -> void:
	_p(s, Palette.cyl(0.24, 0.24, 0.55, 10), Color(0.62, 0.40, 0.22), pos + Vector3(0, 0.28, 0))
	for y in [0.1, 0.46]:
		_p(s, Palette.cyl(0.255, 0.255, 0.05, 10), Color(0.35, 0.30, 0.28), pos + Vector3(0, y, 0))


static func _flag(s: Node3D, top: Vector3, h := 1.2, c := BANNER_RED) -> void:
	_p(s, Palette.cyl(0.04, 0.05, h, 6), Palette.WOOD, top + Vector3(0, h / 2, 0))
	_p(s, Palette.ball(1.0), Palette.WOOD, top + Vector3(0, h + 0.04, 0), Vector3.ONE * 0.08)
	_p(s, Palette.box(Vector3(0.55, 0.38, 0.04)), c, top + Vector3(0.3, h - 0.22, 0), Vector3.ONE, Vector3(0, -12, 4))
	_p(s, Palette.box(Vector3(0.35, 0.26, 0.04)), c, top + Vector3(0.72, h - 0.24, 0.07), Vector3.ONE, Vector3(0, 18, -6))


## Timber-framed cottage with a thatched roof, door and glowing windows facing +Z
## (towards the map camera). ridge_x turns the roof sideways for variety.
static func _cottage(s: Node3D, pos: Vector3, w: float, d: float, h: float, ridge_x := false) -> float:
	var n := Node3D.new()
	n.position = pos
	s.add_child(n)
	_p(n, Palette.box(Vector3(w + 0.14, 0.28, d + 0.14)), Palette.STONE, Vector3(0, 0.14, 0))
	_p(n, Palette.box(Vector3(w, h, d)), Palette.WALL, Vector3(0, 0.28 + h / 2, 0))
	for x in [-w / 2, w / 2]:
		for z in [-d / 2, d / 2]:
			_p(n, Palette.box(Vector3(0.12, h, 0.12)), BEAM, Vector3(x, 0.28 + h / 2, z))
	_p(n, Palette.box(Vector3(w, 0.1, 0.08)), BEAM, Vector3(0, 0.28 + h * 0.55, d / 2 + 0.01))
	_p(n, Palette.box(Vector3(0.08, h * 0.62, 0.05)), BEAM, Vector3(-w * 0.3, 0.28 + h * 0.28, d / 2 + 0.03), Vector3.ONE, Vector3(0, 0, 32))
	_p(n, Palette.box(Vector3(0.42, 0.72, 0.06)), Palette.WOOD.darkened(0.15), Vector3(w * 0.18, 0.64, d / 2 + 0.03))
	_p(n, Palette.box(Vector3(0.3, 0.3, 0.06)), WINDOW, Vector3(-w * 0.26, 0.28 + h * 0.76, d / 2 + 0.03))
	_p(n, Palette.box(Vector3(0.06, 0.34, 0.07)), BEAM, Vector3(-w * 0.26, 0.28 + h * 0.76, d / 2 + 0.04))
	var rh := h * 0.7 + 0.5
	var ry := 0.28 + h + rh / 2 - 0.06
	if ridge_x:
		_p(n, Palette.prism(Vector3(d + 0.5, rh, w + 0.4)), THATCH_DARK, Vector3(0, ry - 0.06, 0), Vector3.ONE, Vector3(0, 90, 0))
		_p(n, Palette.prism(Vector3(d + 0.36, rh, w + 0.52)), THATCH, Vector3(0, ry, 0), Vector3.ONE, Vector3(0, 90, 0))
	else:
		_p(n, Palette.prism(Vector3(w + 0.5, rh, d + 0.4)), THATCH_DARK, Vector3(0, ry - 0.06, 0))
		_p(n, Palette.prism(Vector3(w + 0.36, rh, d + 0.52)), THATCH, Vector3(0, ry, 0))
		_p(n, Palette.box(Vector3(0.24, 0.24, 0.06)), WINDOW, Vector3(0, ry - 0.05, d / 2 + 0.27))
	return 0.28 + h + rh   # roof top height


static func town(parent: Node3D, pos: Vector3, seed_val: int) -> Node3D:
	return _place(parent, pos, "town%d" % seed_val, func(s: Node3D) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val
		_island(s, 5.4, rng, Color(0.60, 0.78, 0.36))
		# sandy plaza + cobblestones leading to the camera side
		_p(s, Palette.cyl(2.6, 2.6, 0.03, 18), Palette.DIRT.lightened(0.1), Vector3(0.2, 0.1, 1.4), Vector3(1.2, 1, 1))
		for i in 26:
			var cp := Vector3(rng.randf_range(-2.2, 2.6), 0.12, rng.randf_range(0.4, 4.6))
			_p(s, Palette.cyl(0.22, 0.24, 0.05, 6), Color(0.74, 0.72, 0.70).darkened(rng.randf() * 0.12), cp, Vector3(rng.randf_range(0.8, 1.3), 1, 1))
		# great hall with a sword banner
		var top := _cottage(s, Vector3(0, 0, -1.2), 2.4, 2.2, 2.4)
		_p(s, Palette.box(Vector3(0.72, 1.0, 0.05)), BANNER_RED, Vector3(-0.55, 1.75, -0.04))
		_p(s, Palette.box(Vector3(0.78, 0.08, 0.07)), BEAM, Vector3(-0.55, 2.28, -0.03))
		for r in [-40, 40]:
			_p(s, Palette.box(Vector3(0.06, 0.62, 0.03)), Palette.STEEL, Vector3(-0.55, 1.78, -0.01), Vector3.ONE, Vector3(0, 0, r))
		_flag(s, Vector3(0, top - 0.1, -1.2))
		# side cottages
		var t2 := _cottage(s, Vector3(-2.7, 0, -0.3), 2.0, 1.7, 1.4, true)
		_p(s, Palette.box(Vector3(0.4, 1.0, 0.4)), Palette.STONE.darkened(0.15), Vector3(-3.2, t2 - 0.1, -0.6))
		for k in 3:
			_p(s, Palette.ball(1.0), Color(0.93, 0.93, 0.93), Vector3(-3.2 + k * 0.12, t2 + 0.55 + k * 0.4, -0.6 - k * 0.05), Vector3.ONE * (0.22 + k * 0.07))
		_cottage(s, Vector3(2.6, 0, -0.7), 1.8, 1.6, 1.3, true)
		var t4 := _cottage(s, Vector3(3.0, 0, 1.7), 1.4, 1.3, 1.0)
		_p(s, Palette.cyl(0.07, 0.07, 0.7, 6), Palette.WOOD.darkened(0.2), Vector3(3.4, t4 - 0.3, 1.5))
		# market stall with a striped awning and produce crates
		var st := Vector3(-1.9, 0, 2.0)
		for x in [-0.7, 0.7]:
			for z in [-0.35, 0.35]:
				_p(s, Palette.box(Vector3(0.08, 1.3, 0.08)), BEAM, st + Vector3(x, 0.7, z))
		_p(s, Palette.box(Vector3(1.5, 0.45, 0.7)), Palette.WOOD, st + Vector3(0, 0.35, 0.1))
		for k in 6:
			var c := BANNER_RED.lightened(0.15) if k % 2 == 0 else Color(0.98, 0.94, 0.88)
			_p(s, Palette.box(Vector3(0.27, 0.05, 1.05)), c, st + Vector3(-0.68 + k * 0.27, 1.42, 0.1), Vector3.ONE, Vector3(-22, 0, 0))
		for k in 5:
			var fc: Color = [Color(0.92, 0.25, 0.2), Color(0.45, 0.75, 0.3), Color(0.95, 0.6, 0.2)][k % 3]
			_p(s, Palette.ball(1.0), fc, st + Vector3(-0.55 + k * 0.27, 0.66, 0.25), Vector3.ONE * 0.11)
		# barrels, sacks, bushes, trees
		_barrel(s, Vector3(-3.7, 0.08, 1.4))
		_barrel(s, Vector3(-3.3, 0.08, 1.9))
		_barrel(s, Vector3(1.5, 0.08, 2.9))
		_p(s, Palette.ball(1.0), Color(0.85, 0.75, 0.55), Vector3(1.95, 0.3, 3.0), Vector3(0.24, 0.28, 0.22))
		_tree(s, Vector3(-3.6, 0.08, -2.6), 1.1)
		_tree(s, Vector3(3.7, 0.08, -2.4), 1.0)
		_tree(s, Vector3(1.2, 0.08, -3.6), 0.9)
		_bush(s, Vector3(-4.4, 0.08, 0.4))
		_bush(s, Vector3(4.4, 0.08, 0.2))
		_bush(s, Vector3(-0.6, 0.08, 3.9), 0.35)
	)


static func village(parent: Node3D, pos: Vector3, seed_val: int) -> Node3D:
	var n := _place(parent, pos, "village%d" % seed_val, func(s: Node3D) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val
		_island(s, 4.9, rng)
		# stone path
		for i in 12:
			var t := i / 11.0
			_p(s, Palette.cyl(0.24, 0.26, 0.05, 6), Color(0.80, 0.77, 0.70), Vector3(lerpf(-0.2, 1.4, t) + rng.randf_range(-0.15, 0.15), 0.1, lerpf(4.3, -0.6, t)))
		_cottage(s, Vector3(-2.5, 0, -0.6), 1.8, 1.5, 1.2, true)
		_cottage(s, Vector3(-0.5, 0, -1.9), 1.6, 1.4, 1.2)
		# stone windmill with a red cap
		var wm := Vector3(2.2, 0.08, -1.5)
		_p(s, Palette.cyl(0.72, 0.98, 2.6, 12), Color(0.80, 0.78, 0.74), wm + Vector3(0, 1.3, 0))
		_p(s, Palette.cyl(0.77, 0.77, 0.12, 12), Color(0.66, 0.64, 0.62), wm + Vector3(0, 1.6, 0))
		_p(s, Palette.box(Vector3(0.5, 0.75, 0.08)), Palette.WOOD.darkened(0.15), wm + Vector3(0, 0.4, 0.92))
		_p(s, Palette.cyl(0.25, 0.25, 0.08, 10), Palette.WOOD.darkened(0.15), wm + Vector3(0, 0.78, 0.92), Vector3.ONE, Vector3(90, 0, 0))
		_p(s, Palette.cyl(0.0, 0.95, 1.0, 12), Color(0.82, 0.32, 0.26), wm + Vector3(0, 3.1, 0))
		# fenced wheat field
		var wf := Vector3(1.8, 0.08, 1.7)
		_p(s, Palette.box(Vector3(2.5, 0.06, 1.8)), Color(0.62, 0.48, 0.30), wf)
		for gx in 6:
			for gz in 4:
				var wp := wf + Vector3(-1.0 + gx * 0.4, 0.3, -0.62 + gz * 0.42)
				_p(s, Palette.cyl(0.0, 0.17, 0.6, 5), THATCH.lightened(0.05) if (gx + gz) % 2 == 0 else THATCH, wp)
		_fence(s, wf, Vector2(2.7, 2.0))
		# cabbage patch
		var cb := Vector3(-1.6, 0.08, 1.7)
		_p(s, Palette.box(Vector3(1.6, 0.08, 1.1)), Color(0.45, 0.32, 0.20), cb)
		for k in 6:
			_p(s, Palette.ball(1.0), Color(0.42, 0.68, 0.36).lightened((k % 2) * 0.1), cb + Vector3(-0.5 + (k % 3) * 0.5, 0.2, -0.25 + (k / 3) * 0.5), Vector3(0.2, 0.17, 0.2))
		_fence(s, cb, Vector2(1.8, 1.3))
		# hay bales
		for k in 3:
			_p(s, Palette.box(Vector3(0.5, 0.36, 0.36)), THATCH, Vector3(-3.4 + (k % 2) * 0.52, 0.26 + (k / 2) * 0.36, 2.0 - (k / 2) * 0.05))
		# a chicken
		var ch := Vector3(0.3, 0.08, 3.4)
		_p(s, Palette.ball(1.0), Color(0.98, 0.97, 0.93), ch + Vector3(0, 0.2, 0), Vector3(0.18, 0.16, 0.22))
		_p(s, Palette.ball(1.0), Color(0.98, 0.97, 0.93), ch + Vector3(0, 0.38, 0.12), Vector3.ONE * 0.1)
		_p(s, Palette.ball(1.0), Color(0.9, 0.2, 0.2), ch + Vector3(0, 0.48, 0.12), Vector3(0.03, 0.05, 0.05))
		_p(s, Palette.cyl(0.0, 0.03, 0.08, 4), Color(1.0, 0.65, 0.15), ch + Vector3(0, 0.37, 0.24), Vector3.ONE, Vector3(90, 0, 0))
		_tree(s, Vector3(-3.4, 0.08, -2.4), 1.1)
		_tree(s, Vector3(-1.6, 0.08, -3.5), 0.9)
		_bush(s, Vector3(3.9, 0.08, 0.0))
		_bush(s, Vector3(-4.1, 0.08, 0.9), 0.38)
	)
	# turning sails (separate node so they can spin)
	var sails := Node3D.new()
	sails.position = Vector3(2.2, 2.85, -0.45)
	sails.add_to_group("windmill_sails")
	n.add_child(sails)
	Palette.part(sails, Palette.ball(1.0), Palette.WOOD, Vector3.ZERO, Vector3.ONE * 0.16)
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI / 2 + 0.4
		sails.add_child(arm)
		Palette.part(arm, Palette.box(Vector3(0.1, 1.7, 0.05)), Palette.WOOD, Vector3(0, 0.85, 0.05))
		Palette.part(arm, Palette.box(Vector3(0.48, 1.25, 0.03)), Color(0.97, 0.92, 0.80), Vector3(0.27, 1.0, 0.06))
	return n


static func _fence(s: Node3D, c: Vector3, size: Vector2) -> void:
	var hx := size.x / 2
	var hz := size.y / 2
	for side in 4:
		var horizontal := side < 2
		var len := size.x if horizontal else size.y
		var posts := int(len / 0.45) + 1
		for k in posts:
			var t := -len / 2 + k * len / (posts - 1)
			var p := Vector3(t, 0, hz if side == 0 else -hz) if horizontal else Vector3(hx if side == 2 else -hx, 0, t)
			_p(s, Palette.box(Vector3(0.07, 0.42, 0.07)), BEAM, c + p + Vector3(0, 0.21, 0))
		for y in [0.18, 0.34]:
			var rp := Vector3(0, y, hz if side == 0 else -hz) if horizontal else Vector3(hx if side == 2 else -hx, y, 0)
			var rs := Vector3(len, 0.05, 0.04) if horizontal else Vector3(0.04, 0.05, len)
			_p(s, Palette.box(rs), Palette.WOOD, c + rp)


static func _merlons(s: Node3D, center: Vector3, along_x: bool, length: float, y: float, thick: float) -> void:
	var count := int(length / 0.62)
	for k in count:
		var t := -length / 2 + (k + 0.5) * length / count
		var p := center + (Vector3(t, y, 0) if along_x else Vector3(0, y, t))
		_p(s, Palette.box(Vector3(0.36, 0.36, thick) if along_x else Vector3(thick, 0.36, 0.36)), Palette.STONE, p)


static func _round_tower(s: Node3D, p: Vector3, r: float, h: float, roofed: bool) -> void:
	_p(s, Palette.cyl(r, r * 1.06, h, 14), Palette.STONE.darkened(0.05), p + Vector3(0, h / 2, 0))
	_p(s, Palette.cyl(r * 1.12, r * 1.12, 0.22, 14), Palette.STONE.lightened(0.05), p + Vector3(0, h - 0.02, 0))
	_p(s, Palette.box(Vector3(0.16, 0.36, 0.1)), Color(0.25, 0.22, 0.24), p + Vector3(0, h * 0.62, r + 0.01))
	if roofed:
		_p(s, Palette.cyl(0.0, r * 1.3, r * 1.6, 14), Color(0.80, 0.27, 0.24), p + Vector3(0, h + r * 0.8, 0))
		_flag(s, p + Vector3(0, h + r * 1.5, 0), 1.0)
	else:
		for k in 7:
			var a := TAU * k / 7.0
			_p(s, Palette.box(Vector3(0.34, 0.36, 0.3)), Palette.STONE, p + Vector3(cos(a) * r * 0.95, h + 0.26, sin(a) * r * 0.95), Vector3.ONE, Vector3(0, -rad_to_deg(a), 0))


static func castle(parent: Node3D, pos: Vector3) -> Node3D:
	var n := _place(parent, pos, "castle", func(s: Node3D) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		_island(s, 5.8, rng)
		var half := 2.9
		var wh := 2.3
		# curtain walls with crenellations
		_p(s, Palette.box(Vector3(half * 2, wh, 0.7)), Palette.STONE, Vector3(0, wh / 2, -half))
		_merlons(s, Vector3(0, 0, -half), true, half * 2, wh + 0.18, 0.7)
		for x in [-half, half]:
			_p(s, Palette.box(Vector3(0.7, wh, half * 2)), Palette.STONE, Vector3(x, wh / 2, 0))
			_merlons(s, Vector3(x, 0, 0), false, half * 2, wh + 0.18, 0.7)
		_p(s, Palette.box(Vector3(half * 2, wh, 0.7)), Palette.STONE.lightened(0.04), Vector3(0, wh / 2, half))
		_merlons(s, Vector3(0, 0, half), true, half * 2, wh + 0.18, 0.7)
		# a few lighter blocks so the walls read as stonework
		for k in 14:
			_p(s, Palette.box(Vector3(0.42, 0.24, 0.05)), Palette.STONE.lightened(0.12), Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(0.3, 2.0), half + 0.36))
		# keep with the royal crown banner
		_p(s, Palette.box(Vector3(2.4, 4.0, 2.0)), Palette.STONE.lightened(0.06), Vector3(0, 2.0, -0.8))
		_merlons(s, Vector3(0, 0, 0.2), true, 2.4, 4.18, 0.3)
		_merlons(s, Vector3(0, 0, -1.8), true, 2.4, 4.18, 0.3)
		_p(s, Palette.box(Vector3(1.0, 1.25, 0.05)), BANNER_RED, Vector3(0, 3.1, 0.23))
		_p(s, Palette.box(Vector3(1.1, 0.08, 0.08)), BEAM, Vector3(0, 3.75, 0.24))
		_p(s, Palette.box(Vector3(0.5, 0.14, 0.04)), Palette.GOLD, Vector3(0, 2.95, 0.27))
		for k in 3:
			_p(s, Palette.cyl(0.0, 0.08, 0.22, 4), Palette.GOLD, Vector3(-0.2 + k * 0.2, 3.12, 0.27))
		_round_tower(s, Vector3(1.0, 0, -1.6), 0.75, 5.0, true)
		# corner towers: back ones roofed, front ones open-topped
		_round_tower(s, Vector3(-half, 0, -half), 1.0, 3.4, true)
		_round_tower(s, Vector3(half, 0, -half), 1.0, 3.2, false)
		_round_tower(s, Vector3(-half, 0, half), 1.05, 3.0, false)
		_round_tower(s, Vector3(half, 0, half), 1.05, 3.0, false)
		# arched gate
		_p(s, Palette.box(Vector3(1.7, 1.7, 0.1)), Palette.STONE.lightened(0.15), Vector3(0, 0.85, half + 0.36))
		_p(s, Palette.cyl(0.85, 0.85, 0.1, 14), Palette.STONE.lightened(0.15), Vector3(0, 1.7, half + 0.36), Vector3.ONE, Vector3(90, 0, 0))
		_p(s, Palette.box(Vector3(1.3, 1.5, 0.12)), Palette.WOOD.darkened(0.1), Vector3(0, 0.75, half + 0.4))
		_p(s, Palette.cyl(0.65, 0.65, 0.12, 14), Palette.WOOD.darkened(0.1), Vector3(0, 1.5, half + 0.4), Vector3.ONE, Vector3(90, 0, 0))
		_p(s, Palette.box(Vector3(0.04, 2.0, 0.13)), BEAM.darkened(0.3), Vector3(0, 1.0, half + 0.41))
		for x in [-0.25, 0.25]:
			_p(s, Palette.torus(0.06, 0.1), Color(0.3, 0.3, 0.32), Vector3(x, 0.8, half + 0.48), Vector3.ONE, Vector3(90, 0, 0))
		# torch posts by the gate
		for x in [-1.3, 1.3]:
			_p(s, Palette.cyl(0.07, 0.09, 1.0, 6), Palette.WOOD.darkened(0.2), Vector3(x, 0.55, half + 0.75))
			_p(s, Palette.cyl(0.18, 0.1, 0.18, 8), Color(0.35, 0.3, 0.28), Vector3(x, 1.12, half + 0.75))
		# cobbles, bushes, rocks
		for k in 9:
			_p(s, Palette.cyl(0.24, 0.26, 0.05, 6), Color(0.76, 0.74, 0.70), Vector3(rng.randf_range(-0.7, 0.7), 0.1, half + 1.0 + k * 0.28))
		_tree(s, Vector3(-4.6, 0.08, 1.2), 0.9)
		_bush(s, Vector3(4.4, 0.08, 1.6))
		_bush(s, Vector3(-2.0, 0.08, 4.4), 0.4)
		_rock(s, Vector3(-3.3, 0.08, 4.0))
		_rock(s, Vector3(2.4, 0.08, 4.4), 0.3)
	)
	for x in [-1.3, 1.3]:
		Palette.part(n, Palette.ball(1.0), Color(1.0, 0.6, 0.15), Vector3(x, 1.35, 2.9 + 0.75), Vector3(0.16, 0.26, 0.16), Vector3.ZERO, true)
		Palette.part(n, Palette.ball(1.0), Color(1.0, 0.92, 0.45), Vector3(x, 1.3, 2.9 + 0.8), Vector3(0.09, 0.15, 0.09), Vector3.ZERO, true)
	return n


static func hideout(parent: Node3D, pos: Vector3) -> Node3D:
	var n := _place(parent, pos, "camp", func(s: Node3D) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 13
		_island(s, 4.7, rng)
		_p(s, Palette.cyl(3.4, 3.5, 0.03, 18), Palette.DIRT, Vector3(0, 0.1, 0.1))
		# spiked palisade around the back, open towards the camera
		for k in 21:
			var a := lerpf(PI * 0.92, PI * 2.08, k / 20.0)
			var p := Vector3(cos(a) * 3.6, 0.08, sin(a) * 3.3)
			var h := rng.randf_range(1.3, 1.7)
			_p(s, Palette.cyl(0.16, 0.18, h, 6), Palette.WOOD.lightened(rng.randf() * 0.1), p + Vector3(0, h / 2, 0))
			_p(s, Palette.cyl(0.0, 0.16, 0.36, 6), Color(0.86, 0.72, 0.52), p + Vector3(0, h + 0.18, 0))
		_p(s, Palette.box(Vector3(6.6, 0.1, 0.06)), Color(0.32, 0.3, 0.3), Vector3(0, 0.95, -3.25))
		# a short front-left stretch of stakes
		for k in 4:
			var p := Vector3(-3.4 + k * 0.38, 0.08, 2.5 + k * 0.12)
			_p(s, Palette.cyl(0.14, 0.16, 1.0, 6), Palette.WOOD, p + Vector3(0, 0.5, 0))
			_p(s, Palette.cyl(0.0, 0.14, 0.3, 6), Color(0.86, 0.72, 0.52), p + Vector3(0, 1.15, 0))
		# canvas tent with the skull banner
		var t1 := Vector3(-1.5, 0.08, -0.8)
		_p(s, Palette.prism(Vector3(2.2, 1.7, 2.0)), Color(0.93, 0.84, 0.64), t1 + Vector3(0, 0.85, 0))
		_p(s, Palette.box(Vector3(0.5, 0.9, 0.04)), Color(0.35, 0.25, 0.18), t1 + Vector3(0.1, 0.45, 1.0))
		for r in [-34, 34]:
			_p(s, Palette.box(Vector3(0.08, 2.3, 0.08)), Palette.WOOD, t1 + Vector3(0, 1.0, 1.05), Vector3.ONE, Vector3(0, 0, r))
		var bn := t1 + Vector3(-0.8, 0, 1.4)
		_p(s, Palette.box(Vector3(0.07, 1.9, 0.07)), Palette.WOOD, bn + Vector3(0, 0.95, 0))
		_p(s, Palette.box(Vector3(0.8, 0.95, 0.04)), BANNER_RED, bn + Vector3(0.42, 1.25, 0.03))
		_p(s, Palette.ball(1.0), Color(0.98, 0.96, 0.92), bn + Vector3(0.42, 1.35, 0.07), Vector3(0.2, 0.18, 0.05))
		for x in [-0.07, 0.07]:
			_p(s, Palette.ball(1.0), Color(0.15, 0.1, 0.1), bn + Vector3(0.42 + x, 1.37, 0.1), Vector3(0.05, 0.05, 0.03))
		for r in [-35, 35]:
			_p(s, Palette.box(Vector3(0.5, 0.06, 0.04)), Color(0.98, 0.96, 0.92), bn + Vector3(0.42, 1.06, 0.07), Vector3.ONE, Vector3(0, 0, r))
		# red tent
		var t2 := Vector3(1.9, 0.08, 0.5)
		_p(s, Palette.prism(Vector3(1.8, 1.3, 1.6)), Color(0.78, 0.30, 0.26), t2 + Vector3(0, 0.65, 0), Vector3.ONE, Vector3(0, 20, 0))
		_p(s, Palette.box(Vector3(0.45, 0.45, 0.4)), Palette.WOOD, t2 + Vector3(0.9, 0.3, 0.9))
		# watchtower
		var wt := Vector3(2.3, 0.08, -2.0)
		for x in [-0.45, 0.45]:
			for z in [-0.45, 0.45]:
				_p(s, Palette.box(Vector3(0.12, 2.6, 0.12)), Palette.WOOD, wt + Vector3(x, 1.3, z))
		for r in [-40, 40]:
			_p(s, Palette.box(Vector3(0.07, 1.3, 0.07)), Palette.WOOD.darkened(0.15), wt + Vector3(0, 0.9, 0.46), Vector3.ONE, Vector3(0, 0, r))
		_p(s, Palette.box(Vector3(1.25, 0.12, 1.25)), Palette.WOOD.lightened(0.08), wt + Vector3(0, 2.6, 0))
		_p(s, Palette.box(Vector3(1.25, 0.35, 0.06)), Palette.WOOD, wt + Vector3(0, 2.85, 0.6))
		_p(s, Palette.cyl(0.0, 1.05, 0.7, 4), Color(0.82, 0.64, 0.40), wt + Vector3(0, 3.55, 0), Vector3.ONE, Vector3(0, 45, 0))
		for x in [-0.45, 0.45]:
			_p(s, Palette.box(Vector3(0.08, 0.6, 0.08)), Palette.WOOD, wt + Vector3(x, 3.0, 0.45))
		_flag(s, wt + Vector3(0, 3.8, 0), 0.9)
		# campfire ring
		var cf := Vector3(0.2, 0.08, 1.2)
		for k in 9:
			var a := TAU * k / 9.0
			_p(s, Palette.ball(1.0), Color(0.62, 0.62, 0.64), cf + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), Vector3(0.17, 0.12, 0.15))
		for r in [30, -30, 90]:
			_p(s, Palette.cyl(0.06, 0.06, 0.7, 6), Palette.WOOD.darkened(0.2), cf + Vector3(0, 0.12, 0), Vector3.ONE, Vector3(90, r, 0))
		# barrel, stump, bench, rocks
		_barrel(s, Vector3(0.6, 0.08, -1.5))
		_p(s, Palette.cyl(0.32, 0.36, 0.45, 10), Palette.WOOD, Vector3(-2.5, 0.3, 1.6))
		_p(s, Palette.cyl(0.32, 0.32, 0.02, 10), Color(0.86, 0.72, 0.52), Vector3(-2.5, 0.53, 1.6))
		_p(s, Palette.box(Vector3(1.1, 0.1, 0.3)), Palette.WOOD.lightened(0.1), Vector3(2.4, 0.45, 2.0))
		for x in [-0.4, 0.4]:
			_p(s, Palette.box(Vector3(0.1, 0.4, 0.26)), Palette.WOOD, Vector3(2.4 + x, 0.28, 2.0))
		_rock(s, Vector3(-1.0, 0.08, 3.6))
		_rock(s, Vector3(3.6, 0.08, 1.2), 0.5)
		_bush(s, Vector3(-4.0, 0.08, 0.6), 0.4)
		_bush(s, Vector3(3.9, 0.08, -0.6), 0.4)
	)
	# the fire glows (unshaded, not baked)
	Palette.part(n, Palette.cyl(0.0, 0.28, 0.62, 8), Color(1.0, 0.55, 0.12), Vector3(0.2, 0.5, 1.2), Vector3.ONE, Vector3.ZERO, true)
	Palette.part(n, Palette.cyl(0.0, 0.15, 0.4, 8), Color(1.0, 0.9, 0.4), Vector3(0.2, 0.42, 1.25), Vector3.ONE, Vector3.ZERO, true)
	return n


## Points of interest (docs/concept/map_pois_v1.png), each on a small island.
static func poi(parent: Node3D, pos: Vector3, kind: String) -> Node3D:
	var n := _place(parent, pos, "poi_" + kind, func(s: Node3D) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = kind.hash()
		_island(s, 2.4, rng)
		_p(s, Palette.cyl(1.5, 1.6, 0.03, 12), Palette.DIRT.lightened(0.05), Vector3(0, 0.1, 0.2))
		match kind:
			"chest":
				var c := Vector3(0, 0.08, 0)
				_p(s, Palette.box(Vector3(1.3, 0.75, 0.85)), Color(0.55, 0.32, 0.18), c + Vector3(0, 0.4, 0))
				for x in [-0.66, 0.66]:
					_p(s, Palette.box(Vector3(0.1, 0.8, 0.9)), Palette.GOLD, c + Vector3(x, 0.4, 0))
				_p(s, Palette.box(Vector3(1.36, 0.1, 0.9)), Palette.GOLD, c + Vector3(0, 0.78, 0))
				_p(s, Palette.box(Vector3(1.3, 0.75, 0.15)), Color(0.55, 0.32, 0.18), c + Vector3(0, 1.1, -0.55), Vector3.ONE, Vector3(-25, 0, 0))
				for k in 7:
					_p(s, Palette.cyl(0.13, 0.13, 0.05, 8), Palette.GOLD, c + Vector3(rng.randf_range(-0.45, 0.45), 0.82 + rng.randf() * 0.1, rng.randf_range(-0.25, 0.25)), Vector3.ONE, Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)))
				_p(s, Palette.ball(1.0), Color(0.9, 0.12, 0.15), c + Vector3(0.25, 0.95, 0.05), Vector3.ONE * 0.1)
				for k in 4:
					_p(s, Palette.cyl(0.13, 0.13, 0.05, 8), Palette.GOLD, c + Vector3(0.9 + k * 0.08, 0.05 + k * 0.05, 0.5))
				_rock(s, Vector3(-1.2, 0.08, 0.4), 0.45)
				_rock(s, Vector3(1.1, 0.08, -0.6), 0.35)
			"cart":
				_p(s, Palette.box(Vector3(1.6, 0.45, 1.0)), Palette.WOOD, Vector3(0, 0.6, -0.1), Vector3.ONE, Vector3(0, 0, 8))
				_p(s, Palette.box(Vector3(1.6, 0.08, 1.0)), Palette.WOOD.darkened(0.2), Vector3(0, 0.38, -0.1), Vector3.ONE, Vector3(0, 0, 8))
				_p(s, Palette.cyl(0.42, 0.42, 0.1, 12), Palette.WOOD.darkened(0.1), Vector3(-0.3, 0.45, 0.48), Vector3.ONE, Vector3(90, 0, 0))
				_p(s, Palette.ball(1.0), Palette.WOOD.darkened(0.35), Vector3(-0.3, 0.45, 0.55), Vector3.ONE * 0.08)
				_p(s, Palette.box(Vector3(0.6, 0.05, 0.4)), BANNER_RED, Vector3(0.3, 0.88, -0.1), Vector3.ONE, Vector3(0, 20, 10))
				_p(s, Palette.ball(1.0), Color(0.88, 0.80, 0.62), Vector3(1.1, 0.35, 0.4), Vector3(0.3, 0.32, 0.28))
				_barrel(s, Vector3(1.2, 0.08, -0.4))
				for k in 4:
					_p(s, Palette.cyl(0.12, 0.12, 0.05, 8), Palette.GOLD, Vector3(0.5 + k * 0.12, 0.12 + (k % 2) * 0.05, 0.9))
			"merchant":
				for x in [-0.8, 0.8]:
					_p(s, Palette.box(Vector3(0.08, 1.6, 0.08)), BEAM, Vector3(x, 0.85, -0.5))
				for k in 6:
					_p(s, Palette.box(Vector3(0.28, 0.05, 0.8)), BANNER_RED.lightened(0.15) if k % 2 == 0 else Color(0.98, 0.94, 0.88), Vector3(-0.7 + k * 0.28, 1.65, -0.3), Vector3.ONE, Vector3(-18, 0, 0))
				_p(s, Palette.box(Vector3(1.0, 0.5, 0.5)), Color(0.80, 0.62, 0.32), Vector3(-0.2, 0.35, -0.6))
				var guy := ChibiFactory.build("peasant", 0, false)
				guy.position = Vector3(0.0, 0.08, 0.3)
				guy.rotation.y = PI
				s.add_child(guy)
				# donkey
				var dk := Vector3(1.2, 0.08, 0.2)
				_p(s, Palette.capsule(0.28, 0.9), Color(0.55, 0.53, 0.56), dk + Vector3(0, 0.6, 0), Vector3.ONE, Vector3(90, 0, 0))
				for lx in [-0.15, 0.15]:
					for lz in [-0.3, 0.3]:
						_p(s, Palette.cyl(0.06, 0.06, 0.45, 6), Color(0.50, 0.48, 0.50), dk + Vector3(lx, 0.25, lz))
				_p(s, Palette.ball(1.0), Color(0.58, 0.56, 0.6), dk + Vector3(0, 0.95, 0.5), Vector3(0.22, 0.24, 0.3))
				_p(s, Palette.ball(1.0), Color(0.92, 0.88, 0.84), dk + Vector3(0, 0.88, 0.75), Vector3(0.14, 0.12, 0.12))
				for ex in [-0.1, 0.1]:
					_p(s, Palette.cyl(0.0, 0.06, 0.32, 5), Color(0.55, 0.53, 0.56), dk + Vector3(ex, 1.28, 0.45), Vector3.ONE, Vector3(-10, 0, ex * 150))
			"shrine":
				_p(s, Palette.box(Vector3(2.0, 0.3, 1.2)), Palette.STONE, Vector3(0, 0.2, -0.2))
				for x in [-0.7, 0.7]:
					_p(s, Palette.box(Vector3(0.4, 1.6, 0.5)), Palette.STONE.darkened(0.05), Vector3(x, 1.1, -0.4))
				_p(s, Palette.box(Vector3(1.9, 0.4, 0.55)), Palette.STONE.lightened(0.05), Vector3(0, 2.0, -0.4))
				for x in [-1.15, 1.15]:
					_p(s, Palette.box(Vector3(0.35, 0.6, 0.04)), BANNER_RED, Vector3(x, 1.4, -0.2))
					_p(s, Palette.cyl(0.07, 0.07, 0.2, 6), Color(0.98, 0.95, 0.85), Vector3(x * 0.75, 0.45, 0.2))
				_p(s, Palette.ball(1.0), LEAF, Vector3(-1.0, 2.1, -0.4), Vector3(0.35, 0.25, 0.3))
				_p(s, Palette.ball(1.0), LEAF, Vector3(0.9, 0.5, 0.5), Vector3(0.3, 0.25, 0.3))
			"tower":
				_p(s, Palette.cyl(0.8, 0.95, 1.8, 10), Palette.STONE, Vector3(0, 0.95, -0.2))
				for k in 5:
					var a := TAU * k / 5.0
					_p(s, Palette.box(Vector3(0.35, 0.3 + (k % 2) * 0.3, 0.3)), Palette.STONE.lightened(0.05), Vector3(cos(a) * 0.75, 1.95, -0.2 + sin(a) * 0.75))
				for x in [-0.5, 0.5]:
					_p(s, Palette.box(Vector3(0.1, 1.1, 0.1)), Palette.WOOD, Vector3(x, 2.4, -0.2))
				_p(s, Palette.prism(Vector3(1.5, 0.6, 1.2)), Palette.WOOD.darkened(0.1), Vector3(0, 3.15, -0.2), Vector3.ONE, Vector3(0, 0, -10))
				_p(s, Palette.box(Vector3(0.3, 0.4, 0.06)), Color(0.25, 0.22, 0.24), Vector3(0, 0.6, 0.72))
				_flag(s, Vector3(0.9, 0.08, 0.3), 1.4)
				_rock(s, Vector3(-1.2, 0.08, 0.6), 0.4)
				_p(s, Palette.box(Vector3(0.5, 0.3, 0.35)), Palette.STONE, Vector3(1.1, 0.25, -0.8))
			"traveller":
				_p(s, Palette.prism(Vector3(1.6, 1.3, 1.4)), Color(0.93, 0.84, 0.64), Vector3(0.6, 0.73, -0.6))
				var tr := ChibiFactory.build("peasant", 0, false)
				tr.position = Vector3(-0.3, 0.08, 0.2)
				tr.rotation.y = PI - 0.5
				s.add_child(tr)
				for k in 7:
					var a := TAU * k / 7.0
					_p(s, Palette.ball(1.0), Color(0.62, 0.62, 0.64), Vector3(-1.0 + cos(a) * 0.35, 0.15, 0.9 + sin(a) * 0.35), Vector3(0.12, 0.09, 0.11))
				_p(s, Palette.box(Vector3(0.4, 0.35, 0.35)), Palette.WOOD, Vector3(1.4, 0.26, 0.3))
				_barrel(s, Vector3(1.4, 0.08, -0.3))
	)
	match kind:
		"shrine":
			Palette.part(n, Palette.ball(1.0), Color(0.45, 0.85, 1.0), Vector3(0, 1.05, -0.3), Vector3(0.32, 0.5, 0.16), Vector3.ZERO, true)
		"traveller":
			Palette.part(n, Palette.cyl(0.0, 0.2, 0.45, 8), Color(1.0, 0.6, 0.15), Vector3(-1.0, 0.35, 0.9), Vector3.ONE, Vector3.ZERO, true)
	return n


## Scatters round, bushy cartoon trees: a trunk plus a cloud of 3 leafy
## balls, all in two MultiMeshes (two draw calls for the whole forest).
static func forest(parent: Node3D, points_in: Array, vis_end := 0.0) -> void:
	# instances are stored around the chunk centre so visibility range culls far chunks
	var center := Vector3.ZERO
	if vis_end > 0.0:
		for p in points_in:
			center += p
		center /= maxf(1.0, points_in.size())
		center.y = 0.0
	var points: Array = points_in.map(func(p): return p - center)
	var trunk := MultiMesh.new()
	trunk.transform_format = MultiMesh.TRANSFORM_3D
	trunk.mesh = Palette.cyl(0.16, 0.24, 1.0, 6)
	trunk.instance_count = points.size()
	var crown := MultiMesh.new()
	crown.transform_format = MultiMesh.TRANSFORM_3D
	crown.use_colors = true
	crown.mesh = Palette.ball(0.8)
	crown.instance_count = points.size() * 3
	var blobs := [Vector3(0, 1.75, 0), Vector3(-0.5, 1.35, 0.2), Vector3(0.5, 1.4, -0.15)]
	var blob_scale := [1.0, 0.72, 0.68]
	for i in points.size():
		var p: Vector3 = points[i]
		var w: Vector3 = p + center   # world spot keeps each tree's look stable
		var s: float = 0.85 + fmod(absf(w.x * 13.7 + w.z * 7.3), 0.6)
		var rot := fmod(absf(w.x * 1.3 + w.z * 2.1), TAU)
		trunk.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p + Vector3(0, 0.5 * s, 0)))
		var g := 0.5 + fmod(absf(w.x * 3.1 + w.z * 5.7), 0.2)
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
	for mi in [ti, ci]:
		mi.position = center
		if vis_end > 0.0:
			mi.visibility_range_end = vis_end
			mi.visibility_range_end_margin = 10.0


static func _vc_mat() -> StandardMaterial3D:
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	cm.roughness = 1.0
	return cm


static func _scatter(parent: Node3D, mesh: Mesh, items: Array, mat: Material) -> MultiMeshInstance3D:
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
	return mi


## A bright painterly meadow for battles: colour patches, dirt paths,
## grass tufts, flowers, bushes, rocks and a ring of round trees.
static func meadow(parent: Node3D, half: Vector2, seed_val: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var area := half.x * half.y
	var flat := Palette.cyl(1.0, 1.0, 0.01, 8)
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
	var tuft := Palette.cyl(0.0, 0.11, 0.22, 4)
	var tufts: Array = []
	for i in mini(int(area * 0.6), 1400):
		var p := Vector3(rng.randf_range(-half.x - 4, half.x + 4), 0.14, rng.randf_range(-half.y - 4, half.y + 4))
		var g := rng.randf_range(0.66, 0.85)
		var ts := rng.randf_range(0.7, 1.3)
		tufts.append([Transform3D(Basis().scaled(Vector3(ts * 1.4, ts, ts * 1.4)), p - Vector3(0, 0.04, 0)), Color(0.42, g, 0.30)])
	_scatter(parent, tuft, tufts, _vc_mat()).add_to_group("battle_decor")
	var flowers: Array = []
	for i in mini(int(area * 0.12), 300):
		var p := Vector3(rng.randf_range(-half.x, half.x), 0.1, rng.randf_range(-half.y, half.y))
		var c: Color = [Color(1, 0.9, 0.3), Color(1, 0.6, 0.8), Color.WHITE, Color(0.7, 0.75, 1.0)][i % 4]
		flowers.append([Transform3D(Basis(), p), c])
	_scatter(parent, Palette.ball(0.09), flowers, _vc_mat()).add_to_group("battle_decor")
	var bushes: Array = []
	for i in int(area / 30.0):
		var c := Vector3(rng.randf_range(-half.x, half.x), 0, rng.randf_range(-half.y * 0.8, half.y * 0.8))
		for k in 3:
			var s := rng.randf_range(0.35, 0.6)
			bushes.append([Transform3D(Basis().scaled(Vector3(s, s * 0.8, s)), c + Vector3(rng.randf_range(-0.4, 0.4), s * 0.5, rng.randf_range(-0.4, 0.4))), Color(0.45, rng.randf_range(0.7, 0.82), 0.3)])
	for i in int(area / 60.0):
		var c := Vector3(rng.randf_range(-half.x, half.x), 0.15, rng.randf_range(-half.y, half.y))
		bushes.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.5, 0.9), 0.45, rng.randf_range(0.4, 0.7))), c), Color(0.66, 0.66, 0.68)])
	_scatter(parent, Palette.ball(0.8), bushes, _vc_mat())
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
