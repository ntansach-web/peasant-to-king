class_name Tutorial
## The guided first 10 minutes: one short goal at a time, shown under the top
## bar, with a bobbing arrow on the map pointing at where to go.
## GameState.tutorial_step counts up; 99 means finished (or skipped).

const STEPS := ["move", "town", "recruit", "fight", "upgrade", "hero", "chest"]
const DONE := 99


static func text(step: int) -> String:
	if step < 0 or step >= STEPS.size():
		return ""
	match STEPS[step]:
		"move":
			return "Walk around: drag the joystick, tap the ground, or use WASD."
		"town":
			return "Follow the arrow to Brindleford to hire some help."
		"recruit":
			return "In town, tap \"Recruit all I can\" to hire peasants."
		"fight":
			return "Find a small bandit gang (follow the arrow) and win your first fight!"
		"upgrade":
			if GameState.roster.ready_to_upgrade_count() == 0:
				return "Win another fight so a peasant earns %d EXP, then upgrade them under Army." % TroopDefs.get_def("peasant")["upgrade_xp"]
			return "A soldier is ready! Tap Army and upgrade them."
		"hero":
			return "You found gear! Tap Hero and equip it."
		"chest":
			return "Treasure! Follow the arrow to a chest (look for the \"!\")."
	return ""


static func is_done(step: int) -> bool:
	if step < 0 or step >= STEPS.size():
		return true
	match STEPS[step]:
		"move":
			return GameState.party_pos.distance_to(WorldDefs.START_POS) > 4.0
		"town":
			var t := WorldDefs.nearest_town(GameState.party_pos)
			return GameState.party_pos.distance_to(t["pos"]) < Balance.SETTLEMENT_RADIUS or GameState.roster.count() > Balance.START_PEASANTS
		"recruit":
			return GameState.roster.count() > Balance.START_PEASANTS
		"fight":
			return GameState.stats["battles_won"] >= 1
		"upgrade":
			for s in GameState.roster.soldiers:
				if TroopDefs.get_def(s["type"])["tier"] >= 2:
					return true
			return false
		"hero":
			# nothing to equip yet: skip ahead rather than block
			return GameState.gear_opened or GameState.inventory.is_empty()
		"chest":
			for p in WorldDefs.POIS:
				if p["kind"] == "chest" and GameState.pois_used.has(p["id"]):
					return true
			return false
	return true


## Where the map arrow points for this step (null = no arrow).
static func target(step: int):
	if step < 0 or step >= STEPS.size():
		return null
	match STEPS[step]:
		"town", "recruit":
			return WorldDefs.nearest_town(GameState.party_pos)["pos"]
		"fight":
			var best = null
			var best_d := INF
			for b in GameState.bandits:
				if b.get("boss", "") != "":
					continue
				var d: float = b["pos"].distance_to(GameState.party_pos) + b["size"] * 4.0   # prefer small gangs
				if d < best_d:
					best_d = d
					best = b["pos"]
			return best
		"chest":
			var best = null
			var best_d := INF
			for p in WorldDefs.POIS:
				if p["kind"] == "chest" and GameState.poi_ready(p["id"]):
					var d: float = p["pos"].distance_to(GameState.party_pos)
					if d < best_d:
						best_d = d
						best = p["pos"]
			return best
	return null


## Moves past finished steps. Returns true if the step changed.
static func advance() -> bool:
	var before := GameState.tutorial_step
	while GameState.tutorial_step < STEPS.size() and is_done(GameState.tutorial_step):
		GameState.tutorial_step += 1
	if GameState.tutorial_step >= STEPS.size():
		GameState.tutorial_step = DONE
	return GameState.tutorial_step != before


## After the tips: one clear next goal with a map target (or null).
static func objective() -> Dictionary:
	var boss := GameState.boss_on_map()
	if not boss.is_empty():
		var bd := WorldDefs.get_boss(boss["boss"])
		var town: Dictionary = WorldDefs.nearest_town(boss["pos"])
		return {"text": "Defeat %s! Their camp (%d bandits) is near %s." % [bd["name"], boss["size"], town["name"]], "target": boss["pos"]}
	var ready := GameState.roster.ready_to_upgrade_count()
	if ready > 0:
		return {"text": "%d soldier%s can be upgraded. Open Army." % [ready, "" if ready == 1 else "s"], "target": null}
	if GameState.skill_points() > 0:
		return {"text": "You have a skill point! Open Hero, then Skills.", "target": null}
	if not GameState.quest.is_empty() and GameState.quest["kind"] != "lord":
		pass   # gang jobs: fall through so the arrow points at a gang
	elif not GameState.quest.is_empty():
		var dest := WorldDefs.get_settlement(str(GameState.quest.get("dest", "")))
		return {"text": "Job: " + GameState.quest_progress_text(), "target": dest["pos"] if not dest.is_empty() else null}
	var best = null
	var best_d := INF
	var best_size := 0
	var strength := GameState.roster.count()
	for b in GameState.bandits:
		if b.get("boss", "") != "":
			continue
		var d: float = b["pos"].distance_to(GameState.party_pos) + maxf(0.0, b["size"] - strength) * 6.0
		if d < best_d:
			best_d = d
			best = b["pos"]
			best_size = b["size"]
	var nb := GameState.next_boss()
	var boss_txt := ""
	if not nb.is_empty():
		boss_txt = " %s shows up in ~%d min." % [nb["name"], maxi(1, GameState.boss_minutes_left())]
	if GameState.party_room() > 0 and GameState.gold >= 30 and strength < 8:
		var t: Dictionary = WorldDefs.nearest_town(GameState.party_pos)
		return {"text": "Hire more soldiers in %s.%s" % [t["name"], boss_txt], "target": t["pos"]}
	if best != null and not GameState.quest.is_empty():
		return {"text": "Job: %s. Nearest gang: %d." % [GameState.quest_progress_text(), best_size], "target": best}
	if best != null:
		return {"text": "Beat a bandit gang (%d) for EXP and loot.%s" % [best_size, boss_txt], "target": best}
	return {"text": "Explore! Chests, shrines and towers hide around the map.%s" % boss_txt, "target": null}
