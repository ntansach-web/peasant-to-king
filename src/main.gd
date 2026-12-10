extends Node
## Root node: swaps between Title, CampaignMap and Battle scenes and shows a
## "please rotate" overlay when the phone is held in portrait.

var current: Node
var _rotate_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.scene_requested.connect(goto)
	GameState.apply_graphics(get_viewport())
	_build_rotate_overlay()
	goto("title")


func goto(scene_name: String) -> void:
	get_tree().paused = false
	if current:
		current.queue_free()
		current = null
	match scene_name:
		"map":
			current = CampaignMap.new()
		"battle":
			current = Battle.new()
		_:
			current = TitleScreen.new()
	current.process_mode = Node.PROCESS_MODE_PAUSABLE
	Sfx.play_music("battle" if scene_name == "battle" else "map")
	call_deferred("add_child", current)
	GameState.apply_graphics(get_viewport())


func _build_rotate_overlay() -> void:
	_rotate_layer = CanvasLayer.new()
	_rotate_layer.layer = 100
	add_child(_rotate_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.35, 0.7)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotate_layer.add_child(bg)
	var l := UITheme.label("Please turn your phone sideways\nto play Peasant to King", 44, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bg.add_child(l)
	_rotate_layer.visible = false


func _process(_delta: float) -> void:
	var s := get_viewport().get_visible_rect().size
	_rotate_layer.visible = s.y > s.x * 1.1
