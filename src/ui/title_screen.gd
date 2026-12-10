class_name TitleScreen
extends Node3D
## Title: a little parade of chibis plus Continue / New game buttons.

var _cam: Camera3D
var _t := 0.0
var _crew: Array = []


func _ready() -> void:
	WorldArt.add_environment(self)
	WorldArt.ground(self, Vector2(80, 60), Palette.GRASS)
	WorldArt.castle(self, Vector3(6, 0, -10))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trees: Array = []
	for i in 40:
		trees.append(Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-24, -12)))
	WorldArt.forest(self, trees)
	# Troops flank the hero's journey: farm boy -> captain -> king.
	var types := ["peasant", "hero", "hero", "hero", "swordsman", "archer"]
	var levels := [1, 1, Balance.HERO_CAPTAIN_LEVEL, Balance.HERO_KING_LEVEL, 1, 1]
	for i in types.size():
		var c := ChibiFactory.build(types[i], 0, true, levels[i])
		c.position = Vector3(-4.25 + i * 1.7, 0, 0)
		if types[i] == "hero":
			c.scale = Vector3.ONE * 1.15
		add_child(c)
		_crew.append(c)
	_cam = Camera3D.new()
	_cam.fov = 40
	add_child(_cam)
	_cam.position = Vector3(0, 4.5, 9)
	_cam.look_at(Vector3(0, 1.4, 0))
	_cam.make_current()

	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	layer.add_child(root)
	var logo := TextureRect.new()
	logo.texture = load(Brand.LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.anchor_left = 0.5
	logo.anchor_right = 0.5
	logo.offset_left = -195
	logo.offset_right = 195
	logo.offset_top = 6
	logo.offset_bottom = 266
	root.add_child(logo)
	var sub := UITheme.label("Raise a band of farmers. Beat the bandits. Become a legend.", 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_constant_override("outline_size", 8)
	sub.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.08))
	sub.anchor_right = 1.0
	sub.offset_top = 262
	root.add_child(sub)
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.anchor_right = 1.0
	box.offset_top = -120
	box.offset_bottom = -30
	root.add_child(box)
	if GameState.has_save():
		box.add_child(UITheme.button("Continue", func():
			if GameState.load_game():
				GameState.scene_requested.emit("map"), UITheme.GREEN, Vector2(280, 80)))
	var ver := UITheme.label(Brand.VERSION, 20, Color(1, 1, 1, 0.85))
	ver.add_theme_constant_override("outline_size", 6)
	ver.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.08))
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 16
	ver.offset_top = -40
	ver.offset_right = 200
	ver.autowrap_mode = TextServer.AUTOWRAP_OFF
	root.add_child(ver)
	var cred := UITheme.button("Credits", func(): Credits.open(root), Color(0.45, 0.4, 0.38), Vector2(150, 56))
	cred.anchor_left = 1.0
	cred.anchor_right = 1.0
	cred.offset_left = -170
	cred.offset_right = -20
	cred.offset_top = 16
	root.add_child(cred)
	box.add_child(UITheme.button("Battle sandbox", func(): _open_sandbox(root), UITheme.RED, Vector2(300, 80)))
	box.add_child(UITheme.button("New game", func():
		GameState.new_game()
		GameState.save_game()
		GameState.scene_requested.emit("map"), UITheme.ACCENT, Vector2(280, 80)))


func _open_sandbox(root: Control) -> void:
	var m := UITheme.modal(root, "Battle sandbox", 860)
	var win: Control = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UITheme.label("Jump straight into a big battle: your knights, archers and peasants against a bandit horde. Try bigger sizes to see what your phone can handle!", 22))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	for n in Balance.SKIRMISH_SIZES:
		row.add_child(UITheme.button("%d" % n, func(): GameState.start_skirmish(n), UITheme.RED, Vector2(130, 72)))
	vb.add_child(UITheme.button("Close", func(): win.queue_free(), Color(0.55, 0.5, 0.48)))


func _process(delta: float) -> void:
	_t += delta
	for i in _crew.size():
		var body: Node3D = _crew[i].get_node("Body")
		body.position.y = absf(sin(_t * 4.0 + i)) * 0.25
		_crew[i].rotation.y = PI + sin(_t * 0.8 + i) * 0.4
