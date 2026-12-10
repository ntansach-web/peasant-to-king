extends Node
## Renders screenshots of each screen for visual checks (needs a display, e.g. xvfb-run).
##   xvfb-run godot --path . --rendering-driver opengl3 res://tests/shots.tscn -- /tmp/shots

var out := "/tmp/shots"
var main: Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://src/main.gd").new()
	add_child(main)
	await _wait(30)
	if "siege" in args:
		GameState.new_game()
		GameState.tutorial_step = Tutorial.DONE
		GameState.fast_graphics = false
		GameState.hero["level"] = 8
		GameState.roster.add("swordsman", 14)
		GameState.roster.add("archer", 8)
		GameState.roster.add("pikeman", 6)
		GameState.war["oakmere"] = true
		GameState.skills = {"combat": 2, "leadership": 1, "trade": 0}
		GameState.scene_requested.emit("map")
		await _wait(20)
		var mp: CampaignMap = main.current
		SkillPanel.open(mp.hud._root)
		await _wait(10)
		await _shot("s0_skills")
		for n in get_tree().get_nodes_in_group("modal"):
			n.queue_free()
		GameState.start_siege("thornwall")
		await _wait(30)
		await _shot("s1_siege_start")
		var b: Battle = main.current
		b.autopilot = true
		await _wait(240)
		await _shot("s2_at_gate")
		b.set_mode("spectator")
		while b.gate_up() and not b.ended:
			await _wait(10)
		await _wait(60)
		await _shot("s3_storm")
		get_tree().quit()
		return
	if "town" in args:
		GameState.new_game()
		GameState.tutorial_step = Tutorial.DONE
		GameState.gold = 600
		GameState.scene_requested.emit("map")
		await _wait(20)
		var map: CampaignMap = main.current
		map.hud.open_settlement("brindleford")
		await _wait(8)
		await _shot("t1_town")
		SettlementMenu.open_market(map.hud._root, "brindleford")
		await _wait(8)
		await _shot("t2_market")
		SettlementMenu.open_tavern(map.hud._root, "brindleford")
		await _wait(8)
		await _shot("t3_tavern")
		for n in get_tree().get_nodes_in_group("modal"):
			n.queue_free()
		GameState.war["sunwhistle"] = true
		map.hud.open_settlement("marrowgate")
		await _wait(8)
		await _shot("t4_war_town")
		get_tree().quit()
		return
	if "overview" in args:
		GameState.new_game()
		GameState.tutorial_step = Tutorial.DONE
		GameState.scene_requested.emit("map")
		await _wait(20)
		var map: CampaignMap = main.current
		map.paused = true
		map.set_process(false)
		map.cam.far = 900.0
		map.cam.position = Vector3(0, 230, 120)
		map.cam.look_at(Vector3(0, 0, 5))
		await _wait(5)
		await _shot("o1_overview")
		map.cam.far = 300.0
		map.cam.position = Vector3(-36, 26, 43)
		map.cam.look_at(Vector3(-36, 0, 24))
		await _wait(5)
		await _shot("o2_start")
		get_tree().quit()
		return
	if "lords" in args:
		GameState.new_game()
		GameState.tutorial_step = Tutorial.DONE
		GameState.fast_graphics = false
		GameState.scene_requested.emit("map")
		await _wait(20)
		var map: CampaignMap = main.current
		map.paused = true
		map.set_process(false)
		var x := -9.0
		for l in GameState.lords:
			l["pos"] = Vector2(x, 22)
			x += 4.0
		map._sync_lords()
		for id in map.lord_nodes:
			map.lord_nodes[id].rotation.y = PI
		map.party_node.visible = false
		map.cam.position = Vector3(1, 8, 40)
		map.cam.look_at(Vector3(1, 2, 22))
		await _wait(5)
		await _shot("l1_lords")
		map.paused = false
		map.set_process(true)
		var bl := GameState.get_lord("l_barley")
		GameState.bandits[0]["size"] = 12
		GameState.start_lord_fight(bl, {"kind": "bandit", "id": GameState.bandits[0]["id"]})
		map.hud.open_lord("l_barley")
		await _wait(10)
		await _shot("l2_lord_popup")
		for n in get_tree().get_nodes_in_group("modal"):
			n.queue_free()
		GameState.roster.add("swordsman", 10)
		GameState.roster.add("archer", 6)
		GameState.hero["level"] = 6
		GameState.join_lord_battle("l_barley")
		await _wait(30)
		var b: Battle = main.current
		b.autopilot = true
		await _wait(160)
		await _shot("l3_lord_battle")
		get_tree().quit()
		return
	if "tutorial" in args:
		await _tutorial_shots()
		get_tree().quit()
		return
	if "bosses" in args:
		await _boss_shots()
		get_tree().quit()
		return
	await _shot("01_title")
	GameState.new_game()
	GameState.fast_graphics = false
	GameState.scene_requested.emit("map")
	await _wait(30)
	await _shot("02_map")
	var map: CampaignMap = main.current
	# close-ups of each kind of place
	map.paused = true
	var spots := {"town": WorldDefs.SETTLEMENTS[0]["pos"], "castle": Vector2.ZERO, "village": Vector2.ZERO, "camp": WorldDefs.HIDEOUTS[0]}
	for st in WorldDefs.SETTLEMENTS:
		if st["kind"] in ["castle", "village"]:
			spots[st["kind"]] = st["pos"]
	for k in spots:
		var sp: Vector2 = spots[k]
		map.set_process(false)
		map.party_node.visible = false
		map.cam.position = Vector3(sp.x, 9.5, sp.y + 12.0)
		map.cam.look_at(Vector3(sp.x, 1.0, sp.y))
		await _wait(5)
		await _shot("02_place_" + k)
	var pp: Vector2 = WorldDefs.get_poi("merchant")["pos"]
	map.cam.position = Vector3(pp.x, 6.0, pp.y + 7.5)
	map.cam.look_at(Vector3(pp.x, 0.8, pp.y))
	await _wait(5)
	await _shot("02_place_poi")
	map.hud.open_poi("chest_s")
	await _wait(10)
	await _shot("02_poi_popup")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	map.party_node.visible = true
	map.set_process(true)
	map.paused = false
	map.hud.open_settlement("brindleford")
	await _wait(10)
	await _shot("03_town")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	GameState.gold = 500
	GameState.recruit("brindleford", 6)
	for pair in [["swordsman", 70], ["archer", 65], ["spearman", 10], ["royal_guard", 0], ["peasant", 25]]:
		var x: Dictionary = GameState.roster.add(pair[0], 1)[0]
		x["xp"] = pair[1]
	map.hud.open_party()
	await _wait(10)
	await _shot("04_party")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	map.hud.open_encounter(GameState.bandits[0]["id"])
	await _wait(10)
	await _shot("05_encounter")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	GameState.roster.add("archer", 3)
	GameState.bandits[0]["size"] = 10
	GameState.start_battle(GameState.bandits[0]["id"])
	await _wait(20)
	await _shot("06_battle_start")
	var b: Battle = main.current
	b.autopilot = true
	await _wait(150)
	await _shot("07_battle_clash")
	b.set_mode("commander")
	await _wait(40)
	await _shot("08_battle_commander")
	while not b.ended:
		await _wait(10)
	await _wait(10)
	await _shot("09_result")
	GameState.start_skirmish(150)
	await _wait(10)
	var sb: Battle = main.current
	sb.autopilot = true
	await _wait(90)
	await _shot("10_sandbox_150")
	sb.set_mode("spectator")
	await _wait(60)
	await _shot("11_sandbox_spectator")
	sb.set_mode("hero")
	await _wait(150)
	await _shot("12_sandbox_hero_close")
	get_tree().quit()


## A real playthrough of the guided start, driving the map like a player.
func _tutorial_shots() -> void:
	GameState.new_game()
	GameState.fast_graphics = false
	GameState.scene_requested.emit("map")
	await _wait(20)
	var map: CampaignMap = main.current
	await _shot("t1_start")
	# walk toward the town by tapping the target like a player would
	var town: Vector2 = WorldDefs.SETTLEMENTS[0]["pos"]
	map.hud.move_target = WorldDefs.START_POS + Vector2(-2, -3)
	await _wait(90)
	await _shot("t2_after_move")
	map.hud.move_target = town
	for i in 300:
		await get_tree().process_frame
		if UITheme.any_modal_open(get_tree()):
			break
	await _wait(10)
	await _shot("t3_town")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	GameState.recruit("brindleford", 99)
	GameState.encounter_grace = 0.0
	map.inside_settlement = "brindleford"
	map.hud.move_target = GameState.party_pos + Vector2(8, 0)
	await _wait(60)
	await _shot("t4_fight_goal")


## Bosses and hero gear (Phase 1 chunk 3).
func _boss_shots() -> void:
	GameState.new_game()
	GameState.fast_graphics = false
	GameState.hero["level"] = 6
	GameState.inventory = ["oat_axe", "steel_plate", "lion_shield", "rick_club", "padded_tunic", "plank_shield", "blackfang_sword", "royal_plate", "sun_shield"]
	GameState.equip("oat_axe")
	GameState.equip("steel_plate")
	GameState.equip("lion_shield")
	GameState.roster.add("swordsman", 12)
	GameState.roster.add("archer", 6)
	GameState.scene_requested.emit("map")
	await _wait(20)
	var map: CampaignMap = main.current
	map.hud.open_gear()
	await _wait(30)
	await _shot("b1_gear")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	# all five bosses lined up on the map
	map.paused = true
	map.set_process(false)
	GameState.bandits.clear()
	var x := -12.0
	var cy := 22.0
	for bd in WorldDefs.BOSSES:
		GameState.bandits.append({"id": 900 + int(bd["stars"]), "pos": Vector2(x, cy), "home": Vector2(x, cy), "wander": Vector2(x, cy), "size": bd["gang"], "boss": bd["id"]})
		x += 6.0
	map._sync_bandits()
	for id in map.bandit_nodes:
		map.bandit_nodes[id].rotation.y = PI
		map.bandit_nodes[id].get_node("Label").visible = false
	map.party_node.visible = false
	map.cam.position = Vector3(0, 7, cy + 20)
	map.cam.look_at(Vector3(0, 2.0, cy))
	await _wait(5)
	await _shot("b2_boss_lineup")
	map.hud.open_encounter(905)
	await _wait(10)
	await _shot("b3_boss_encounter")
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()
	GameState.bandits = [{"id": 904, "pos": Vector2(0, 0), "home": Vector2(0, 0), "wander": Vector2(0, 0), "size": 14, "boss": "molly"}]
	GameState.start_battle(904)
	await _wait(20)
	await _shot("b4_molly_start")
	var b: Battle = main.current
	b.autopilot = true
	await _wait(200)
	await _shot("b5_molly_fight")
	while not b.ended:
		await _wait(10)
	await _wait(10)
	await _shot("b6_result")


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("shot ", name)
