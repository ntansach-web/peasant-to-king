class_name BattleUnit
extends RefCounted
## One soldier on the battlefield: combat stats + animation state only.
## Ordinary soldiers are drawn in batches by CrowdRenderer (cheap, so huge
## armies work). The hero gets a detailed model `node` that stands out.

const CROWD_SCALE := 0.72
const HERO_SCALE := 1.3

var team := 0
var type := "peasant"
var soldier_id := -1
var is_hero := false
var max_hp := 40.0
var hp := 40.0
var damage := 6.0
var armor := 0.0
var attack_range := 1.5
var cooldown := 1.0
var speed := 3.6
var ranged := false
var radius := 0.32
var scale := CROWD_SCALE
var look_level := 1         # hero outfit stage (farm boy / captain / king)

var position := Vector3.ZERO
var rotation := Vector3.ZERO
var visible := true
var alive := true
var fled := false
var routing := false
var kills := 0
var attack_timer := 0.0
var retarget_timer := 0.0
var target: BattleUnit = null
var velocity := Vector3.ZERO
var knock := Vector3.ZERO
var slot_offset := Vector3.ZERO     # formation position relative to hero/anchor

# animation state (read by CrowdRenderer)
var body_y := 0.0
var body_rx := 0.0
var body_rz := 0.0
var arm_rx := 0.0
var squash := 1.0
var _walk_t := 0.0
var _swing_t := 0.0
var _death_t := 0.0
var _hit_flash := 0.0

var node: Node3D = null       # detailed model (hero only)
var _body: Node3D
var _arm: Node3D
var _hp_fg: MeshInstance3D
var _hp_root: Node3D


func setup(p_type: String, p_team: int, stats := {}) -> void:
	type = p_type
	team = p_team
	var d := TroopDefs.get_def(type)
	max_hp = stats.get("hp", d["hp"])
	hp = max_hp
	damage = stats.get("damage", d["damage"])
	armor = d["armor"]
	attack_range = d["range"]
	cooldown = d["cooldown"]
	speed = d["speed"]
	ranged = d["ranged"]
	is_hero = type == "hero"
	if is_hero:
		scale = HERO_SCALE
	elif type == "bandit_chief":
		scale = 1.0
	elif type == "bandit_brute":
		scale = 0.88
	radius = 0.44 * scale
	attack_timer = randf_range(0.0, cooldown)


## Builds the detailed model for this unit (used for the hero).
func make_node(parent: Node3D) -> void:
	node = Node3D.new()
	parent.add_child(node)
	var model := ChibiFactory.build(type, team, true, look_level)
	model.scale = Vector3.ONE * scale
	node.add_child(model)
	_body = model.get_node("Body")
	_arm = _body.get_node("Arm")
	_hp_root = Node3D.new()
	_hp_root.position = Vector3(0, 2.0 * scale + 0.2, 0)
	node.add_child(_hp_root)
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 0.14)
	bg.mesh = q
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bm.albedo_color = Color(0.1, 0.1, 0.1, 0.7)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.no_depth_test = true
	bm.render_priority = 1
	bg.material_override = bm
	_hp_root.add_child(bg)
	_hp_fg = MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(1.06, 0.1)
	_hp_fg.mesh = q2
	var fm := bm.duplicate()
	fm.albedo_color = Color(0.3, 0.9, 0.4) if team == 0 else Color(1.0, 0.35, 0.3)
	fm.render_priority = 2
	_hp_fg.material_override = fm
	_hp_root.add_child(_hp_fg)
	sync_node()


func is_active() -> bool:
	return alive and not fled


## Returns true if this hit killed the unit.
func take_damage(amount: float) -> bool:
	if not alive:
		return false
	hp -= amount
	_hit_flash = 0.12
	if _hp_fg:
		_hp_fg.scale.x = maxf(clampf(hp / max_hp, 0.0, 1.0), 0.001)
	if hp <= 0.0:
		alive = false
		if _hp_root:
			_hp_root.visible = false
		return true
	return false


func play_attack() -> void:
	_swing_t = 0.3


func face(dir: Vector3) -> void:
	if dir.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 0.35)


func animate(delta: float) -> void:
	if not alive:
		_death_t += delta
		body_rx = lerpf(body_rx, -PI / 2.0, minf(1.0, delta * 8.0))
		body_y = lerpf(body_y, 0.25, minf(1.0, delta * 8.0)) - maxf(0.0, _death_t - 2.0) * 0.3
		sync_node()
		return
	if velocity.length() > 0.3:
		_walk_t += delta * 12.0
		body_y = absf(sin(_walk_t)) * 0.12
		body_rz = sin(_walk_t) * 0.08
	else:
		body_y = lerpf(body_y, 0.0, delta * 10.0)
		body_rz = lerpf(body_rz, 0.0, delta * 10.0)
	if _swing_t > 0.0:
		_swing_t -= delta
		var k := 1.0 - _swing_t / 0.3
		arm_rx = -sin(k * PI) * (0.6 if ranged else 1.7)
	else:
		arm_rx = lerpf(arm_rx, 0.0, delta * 10.0)
	if _hit_flash > 0.0:
		_hit_flash -= delta
		squash = 0.85
	else:
		squash = lerpf(squash, 1.0, delta * 12.0)
	sync_node()


func sync_node() -> void:
	if node == null:
		return
	node.position = position
	node.rotation.y = rotation.y
	node.visible = visible
	_body.position.y = body_y
	_body.rotation = Vector3(body_rx, 0, body_rz)
	_body.scale = Vector3(2.0 - squash, squash, 2.0 - squash)
	_arm.rotation.x = arm_rx


func death_time() -> float:
	return _death_t


func free_node() -> void:
	if node:
		node.queue_free()
		node = null
