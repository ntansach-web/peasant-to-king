class_name BattleUnit
extends Node3D
## One soldier on the battlefield. Holds combat stats and its chibi model.
## All decision-making lives in Battle (one loop for every unit = cheap).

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

var alive := true
var fled := false
var routing := false
var kills := 0
var attack_timer := 0.0
var retarget_timer := 0.0
var target: BattleUnit = null
var velocity := Vector3.ZERO
var slot_offset := Vector3.ZERO     # formation position relative to hero/anchor

var _body: Node3D
var _arm: Node3D
var _hp_fg: MeshInstance3D
var _hp_root: Node3D
var _walk_t := 0.0
var _swing_t := 0.0
var _death_t := 0.0
var _hit_flash := 0.0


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
	attack_timer = randf_range(0.0, cooldown)
	var model := ChibiFactory.build(type, team)
	add_child(model)
	if is_hero:
		model.scale = Vector3.ONE * 1.15
	_body = model.get_node("Body")
	_arm = _body.get_node("Arm")
	_build_hp_bar()


func _build_hp_bar() -> void:
	_hp_root = Node3D.new()
	_hp_root.position = Vector3(0, 1.85 if not is_hero else 2.1, 0)
	add_child(_hp_root)
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.12)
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
	q2.size = Vector2(0.86, 0.08)
	_hp_fg.mesh = q2
	var fm := bm.duplicate()
	fm.albedo_color = Color(0.3, 0.9, 0.4) if team == 0 else Color(1.0, 0.35, 0.3)
	fm.render_priority = 2
	_hp_fg.material_override = fm
	_hp_root.add_child(_hp_fg)
	_hp_root.visible = is_hero


func is_active() -> bool:
	return alive and not fled


## Returns true if this hit killed the unit.
func take_damage(amount: float) -> bool:
	if not alive:
		return false
	hp -= amount
	_hit_flash = 0.12
	_hp_root.visible = true
	var f := clampf(hp / max_hp, 0.0, 1.0)
	_hp_fg.scale.x = maxf(f, 0.001)
	if hp <= 0.0:
		alive = false
		_hp_root.visible = false
		return true
	return false


func play_attack() -> void:
	_swing_t = 0.3


func face(dir: Vector3) -> void:
	if dir.length_squared() > 0.0001:
		var target_rot := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_rot, 0.35)


func animate(delta: float) -> void:
	if not alive:
		_death_t += delta
		_body.rotation.x = lerpf(_body.rotation.x, -PI / 2.0, minf(1.0, delta * 8.0))
		_body.position.y = lerpf(_body.position.y, 0.25, minf(1.0, delta * 8.0))
		return
	var moving := velocity.length() > 0.3
	if moving:
		_walk_t += delta * 12.0
		_body.position.y = absf(sin(_walk_t)) * 0.12
		_body.rotation.z = sin(_walk_t) * 0.08
	else:
		_body.position.y = lerpf(_body.position.y, 0.0, delta * 10.0)
		_body.rotation.z = lerpf(_body.rotation.z, 0.0, delta * 10.0)
	if _swing_t > 0.0:
		_swing_t -= delta
		var k := 1.0 - _swing_t / 0.3
		_arm.rotation.x = -sin(k * PI) * (0.6 if ranged else 1.6)
	else:
		_arm.rotation.x = lerpf(_arm.rotation.x, 0.0, delta * 10.0)
	if _hit_flash > 0.0:
		_hit_flash -= delta
		_body.scale = Vector3(1.12, 0.88, 1.12)
	else:
		_body.scale = _body.scale.lerp(Vector3.ONE, delta * 12.0)


func death_time() -> float:
	return _death_t
