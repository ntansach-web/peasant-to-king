class_name Projectile
extends RefCounted
## Arrow or sling stone (drawn in batches by CrowdRenderer). Homes on its
## target; a pre-rolled miss lands nearby.

var shooter: BattleUnit
var target: BattleUnit
var damage := 0.0
var miss := false
var is_arrow := true
var is_bomb := false
var speed := 20.0
var position := Vector3.ZERO
var dir := Vector3.FORWARD
var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _t := 0.0
var _dur := 0.5
var _miss_offset := Vector3.ZERO


func setup(p_shooter: BattleUnit, p_target: BattleUnit, p_damage: float, p_miss: bool, p_arrow: bool) -> void:
	shooter = p_shooter
	target = p_target
	damage = p_damage
	miss = p_miss
	is_arrow = p_arrow
	_start = shooter.position + Vector3(0, 0.7, 0)
	position = _start
	_end = target.position + Vector3(0, 0.5, 0)
	_dur = maxf(0.15, _start.distance_to(_end) / speed)
	if miss:
		_miss_offset = Vector3(randf_range(-1.5, 1.5), -0.5, randf_range(-1.5, 1.5))


## Advances; returns true when it arrives (caller applies damage).
func step(delta: float) -> bool:
	_t += delta
	if target and target.is_active():
		_end = target.position + Vector3(0, 0.5, 0)
	var k := clampf(_t / _dur, 0.0, 1.0)
	var p := _start.lerp(_end + _miss_offset, k)
	p.y += sin(k * PI) * minf(3.0, _dur * 4.0)
	var d := p - position
	if d.length_squared() > 0.000001:
		dir = d.normalized()
	position = p
	return k >= 1.0


func transform() -> Transform3D:
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	return Transform3D(Basis.looking_at(dir, up), position)
