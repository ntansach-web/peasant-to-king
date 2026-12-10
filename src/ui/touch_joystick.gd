class_name TouchJoystick
extends Control
## Floating multitouch joystick. Touch anywhere inside this control's rect to
## place the stick; drag to steer. Works with mouse on desktop via
## emulate_touch_from_mouse. Read `output` (Vector2, length <= 1).

signal tapped(pos: Vector2)   ## a quick tap (not a drag) inside the stick area

var output := Vector2.ZERO
var _down_ms := 0
var _down_pos := Vector2.ZERO
var _moved := 0.0
var radius := 90.0
var _touch_index := -1
var _base := Vector2.ZERO
var _knob := Vector2.ZERO
var _idle_pos := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			if not is_visible_in_tree() or UITheme.any_modal_open(get_tree()):
				return
			if get_global_rect().has_point(event.position):
				_touch_index = event.index
				_down_ms = Time.get_ticks_msec()
				_down_pos = event.position
				_moved = 0.0
				_base = event.position - global_position
				_knob = _base
				output = Vector2.ZERO
				get_viewport().set_input_as_handled()
				queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			var quick := Time.get_ticks_msec() - _down_ms < 300 and _moved < 18.0
			release()
			if quick:
				tapped.emit(event.position)
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var p: Vector2 = event.position - global_position
		var d := p - _base
		_moved = maxf(_moved, event.position.distance_to(_down_pos))
		if d.length() > radius:
			d = d.normalized() * radius
		_knob = _base + d
		output = d / radius
		get_viewport().set_input_as_handled()
		queue_redraw()


func release() -> void:
	_touch_index = -1
	output = Vector2.ZERO
	queue_redraw()


func is_active() -> bool:
	return _touch_index != -1


func _draw() -> void:
	var base := _base if is_active() else Vector2(radius + 40, size.y - radius - 40)
	var knob := _knob if is_active() else base
	draw_circle(base, radius, Color(1, 1, 1, 0.18))
	draw_arc(base, radius, 0, TAU, 48, Color(1, 1, 1, 0.55), 4.0, true)
	draw_circle(knob, radius * 0.45, Color(1, 1, 1, 0.65))
	draw_arc(knob, radius * 0.45, 0, TAU, 32, Color(0.3, 0.2, 0.1, 0.4), 3.0, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
