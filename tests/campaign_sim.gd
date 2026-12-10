extends Node
## Long balance simulation (not part of the normal test run):
##   godot --headless --path . res://tests/campaign_sim.tscn
## A "typical player" loop of about 2 minutes: recruit, upgrade, spend skill
## points, fight the nearest gang (or the boss when one is out). Prints a timeline.

func _ready() -> void:
	await get_tree().process_frame
	GameState.new_game()
	GameState.tutorial_step = Tutorial.DONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var loop_min := 2.0
	var branches := ["combat", "leadership", "trade"]
	for loop in 60:   # 2 hours
		var t_min := (loop + 1) * loop_min
		GameState.play_time = t_min * 60.0
		for s in WorldDefs.SETTLEMENTS:
			if s["kind"] != "castle":
				GameState.recruit(s["id"], 99)
		for s in GameState.roster.soldiers.duplicate():
			if GameState.roster.is_ready_to_upgrade(s):
				var ups: Array = TroopDefs.upgrades_for(s["type"])
				GameState.upgrade_soldier(s["id"], ups[rng.randi() % ups.size()])
		while GameState.skill_points() > 0:
			GameState.learn_skill(branches[(GameState.skills.values().reduce(func(a, b): return a + b, 0)) % 3])
		for id in GameState.inventory.duplicate():
			if GameState.is_upgrade(id):
				GameState.equip(id)
		GameState.advance_time(loop_min * 60.0 * 0.6 / Balance.DAY_SECONDS * 0.75)
		var boss := GameState.boss_on_map()
		var bandit: Dictionary = boss if not boss.is_empty() else GameState.spawn_bandit_party()
		GameState.start_battle(bandit["id"])
		var c := GameState.make_battle_config()
		c["no_hud"] = true
		c["seed"] = 1000 + loop
		c["battle_size"] = mini(int(c["battle_size"]), 40)
		var b := Battle.new()
		b.configure(c)
		b.manual_step = true
		b.autopilot = true
		add_child(b)
		var tt := 0.0
		while tt < 300.0 and not b.ended:
			b.step(1.0 / 15.0)
			tt += 1.0 / 15.0
		var res := b.make_result()
		var troops := GameState.roster.count()
		var sum := GameState.apply_battle_result(res)
		b.queue_free()
		await get_tree().process_frame
		if not boss.is_empty() or loop % 10 == 9:
			print("%3d min  %-8s vs %-12s (%2d)  troops %2d/%2d  lv %2d  gold %5d  gear %s  %s" % [int(t_min), res["outcome"], ("BOSS " + boss["boss"]) if not boss.is_empty() else "bandits", bandit["size"], troops, GameState.party_limit(), GameState.hero["level"], GameState.gold, str(GameState.equipped.values()), "drop " + str(sum["items"]) if not boss.is_empty() else ""])
	get_tree().quit()
