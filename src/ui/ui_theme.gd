class_name UITheme
## Builds one friendly, touch-sized Theme for all menus.

const BG := Color(0.99, 0.95, 0.86)
const INK := Color(0.25, 0.17, 0.12)
const ACCENT := Color(0.95, 0.55, 0.25)
const BLUE := Color(0.27, 0.52, 0.92)
const GREEN := Color(0.35, 0.72, 0.38)
const RED := Color(0.88, 0.32, 0.30)

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 24
	t.set_stylebox("normal", "Button", _box(ACCENT, 14, 3, ACCENT.darkened(0.35)))
	t.set_stylebox("hover", "Button", _box(ACCENT.lightened(0.1), 14, 3, ACCENT.darkened(0.35)))
	t.set_stylebox("pressed", "Button", _box(ACCENT.darkened(0.15), 14, 3, ACCENT.darkened(0.45)))
	t.set_stylebox("disabled", "Button", _box(Color(0.75, 0.7, 0.65), 14, 3, Color(0.6, 0.55, 0.5)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(st, "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.95, 0.95, 0.95, 0.8))
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.35))
	t.set_stylebox("panel", "PanelContainer", _box(BG, 22, 4, Color(0.55, 0.38, 0.22)))
	t.set_stylebox("panel", "Panel", _box(BG, 22, 4, Color(0.55, 0.38, 0.22)))
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "RichTextLabel", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_stylebox("background", "ProgressBar", _box(Color(0.85, 0.8, 0.72), 6, 0, Color.BLACK))
	t.set_stylebox("fill", "ProgressBar", _box(GREEN, 6, 0, Color.BLACK))
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 10)
	_theme = t
	return t


static func _box(c: Color, radius: int, border: int, border_col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_col
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func button(text: String, cb: Callable, color := ACCENT, min_size := Vector2(0, 64)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	if color != ACCENT:
		b.add_theme_stylebox_override("normal", _box(color, 14, 3, color.darkened(0.35)))
		b.add_theme_stylebox_override("hover", _box(color.lightened(0.1), 14, 3, color.darkened(0.35)))
		b.add_theme_stylebox_override("pressed", _box(color.darkened(0.15), 14, 3, color.darkened(0.45)))
	b.pressed.connect(func(): Sfx.play("click", -6.0))
	b.pressed.connect(cb)
	return b


static func label(text: String, size := 24, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A centred modal window: full-screen dimmer + panel. Returns [root, content VBox].
static func modal(parent: Node, title: String, width := 760.0) -> Array:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_to_group("modal")
	root.theme = get_theme()
	parent.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	if title != "":
		vb.add_child(label(title, 36, INK, HORIZONTAL_ALIGNMENT_CENTER))
	return [root, vb]


static func any_modal_open(tree: SceneTree) -> bool:
	for n in tree.get_nodes_in_group("modal"):
		if n is CanvasItem and n.is_visible_in_tree() and not n.is_queued_for_deletion():
			return true
	return false
