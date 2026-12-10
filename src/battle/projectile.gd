class_name Projectile
extends Node3D
## Arrow or sling stone. Homes on its target; a pre-rolled miss lands nearby.

var shooter: BattleUnit
var target: BattleUnit
var damage := 0.0
var miss := false
var speed := 20.0
var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _t := 0.0
var _dur := 0.5
var _miss_offset := Vector3.ZERO
var done := false


func setup(p_shooter: BattleUnit, p_target: BattleUnit, p_damage: float, p_miss: bool, is_arrow: bool) -> void:
	shooter = p_shooter
	target = p_target
	damage = p_damage
	miss = p_miss
	_start = shooter.position + Vector3(0, 0.9, 0)
	position = _start
	_end = target.position + Vector3(0, 0.7, 0)
	_dur = maxf(0.15, _start.distance_to(_end) / speed)
	if miss:
		_miss_offset = Vector3(randf_range(-1.5, 1.5), -0.7, randf_range(-1.5, 1.5))
	if is_arrow:
		Palette.part(self, Palette.box(Vector3(0.05, 0.05, 0.8)), Palette.WOOD)
		Palette.part(self, Palette.box(Vector3(0.12, 0.02, 0.15)), Color.WHITE, Vector3(0, 0, 0.35))
	else:
		Palette.part(self, Palette.sphere(0.1), Color(0.45, 0.45, 0.45))


## Advances; returns true when it arrives (caller applies damage).
func step(delta: float) -> bool:
	_t += delta
	if target and target.is_active():
		_end = target.position + Vector3(0, 0.7, 0)
	var k := clampf(_t / _dur, 0.0, 1.0)
	var dest := _end + _miss_offset
	var p := _start.lerp(dest, k)
	p.y += sin(k * PI) * minf(3.0, _dur * 4.0)
	var dir := p - position
	position = p
	if dir.length_squared() > 0.0001 and absf(dir.normalized().y) < 0.98:
		look_at(position + dir, Vector3.UP)
	return k >= 1.0
