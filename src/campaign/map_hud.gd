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
var _goal: PanelContainer
var _goal_lbl: Label
var _goal_t := 0.0
var _pointer: Polygon2D
var _skip: Button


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
	joystick.tapped.connect(_walk_to_screen)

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

	# guided first 10 minutes: the current goal, under the top bar
	_goal = PanelContainer.new()
	_goal.offset_left = 16
	_goal.offset_top = 84
	_goal.custom_minimum_size = Vector2(570, 0)
	# off-screen pointer toward the goal (arrow at the screen edge)
	_pointer = Polygon2D.new()
	_pointer.polygon = PackedVector2Array([Vector2(34, 0), Vector2(-18, -24), Vector2(-8, 0), Vector2(-18, 24)])
	_pointer.color = Color(1.0, 0.82, 0.2)
	var outline := Line2D.new()
	outline.points = PackedVector2Array([Vector2(34, 0), Vector2(-18, -24), Vector2(-8, 0), Vector2(-18, 24), Vector2(34, 0)])
	outline.width = 4
	outline.default_color = Color(0.35, 0.2, 0.05)
	_pointer.add_child(outline)
	_pointer.visible = false
	_root.add_child(_pointer)
	_root.add_child(_goal)
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(1.0, 0.95, 0.75, 0.94)
	gsb.border_color = Color(0.85, 0.6, 0.15)
	gsb.set_border_width_all(3)
	gsb.set_corner_radius_all(14)
	gsb.content_margin_left = 14
	gsb.content_margin_right = 10
	gsb.content_margin_top = 6
	gsb.content_margin_bottom = 6
	_goal.add_theme_stylebox_override("panel", gsb)
	var grow := HBoxContainer.new()
	_goal.add_child(grow)
	_goal_lbl = UITheme.label("", 19)
	_goal_lbl.custom_minimum_size.x = 430
	_goal_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grow.add_child(_goal_lbl)
	var skip := UITheme.button("Skip tips", func():
		GameState.tutorial_step = Tutorial.DONE
		_update_goal(), Color(0.6, 0.55, 0.5), Vector2(120, 48))
	skip.add_theme_font_size_override("font_size", 17)
	grow.add_child(skip)
	_skip = skip
	_update_goal()

	_toast = UITheme.label("", 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.06))
	_toast.anchor_right = 1.0
	_toast.offset_top = 96
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast)

	GameState.changed.connect(_refresh)
	GameState.world_news.connect(func(t: String): toast(t, 5.0))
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
	elif GameState.tutorial_step == Tutorial.DONE and GameState.stats["battles_won"] == 0 and GameState.day < 1.5 and not GameState.hint_shown:
		GameState.hint_shown = true
		toast("Drag the joystick, tap the map, or use WASD to walk.\nVisit a town to recruit peasants, then beat the bandits!", 9.0)


var move_target = null    # Vector2 on the map, set by tapping/clicking the ground


## Tap or click on the map to walk there (mouse clicks on buttons never get here).
## Taps anywhere work: the joystick half reports quick taps via `tapped`, and
## the other half arrives here as a touch (mouse clicks are emulated as touches).
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if joystick.is_active() or joystick.get_global_rect().has_point(event.position):
		return
	_walk_to_screen(event.position)


func _walk_to_screen(screen_pos: Vector2) -> void:
	if map.paused:
		return
	var from := map.cam.project_ray_origin(screen_pos)
	var dir := map.cam.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return
	var hit := from + dir * (-from.y / dir.y)
	move_target = Vector2(hit.x, hit.z)
	_show_tap_marker(hit)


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
	_goal_t -= delta
	if _goal_t <= 0.0:
		_goal_t = 0.4
		_update_goal()
	_update_pointer()
	if map.paused:
		move_target = null
		joystick.release()


func _update_goal() -> void:
	var was := GameState.tutorial_step
	if Tutorial.advance() and was != Tutorial.DONE:
		Sfx.play("coin", -6.0)
		if GameState.tutorial_step == Tutorial.DONE:
			toast("You've got the basics! Grow your army, find gear...\nRunt Rick shows up in about %d minutes." % maxi(1, GameState.boss_minutes_left()), 8.0)
		else:
			toast("Nice!", 1.5)
	var on := GameState.tutorial_step != Tutorial.DONE
	# after the tips, the same panel becomes a simple "what next" tracker
	var obj := {} if on else Tutorial.objective()
	_goal.visible = true
	_skip.visible = on
	if _toast:
		_toast.offset_top = 170
	if on:
		_goal_lbl.text = "Goal: " + Tutorial.text(GameState.tutorial_step)
	else:
		_goal_lbl.text = "Next: " + str(obj.get("text", ""))
	if map:
		map.guide_target = Tutorial.target(GameState.tutorial_step) if on else obj.get("target")


func _update_pointer() -> void:
	_pointer.visible = false
	if map == null or map.guide_target == null or map.paused:
		return
	var gt: Vector2 = map.guide_target
	var world := Vector3(gt.x, 2.0, gt.y)
	var vs := get_viewport().get_visible_rect().size
	var sp := map.cam.unproject_position(world)
	var margin := 70.0
	var behind := map.cam.is_position_behind(world)
	if not behind and sp.x > margin and sp.x < vs.x - margin and sp.y > 170 and sp.y < vs.y - margin:
		return   # on screen: the bobbing arrow over it is enough
	var center := vs / 2.0
	var dir := (sp - center).normalized()
	if behind:
		dir = -dir
	if dir == Vector2.ZERO:
		return
	var half := center - Vector2(margin, margin)
	var k := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	_pointer.position = center + dir * k
	_pointer.rotation = dir.angle()
	_pointer.scale = Vector2.ONE * (1.4 + 0.15 * sin(Time.get_ticks_msec() / 150.0))
	_pointer.visible = true


func toast(text: String, secs := 3.0) -> void:
	_toast.text = text
	_toast_t = secs if text != "" else 0.0


func _refresh() -> void:
	var by_type := GameState.roster.count_by_type()
	_gold_lbl.text = "%d  " % GameState.gold
	_info.text = "Day %d   Troops %d/%d   %s  " % [int(GameState.day), GameState.roster.count(), GameState.party_limit(),
		"Hungry!" if GameState.is_hungry() else "Food %dd" % int(ceil(GameState.food))]
	if GameState.vassal != "":
		_info.text += "Vassal of %s  " % FactionDefs.short_name(GameState.vassal)
	if GameState.merc["faction"] != "":
		_info.text += "%s merc %dd  " % [FactionDefs.short_name(GameState.merc["faction"]), GameState.merc_days_left()]
	_lvl_lbl.text = "Lv %d" % GameState.hero["level"]
	var ready := GameState.roster.ready_to_upgrade_count()
	_party_btn.text = "Army (%d up!)" % ready if ready > 0 else "Army"
	if is_instance_valid(_party_btn):
		_party_btn.custom_minimum_size.x = 210 if ready > 0 else 150
	var new_gear := 0
	for it in GameState.inventory:
		if GameState.is_upgrade(it):
			new_gear += 1
	_hero_btn.text = "Hero (new!)" if new_gear > 0 or GameState.skill_points() > 0 else "Hero"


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


func open_lord(lord_id: String) -> void:
	var l := GameState.get_lord(lord_id)
	if l.is_empty():
		return
	var fac := FactionDefs.get_faction(l["faction"])
	var warring := GameState.at_war(l["faction"])
	var m := UITheme.modal(_root, l["name"], 900)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var r := GameState.relation(lord_id)
	vb.add_child(UITheme.label("A lord of the %s (ruler: %s), leading %d soldiers.   Relation: %s (%+d)" % [fac["name"], fac["ruler"], l["size"], GameState.relation_word(r), r], 21))
	var say := UITheme.label(GameState.lord_greeting(l), 24, Color(0.6, 0.15, 0.1) if warring else Color(0.25, 0.2, 0.15))
	vb.add_child(say)
	var leave := func():
		var away: Vector2 = (GameState.party_pos - l["pos"]).normalized()
		GameState.party_pos += (away if away != Vector2.ZERO else Vector2.DOWN) * 6.0
		GameState.encounter_grace = Balance.ENCOUNTER_GRACE + (0.0 if warring else 4.0)
		root.queue_free()
	var fight := GameState.lord_fight(l)
	if not warring and not fight.is_empty():
		var risky: bool = fight["kind"] == "lord" and not GameState.at_war(fight["faction"])
		vb.add_child(UITheme.label("They're fighting %s (%d)! \"Help me, friend, and I won't forget it!\"%s" % [fight["name"], fight["size"],
			"\n(Joining means war with %s.)" % FactionDefs.short_name(fight["faction"]) if risky else ""], 22, Color(0.55, 0.3, 0.05)))
		vb.add_child(UITheme.button("Join the battle! (you + %d of their troops)" % int(l["size"]), func():
			root.queue_free()
			GameState.join_lord_battle(lord_id), UITheme.GREEN, Vector2(0, 72)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	var sz := Vector2(270, 64)
	if warring:
		grid.add_child(UITheme.button("Fight!", func():
			root.queue_free()
			GameState.start_lord_battle(lord_id), UITheme.RED, sz))
		var pc := GameState.peace_cost(l["faction"])
		var peace := UITheme.button("Pay for peace (%dg)" % pc, func():
			if GameState.make_peace(l["faction"]):
				Sfx.play("coin")
				root.queue_free()
				toast("Peace with %s. Phew!" % FactionDefs.short_name(l["faction"]), 4.0), UITheme.BLUE, sz)
		peace.disabled = GameState.gold < pc
		grid.add_child(peace)
		grid.add_child(UITheme.button("Run away", leave, Color(0.45, 0.4, 0.38), sz))
		return
	grid.add_child(UITheme.button("Any news?", func():
		say.text = "\"" + GameState.lord_news(l) + "\"", UITheme.BLUE, sz))
	var hire := UITheme.button("Hire me as a mercenary", func():
		if GameState.hire_via_lord(lord_id):
			Sfx.play("coin")
			root.queue_free()
			toast("You now fight for %s! %dg a day, plus bounties for beating their enemies." % [FactionDefs.short_name(l["faction"]), GameState.merc_wage()], 6.0), UITheme.GREEN, sz)
	hire.disabled = not GameState.can_hire_via_lord(lord_id)
	if GameState.merc["faction"] == l["faction"]:
		hire.text = "Already serving them"
	elif GameState.enemies_of(l["faction"]).is_empty():
		hire.text = "No wars, no jobs"
	elif r < -10:
		hire.text = "They don't trust you"
	grid.add_child(hire)
	var gc := GameState.gift_cost(lord_id)
	var gift := UITheme.button("Give a gift (%dg)" % gc, func():
		if GameState.gift_lord(lord_id):
			Sfx.play("coin")
			root.queue_free()
			open_lord(lord_id), Color(0.75, 0.55, 0.2), sz)
	gift.disabled = GameState.gold < gc
	grid.add_child(gift)
	grid.add_child(UITheme.button("Threaten them", func():
		var res := GameState.threaten_lord(lord_id)
		if res["ok"]:
			Sfx.play("coin")
			root.queue_free()
			toast("%s gulps and hands over %d gold. They won't forget this..." % [l["name"], res["gold"]], 5.0)
		else:
			say.text = "\"Ha! With THAT army? Begone, before I change my mind.\"  (They're too strong. Relation dropped.)", Color(0.6, 0.45, 0.4), sz))
	var vassal: Button
	if GameState.vassal == l["faction"]:
		vassal = UITheme.button("Leave their service", func():
			GameState.renounce()
			root.queue_free(), Color(0.55, 0.5, 0.6), sz)
	else:
		vassal = UITheme.button("Swear loyalty", func():
			if GameState.swear_loyalty(lord_id):
				Sfx.play("horn", -4.0)
				root.queue_free()
			else:
				say.text = GameState.swear_reason(lord_id), Color(0.55, 0.4, 0.7), sz)
		vassal.tooltip_text = "Become a vassal: %dg a day, their wars become yours. Needs level %d and Friendly relations." % [GameState.vassal_pay(), Balance.HERO_CAPTAIN_LEVEL]
	grid.add_child(vassal)
	grid.add_child(UITheme.button("Attack (war!)", func():
		root.queue_free()
		GameState.start_lord_battle(lord_id), UITheme.RED, sz))
	vb.add_child(UITheme.button("Farewell", leave, Color(0.45, 0.4, 0.38), Vector2(0, 60)))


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


## Small ring on the ground so the player sees where a tap sends the hero.
func _show_tap_marker(p: Vector3) -> void:
	if map.has_method("show_tap_marker"):
		map.show_tap_marker(p)
