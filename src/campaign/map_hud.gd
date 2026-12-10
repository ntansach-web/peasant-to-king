class_name MapHUD
extends CanvasLayer
## Map UI: resources bar, joystick, Party/Menu buttons, settlement and
## encounter windows. Windows pause the map while open.

var map: CampaignMap
var joystick: TouchJoystick
var _root: Control
var _info: Label
var _gold_lbl: Label
var _lvl_lbl: Label
var _party_btn: Button
var _hero_btn: Button
var _toast: Label
var _toast_t := 0.0


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)

	joystick = TouchJoystick.new()
	joystick.anchor_right = 0.5
	joystick.anchor_top = 0.2
	joystick.anchor_bottom = 1.0
	_root.add_child(joystick)

	var bar := PanelContainer.new()
	bar.offset_left = 16
	bar.offset_top = 12
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)
	row.add_child(Icons.rect("gold", 40))
	_gold_lbl = UITheme.label("", 24)
	_gold_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_gold_lbl)
	_info = UITheme.label("", 24)
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_info)
	row.add_child(Icons.rect("exp", 40))
	_lvl_lbl = UITheme.label("", 24)
	_lvl_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(_lvl_lbl)

	var right := HBoxContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -540
	right.offset_right = -16
	right.offset_top = 12
	right.alignment = BoxContainer.ALIGNMENT_END
	_root.add_child(right)
	_party_btn = UITheme.button("Army", open_party, UITheme.BLUE, Vector2(150, 64))
	right.add_child(_party_btn)
	_hero_btn = UITheme.button("Hero", open_gear, Color(0.78, 0.52, 0.16), Vector2(150, 64))
	right.add_child(_hero_btn)
	right.add_child(UITheme.button("Menu/Save", open_menu, Color(0.45, 0.4, 0.38), Vector2(160, 64)))

	var zoom := VBoxContainer.new()
	zoom.anchor_left = 1.0
	zoom.anchor_right = 1.0
	zoom.anchor_top = 1.0
	zoom.anchor_bottom = 1.0
	zoom.offset_left = -96
	zoom.offset_right = -20
	zoom.offset_top = -170
	zoom.offset_bottom = -20
	_root.add_child(zoom)
	zoom.add_child(UITheme.button("+", func(): map.set_zoom(map.zoom - 0.2), Color(0.45, 0.4, 0.38), Vector2(76, 68)))
	zoom.add_child(UITheme.button("-", func(): map.set_zoom(map.zoom + 0.2), Color(0.45, 0.4, 0.38), Vector2(76, 68)))

	_toast = UITheme.label("", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.06))
	_toast.anchor_right = 1.0
	_toast.offset_top = 96
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast)

	GameState.changed.connect(_refresh)
	GameState.boss_appeared.connect(func(bd: Dictionary):
		Sfx.play("horn", -4.0)
		toast("%s %s has appeared near a bandit hideout!\n\"%s\"" % [bd["name"], "★".repeat(bd["stars"]), bd["tagline"]], 7.0))
	_refresh()
	if GameState.open_party_on_map:
		GameState.open_party_on_map = false
		open_party.call_deferred()
	if not GameState.last_summary.is_empty():
		GameState.last_summary = {}
		toast("Tip: open Army to upgrade soldiers with enough EXP" if GameState.roster.ready_to_upgrade_count() > 0 else "")
	elif GameState.stats["battles_won"] == 0 and GameState.day < 1.5 and not GameState.hint_shown:
		GameState.hint_shown = true
		toast("Drag the joystick, tap the map, or use WASD to walk.\nVisit a town to recruit peasants, then beat the bandits!", 9.0)


var move_target = null    # Vector2 on the map, set by tapping/clicking the ground


## Tap or click on the map to walk there (mouse clicks on buttons never get here).
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if map.paused or joystick.is_active() or joystick.get_global_rect().has_point(event.position):
		return
	var from := map.cam.project_ray_origin(event.position)
	var dir := map.cam.project_ray_normal(event.position)
	if absf(dir.y) < 0.001:
		return
	var hit := from + dir * (-from.y / dir.y)
	move_target = Vector2(hit.x, hit.z)


func get_move() -> Vector2:
	var v: Vector2 = joystick.output
	if v != Vector2.ZERO:
		move_target = null
	elif move_target != null:
		var to: Vector2 = move_target - GameState.party_pos
		if to.length() < 0.6:
			move_target = null
		else:
			v = to.normalized()
	var k := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if k != Vector2.ZERO:
		v = k.normalized()
		move_target = null
	return v


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)
	map.paused = UITheme.any_modal_open(get_tree())
	if map.paused:
		move_target = null
		joystick.release()


func toast(text: String, secs := 3.0) -> void:
	_toast.text = text
	_toast_t = secs if text != "" else 0.0


func _refresh() -> void:
	var by_type := GameState.roster.count_by_type()
	_gold_lbl.text = "%d  " % GameState.gold
	_info.text = "Day %d   Troops %d  " % [int(GameState.day), GameState.roster.count()]
	_lvl_lbl.text = "Lv %d" % GameState.hero["level"]
	var ready := GameState.roster.ready_to_upgrade_count()
	_party_btn.text = "Army (%d up!)" % ready if ready > 0 else "Army"
	if is_instance_valid(_party_btn):
		_party_btn.custom_minimum_size.x = 210 if ready > 0 else 150
	var new_gear := 0
	for it in GameState.inventory:
		if GameState.is_upgrade(it):
			new_gear += 1
	_hero_btn.text = "Hero (new!)" if new_gear > 0 else "Hero"


# ---------------------------------------------------------------- windows

func open_settlement(id: String) -> void:
	SettlementMenu.open(_root, id, open_party)


func open_poi(id: String) -> void:
	PoiMenu.open(_root, id)


func open_party() -> void:
	PartyPanel.open(_root)


func open_gear() -> void:
	GearPanel.open(_root)


func open_encounter(bandit_id: int) -> void:
	var b := GameState.get_bandit(bandit_id)
	if b.is_empty():
		return
	if b.get("boss", "") != "":
		_open_boss_encounter(b)
		return
	var m := UITheme.modal(_root, "Ambush!", 760)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UITheme.label("A band of %d Mudfoot Bandits blocks the road, waving clubs and slings." % b["size"], 24))
	vb.add_child(UITheme.label("Your army: you + %d soldiers. Up to %d per side fight at once." % [GameState.roster.count(), GameState.effective_battle_size()], 22))
	var row := HBoxContainer.new()
	vb.add_child(row)
	var fight := UITheme.button("Fight!", func():
		root.queue_free()
		GameState.start_battle(bandit_id), UITheme.RED, Vector2(260, 72))
	row.add_child(fight)
	var bribe := UITheme.button("Pay %d gold to pass" % Balance.BRIBE_COST, func():
		GameState.gold -= Balance.BRIBE_COST
		GameState.encounter_grace = Balance.ENCOUNTER_GRACE + 2.0
		GameState.changed.emit()
		root.queue_free(), UITheme.ACCENT, Vector2(320, 72))
	bribe.disabled = GameState.gold < Balance.BRIBE_COST
	row.add_child(bribe)


func _open_boss_encounter(b: Dictionary) -> void:
	var bd := WorldDefs.get_boss(b["boss"])
	var m := UITheme.modal(_root, "%s  %s" % [bd["name"], WorldDefs.stars(bd["stars"])], 820)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UITheme.label("\"%s\"" % bd["tagline"], 26, Color(0.55, 0.2, 0.15), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UITheme.label("A boss gang of %d bandits. Beat them for %d gold and their famous %s (%s)." % [b["size"], bd["gold"], ItemDefs.get_item(bd["drop"])["name"], ItemDefs.rarity_name(bd["drop"])], 22))
	vb.add_child(UITheme.label("Your army: you + %d soldiers. Losing only costs some gold and troops, and you keep your level." % GameState.roster.count(), 20))
	var row := HBoxContainer.new()
	vb.add_child(row)
	row.add_child(UITheme.button("Fight!", func():
		root.queue_free()
		GameState.start_battle(b["id"]), UITheme.RED, Vector2(260, 72)))
	row.add_child(UITheme.button("Not yet", func():
		var away: Vector2 = (GameState.party_pos - b["pos"]).normalized()
		GameState.party_pos += (away if away != Vector2.ZERO else Vector2.DOWN) * 6.0
		GameState.encounter_grace = Balance.ENCOUNTER_GRACE
		root.queue_free(), Color(0.45, 0.4, 0.38), Vector2(260, 72)))


func open_menu() -> void:
	var m := UITheme.modal(_root, "Menu  (%s)" % Brand.VERSION, 640)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UITheme.label("Battles won %d   Bandits beaten %d" % [GameState.stats["battles_won"], GameState.stats["bandits_defeated"]], 22, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UITheme.button("Resume", func(): root.queue_free(), UITheme.GREEN))
	vb.add_child(UITheme.button("Save game", func():
		var ok := GameState.save_game()
		root.queue_free()
		toast("Game saved!" if ok else "Could not save, sorry"), UITheme.BLUE))
	var load_btn := UITheme.button("Continue from last save", func():
		root.queue_free()
		if GameState.load_game():
			GameState.scene_requested.emit("map")
		else:
			toast("No save found yet"), UITheme.BLUE)
	load_btn.disabled = not GameState.has_save()
	vb.add_child(load_btn)
	var size_btn := UITheme.button("", func(): pass, UITheme.ACCENT)
	var update_size := func(): size_btn.text = "Battle size: " + GameState.battle_size_label()
	update_size.call()
	size_btn.pressed.connect(func():
		var sizes: Array = Balance.BATTLE_SIZES
		GameState.battle_size = sizes[(maxi(0, sizes.find(GameState.battle_size)) + 1) % sizes.size()]
		update_size.call())
	vb.add_child(size_btn)
	var gfx_btn := UITheme.button("", func(): pass, UITheme.ACCENT)
	var update_gfx := func(): gfx_btn.text = "Graphics: %s" % ("Fast (smoother, softer picture)" if GameState.fast_graphics else "Sharp (crisper, slower)")
	update_gfx.call()
	gfx_btn.pressed.connect(func():
		GameState.fast_graphics = not GameState.fast_graphics
		GameState.apply_graphics(get_viewport())
		update_gfx.call())
	vb.add_child(gfx_btn)
	var row := HBoxContainer.new()
	vb.add_child(row)
	var mus := UITheme.button(Sfx.music_label(), func(): pass, UITheme.BLUE, Vector2(280, 64))
	mus.pressed.connect(func():
		Sfx.cycle_music_level()
		mus.text = Sfx.music_label())
	row.add_child(mus)
	var snd := UITheme.button(Sfx.sound_label(), func(): pass, UITheme.BLUE, Vector2(280, 64))
	snd.pressed.connect(func():
		Sfx.toggle_sound()
		snd.text = Sfx.sound_label())
	row.add_child(snd)
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	row2.add_child(UITheme.button("Credits", func(): Credits.open(_root), Color(0.55, 0.5, 0.48), Vector2(280, 64)))
	row2.add_child(UITheme.button("Title screen", func(): GameState.scene_requested.emit("title"), Color(0.55, 0.5, 0.48), Vector2(280, 64)))
