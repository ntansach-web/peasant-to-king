class_name TouchButton
extends Control
## Big round-rect button that reacts to *any* touch index, so it can be
## pressed while the other thumb holds the joystick (normal Buttons only see
## the first touch). Emits `tapped`.

signal tapped

var text := ""
var color := UITheme.ACCENT
var selected := false
var font_size := 22
var _flash := 0.0
var icon: Texture2D        # when set, draws the round badge instead of a box
var tag := ""              # small pill under an icon (e.g. "ON")


func _init(p_text := "", p_color := UITheme.ACCENT, p_size := Vector2(150, 72)) -> void:
	text = p_text
	color = p_color
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if not is_visible_in_tree() or UITheme.any_modal_open(get_tree()):
			return
		if get_global_rect().has_point(event.position):
			_flash = 0.15
			queue_redraw()
			get_viewport().set_input_as_handled()
			Sfx.play("click", -6.0)
			tapped.emit()


func set_selected(v: bool) -> void:
	selected = v
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


func _draw() -> void:
	if icon:
		_draw_icon()
		return
	var r := Rect2(Vector2.ZERO, size)
	var c := color
	if _flash > 0.0:
		c = c.lightened(0.3)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(c, 0.92 if selected else 0.72)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(5 if selected else 2)
	sb.border_color = Color.WHITE if selected else c.darkened(0.4)
	draw_style_box(sb, r)
	var font := get_theme_default_font()
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var pos := Vector2((size.x - ts.x) / 2.0, (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, 0.5))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


func _draw_icon() -> void:
	var d := minf(size.x, size.y)
	var grow := 1.0 if selected else 0.9
	if _flash > 0.0:
		grow *= 1.06
	var dd := d * grow
	var c := size / 2.0
	if selected:
		draw_circle(c, dd * 0.53, Color(1.0, 0.95, 0.6, 0.85))
		draw_arc(c, dd * 0.53, 0, TAU, 40, Color.WHITE, 4.0, true)
	var mod := Color.WHITE if selected or _flash > 0.0 else Color(0.82, 0.82, 0.82)
	draw_texture_rect(icon, Rect2(c - Vector2(dd, dd) / 2.0, Vector2(dd, dd)), false, mod)
	if tag != "":
		var font := get_theme_default_font()
		var fs := 18
		var ts := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pill := Rect2(Vector2(c.x + dd * 0.18, size.y - 24), Vector2(ts.x + 14, 24))
		var sb := StyleBoxFlat.new()
		sb.bg_color = UITheme.GREEN if selected else Color(0.35, 0.3, 0.3)
		sb.set_corner_radius_all(12)
		sb.set_border_width_all(2)
		sb.border_color = Color.WHITE
		draw_style_box(sb, pill)
		draw_string(font, pill.position + Vector2(7, 18), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
