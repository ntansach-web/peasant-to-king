class_name CrowdRenderer
extends Node3D
## Draws every ordinary soldier, arrow, health bar and hit effect with
## MultiMeshes: a few draw calls total, no matter how big the battle.

const ARM_POS := Vector3(0.33, 0.55, 0)

var battle: Battle
var cheap := false          # weak devices: no ground shadows under soldiers
var _groups := {}           # "type|team" -> {body: MultiMeshInstance3D, arm: ...}
var _shadow: MultiMeshInstance3D
var _hp_bg: MultiMeshInstance3D
var _hp_fg: MultiMeshInstance3D
var _arrows: MultiMeshInstance3D
var _stones: MultiMeshInstance3D
var _bombs: MultiMeshInstance3D
var _arcs: MultiMeshInstance3D
var _sparks: MultiMeshInstance3D
var arc_fx: Array = []      # {pos, yaw, t, life, color}
var spark_fx: Array = []    # {pos, vel, t, life}
const MAX_ARCS := 256
const MAX_SPARKS := 768


func _ready() -> void:
	_shadow = _mm(Palette.cyl(0.42, 0.42, 0.02, 10), _alpha_mat(Color(0, 0, 0, 0.28)), 64)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.1)
	_hp_bg = _mm(quad, _bar_mat(), 64, true)
	var quad2 := QuadMesh.new()
	quad2.size = Vector2(0.76, 0.07)
	var fgm := _bar_mat()
	fgm.render_priority = 2
	_hp_fg = _mm(quad2, fgm, 64, true)
	var arrow := _arrow_mesh()
	_arrows = _mm(arrow, ChibiFactory.crowd_material(), 64)
	_stones = _mm(Palette.ball(0.09), Palette.mat(Color(0.45, 0.45, 0.45)), 32)
	_bombs = _mm(Palette.ball(0.22), Palette.mat(Color(0.12, 0.12, 0.14)), 8)
	var arc_mat := StandardMaterial3D.new()
	arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arc_mat.vertex_color_use_as_albedo = true
	arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	arc_mat.no_depth_test = false
	_arcs = _mm(_arc_mesh(), arc_mat, MAX_ARCS, true)
	var spark_mat := arc_mat.duplicate()
	_sparks = _mm(Palette.ball(0.07), spark_mat, MAX_SPARKS, true)


func _mm(mesh: Mesh, mat: Material, cap: int, colors := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _alpha_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


func _bar_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = true
	m.render_priority = 1
	return m


func _ensure(mi: MultiMeshInstance3D, n: int) -> void:
	var mm := mi.multimesh
	if mm.instance_count < n:
		var cap := maxi(n, mm.instance_count * 2)
		mm.visible_instance_count = -1
		mm.instance_count = cap
	mm.visible_instance_count = n


func _group(type: String, team: int, faction := "") -> Dictionary:
	var key := "%s|%d|%s" % [type, team, faction]
	if not _groups.has(key):
		var meshes := ChibiFactory.crowd_meshes(type, team, faction)
		_groups[key] = {"body": _mm(meshes[0], ChibiFactory.crowd_material(), 32),
			"arm": _mm(meshes[1], ChibiFactory.crowd_material(), 32), "list": []}
	return _groups[key]


# ------------------------------------------------------------------ effects

func add_slash(pos: Vector3, yaw: float, color := Color(1, 1, 0.9), delay := 0.0, size := 1.0) -> void:
	if arc_fx.size() >= MAX_ARCS:
		arc_fx.pop_front()
	arc_fx.append({"pos": pos, "yaw": yaw, "t": -delay, "life": 0.24, "color": color, "size": size})


func add_sparks(pos: Vector3, n: int, color := Color(1.0, 0.85, 0.3)) -> void:
	for i in n:
		if spark_fx.size() >= MAX_SPARKS:
			spark_fx.pop_front()
		var v := Vector3(randf_range(-1, 1), randf_range(1.0, 2.5), randf_range(-1, 1)) * 2.5
		spark_fx.append({"pos": pos, "vel": v, "t": 0.0, "life": 0.35, "color": color})


# ------------------------------------------------------------------ per frame

func update_all(delta: float, cam: Camera3D) -> void:
	for k in _groups:
		_groups[k]["list"].clear()
	var shadows: Array = []
	var bars: Array = []
	for u in battle.units:
		if not u.visible:
			continue
		if not cheap and (u.alive or u.death_time() < 2.5):
			shadows.append(u)
		if u.node != null:
			continue
		_group(u.type, u.team, u.faction)["list"].append(u)
		if u.alive and u.hp < u.max_hp:
			bars.append(u)
	for k in _groups:
		var g: Dictionary = _groups[k]
		var list: Array = g["list"]
		_ensure(g["body"], list.size())
		_ensure(g["arm"], list.size())
		var bmm: MultiMesh = g["body"].multimesh
		var amm: MultiMesh = g["arm"].multimesh
		for i in list.size():
			var u: BattleUnit = list[i]
			var s := u.scale
			var root := Transform3D(Basis(Vector3.UP, u.rotation.y).scaled(Vector3(s, s, s)), u.position)
			var body := root * Transform3D(Basis.from_euler(Vector3(u.body_rx, 0, u.body_rz)).scaled(Vector3(2.0 - u.squash, u.squash, 2.0 - u.squash)), Vector3(0, u.body_y, -u.lunge))
			bmm.set_instance_transform(i, body)
			amm.set_instance_transform(i, body * Transform3D(Basis.from_euler(Vector3(u.arm_rx, 0, u.arm_rz)), ARM_POS))
	# shadows
	_ensure(_shadow, shadows.size())
	var smm := _shadow.multimesh
	for i in shadows.size():
		var u: BattleUnit = shadows[i]
		smm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * u.scale), u.position + Vector3(0, 0.02, 0)))
	# health bars, facing the camera
	_ensure(_hp_bg, bars.size())
	_ensure(_hp_fg, bars.size())
	var cb := cam.global_transform.basis
	var right := cb.x
	for i in bars.size():
		var u: BattleUnit = bars[i]
		var f := clampf(u.hp / u.max_hp, 0.0, 1.0)
		var p := u.position + Vector3(0, 1.65 * u.scale + 0.15, 0)
		_hp_bg.multimesh.set_instance_transform(i, Transform3D(cb, p))
		_hp_bg.multimesh.set_instance_color(i, Color(0.1, 0.1, 0.1, 0.7))
		var fb := Basis(cb.x * maxf(f, 0.01), cb.y, cb.z)
		_hp_fg.multimesh.set_instance_transform(i, Transform3D(fb, p - right * (1.0 - f) * 0.38))
		_hp_fg.multimesh.set_instance_color(i, Color(0.3, 0.9, 0.4) if u.team == 0 else Color(1.0, 0.35, 0.3))
	# projectiles
	var arrows: Array = []
	var stones: Array = []
	var bombs: Array = []
	for p in battle.projectiles:
		(bombs if p.is_bomb else (arrows if p.is_arrow else stones)).append(p)
	_ensure(_bombs, bombs.size())
	for i in bombs.size():
		_bombs.multimesh.set_instance_transform(i, Transform3D(Basis(), bombs[i].position))
	_ensure(_arrows, arrows.size())
	for i in arrows.size():
		_arrows.multimesh.set_instance_transform(i, arrows[i].transform())
	_ensure(_stones, stones.size())
	for i in stones.size():
		_stones.multimesh.set_instance_transform(i, Transform3D(Basis(), stones[i].position))
	# slash arcs
	for i in range(arc_fx.size() - 1, -1, -1):
		arc_fx[i]["t"] += delta
		if arc_fx[i]["t"] >= arc_fx[i]["life"]:
			arc_fx.remove_at(i)
	_arcs.multimesh.visible_instance_count = arc_fx.size()
	for i in arc_fx.size():
		var a: Dictionary = arc_fx[i]
		var k: float = maxf(0.0, a["t"]) / a["life"]
		var sc: float = (0.7 + k * 0.6) * a.get("size", 1.0)
		var b := Basis(Vector3.UP, a["yaw"] + (k - 0.5) * 1.2).scaled(Vector3(sc, 1, sc))
		_arcs.multimesh.set_instance_transform(i, Transform3D(b, a["pos"]))
		var c: Color = a["color"]
		c.a = 0.0 if a["t"] < 0.0 else 1.0 - k
		_arcs.multimesh.set_instance_color(i, c)
	# sparks
	for i in range(spark_fx.size() - 1, -1, -1):
		var sp: Dictionary = spark_fx[i]
		sp["t"] += delta
		sp["vel"] += Vector3(0, -12, 0) * delta
		sp["pos"] += sp["vel"] * delta
		if sp["t"] >= sp["life"]:
			spark_fx.remove_at(i)
	_sparks.multimesh.visible_instance_count = spark_fx.size()
	for i in spark_fx.size():
		var sp: Dictionary = spark_fx[i]
		var k: float = sp["t"] / sp["life"]
		_sparks.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.0 - k * 0.7)), sp["pos"]))
		var c: Color = sp["color"]
		c.a = 1.0 - k
		_sparks.multimesh.set_instance_color(i, c)


static func _arrow_mesh() -> ArrayMesh:
	var root := Node3D.new()
	Palette.part(root, Palette.box(Vector3(0.04, 0.04, 0.7)), Palette.WOOD)
	Palette.part(root, Palette.box(Vector3(0.1, 0.02, 0.12)), Color.WHITE, Vector3(0, 0, 0.3))
	Palette.part(root, Palette.box(Vector3(0.06, 0.06, 0.08)), Palette.STEEL, Vector3(0, 0, -0.36))
	var m := ChibiFactory._merge(root, [])
	root.free()
	return m


## A flat crescent, thick in the middle, lying in the XZ plane facing -Z.
static func _arc_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var seg := 12
	for i in seg + 1:
		var t := float(i) / seg
		var ang := lerpf(-1.2, 1.2, t)
		var thick := sin(t * PI) * 0.3
		var r_out := 1.0
		var dir := Vector3(sin(ang), 0, -cos(ang))
		verts.append(dir * r_out)
		verts.append(dir * (r_out - thick))
		var a := sin(t * PI)
		colors.append(Color(1, 1, 1, a))
		colors.append(Color(1, 1, 1, a * 0.3))
	for i in seg:
		var b := i * 2
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
