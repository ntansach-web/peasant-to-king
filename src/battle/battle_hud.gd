class_name BattleHUD
extends CanvasLayer
## Touch UI for battles: joystick (left), order buttons (right), status (top).

var battle: Battle
var joystick: TouchJoystick
var _root: Control
var _status: Label
var _hp_bar: ProgressBar
var _announce: Label
var _announce_t := 0.0
var _order_buttons := {}
var _speed_btn: TouchButton
var _group := "all"
var _group_btn: TouchButton
var _mode_btn: TouchButton
var _zoom_box: VBoxContainer
var _hp_box: VBoxContainer
var _auto_btn: TouchButton


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)

	joystick = TouchJoystick.new()
	joystick.anchor_left = 0.0
	joystick.anchor_right = 0.45
	joystick.anchor_top = 0.25
	joystick.anchor_bottom = 1.0
	_root.add_child(joystick)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.anchor_left = 1.0
	grid.anchor_right = 1.0
	grid.anchor_top = 1.0
	grid.anchor_bottom = 1.0
	grid.offset_left = -340
	grid.offset_top = -318
	grid.offset_right = -24
	grid.offset_bottom = -24
	_root.add_child(grid)
	_group_btn = TouchButton.new("Orders for: All ›", Color(0.4, 0.35, 0.6), Vector2(152, 72))
	_group_btn.font_size = 18
	_group_btn.tapped.connect(_cycle_group)
	grid.add_child(_group_btn)
	_mode_btn = TouchButton.new("", Color(0.3, 0.45, 0.55), Vector2(152, 72))
	_mode_btn.font_size = 19
	_mode_btn.tapped.connect(_cycle_mode)
	grid.add_child(_mode_btn)
	var colors := {"charge": UITheme.RED, "follow": UITheme.BLUE, "defend": UITheme.GREEN, "retreat": Color(0.55, 0.5, 0.48)}
	var labels := {"charge": "Charge!", "follow": "Follow", "defend": "Hold", "retreat": "Retreat"}
	for o in Battle.ORDERS:
		var b := TouchButton.new(labels[o], colors[o], Vector2(152, 104))
		b.icon = Icons.get_icon({"charge": "charge", "follow": "follow", "defend": "hold", "retreat": "retreat"}[o])
		b.tapped.connect(func(): battle.set_order(o, _group))
		grid.add_child(b)
		_order_buttons[o] = b

	var top := HBoxContainer.new()
	top.anchor_right = 1.0
	top.offset_left = 20
	top.offset_top = 14
	top.offset_right = -20
	_root.add_child(top)
	var hp_box := VBoxContainer.new()
	_hp_box = hp_box
	hp_box.add_theme_constant_override("separation", 2)
	hp_box.add_child(_shadow_label("You", 20))
	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(220, 22)
	_hp_bar.show_percentage = false
	hp_box.add_child(_hp_bar)
	top.add_child(hp_box)
	_status = _shadow_label("", 26)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_status)
	_speed_btn = TouchButton.new("Speed x1 ›", Color(0.85, 0.55, 0.2), Vector2(130, 56))
	_speed_btn.font_size = 19
	_speed_btn.tapped.connect(func():
		battle.time_scale = {1: 2, 2: 4, 4: 1}[battle.time_scale]
		_speed_btn.text = "Speed x%d ›" % battle.time_scale
		_speed_btn.set_selected(battle.time_scale > 1))
	top.add_child(_speed_btn)
	_auto_btn = TouchButton.new("Auto: Off", Color(0.45, 0.4, 0.38), Vector2(92, 80))
	_auto_btn.icon = Icons.get_icon("auto")
	_auto_btn.tag = "OFF"
	_auto_btn.tapped.connect(_toggle_auto)
	top.add_child(_auto_btn)
	var pause := UITheme.button("Menu", _open_pause, Color(0.45, 0.4, 0.38), Vector2(110, 56))
	top.add_child(pause)

	_announce = _shadow_label("", 40)
	_announce.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_announce.anchor_left = 0.0
	_announce.anchor_right = 1.0
	_announce.offset_top = 90
	_announce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_announce)

	_zoom_box = VBoxContainer.new()
	_zoom_box.anchor_left = 1.0
	_zoom_box.anchor_right = 1.0
	_zoom_box.offset_left = -96
	_zoom_box.offset_right = -20
	_zoom_box.offset_top = 90
	_root.add_child(_zoom_box)
	for z in [["+", -0.25], ["-", 0.25]]:
		var zb := TouchButton.new(z[0], Color(0.45, 0.4, 0.38), Vector2(76, 64))
		zb.font_size = 30
		zb.tapped.connect(func(): battle.cam_zoom = clampf(battle.cam_zoom + z[1] * battle.cam_zoom, 0.7, 4.5))
		_zoom_box.add_child(zb)
	refresh_orders()
	refresh_mode()


func _shadow_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.08, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func refresh_orders() -> void:
	var current: String = battle.orders["infantry" if _group != "archers" else "archers"]
	if _group == "all" and battle.orders["infantry"] != battle.orders["archers"]:
		current = ""
	for o in _order_buttons:
		_order_buttons[o].set_selected(o == current)


func refresh_mode() -> void:
	# fast-forward: always in the sandbox, and in Watch mode
	if _speed_btn:
		_speed_btn.visible = battle.cfg.get("skirmish", false) or battle.mode == "spectator"
		if not _speed_btn.visible and battle.time_scale != 1:
			battle.time_scale = 1
			_speed_btn.text = "Speed x1 ›"
			_speed_btn.set_selected(false)
	_mode_btn.text = {"hero": "Mode: Hero ›", "commander": "Mode: Lead ›", "spectator": "Mode: Watch ›"}[battle.mode]
	_mode_btn.queue_redraw()
	_zoom_box.visible = battle.mode != "hero"
	# Orders stay available in every mode (Watch included).


## Auto: your hero fights by themselves (handy for big battles or one-handed play).
func _toggle_auto() -> void:
	battle.autopilot = not battle.autopilot
	_auto_btn.text = "Auto: On" if battle.autopilot else "Auto: Off"
	_auto_btn.tag = "ON" if battle.autopilot else "OFF"
	_auto_btn.set_selected(battle.autopilot)
	announce("Your hero fights on their own" if battle.autopilot else "You're in control")


func _cycle_mode() -> void:
	var modes := ["hero", "commander", "spectator"]
	battle.set_mode(modes[(modes.find(battle.mode) + 1) % modes.size()])


func _cycle_group() -> void:
	var groups := ["all", "infantry", "archers"]
	_group = groups[(groups.find(_group) + 1) % groups.size()]
	_group_btn.text = "Orders for: " + {"all": "All ›", "infantry": "Melee ›", "archers": "Archers ›"}[_group]
	_group_btn.queue_redraw()
	refresh_orders()


func announce(text: String) -> void:
	_announce.text = text
	_announce_t = 2.2


func _process(delta: float) -> void:
	if _announce_t > 0.0:
		_announce_t -= delta
		_announce.modulate.a = clampf(_announce_t, 0.0, 1.0)
	if battle.hero:
		_hp_bar.max_value = battle.hero.max_hp
		_hp_bar.value = maxf(battle.hero.hp, 0.0)
	_status.text = "%s   vs   %s %d" % [battle.army_label(), battle.enemy_name(), battle.team_count(1)]


func _show_skirmish_result(res: Dictionary) -> void:
	Sfx.play("victory" if res["outcome"] == "victory" else "defeat")
	Sfx.play_music("victory" if res["outcome"] == "victory" else "")
	var title: String = {"victory": "Victory!", "defeat": "Defeated...", "fled": "You left the field"}[res["outcome"]]
	var m := UITheme.modal(_root, title, 760)
	var vb: VBoxContainer = m[1]
	vb.add_child(UITheme.label(battle.enemy_name() + " defeated: %d of %d   Time: %ds   Smoothness: %d fps" % [res.get("enemy_beaten", res["enemy_killed"]), res["enemy_total"], int(res["duration"]), int(battle.average_fps())], 22))
	vb.add_child(UITheme.label("Sandbox battles don't change your saved game.", 20, Color(0.45, 0.35, 0.3)))
	var row := HBoxContainer.new()
	vb.add_child(row)
	row.add_child(UITheme.button("Fight again", func(): GameState.start_skirmish(int(GameState.pending_battle.get("size", 50))), UITheme.RED, Vector2(260, 68)))
	row.add_child(UITheme.button("Title screen", func(): GameState.scene_requested.emit("title"), UITheme.GREEN, Vector2(260, 68)))


func _open_pause() -> void:
	if battle.ended:
		return
	var m := UITheme.modal(_root, "Paused")
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	get_tree().paused = true
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	vb.add_child(UITheme.label("Flee to save your troops. The bandits keep their camp.", 22, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var mus := UITheme.button(Sfx.music_label(), func(): pass, UITheme.BLUE)
	mus.pressed.connect(func():
		Sfx.cycle_music_level()
		mus.text = Sfx.music_label())
	vb.add_child(mus)
	vb.add_child(UITheme.button("Resume", func():
		get_tree().paused = false
		root.queue_free()))
	vb.add_child(UITheme.button("Flee the battle", func():
		get_tree().paused = false
		root.queue_free()
		battle.flee(), UITheme.RED))


func show_result(res: Dictionary) -> void:
	joystick.release()
	GameState.report_battle_fps(battle.average_fps(), battle.cap)
	if battle.cfg.get("skirmish", false):
		_show_skirmish_result(res)
		return
	var summary := GameState.apply_battle_result(res)
	GameState.save_game()
	ResultScreen.open(_root, res, summary)

