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
