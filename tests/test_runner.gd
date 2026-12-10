extends Node
## Headless gameplay tests. Run:
##   godot --headless --path . res://tests/test_runner.tscn
## Exits with code 0 when everything passes.

var failures: Array = []
var passes := 0
var current := ""
const TEST_SAVE := "user://test_save.json"


func _ready() -> void:
	await get_tree().process_frame
	var tests := [
		"test_v012_playtest", "test_big_map", "test_talk_to_lords", "test_join_lord_battle", "test_towns_market_food_tavern", "test_quests_and_kingdom_conquest", "test_vassal", "test_writing_pack",
		"test_roster_upgrade_rules", "test_roster_serialization", "test_recruit_costs_gold",
		"test_upgrade_costs_gold", "test_time_refills_and_spawns", "test_save_load_roundtrip",
		"test_battle_strong_army_wins", "test_battle_weak_army_loses", "test_battle_even_fight_ends",
		"test_hero_auto_attacks", "test_archers_shoot", "test_order_follow", "test_order_defend",
		"test_order_retreat", "test_order_charge", "test_battle_size_cap_and_reinforcements",
		"test_bandits_rout", "test_group_orders_and_modes", "test_formation_blocks",
		"test_big_battle_performance", "test_skirmish_config", "test_playtest_fixes", "test_points_of_interest", "test_troop_tree", "test_soft_defeat", "test_wages", "test_skills", "test_more_bandits", "test_siege", "test_castle_defence", "test_lords_and_war", "test_mercenary", "test_tutorial", "test_save_robustness", "test_pacing", "test_hero_gear", "test_bosses", "test_boss_battles", "test_auto_battle_size", "test_first_ten_minutes", "test_sfx_generated", "test_music_and_auto", "test_apply_victory", "test_apply_defeat", "test_map_bandit_chase_and_encounter",
		"test_map_enter_town_opens_menu", "test_full_loop_scene_switching",
	]
	for t in tests:
		current = t
		GameState.new_game()
		await call(t)
	_cleanup_modals()
	print("\n==== %d checks passed, %d failed ====" % [passes, failures.size()])
	for f in failures:
		print("FAIL: ", f)
	GameState.delete_save(TEST_SAVE)
	get_tree().quit(1 if failures.size() > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
	else:
		failures.append("%s: %s" % [current, msg])


func _cleanup_modals() -> void:
	for n in get_tree().get_nodes_in_group("modal"):
		n.queue_free()


# ------------------------------------------------------------ roster & economy

## Plays the core loop 6 times (recruit -> fight -> upgrade) with the real
## numbers, to check the early game feels rewarding rather than grindy.
func test_first_ten_minutes() -> void:
	var wins := 0
	var upgrades := 0
	for round_i in 6:
		var town := WorldDefs.nearest_town(GameState.party_pos)
		GameState.recruit(town["id"], 99)
		GameState.advance_time(1.2)
		var bandit := GameState.spawn_bandit_party()
		GameState.pending_battle = {"bandit_id": bandit["id"], "enemy": Balance.bandit_composition(bandit["size"], _rng(round_i))}
		var c := GameState.make_battle_config()
		c["no_hud"] = true
		c["seed"] = 100 + round_i
		var b := Battle.new()
		b.configure(c)
		b.manual_step = true
		b.autopilot = true
		add_child(b)
		run(b, 300)
		var summary := GameState.apply_battle_result(b.make_result())
		if b.outcome == "victory":
			wins += 1
		var ups := 0
		for s in GameState.roster.soldiers.duplicate():
			if GameState.roster.is_ready_to_upgrade(s):
				if GameState.upgrade_soldier(s["id"], "swordsman" if ups % 3 != 2 else "archer"):
					ups += 1
		upgrades += ups
		print("  round %d day %.1f: %s vs %d bandits, +%d gold -> %d gold, troops %d, upgraded %d, lost %d, hero lv %d" % [round_i + 1, GameState.day, b.outcome, bandit["size"], summary["gold"], GameState.gold, GameState.roster.count(), ups, summary["lost"].size(), GameState.hero["level"]])
		await finish(b)
	check(wins >= 5, "early battles are winnable (%d/6)" % wins)
	check(upgrades >= 3, "soldiers get upgrades within the first few battles (%d)" % upgrades)
	check(GameState.roster.count() >= 8, "the army grows (%d soldiers)" % GameState.roster.count())
	check(GameState.hero["level"] >= 2, "the hero levels up early")


func test_sfx_generated() -> void:
	for n in ["hit", "clang", "bow", "coin", "recruit", "victory", "defeat", "click", "horn"]:
		check(Sfx.has_sound(n), "sound '%s' generated" % n)


func test_music_and_auto() -> void:
	for n in ["map", "battle", "victory"]:
		var st = load(Sfx.MUSIC[n])
		check(st is AudioStreamOggVorbis and st.get_length() > 3.0, "music '%s' loads" % n)
	var lvl := Sfx.music_level
	Sfx.cycle_music_level()
	check(Sfx.music_level != lvl, "music level cycles")
	Sfx.music_level = lvl
	var b := make_battle(["peasant"], ["bandit"])
	b.autopilot = false
	check(b.player_controls_hero(), "player steers by default")
	b.autopilot = true
	check(not b.player_controls_hero(), "Auto lets the hero fight alone")
	await finish(b)


func test_roster_upgrade_rules() -> void:
	var r := Roster.new()
	var s: Dictionary = r.add("peasant", 1)[0]
	check(not r.upgrade(s["id"], "swordsman"), "cannot upgrade without EXP")
	r.add_xp(s["id"], 30)
	check(r.is_ready_to_upgrade(s), "ready at 30 EXP")
	check(not r.upgrade(s["id"], "bandit"), "invalid upgrade target refused")
	check(r.upgrade(s["id"], "archer"), "upgrade to archer works")
	check(r.get_soldier(s["id"])["type"] == "archer", "type changed")
	check(not r.is_ready_to_upgrade(r.get_soldier(s["id"])), "archer has no further upgrade yet")


func test_roster_serialization() -> void:
	var r := Roster.new()
	r.add("peasant", 3)
	r.add("archer", 2)
	var json := JSON.stringify(r.to_data())
	var r2 := Roster.new()
	r2.from_data(JSON.parse_string(json))
	check(r2.count() == 5, "roundtrip keeps 5 soldiers")
	check(r2.count_by_type().get("archer", 0) == 2, "roundtrip keeps types")
	check(typeof(r2.soldiers[0]["id"]) == TYPE_INT, "ids are ints after JSON")
	check(r2.next_id == r.next_id, "next_id preserved")


func test_recruit_costs_gold() -> void:
	GameState.gold = 35
	var before := GameState.roster.count()
	var got := GameState.recruit("brindleford", 99)
	check(got == 3, "35 gold buys 3 peasants at 10g (got %d)" % got)
	check(GameState.gold == 5, "gold left 5 (got %d)" % GameState.gold)
	check(GameState.roster.count() == before + 3, "roster grew by 3")
	check(GameState.recruits_available("brindleford") == 5, "stock reduced to 5")
	GameState.gold = 1000
	GameState.recruit("brindleford", 99)
	check(GameState.roster.count() == GameState.party_limit() and GameState.recruits_available("brindleford") == 5, "recruiting stops at the army limit")
	GameState.hero["level"] = 10
	GameState.recruit("brindleford", 99)
	check(GameState.recruits_available("brindleford") == 0, "cannot exceed stock")


func test_upgrade_costs_gold() -> void:
	var s: Dictionary = GameState.roster.soldiers[0]
	s["xp"] = 30
	GameState.gold = 10
	check(not GameState.upgrade_soldier(s["id"], "swordsman"), "not enough gold refuses upgrade")
	GameState.gold = 50
	check(GameState.upgrade_soldier(s["id"], "swordsman"), "upgrade with gold works")
	check(GameState.gold == 25, "upgrade cost 25 gold")


func test_time_refills_and_spawns() -> void:
	GameState.settlements["oakhaven"]["recruits"] = 0
	GameState.bandits.clear()
	GameState.advance_time(1.0)
	check(GameState.recruits_available("oakhaven") == 2, "two recruits arrive each day")
	check(GameState.bandits.size() >= 1, "bandit parties respawn when below max")


func test_save_load_roundtrip() -> void:
	GameState.gold = 777
	GameState.day = 5.5
	GameState.hero["level"] = 3
	GameState.roster.add("archer", 2)
	GameState.party_pos = Vector2(12.5, -3.0)
	GameState.battle_size = 20
	var bandit_count := GameState.bandits.size()
	check(GameState.save_game(TEST_SAVE), "save succeeds")
	GameState.new_game()
	check(GameState.load_game(TEST_SAVE), "load succeeds")
	check(GameState.gold == 777, "gold restored")
	check(is_equal_approx(GameState.day, 5.5), "day restored")
	check(GameState.hero["level"] == 3, "hero level restored")
	check(GameState.roster.count_by_type().get("archer", 0) == 2, "archers restored")
	check(GameState.party_pos.is_equal_approx(Vector2(12.5, -3.0)), "position restored")
	check(GameState.bandits.size() == bandit_count, "bandits restored")
	check(GameState.battle_size == 20, "settings restored")


# ------------------------------------------------------------ battles

func make_battle(friendly: Array, enemy: Array, hero := true, size := 10) -> Battle:
	var f: Array = []
	var id := 1000
	for t in friendly:
		f.append({"type": t, "soldier_id": id})
		id += 1
	var e: Array = []
	for t in enemy:
		e.append({"type": t})
	var b := Battle.new()
	b.configure({"friendly": f, "enemy": e, "battle_size": size, "seed": 1234, "no_hud": true,
		"hero": {"hp": 150, "damage": 16} if hero else null})
	b.manual_step = true
	b.autopilot = true
	add_child(b)
	return b


func run(b: Battle, seconds: float) -> void:
	var t := 0.0
	while t < seconds and not b.ended:
		b.step(1.0 / 30.0)
		t += 1.0 / 30.0


func finish(b: Battle) -> void:
	b.queue_free()
	await get_tree().process_frame


func _fill(t: String, n: int) -> Array:
	var a: Array = []
	for i in n:
		a.append(t)
	return a


func test_battle_strong_army_wins() -> void:
	var b := make_battle(_fill("swordsman", 10), _fill("bandit", 10))
	run(b, 180)
	check(b.ended and b.outcome == "victory", "10 swordsmen + hero beat 10 bandits (got %s)" % b.outcome)
	print("  strong army won in %.1fs, lost %d" % [b.elapsed, b.fallen.size()])
	await finish(b)


func test_battle_weak_army_loses() -> void:
	var b := make_battle(_fill("peasant", 2), _fill("bandit", 10), false)
	run(b, 180)
	check(b.ended and b.outcome == "defeat", "2 peasants lose to 10 bandits (got %s)" % b.outcome)
	await finish(b)


func test_battle_even_fight_ends() -> void:
	var wins := 0
	for seed_i in 5:
		var b := make_battle(_fill("peasant", 10), Balance.bandit_composition(10, _rng(seed_i)))
		b.rng.seed = seed_i
		run(b, 240)
		check(b.ended, "10v10 peasants vs bandits finishes within 4 minutes")
		if b.outcome == "victory":
			wins += 1
		print("  10 peasants+hero vs 10 bandits: %s in %.1fs, fallen %d, enemy killed %d" % [b.outcome, b.elapsed, b.fallen.size(), b.enemy_killed])
		await finish(b)
	check(wins >= 3, "hero + 10 peasants should usually win an even fight (%d/5)" % wins)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


func test_hero_auto_attacks() -> void:
	var b := make_battle([], ["bandit"])
	b.autopilot = false   # player-controlled with no input
	var e: BattleUnit = _enemies(b)[0]
	e.speed = 0.0
	e.damage = 0.0
	e.position = b.hero.position + Vector3(0, 0, -1.2)
	run(b, 3.0)
	check(e.hp < e.max_hp, "hero auto-attacks an enemy in range without input")
	await finish(b)


func test_archers_shoot() -> void:
	var b := make_battle(_fill("archer", 5), ["bandit"], false)
	b.set_order("defend")
	var e: BattleUnit = _enemies(b)[0]
	e.speed = 0.0
	e.max_hp = 1000.0
	e.hp = 1000.0
	e.position = b._team_centroid(0) - Vector3(0, 0, 8)
	run(b, 6.0)
	check(e.hp < 1000.0, "archers hit a target in range with arrows")
	await finish(b)


func _enemies(b: Battle) -> Array:
	return b.units.filter(func(u): return u.team == 1)


func _friends(b: Battle) -> Array:
	return b.units.filter(func(u): return u.team == 0 and not u.is_hero)


func _freeze_far_enemy(b: Battle) -> void:
	for e in _enemies(b):
		e.speed = 0.0
		e.attack_range = 0.0
		e.position = Vector3(b.field.x, 0, -b.field.y)


func _avg_dist(list: Array, p: Vector3) -> float:
	var s := 0.0
	for u in list:
		s += u.position.distance_to(p)
	return s / maxf(1, list.size())


func test_order_follow() -> void:
	var b := make_battle(_fill("peasant", 6), ["bandit"])
	b.autopilot = false
	_freeze_far_enemy(b)
	b.set_order("follow")
	b.hero.position = Vector3(-15, 0, 5)
	run(b, 8.0)
	var d := _avg_dist(_friends(b), b.hero.position)
	check(d < 5.0, "troops gather around the hero when following (avg %.1f)" % d)
	await finish(b)


func test_order_defend() -> void:
	var b := make_battle(_fill("peasant", 6), ["bandit"])
	b.autopilot = false
	_freeze_far_enemy(b)
	b.hero.position = Vector3(10, 0, 8)
	b.set_order("defend")
	var anchor := b.defend_anchor
	b.hero.position = Vector3(-15, 0, -5)   # hero walks away
	run(b, 8.0)
	var d := _avg_dist(_friends(b), anchor)
	check(d < 5.0, "troops hold position at the anchor (avg %.1f)" % d)
	await finish(b)


func test_order_retreat() -> void:
	var b := make_battle(_fill("peasant", 6), ["bandit"])
	b.autopilot = false
	_freeze_far_enemy(b)
	b.hero.position = Vector3(0, 0, -5)
	for u in _friends(b):
		u.position = Vector3(u.position.x, 0, -3)
	b.set_order("retreat")
	run(b, 8.0)
	var ok := true
	for u in _friends(b):
		if u.position.z < b.field.y - 3.5:
			ok = false
	check(ok, "troops fall back to the rear edge on retreat")
	await finish(b)


func test_order_charge() -> void:
	var b := make_battle(_fill("peasant", 6), ["bandit"])
	b.autopilot = false
	var e: BattleUnit = _enemies(b)[0]
	e.speed = 0.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.position = Vector3(15, 0, -12)
	b.set_order("charge")
	run(b, 10.0)
	var d := _avg_dist(_friends(b), e.position)
	check(d < 3.5, "troops charge the enemy anywhere on the field (avg %.1f)" % d)
	check(e.hp < 5000.0, "charging troops attack")
	await finish(b)


func test_battle_size_cap_and_reinforcements() -> void:
	var b := make_battle(_fill("swordsman", 30), _fill("bandit", 30), true, 10)
	check(_friends(b).size() == 10, "only 10 friendly soldiers on field at start")
	check(_enemies(b).size() == 10, "only 10 enemies on field at start")
	check(b.reserves[0].size() == 20 and b.reserves[1].size() == 20, "rest wait in reserve")
	run(b, 400)
	check(b.ended, "30v30 with cap 10 finishes")
	check(b.enemy_killed > 10, "enemy reinforcements entered the field (killed %d)" % b.enemy_killed)
	print("  30v30 (cap 10): %s in %.1fs, deployed %d, enemy killed %d" % [b.outcome, b.elapsed, b.deployed.size(), b.enemy_killed])
	await finish(b)


func test_group_orders_and_modes() -> void:
	var b := make_battle(_fill("peasant", 4) + _fill("archer", 4), ["bandit"])
	b.autopilot = false
	_freeze_far_enemy(b)
	b.set_order("defend", "archers")
	b.set_order("charge", "infantry")
	check(b.orders["archers"] == "defend" and b.orders["infantry"] == "charge", "orders per group")
	b.set_mode("spectator")
	check(not b.player_controls_hero(), "spectator: hero fights on its own")
	b.set_mode("commander")
	check(not b.player_controls_hero(), "commander: hero fights on its own")
	b.set_mode("hero")
	check(b.player_controls_hero(), "hero mode: player steers")
	await finish(b)


func test_formation_blocks() -> void:
	var b := make_battle(_fill("swordsman", 20) + _fill("archer", 10), ["bandit"], true, 40)
	_freeze_far_enemy(b)
	var max_inf := -INF
	var min_arc := INF
	for u in _friends(b):
		if u.ranged:
			min_arc = minf(min_arc, u.slot_offset.z)
		else:
			max_inf = maxf(max_inf, u.slot_offset.z)
	check(min_arc > max_inf, "archers form up behind the infantry block")
	b.autopilot = false
	b.set_order("follow")
	run(b, 6.0)
	var err := 0.0
	for u in _friends(b):
		err += u.position.distance_to(b.hero.position + u.slot_offset)
	err /= _friends(b).size()
	check(err < 1.2, "soldiers settle into their block positions (avg error %.2f)" % err)
	await finish(b)


func test_big_battle_performance() -> void:
	var b := make_battle(_fill("swordsman", 80) + _fill("archer", 40) + _fill("peasant", 30), Balance.bandit_composition(150, _rng(3)), true, 150)
	b.crowd.update_all(0.016, b.cam)
	check(_friends(b).size() == 150 and _enemies(b).size() == 150, "300 soldiers on the field")
	var frames := 0
	var t0 := Time.get_ticks_usec()
	var worst := 0
	var crowd_us := 0
	while frames < 600 and not b.ended:
		var f0 := Time.get_ticks_usec()
		b.step(1.0 / 30.0)
		var c0 := Time.get_ticks_usec()
		b.crowd.update_all(1.0 / 30.0, b.cam)
		crowd_us += Time.get_ticks_usec() - c0
		worst = maxi(worst, Time.get_ticks_usec() - f0)
		frames += 1
	var avg_ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	print("  150v150: %.2f ms per frame on average (drawing prep %.2f ms, worst %.1f ms) over %d frames, killed %d" % [avg_ms, crowd_us / 1000.0 / frames, worst / 1000.0, frames, b.enemy_killed])
	check(avg_ms < 12.0, "300-soldier battle logic + drawing prep under 12 ms a frame natively (%.2f)" % avg_ms)
	run(b, 600)
	check(b.ended, "the 150v150 battle finishes")
	await finish(b)


func test_skirmish_config() -> void:
	GameState.pending_battle = {"skirmish": true, "size": 100}
	var c := GameState.make_battle_config()
	check(c["friendly"].size() == 100, "sandbox gives you 100 soldiers")
	check(c["enemy"].size() == 100, "sandbox sides are equal")
	check(c["battle_size"] <= GameState.effective_battle_size(), "sandbox only fields the safe number at once; the rest reinforce")
	check(c.get("skirmish", false), "sandbox flagged so the save is untouched")
	GameState.pending_battle = {}


func test_playtest_fixes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var kinds := {}
	for t in Balance.bandit_composition(40, r):
		kinds[t] = true
	check(kinds.has("bandit_archer") and kinds.has("bandit_brute") and kinds.has("bandit_scout") and kinds.has("bandit_chief"), "big gangs mix archers, brutes, scouts and a boss")
	var px: int = TroopDefs.get_def("peasant")["upgrade_xp"]
	check(px > Balance.XP_PER_BATTLE + 3 + Balance.XP_PER_KILL and px <= 2 * (Balance.XP_PER_BATTLE + 3), "playtest pacing: a peasant needs two small fights for tier 2, not one")
	var b := Battle.new()
	b.outcome = "victory"
	b.enemy_total = 6
	b.enemy_killed = 4
	check(b.make_result()["enemy_beaten"] == 6, "routed bandits count as beaten")
	b.free()


func test_wages() -> void:
	GameState.roster.add("royal_guard", 4)
	check(GameState.daily_wages() == 8, "soldiers cost wages by tier (%d)" % GameState.daily_wages())
	GameState.gold = 100
	GameState.advance_time(1.0)
	check(GameState.gold == 92, "wages are paid each day")
	GameState.gold = 0
	var n := GameState.roster.count()
	GameState.advance_time(1.0)
	check(GameState.roster.count() == n - 1, "with no gold, a soldier walks off")


func test_skills() -> void:
	check(GameState.skill_points() == 0, "no skill points at level 1")
	GameState.hero["level"] = 6
	check(GameState.skill_points() == 5, "one point per level")
	var dmg := GameState.hero_damage()
	var lim := GameState.party_limit()
	var cost := GameState.price(10)
	check(GameState.learn_skill("combat") and GameState.hero_damage() == dmg + 3, "Combat adds damage")
	check(GameState.learn_skill("leadership") and GameState.party_limit() == lim + 3, "Leadership grows the army")
	check(GameState.learn_skill("trade") and GameState.price(100) == 92 and cost == 10, "Trade makes things cheaper")
	GameState.learn_skill("combat")
	GameState.learn_skill("combat")
	check(not GameState.learn_skill("combat"), "can't spend more points than you have")
	GameState.save_game(TEST_SAVE)
	GameState.new_game()
	GameState.load_game(TEST_SAVE)
	check(GameState.skill("combat") == 3 and GameState.skill_points() == 0, "skills are saved")


func test_more_bandits() -> void:
	check(GameState.bandits.size() >= 8, "plenty of bandit gangs from the start (%d)" % GameState.bandits.size())
	GameState.bandits.clear()
	GameState.advance_time(2.0)
	check(GameState.bandits.size() >= 5, "gangs come back quickly (%d after 2 days)" % GameState.bandits.size())


func test_siege() -> void:
	check(not GameState.can_siege("thornwall"), "you can't besiege a castle you're at peace with")
	GameState.war["oakmere"] = true
	check(GameState.can_siege("thornwall"), "at war, Castle Thornwall can be besieged")
	GameState.start_siege("thornwall")
	var c := GameState.make_battle_config()
	check(c.get("siege", false) and c["enemy"].size() == GameState.garrison_of("thornwall"), "the garrison defends the walls")
	c["no_hud"] = true
	c["seed"] = 5
	c["friendly"] = []
	for i in 40:
		c["friendly"].append({"type": ["swordsman", "royal_guard", "archer", "pikeman"][i % 4], "soldier_id": -1})
	c["battle_size"] = 60
	c["hero"] = {"hp": 600, "damage": 30, "level": 8}
	var b := Battle.new()
	b.configure(c)
	b.manual_step = true
	b.autopilot = true
	add_child(b)
	check(b.gate_up(), "the gate starts closed")
	var crossed_early := false
	for k in 30 * 40:
		b.step(1.0 / 30.0)
		if b.gate_up():
			for u in b.units:
				if u.team == 0 and u.is_active() and u.position.z < b.wall_z:
					crossed_early = true
		if b.ended:
			break
	check(not crossed_early, "nobody walks through the wall while the gate stands")
	check(not b.gate_up(), "the attackers break the gate")
	run(b, 300)
	var res := b.make_result()
	print("  siege: %s in %ds, gate %d" % [res["outcome"], int(res["duration"]), int(b.gate_hp)])
	await finish(b)
	check(res["outcome"] == "victory", "a strong army takes the castle")
	var sum := GameState.apply_battle_result(res)
	check(GameState.owner_of("thornwall") == "player" and sum.get("castle", "") != "", "the castle is yours after the siege")
	var g := GameState.gold
	GameState.advance_time(1.0)
	check(GameState.gold >= g + Balance.CASTLE_INCOME - GameState.daily_wages(), "your castle pays you every day")
	GameState.save_game(TEST_SAVE)
	GameState.new_game()
	GameState.load_game(TEST_SAVE)
	check(GameState.owner_of("thornwall") == "player", "castle ownership is saved")
	GameState.pending_battle = {}


func test_castle_defence() -> void:
	GameState.settlements["thornwall"]["owner"] = "player"
	GameState.war["oakmere"] = true
	GameState.roster.add("royal_guard", 12)
	check(GameState.station_troops("thornwall", 12) == 12 and GameState.castle_troops("thornwall").size() == 12, "you can leave soldiers to guard your castle")
	var l := GameState.get_lord("l_pudding")
	l["size"] = 20
	l["target"] = "thornwall"
	l["siege_until"] = GameState.day + 0.5
	GameState.advance_time(1.0)
	check(GameState.owner_of("thornwall") == "player" and not GameState.lord_active(l), "a strong garrison holds the castle")
	GameState.take_troops("thornwall")
	l["down_until"] = 0.0
	l["size"] = 30
	l["target"] = "thornwall"
	l["siege_until"] = GameState.day + 0.5
	GameState.advance_time(1.0)
	check(GameState.owner_of("thornwall") == "oakmere", "an empty castle is retaken")
	GameState.save_game(TEST_SAVE)
	GameState.load_game(TEST_SAVE)
	check(GameState.owner_of("thornwall") == "oakmere", "the new owner is saved")


func test_mercenary() -> void:
	check(GameState.factions_at_war("oakmere", "moonthorn"), "Oakmere and Moonthorn start at war")
	GameState.hero["level"] = 4
	check(GameState.take_contract("oakmere"), "you can sign up as Oakmere's mercenary")
	check(GameState.at_war("moonthorn") and not GameState.at_war("oakmere"), "you join Oakmere's war with Moonthorn")
	check(not GameState.take_contract("sunwhistle"), "only one contract at a time")
	var g := GameState.gold
	GameState.advance_time(1.0)
	check(GameState.gold >= g + GameState.merc_wage() - GameState.daily_wages() - 1, "mercenaries get paid every day")
	GameState.pending_battle = {"lord_id": "l_hex", "enemy_name": "x"}
	var sum := GameState.apply_battle_result({"outcome": "victory", "fallen": [], "deployed": [], "kills": {}, "enemy_killed": 12, "enemy_beaten": 12, "enemy_total": 12})
	check(sum.get("bounty", 0) > 0, "beating an enemy lord pays a bounty")
	GameState.save_game(TEST_SAVE)
	GameState.load_game(TEST_SAVE)
	check(GameState.merc["faction"] == "oakmere" and GameState.factions_at_war("moonthorn", "oakmere"), "contracts and kingdom wars are saved")
	GameState.advance_time(GameState.MERC_DAYS + 1)
	check(GameState.merc["faction"] == "" and not GameState.at_war("moonthorn"), "when the contract ends, its war ends for you too")
	GameState.pending_battle = {}


func test_lords_and_war() -> void:
	check(GameState.lords.size() == FactionDefs.LORDS.size(), "lords roam the map from the start")
	var l: Dictionary = GameState.get_lord("l_gloom")
	check(not GameState.at_war("moonthorn"), "you start at peace with every kingdom")
	GameState.start_lord_battle("l_gloom")
	check(GameState.at_war("moonthorn"), "attacking a lord starts a war with their kingdom")
	var c := GameState.make_battle_config()
	check(c["enemy"].size() == l["size"] and c["enemy"][0]["faction"] == "moonthorn" and c.has("enemy_name"), "the lord's army is made of their nation's troops")
	check(GameState.recruit("oakhaven", 1) == 0, "their towns won't let you recruit during the war")
	# a real battle with faction-styled troops
	c["no_hud"] = true
	c["seed"] = 9
	c["friendly"] = []
	for i in 30:
		c["friendly"].append({"type": "royal_guard", "soldier_id": -1})
	var b := Battle.new()
	b.configure(c)
	b.manual_step = true
	b.autopilot = true
	add_child(b)
	check(b.units.any(func(u): return u.team == 1 and u.faction == "moonthorn"), "enemy soldiers carry their kingdom's look")
	run(b, 300)
	var res := b.make_result()
	await finish(b)
	var g := GameState.gold
	var sum := GameState.apply_battle_result(res)
	check(res["outcome"] == "victory" and sum.get("lord", "") == l["name"] and GameState.gold > g + 60, "beating a lord pays well")
	check(not GameState.lord_active(l), "a beaten lord goes home for a while")
	GameState.advance_time(5.0)
	check(GameState.lord_active(l), "and comes back a few days later")
	GameState.gold = 1000
	check(GameState.make_peace("moonthorn") and not GameState.at_war("moonthorn"), "you can buy peace")
	GameState.war["sunwhistle"] = true
	GameState.save_game(TEST_SAVE)
	GameState.new_game()
	GameState.load_game(TEST_SAVE)
	check(GameState.at_war("sunwhistle") and GameState.lords.size() == FactionDefs.LORDS.size(), "wars and lords are saved")
	for f in FactionDefs.FACTIONS:
		var meshes := ChibiFactory.crowd_meshes("swordsman", 1, f)
		check(meshes.size() == 2, "%s troops have their own look" % f)


func test_tutorial() -> void:
	check(GameState.tutorial_step == 0 and Tutorial.text(0) != "", "a new game starts the guided tips")
	Tutorial.advance()
	check(GameState.tutorial_step == 0, "nothing is skipped before the player moves")
	GameState.party_pos = WorldDefs.START_POS + Vector2(5, 0)
	Tutorial.advance()
	check(Tutorial.STEPS[GameState.tutorial_step] == "town" and Tutorial.target(GameState.tutorial_step) is Vector2, "next: walk to town, with an arrow")
	GameState.recruit("brindleford", 99)
	Tutorial.advance()
	check(Tutorial.STEPS[GameState.tutorial_step] == "fight", "recruiting moves on to the first fight")
	var tgt = Tutorial.target(GameState.tutorial_step)
	check(tgt is Vector2, "the arrow points at a bandit gang")
	var b: Dictionary = GameState.bandits[0]
	GameState.pending_battle = {"bandit_id": b["id"]}
	GameState.apply_battle_result({"outcome": "victory", "fallen": [], "deployed": [], "kills": {}, "enemy_killed": 4, "enemy_beaten": 4, "enemy_total": 4})
	check(GameState.inventory.size() >= 1, "the first win always gives a piece of gear to try on")
	Tutorial.advance()
	check(Tutorial.STEPS[GameState.tutorial_step] == "upgrade", "then: upgrade a soldier")
	var s: Dictionary = GameState.roster.soldiers[0]
	s["xp"] = 99
	GameState.gold = 500
	GameState.upgrade_soldier(s["id"], "swordsman")
	Tutorial.advance()
	check(Tutorial.STEPS[GameState.tutorial_step] == "hero", "then: open the Hero screen")
	GameState.gear_opened = true
	Tutorial.advance()
	check(Tutorial.STEPS[GameState.tutorial_step] == "chest" and Tutorial.target(GameState.tutorial_step) is Vector2, "then: find a chest")
	GameState.use_poi("chest_w")
	Tutorial.advance()
	check(GameState.tutorial_step == Tutorial.DONE, "the tips finish after the chest")
	# old saves skip the tips
	var d := GameState.to_data()
	d.erase("tutorial_step")
	GameState.from_data(d)
	check(GameState.tutorial_step == Tutorial.DONE, "saves from older versions don't restart the tips")
	GameState.pending_battle = {}


func test_save_robustness() -> void:
	# a v0.5-style save: no gear, bosses, play time or tutorial keys
	var old := {"version": 1, "gold": 300, "day": 12.5, "hero": {"name": "You", "level": 4, "xp": 10},
		"roster": {"next_id": 3, "soldiers": [{"id": 1, "type": "swordsman", "name": "Bram", "xp": 5, "kills": 2}, {"id": 7, "type": "dragon_rider", "name": "Odd"}]},
		"party_pos": [1, 2], "bandits": [{"id": 4, "size": 6, "pos": [3, 4], "home": [3, 4], "wander": [3, 4]}, {"oops": true}],
		"settlements": {"brindleford": {"recruits": 3}}, "captured": [{"id": 2, "type": "peasant", "name": "Pip"}]}
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	check(GameState.load_game(TEST_SAVE), "an old save loads")
	check(GameState.gold == 300 and GameState.hero["level"] == 4 and GameState.roster.count() == 2, "old progress is kept")
	check(GameState.roster.get_soldier(7)["type"] == "peasant", "unknown troop types become peasants instead of crashing")
	check(GameState.bandits.size() == 1 and GameState.next_bandit_id >= 5, "broken bandit entries are skipped and ids stay unique")
	check(GameState.roster.next_id >= 8, "new soldiers never reuse an old id")
	check(GameState.equipped["weapon"] == "" and GameState.play_time == 0.0, "missing new fields get safe defaults")
	# a damaged save falls back to the backup
	GameState.gold = 777
	GameState.save_game(TEST_SAVE)
	GameState.save_game(TEST_SAVE)
	f = FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string("{\"gold\": 12, broken")
	f.close()
	GameState.gold = 1
	check(GameState.load_game(TEST_SAVE) and GameState.gold == 777, "a damaged save loads the backup copy")
	GameState.delete_save(TEST_SAVE)
	check(not FileAccess.file_exists(TEST_SAVE + ".bak"), "deleting a save removes its backup too")


## Simulates a typical player against the vision targets (docs/VISION.md):
## first win in about 5 minutes with 3-5 troops, Runt Rick at 30 minutes with
## an army of roughly 10-15 that can beat him. One loop = walk + fight + menus,
## about 2 minutes of real play.
func test_pacing() -> void:
	var loop_min := 2.0
	var first_win_min := -1.0
	var troops_at_first := 0
	var rng := _rng(3)
	for loop in 15:
		var town := WorldDefs.nearest_town(GameState.party_pos)
		GameState.recruit(town["id"], 99)
		for s in GameState.roster.soldiers.duplicate():
			if GameState.roster.is_ready_to_upgrade(s):
				var ups: Array = TroopDefs.upgrades_for(s["type"])
				GameState.upgrade_soldier(s["id"], ups[rng.randi() % ups.size()])
		GameState.advance_time(loop_min * 60.0 * 0.6 / Balance.DAY_SECONDS * 0.75)
		var bandit := GameState.spawn_bandit_party()
		GameState.start_battle(bandit["id"])
		var c := GameState.make_battle_config()
		c["no_hud"] = true
		c["seed"] = 300 + loop
		var b := Battle.new()
		b.configure(c)
		b.manual_step = true
		b.autopilot = true
		add_child(b)
		run(b, 300)
		var troops := GameState.roster.count()
		GameState.apply_battle_result(b.make_result())
		var won := b.outcome == "victory"
		await finish(b)
		if won and first_win_min < 0:
			first_win_min = (loop + 1) * loop_min
			troops_at_first = troops
	var army := GameState.roster.count()
	print("  pacing: first win ~%.0f min with %d troops; at 30 min: %d troops, hero lv %d, day %.1f" % [first_win_min, troops_at_first, army, GameState.hero["level"], GameState.day])
	check(first_win_min > 0 and first_win_min <= 6, "the first win comes within about 5 minutes")
	check(troops_at_first >= 3 and troops_at_first <= 12, "the first fight is a small one (%d troops)" % troops_at_first)
	check(army >= 10 and army <= 30, "by Runt Rick (30 min) the army is around 10-15+ (%d)" % army)
	GameState.pending_battle = {}


func test_hero_gear() -> void:
	var hp0 := GameState.hero_max_hp()
	var dmg0 := GameState.hero_damage()
	GameState.inventory = ["rick_club", "chainmail", "kite_shield", "iron_sword"]
	check(GameState.is_upgrade("rick_club"), "found gear counts as an upgrade over empty slots")
	check(GameState.equip("rick_club") and GameState.equip("chainmail") and GameState.equip("kite_shield"), "the hero can equip a weapon, armour and a shield")
	check(GameState.hero_damage() == dmg0 + 7 and GameState.hero_max_hp() == hp0 + 85 + 45, "gear adds damage and HP")
	check(GameState.hero_armor() == TroopDefs.get_def("hero")["armor"] + 2, "a shield adds armour")
	check(not GameState.is_upgrade("iron_sword"), "a worse sword is not flagged as an upgrade")
	GameState.equip("iron_sword")
	check(GameState.equipped["weapon"] == "iron_sword" and "rick_club" in GameState.inventory, "swapping puts the old weapon back in the bag")
	var g := GameState.gold
	check(GameState.sell_item("rick_club") == 80 and GameState.gold == g + 80, "selling gear gives gold")
	# the look changes with gear
	var plain := ChibiFactory.build("hero", 0, false, 1)
	var geared := ChibiFactory.build("hero", 0, false, 1, GameState.equipped)
	check(_count_meshes(geared) > _count_meshes(plain), "gear visibly adds to the hero model")
	plain.free()
	geared.free()
	var cfg := GameState.make_battle_config()
	check(cfg["hero"]["gear"]["armour"] == "chainmail" and cfg["hero"]["armor"] == GameState.hero_armor(), "battles get the hero's gear and armour")
	GameState.save_game(TEST_SAVE)
	GameState.new_game()
	GameState.load_game(TEST_SAVE)
	check(GameState.equipped["shield"] == "kite_shield" and GameState.equipped["weapon"] == "iron_sword" and GameState.inventory.is_empty(), "gear is saved and loaded")
	for id in ItemDefs.ITEMS:
		var m := ChibiFactory.build("hero", 0, false, 10, {ItemDefs.ITEMS[id]["slot"]: id})
		check(m != null, "item %s builds" % id)
		m.free()


func _count_meshes(n: Node) -> int:
	var c := 1 if n is MeshInstance3D else 0
	for ch in n.get_children():
		c += _count_meshes(ch)
	return c


func test_bosses() -> void:
	GameState.play_time = 0.0
	GameState.advance_time(0.1)
	check(GameState.boss_on_map().is_empty(), "no boss right at the start")
	check(GameState.boss_minutes_left() == 30, "Runt Rick is due after 30 minutes of play")
	GameState.play_time = 31 * 60.0
	GameState.advance_time(0.01)
	var b := GameState.boss_on_map()
	check(b.get("boss", "") == "rick", "Runt Rick shows up after 30 minutes")
	GameState.start_battle(b["id"])
	check(GameState.pending_battle["enemy"][0] == "boss_rick" and not "bandit_chief" in GameState.pending_battle["enemy"], "Rick leads his own gang")
	GameState.save_game(TEST_SAVE)
	GameState.load_game(TEST_SAVE)
	check(GameState.boss_on_map().get("boss", "") == "rick", "boss gangs survive save and load")
	b = GameState.boss_on_map()
	GameState.pending_battle = {"bandit_id": b["id"], "boss": "rick"}
	var sum := GameState.apply_battle_result({"outcome": "victory", "fallen": [], "deployed": [], "kills": {}, "enemy_killed": 11, "enemy_beaten": 11, "enemy_total": 11})
	check("rick_club" in sum["items"] and "rick_club" in GameState.inventory, "Rick drops his spiked club")
	check(GameState.bosses_beaten == ["rick"] and GameState.next_boss()["id"] == "tony", "Fat Tony is next")
	GameState.advance_time(0.01)
	check(GameState.boss_on_map().is_empty(), "Tony waits until 90 minutes")
	var last := -1
	for bd in WorldDefs.BOSSES:
		var r := int(ItemDefs.get_item(bd["drop"])["rarity"])
		check(r >= last and ItemDefs.ITEMS.has(bd["drop"]), "%s drops a %s item" % [bd["name"], ItemDefs.RARITY_NAMES[r]])
		last = r
		var m := ChibiFactory.build(bd["type"], 1)
		check(m != null, "%s has a model" % bd["name"])
		m.free()
	GameState.pending_battle = {}


## Rick should be beatable by a typical 30-minute army; Blackfang should crush it.
func test_boss_battles() -> void:
	var army: Array = _fill("peasant", 5) + _fill("swordsman", 5) + _fill("archer", 4) + _fill("spearman", 2)
	var rng := _rng(7)
	var wins := 0
	for i in 3:
		var foes := Balance.bandit_composition(10, rng)
		foes.erase("bandit_chief")
		foes.push_front("boss_rick")
		var b := make_battle(army, foes, true, 30)
		b.cfg["hero"] = {"hp": 335, "damage": 22, "level": 4}
		b.rng.seed = 50 + i
		check(b.boss_unit != null and b.boss_unit.node != null, "Rick gets a detailed model on the field")
		run(b, 300)
		if b.outcome == "victory":
			wins += 1
		await finish(b)
	check(wins >= 2, "a 30-minute army usually beats Runt Rick (%d of 3)" % wins)
	var foes2 := Balance.bandit_composition(60, rng)
	foes2.push_front("boss_blackfang")
	var b2 := make_battle(army, foes2, true, 30)
	run(b2, 300)
	check(b2.outcome == "defeat", "Blackfang is far too strong for an early army")
	await finish(b2)
	# Molly's bombs hurt everyone near where they land
	var b3 := make_battle(_fill("swordsman", 12), ["boss_molly"], false, 20)
	var molly: BattleUnit = b3.boss_unit
	var hurt := false
	for k in 300:
		b3.step(1.0 / 30.0)
		var n := 0
		for u in b3.units:
			if u.team == 0 and u.hp < u.max_hp:
				n += 1
		if n >= 2 and molly.kills >= 0:
			hurt = true
			break
	check(hurt, "Molly's bombs hit several soldiers at once")
	await finish(b3)


func test_soft_defeat() -> void:
	GameState.new_game()
	GameState.gold = 1000
	GameState.hero["level"] = 4
	var ids: Array = []
	for s in GameState.roster.add("swordsman", 40):
		ids.append(s["id"])
	GameState.pending_battle = {"bandit_id": GameState.bandits[0]["id"]}
	var sum := GameState.apply_battle_result({"outcome": "defeat", "fallen": ids, "deployed": ids, "kills": {}, "enemy_killed": 0})
	check(sum["escaped"].size() > 5 and sum["captured"].size() > 0, "after a defeat many soldiers escape and some are captured")
	check(GameState.roster.count() >= 40 * 0.4, "a defeat keeps a good part of the army (%d of 43 left)" % GameState.roster.count())
	check(GameState.hero["level"] == 4, "the hero keeps their level")
	check(GameState.gold >= 750, "only a little gold is lost")
	var held := GameState.captured.size()
	GameState.pending_battle = {"bandit_id": GameState.bandits[0]["id"]}
	var win := GameState.apply_battle_result({"outcome": "victory", "fallen": [], "deployed": [], "kills": {}, "enemy_killed": 3, "enemy_beaten": 3})
	check(win["rescued"].size() == held and GameState.captured.is_empty(), "the next victory frees captured soldiers")
	GameState.pending_battle = {}


func test_troop_tree() -> void:
	GameState.new_game()
	GameState.gold = 1000
	var s: Dictionary = GameState.roster.add("peasant", 1)[0]
	s["xp"] = 30
	check(GameState.upgrade_soldier(s["id"], "spearman"), "peasant can become a spearman")
	s["xp"] = 60
	check(GameState.upgrade_soldier(s["id"], "pikeman") and s["type"] == "pikeman", "spearman becomes a pikeman (tier 3)")
	for pair in [["swordsman", "royal_guard"], ["swordsman", "berserker"], ["archer", "longbowman"]]:
		check(pair[1] in TroopDefs.upgrades_for(pair[0]), "%s can become %s" % pair)
	var t3 := TroopDefs.get_def("royal_guard")
	var t2 := TroopDefs.get_def("swordsman")
	check(t3["hp"] > t2["hp"] and t3["damage"] > t2["damage"] and t3["armor"] > t2["armor"], "tier 3 simply has better stats than tier 2")
	var names := {}
	for x in GameState.roster.add("peasant", 40):
		names[x["name"]] = true
	check(names.size() == 40, "every recruit gets a unique name")


func test_points_of_interest() -> void:
	GameState.new_game()
	var g0 := GameState.gold
	check(GameState.poi_ready("chest_w"), "chest starts ready")
	check(GameState.use_poi("chest_w") != "" and GameState.gold > g0, "opening a chest gives gold")
	check(not GameState.poi_ready("chest_w"), "chest is empty until it refills")
	GameState.day += 8
	check(GameState.poi_ready("chest_w"), "chest refills after a week")
	var n := GameState.roster.count()
	GameState.use_poi("traveller")
	check(GameState.roster.count() == n + 1, "the lost traveller joins your army")
	GameState.gold = 100
	check(GameState.buy_from_merchant("archer") and GameState.gold == 65, "the merchant sells an archer for 35 gold")
	var d := GameState.to_data()
	GameState.from_data(JSON.parse_string(JSON.stringify(d)))
	check(GameState.pois_used.has("chest_w"), "used places are remembered in saves")


func test_auto_battle_size() -> void:
	GameState.battle_size = 0
	GameState.auto_cap = 60
	GameState.report_battle_fps(30.0, 60)
	check(GameState.auto_cap == 45, "auto size shrinks when battles stutter")
	GameState.report_battle_fps(60.0, 45)
	check(GameState.auto_cap == 56, "auto size grows when battles are smooth")
	GameState.report_battle_fps(60.0, 10)
	check(GameState.auto_cap == 56, "small battles don't change it")
	check(GameState.effective_battle_size() == 56, "Auto uses the learned size")
	GameState.battle_size = 10


func test_bandits_rout() -> void:
	var b := make_battle(_fill("swordsman", 10), _fill("bandit", 8))
	run(b, 180)
	check(b.enemies_routed, "bandits run away when they are nearly beaten")
	await finish(b)


# ------------------------------------------------------------ results

func test_apply_victory() -> void:
	GameState.bandits.clear()
	var bandit := GameState.spawn_bandit_party()
	GameState.pending_battle = {"bandit_id": bandit["id"], "enemy": []}
	var ids: Array = GameState.roster.soldiers.map(func(s): return s["id"])
	var gold_before := GameState.gold
	var res := {"outcome": "victory", "enemy_killed": 6, "fallen": [], "kills": {ids[0]: 2}, "deployed": ids, "hero_kills": 3}
	var summary := GameState.apply_battle_result(res)
	check(GameState.gold > gold_before + 36, "victory pays gold + loot")
	check(GameState.get_bandit(bandit["id"]).is_empty(), "beaten bandit party removed from map")
	check(GameState.roster.get_soldier(ids[0])["xp"] == Balance.XP_PER_BATTLE + 2 * Balance.XP_PER_KILL, "killer gets bonus EXP")
	check(GameState.roster.get_soldier(ids[1])["xp"] == Balance.XP_PER_BATTLE, "survivor gets battle EXP")
	check(GameState.hero["xp"] > 0 or GameState.hero["level"] > 1, "hero gains EXP")
	check(summary["loot"].size() >= 1, "loot listed")


func test_apply_defeat() -> void:
	var bandit := GameState.spawn_bandit_party()
	GameState.pending_battle = {"bandit_id": bandit["id"], "enemy": []}
	GameState.gold = 100
	var ids: Array = GameState.roster.soldiers.map(func(s): return s["id"])
	GameState.apply_battle_result({"outcome": "defeat", "enemy_killed": 0, "fallen": ids, "kills": {}, "deployed": ids, "hero_kills": 0})
	check(GameState.gold == 80, "defeat loses 20% gold")
	check(GameState.roster.count() < ids.size() + 1, "fallen soldiers may be lost")
	var town := WorldDefs.nearest_town(GameState.party_pos)
	check(GameState.party_pos.distance_to(town["pos"]) < 8.0, "party wakes up near a town")


# ------------------------------------------------------------ campaign map

func test_map_bandit_chase_and_encounter() -> void:
	var m := CampaignMap.new()
	add_child(m)
	await get_tree().process_frame
	m.set_process(false)
	GameState.encounter_grace = 0.0
	GameState.stats["battles_won"] = 1   # fresh starts are protected; this tests a seasoned party
	GameState.party_pos = Vector2(20, 30)
	m.inside_settlement = ""
	var b: Dictionary = GameState.bandits[0]
	b["pos"] = Vector2(30, 30)
	var d0: float = b["pos"].distance_to(GameState.party_pos)
	for i in 30:
		m.step(1.0 / 30.0, Vector2.ZERO)
	var d1: float = b["pos"].distance_to(GameState.party_pos)
	check(d1 < d0 - 3.0, "bandits chase a nearby player (%.1f -> %.1f)" % [d0, d1])
	for i in 90:
		m.step(1.0 / 30.0, Vector2.ZERO)
		if UITheme.any_modal_open(get_tree()):
			break
	check(UITheme.any_modal_open(get_tree()), "being caught opens the encounter window")
	_cleanup_modals()
	m.queue_free()
	await get_tree().process_frame


func test_map_enter_town_opens_menu() -> void:
	var m := CampaignMap.new()
	add_child(m)
	await get_tree().process_frame
	m.set_process(false)
	GameState.bandits.clear()
	var town := WorldDefs.get_settlement("oakhaven")
	GameState.party_pos = town["pos"] + Vector2(0, 8)
	m.inside_settlement = ""
	for i in 60:
		m.step(1.0 / 30.0, Vector2(0, -1))
		if UITheme.any_modal_open(get_tree()):
			break
	check(m.inside_settlement == "oakhaven", "walking into Oakhaven enters it")
	check(UITheme.any_modal_open(get_tree()), "town menu opens")
	_cleanup_modals()
	m.queue_free()
	await get_tree().process_frame


func test_full_loop_scene_switching() -> void:
	var main: Node = load("res://src/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.current is TitleScreen, "title screen first")
	GameState.new_game()
	GameState.scene_requested.emit("map")
	for i in 5:
		await get_tree().process_frame
	check(main.current is CampaignMap, "map loads")
	GameState.start_battle(GameState.bandits[0]["id"])
	for i in 5:
		await get_tree().process_frame
	check(main.current is Battle, "battle loads from encounter")
	var battle: Battle = main.current
	battle.autopilot = true
	var frames := 0
	while not battle.ended and frames < 6000:
		battle.step(1.0 / 30.0)
		frames += 1
	check(battle.ended, "battle with HUD finishes")
	check(UITheme.any_modal_open(get_tree()), "result window shown")
	GameState.scene_requested.emit("map")
	for i in 5:
		await get_tree().process_frame
	check(main.current is CampaignMap, "back to map after battle")
	_cleanup_modals()
	main.queue_free()
	await get_tree().process_frame


func test_v012_playtest() -> void:
	GameState.new_game()
	for b in GameState.bandits:
		check(b["pos"].distance_to(WorldDefs.START_POS) >= 12.0 or b["size"] <= 3, "no big gang waits at the start")
	check(not Tutorial.objective().is_empty() and Tutorial.objective()["text"] != "", "there is always a next goal")
	GameState.play_time = 31 * 60.0
	GameState.advance_time(0.01)
	var boss := GameState.boss_on_map()
	check(not boss.is_empty() and Tutorial.objective()["target"] == boss["pos"], "the goal points at the boss once he appears")
	GameState.bandits.clear()
	GameState.spawn_bandit_party()
	var near_camp := false
	for h in WorldDefs.HIDEOUTS:
		if GameState.bandits[0]["home"] == h:
			near_camp = true
	check(near_camp, "new gangs move into empty camps first")
	GameState.use_poi("tower")
	check(GameState.scouted_until > GameState.day, "the watchtower marks gangs for a while")


func test_big_map() -> void:
	check(WorldDefs.MAP_HALF.x >= 120.0, "the world is much bigger")
	var towns := 0
	var castles := 0
	var per := {}
	for s in WorldDefs.SETTLEMENTS:
		towns += int(s["kind"] == "town")
		castles += int(s["kind"] == "castle")
		check(absf(s["pos"].x) < WorldDefs.MAP_HALF.x - 4 and absf(s["pos"].y) < WorldDefs.MAP_HALF.y - 4, "%s sits inside the map" % s["name"])
	check(towns >= 10 and castles >= 8, "lots of towns and castles (%d, %d)" % [towns, castles])
	for r in WorldDefs.ROADS:
		check(not WorldDefs.get_settlement(r[0]).is_empty() and not WorldDefs.get_settlement(r[1]).is_empty(), "road %s-%s connects real places" % r)
	for ld in FactionDefs.LORDS:
		per[ld["faction"]] = int(per.get(ld["faction"], 0)) + 1
		check(WorldDefs.get_settlement(ld["home"])["owner"] == ld["faction"], "%s lives in their own kingdom" % ld["name"])
	for f in FactionDefs.FACTIONS:
		check(int(per.get(f, 0)) >= 3, "%s has several lords" % f)
	for h in WorldDefs.HIDEOUTS:
		check(absf(h.x) < WorldDefs.MAP_HALF.x - 4 and absf(h.y) < WorldDefs.MAP_HALF.y - 4, "camp inside the map")


func test_talk_to_lords() -> void:
	GameState.new_game()
	var l: Dictionary = GameState.get_lord("l_coin")
	check(GameState.relation("l_coin") == 0 and GameState.lord_greeting(l) != "", "lords greet you, neutral at first")
	check(GameState.lord_news(l).length() > 20, "lords share news")
	GameState.gold = 500
	check(GameState.gift_lord("l_coin") and GameState.relation("l_coin") > 0, "gifts make friends")
	check(GameState.can_hire_via_lord("l_coin") == not GameState.enemies_of("sunwhistle").is_empty(), "a friendly lord at war will hire you")
	GameState.faction_wars = [["frostboulder", "sunwhistle"]]
	check(GameState.hire_via_lord("l_coin") and GameState.merc["faction"] == "sunwhistle", "hired as a mercenary through the lord")
	GameState.roster.add("swordsman", 40)
	var g0 := GameState.gold
	l["size"] = 10
	var t := GameState.threaten_lord("l_coin")
	check(t["ok"] and GameState.gold > g0, "a big army can scare gold out of a small lord")
	GameState.relations["l_gloom"] = -50
	check(not GameState.can_hire_via_lord("l_gloom"), "a lord who hates you won't hire you")
	var saved := GameState.to_data()
	GameState.from_data(saved)
	check(GameState.relation("l_gloom") == -50, "relations are saved")


func test_join_lord_battle() -> void:
	GameState.new_game()
	var l: Dictionary = GameState.get_lord("l_barley")
	var b: Dictionary = GameState.bandits[0]
	l["size"] = 20
	b["size"] = 6
	GameState.start_lord_fight(l, {"kind": "bandit", "id": b["id"]})
	check(not GameState.lord_fight(l).is_empty(), "a lord can be mid-fight with a gang")
	check(GameState.join_lord_battle("l_barley"), "you can join their fight")
	var c := GameState.make_battle_config()
	var allies := 0
	for f in c["friendly"]:
		if f.get("faction", "") == "oakmere":
			allies += 1
	check(allies > 0 and c["enemy"].size() > 0, "their troops fight on your side")
	var res := {"outcome": "victory", "enemy_killed": 6, "enemy_beaten": 6, "enemy_total": 6, "fallen": [], "deployed": [], "kills": {}, "hero_kills": 1}
	var sum := GameState.apply_battle_result(res)
	check(GameState.relation("l_barley") >= 10 and sum.get("ally", "") != "", "the lord thanks you and likes you more")
	check(GameState.get_bandit(b["id"]).is_empty(), "the gang is gone")
	# a fight you stay out of resolves by itself
	var b2: Dictionary = GameState.bandits[0]
	b2["size"] = 3
	GameState.start_lord_fight(l, {"kind": "bandit", "id": b2["id"]})
	GameState.day = float(l["fight_until"]) + 0.1
	check(GameState.resolve_lord_fight(l) != "" and GameState.get_bandit(b2["id"]).is_empty(), "lords beat small gangs on their own")


func test_towns_market_food_tavern() -> void:
	GameState.new_game()
	GameState.gold = 2000
	var stock := GameState.market_stock("brindleford")
	check(stock.size() >= 3, "the market has gear for sale")
	var it: String = stock[0]
	check(GameState.buy_price(it) > int(ItemDefs.get_item(it)["value"]), "buying costs more than selling (a gold sink)")
	check(GameState.buy_item("brindleford", it) and it in GameState.inventory, "you can buy hero gear")
	check(not it in GameState.market_stock("brindleford"), "bought gear leaves the shelf")
	GameState.food = 1.0
	GameState._eat()
	check(GameState.is_hungry() and GameState.map_speed() < Balance.PLAYER_MAP_SPEED and GameState.roster.count() == Balance.START_PEASANTS, "no food only slows you down; nobody leaves")
	check(GameState.buy_food(5) and not GameState.is_hungry(), "buy food in town")
	var s0: Dictionary = GameState.roster.soldiers[0]
	var x0: int = s0["xp"]
	check(GameState.buy_round("brindleford") and s0["xp"] > x0, "a round at the tavern gives EXP")
	check(not GameState.can_buy_round("brindleford"), "one round per day")
	check(GameState.tavern_rumour("brindleford") != "", "the tavern has gossip")
	var d := GameState.to_data()
	GameState.food = 0.0
	GameState.from_data(d)
	check(GameState.food > 0.0 and not GameState.market_bought.is_empty(), "food and market are saved")


func test_quests_and_kingdom_conquest() -> void:
	GameState.new_game()
	check(GameState.take_quest("brindleford") and not GameState.quest.is_empty(), "take a job from the notice board")
	GameState.quest = {"kind": "gangs", "need": 1, "done": 0, "reward": 77, "town": "brindleford", "text": "Clear 1 bandit gangs"}
	var g0 := GameState.gold
	GameState.pending_battle = {"bandit_id": GameState.bandits[0]["id"], "enemy": ["bandit"]}
	var sum := GameState.apply_battle_result({"outcome": "victory", "enemy_killed": 3, "enemy_beaten": 3, "enemy_total": 3, "fallen": [], "deployed": [], "kills": {}, "hero_kills": 0})
	check(sum.get("quest", "") != "" and GameState.quest.is_empty() and GameState.gold >= g0 + 77, "finishing a job pays out")
	# AI kingdoms take each other's castles
	GameState.faction_wars = [["moonthorn", "oakmere"]]
	var l: Dictionary = GameState.get_lord("l_gloom")
	l["size"] = 200
	GameState.settlements["acornhold"]["garrison"] = 5
	GameState._resolve_castle_attack(l, "acornhold")
	check(GameState.owner_of("acornhold") == "moonthorn", "an enemy lord can capture a weak castle")


func test_vassal() -> void:
	GameState.new_game()
	check(not GameState.can_swear("l_barley") and GameState.swear_reason("l_barley") != "", "a fresh hero can't be a vassal yet")
	GameState.hero["level"] = Balance.HERO_CAPTAIN_LEVEL
	GameState.relations["l_barley"] = 20
	check(GameState.swear_loyalty("l_barley") and GameState.vassal == "oakmere", "swear loyalty to Oakmere")
	check(GameState.at_war("moonthorn") and not GameState.at_war("oakmere"), "your liege's wars become yours")
	var g0 := GameState.gold
	GameState._on_new_day()
	check(GameState.gold > g0 - GameState.daily_wages() and not GameState.take_contract("sunwhistle"), "vassals get a stipend and take no merc work")
	var d := GameState.to_data()
	GameState.from_data(d)
	check(GameState.vassal == "oakmere", "vassal status is saved")
	GameState.renounce()
	check(GameState.vassal == "" and GameState.relation("l_barley") < 20, "leaving service costs friendship")


func test_writing_pack() -> void:
	GameState.new_game()
	for f in FactionDefs.FACTIONS:
		for mood in ["friendly", "neutral", "hostile"]:
			check(FactionDefs.GREETINGS[f][mood].size() >= 2, "%s has %s greetings" % [f, mood])
	var l: Dictionary = GameState.get_lord("l_brr")
	GameState.relations["l_brr"] = 30
	check(GameState.lord_greeting(l) != "" and FactionDefs.RUMOURS.size() >= 15, "kingdom greetings and rumours are in")
	GameState.gold = 1000
	check(GameState.companion_here("brindleford") == "pippa" and GameState.hire_companion("pippa"), "hire Pippa in an Oakmere tavern")
	GameState.food = 3.0
	GameState.day = 8.0
	GameState._eat()
	check(GameState.food == 3.0, "Pippa's spare rations save a day of food")
	GameState.quest = {"kind": "deliver", "dest": "marrowgate", "need": 1, "done": 0, "reward": 50, "town": "brindleford", "text": "x"}
	var g0 := GameState.gold
	check(GameState.quest_on_visit("marrowgate") != "" and GameState.gold == g0 + 50 and GameState.quest.is_empty(), "delivery jobs pay on arrival")
