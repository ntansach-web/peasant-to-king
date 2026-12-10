extends Node
## Global game state (autoload "GameState"). Owns everything that is saved:
## gold, time, hero, soldiers, settlements and bandit parties. Scenes read and
## change state only through this node, which keeps map and battle decoupled.

signal changed
signal scene_requested(scene_name: String)
signal boss_appeared(boss: Dictionary)

const SAVE_PATH := "user://peasant_to_king_save.json"
const SAVE_VERSION := 2   # 2 = v0.6+: gear, bosses, play time, tutorial

var rng := RandomNumberGenerator.new()
var gold := 0
var day := 1.0
var hero := {"name": "You", "level": 1, "xp": 0}
var roster := Roster.new()
var party_pos := Vector2.ZERO
var settlements := {}          # id -> {"recruits": int}
var bandits: Array = []        # {"id", "pos": Vector2, "size", "home": Vector2, "wander": Vector2}
var next_bandit_id := 1
var last_spawn_day := 0.0
var stats := {"battles_won": 0, "battles_lost": 0, "bandits_defeated": 0}

# Settings (saved too)
var battle_size := Balance.DEFAULT_BATTLE_SIZE   # 0 = Auto
var captured: Array = []                          # soldiers held by bandits (freed by a win)
var inventory: Array = []                         # hero gear item ids (ItemDefs) not equipped
var equipped := {"weapon": "", "armour": "", "shield": ""}
var play_time := 0.0                              # seconds played (paces bosses, docs/VISION.md)
var bosses_beaten: Array = []                     # boss ids, in order
var skills := {"combat": 0, "leadership": 0, "trade": 0}   # SkillDefs ranks
var lords: Array = []                             # roaming lords (FactionDefs.LORDS): {id, faction, name, home, pos, dest, size, down_until}
var war := {}                                     # faction id -> true while at war with the player
var faction_wars: Array = []                      # ["moonthorn", "oakmere"] pairs (sorted) of kingdoms at war
var merc := {"faction": "", "until": 0.0, "wars": []}   # mercenary contract; wars it started end with it
var food := 6.0                                   # days of food; running out only slows travel a little
var market_bought := {}                           # "town|window" -> item ids already bought
var tavern_round := {}                            # town id -> day you last bought a round
var vassal := ""                                  # kingdom you swore loyalty to ("" = free)
var companions: Array = []                       # hired companion ids (FactionDefs.COMPANIONS)
var quest := {}                                   # notice-board job: kind, need, done, reward, town
var relations := {}                               # lord id -> -100..100, how much they like you
var scouted_until := 0.0                          # day until a watchtower climb keeps gangs marked
var pois_used := {}                               # poi id -> day it was last used
var hint_shown := false                           # first-run walking hint (per session)
var tutorial_step := 99                           # guided first 10 minutes (Tutorial.STEPS); 99 = done
var gear_opened := false                          # tutorial: has the player looked at the Hero screen
var auto_cap := 60                                # learned from real frame rates
var fast_graphics := true

# Transient
var pending_battle := {}
var last_summary := {}
var encounter_grace := 0.0
var game_started := false
var open_party_on_map := false


func _ready() -> void:
	rng.randomize()
	var phone := OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile")
	fast_graphics = phone or OS.has_feature("web")   # first run on the web: Fast; players can switch to Pretty
	# Start careful: browsers on weak PCs may even fall back to software
	# rendering. Auto grows after battles that run smoothly.
	auto_cap = 25 if phone else (30 if OS.has_feature("web") else 60)


func new_game() -> void:
	gold = Balance.START_GOLD
	day = 1.0
	hero = {"name": "You", "level": 1, "xp": 0}
	roster = Roster.new()
	roster.add("peasant", Balance.START_PEASANTS, rng)
	party_pos = WorldDefs.START_POS
	settlements.clear()
	for s in WorldDefs.SETTLEMENTS:
		settlements[s["id"]] = {"recruits": s["max_recruits"], "garrison": Balance.CASTLE_GARRISON if s["kind"] == "castle" else 0}
	bandits.clear()
	next_bandit_id = 1
	last_spawn_day = day
	stats = {"battles_won": 0, "battles_lost": 0, "bandits_defeated": 0}
	pois_used = {}
	captured = []
	tutorial_step = 0
	gear_opened = false
	inventory = []
	equipped = {"weapon": "", "armour": "", "shield": ""}
	play_time = 0.0
	bosses_beaten = []
	for i in Balance.MAX_BANDIT_PARTIES - 1:
		spawn_bandit_party()
	war = {}
	companions = []
	vassal = ""
	quest = {}
	relations = {}
	food = Balance.START_FOOD
	market_bought = {}
	tavern_round = {}
	merc = {"faction": "", "until": 0.0, "wars": []}
	skills = {"combat": 0, "leadership": 0, "trade": 0}
	faction_wars = [["moonthorn", "oakmere"], ["frostboulder", "sunwhistle"]]
	lords = []
	for ld in FactionDefs.LORDS:
		var home: Vector2 = WorldDefs.get_settlement(ld["home"])["pos"]
		var p := home + Vector2(rng.randf_range(-6, 6), rng.randf_range(4, 8))
		lords.append({"id": ld["id"], "faction": ld["faction"], "name": ld["name"], "home": ld["home"],
			"pos": p, "dest": p, "size": Balance.lord_size(day, rng), "down_until": 0.0})
	encounter_grace = Balance.ENCOUNTER_GRACE
	pending_battle = {}
	game_started = true
	changed.emit()


# ---------------------------------------------------------------- hero

func hero_max_hp() -> int:
	return TroopDefs.get_def("hero")["hp"] + (hero["level"] - 1) * Balance.HERO_HP_PER_LEVEL + _gear_stat("hp") + skill("combat") * 25


func hero_damage() -> int:
	return TroopDefs.get_def("hero")["damage"] + (hero["level"] - 1) * Balance.HERO_DAMAGE_PER_LEVEL + _gear_stat("damage") + skill("combat") * 3


func skill(branch: String) -> int:
	return int(skills.get(branch, 0))


## One skill point per level after the first.
func skill_points() -> int:
	var spent := 0
	for k in skills:
		spent += int(skills[k])
	return maxi(0, int(hero["level"]) - 1 - spent)


func learn_skill(branch: String) -> bool:
	if skill_points() <= 0 or skill(branch) >= SkillDefs.MAX_RANK or not SkillDefs.BRANCHES.has(branch):
		return false
	skills[branch] = skill(branch) + 1
	changed.emit()
	return true


## Trade skill: cheaper recruits and upgrades.
func price(base: int) -> int:
	return maxi(1, int(round(base * (1.0 - 0.08 * skill("trade")))))


func hero_armor() -> int:
	return int(TroopDefs.get_def("hero")["armor"]) + _gear_stat("armor")


func _gear_stat(key: String) -> int:
	var n := 0
	for slot in equipped:
		n += int(ItemDefs.get_item(equipped[slot]).get(key, 0))
	return n


## Puts an item from the bag on the hero; whatever was there goes back in the bag.
func equip(item_id: String) -> bool:
	var i := inventory.find(item_id)
	var it := ItemDefs.get_item(item_id)
	if i < 0 or it.is_empty():
		return false
	inventory.remove_at(i)
	var slot: String = it["slot"]
	if equipped[slot] != "":
		inventory.append(equipped[slot])
	equipped[slot] = item_id
	changed.emit()
	return true


func unequip(slot: String) -> void:
	if equipped.get(slot, "") != "":
		inventory.append(equipped[slot])
		equipped[slot] = ""
		changed.emit()


func sell_item(item_id: String) -> int:
	var i := inventory.find(item_id)
	if i < 0:
		return 0
	inventory.remove_at(i)
	var g := int(ItemDefs.get_item(item_id).get("value", 10))
	if has_companion("bram"):
		g = int(g * 1.25)
	gold += g
	changed.emit()
	return g


## True when the item beats what the hero wears in that slot (for "New!" hints).
func is_upgrade(item_id: String) -> bool:
	var it := ItemDefs.get_item(item_id)
	var cur := ItemDefs.get_item(equipped.get(it.get("slot", ""), ""))
	return int(it.get("value", 0)) > int(cur.get("value", 0))


## Returns number of levels gained.
func add_hero_xp(amount: int) -> int:
	hero["xp"] += amount
	var gained := 0
	while hero["xp"] >= Balance.hero_xp_to_next(hero["level"]):
		hero["xp"] -= Balance.hero_xp_to_next(hero["level"])
		hero["level"] += 1
		gained += 1
	return gained


# ---------------------------------------------------------------- settlements

func recruits_available(settlement_id: String) -> int:
	return settlements.get(settlement_id, {}).get("recruits", 0)


## Recruits up to n troops. Returns how many were actually recruited.
func recruit(settlement_id: String, n: int) -> int:
	var s := WorldDefs.get_settlement(settlement_id)
	if s.is_empty() or at_war(owner_of(settlement_id)):
		return 0
	var cost: int = price(s["recruit_cost"])
	var can := mini(mini(n, recruits_available(settlement_id)), party_room())
	if cost > 0:
		can = mini(can, gold / cost)
	if can <= 0:
		return 0
	gold -= can * cost
	settlements[settlement_id]["recruits"] -= can
	roster.add(s["recruit_type"], can, rng)
	changed.emit()
	return can


func party_limit() -> int:
	return Balance.party_limit(int(hero["level"]), bosses_beaten.size()) + skill("leadership") * 3


## Free places in the army (recruiting stops at the limit).
func party_room() -> int:
	return maxi(0, party_limit() - roster.count())


func upgrade_cost(soldier: Dictionary) -> int:
	return price(TroopDefs.get_def(soldier["type"])["upgrade_cost"])


func upgrade_soldier(id: int, to_type: String) -> bool:
	var s := roster.get_soldier(id)
	if s.is_empty() or not roster.is_ready_to_upgrade(s):
		return false
	var cost := upgrade_cost(s)
	if gold < cost:
		return false
	if roster.upgrade(id, to_type):
		gold -= cost
		changed.emit()
		return true
	return false


# ---------------------------------------------------------------- time & bandits

func advance_time(days: float) -> void:
	var before := int(floor(day))
	day += days
	var after := int(floor(day))
	for i in after - before:
		_on_new_day()
	if bandits.size() >= Balance.MAX_BANDIT_PARTIES:
		last_spawn_day = day
	while bandits.size() < Balance.MAX_BANDIT_PARTIES and day - last_spawn_day >= Balance.BANDIT_RESPAWN_DAYS:
		spawn_bandit_party()
		last_spawn_day += Balance.BANDIT_RESPAWN_DAYS
	_check_boss_spawn()


## The next named boss, or {} once all are beaten.
func next_boss() -> Dictionary:
	if bosses_beaten.size() >= WorldDefs.BOSSES.size():
		return {}
	return WorldDefs.BOSSES[bosses_beaten.size()]


func boss_minutes_left() -> int:
	var nb := next_boss()
	if nb.is_empty():
		return -1
	return maxi(0, int(ceil(nb["unlock_min"] - play_time / 60.0)))


func boss_on_map() -> Dictionary:
	for b in bandits:
		if b.get("boss", "") != "":
			return b
	return {}


func _check_boss_spawn() -> void:
	var nb := next_boss()
	if nb.is_empty() or not boss_on_map().is_empty() or play_time < nb["unlock_min"] * 60.0:
		return
	var home: Vector2 = WorldDefs.HIDEOUTS[int(nb["hideout"]) % WorldDefs.HIDEOUTS.size()]
	var b := {"id": next_bandit_id, "pos": home, "home": home, "wander": home, "size": int(nb["gang"]), "boss": nb["id"]}
	next_bandit_id += 1
	bandits.append(b)
	boss_appeared.emit(nb)


## Soldiers want paying every day (tier 1 = half a gold, tier 3 = 1.5).
func daily_wages() -> int:
	var w := 0.0
	for s in roster.soldiers:
		w += Balance.WAGE_PER_TIER * int(TroopDefs.get_def(s["type"])["tier"])
	return int(round(w))


func _pay_wages() -> void:
	var w := daily_wages()
	if gold >= w:
		gold -= w
		return
	gold = 0
	# unpaid soldiers grumble, and one walks off
	if roster.count() > 0:
		var s: Dictionary = roster.soldiers[rng.randi() % roster.count()]
		roster.remove(int(s["id"]))
		world_news.emit("%s left: no gold for wages! Win battles or sell gear." % s["name"])


func _on_new_day() -> void:
	_eat()
	_vassal_day()
	_merc_day()
	_pay_wages()
	_castle_threats()
	for s in WorldDefs.SETTLEMENTS:
		if s["kind"] != "castle":
			continue
		if owner_of(s["id"]) == "player":
			gold += Balance.CASTLE_INCOME
		else:
			settlements[s["id"]]["garrison"] = mini(garrison_of(s["id"]) + 1, Balance.CASTLE_GARRISON + int(day / 10.0))
	# kingdoms sometimes go to war or make peace with each other
	if rng.randf() < 1.0 / 25.0:
		var fs: Array = FactionDefs.FACTIONS.keys()
		var a: String = fs[rng.randi() % fs.size()]
		var b: String = fs[rng.randi() % fs.size()]
		if a != b and not (merc["faction"] in [a, b]):
			set_faction_war(a, b, not factions_at_war(a, b))
	for l in lords:
		# lords slowly refill their ranks; beaten lords come back after a few days
		if float(l["down_until"]) > 0.0 and day >= float(l["down_until"]):
			l["down_until"] = 0.0
			l["pos"] = WorldDefs.get_settlement(l["home"])["pos"] + Vector2(0, 6)
			l["dest"] = l["pos"]
		l["size"] = mini(int(l["size"]) + 1, Balance.lord_size(day, rng) + 6)
	for s in WorldDefs.SETTLEMENTS:
		var st: Dictionary = settlements.get(s["id"], {"recruits": 0})
		st["recruits"] = mini(st["recruits"] + 2, s["max_recruits"])
		settlements[s["id"]] = st
	changed.emit()


func spawn_bandit_party() -> Dictionary:
	var home: Vector2 = WorldDefs.HIDEOUTS[rng.randi() % WorldDefs.HIDEOUTS.size()]
	var empty: Array = []
	for h in WorldDefs.HIDEOUTS:
		var taken := false
		for b in bandits:
			if b["home"].distance_to(h) < 6.0:
				taken = true
		if not taken:
			empty.append(h)
	if not empty.is_empty():
		home = empty[rng.randi() % empty.size()]   # no camp sits empty for long
	elif rng.randf() < 0.6:
		# roadside gangs: somewhere out in the open, away from towns
		for tries in 8:
			var p := Vector2(rng.randf_range(-WorldDefs.MAP_HALF.x + 8, WorldDefs.MAP_HALF.x - 8), rng.randf_range(-WorldDefs.MAP_HALF.y + 8, WorldDefs.MAP_HALF.y - 8))
			var ok := p.distance_to(party_pos) > 14.0
			for s in WorldDefs.SETTLEMENTS:
				if p.distance_to(s["pos"]) < 10.0:
					ok = false
			if ok:
				home = p
				break
	var pos := home + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4))
	if pos.distance_to(WorldDefs.START_POS) < 16.0 and day < 2.0:
		pos = WorldDefs.HIDEOUTS[0]
		home = pos
	var b := {"id": next_bandit_id, "pos": pos, "home": home, "wander": pos,
		"size": Balance.bandit_party_size(day, rng)}
	next_bandit_id += 1
	bandits.append(b)
	return b


# ---------------------------------------------------------------- kingdoms & contracts

## Who holds a place now ("player" once you take it).
func owner_of(settlement_id: String) -> String:
	var st: Dictionary = settlements.get(settlement_id, {})
	return str(st.get("owner", WorldDefs.get_settlement(settlement_id).get("owner", "")))


func garrison_of(settlement_id: String) -> int:
	return int(settlements.get(settlement_id, {}).get("garrison", 0))


## A castle can be besieged when you are at war with its owner.
func can_siege(settlement_id: String) -> bool:
	var s := WorldDefs.get_settlement(settlement_id)
	var o := owner_of(settlement_id)
	return s.get("kind", "") == "castle" and o != "player" and at_war(o)


## Soldiers you leave behind to hold one of your castles.
func castle_troops(settlement_id: String) -> Array:
	return settlements.get(settlement_id, {}).get("troops", [])


func station_troops(settlement_id: String, n: int) -> int:
	if owner_of(settlement_id) != "player":
		return 0
	var list: Array = settlements[settlement_id].get("troops", [])
	var moved := 0
	while moved < n and roster.count() > 0:
		var s: Dictionary = roster.soldiers.pop_back()
		list.append(s)
		moved += 1
	settlements[settlement_id]["troops"] = list
	changed.emit()
	return moved


func take_troops(settlement_id: String) -> int:
	var list: Array = castle_troops(settlement_id)
	var n := mini(list.size(), party_room())
	for i in n:
		roster.soldiers.append(list.pop_back())
	changed.emit()
	return n


## Defence strength of a castle you hold: walls make each defender count more.
func castle_defence(settlement_id: String) -> float:
	var p := 0.0
	for s in castle_troops(settlement_id):
		p += 1.0 + 0.5 * (int(TroopDefs.get_def(s["type"])["tier"]) - 1)
	return p * 1.8


## Kingdoms you are at war with send a lord to retake castles you hold.
func _castle_threats() -> void:
	for s in WorldDefs.SETTLEMENTS:
		if s["kind"] != "castle":
			continue
		var own := owner_of(s["id"])
		var mine := own == "player"
		var sid: String = s["id"]
		var coming := false
		for l in lords:
			if l.get("target", "") == sid:
				coming = true
				if not lord_active(l) or not _may_attack(l, sid):
					l["target"] = ""
					l["siege_until"] = 0.0
				elif float(l.get("siege_until", 0.0)) > 0.0 and day >= float(l["siege_until"]):
					_resolve_castle_attack(l, sid)
		if coming:
			continue
		var best := {}
		var best_d := INF
		for l in lords:
			if lord_active(l) and _may_attack(l, sid) and l.get("target", "") == "":
				var d: float = l["pos"].distance_to(s["pos"])
				if d < best_d:
					best_d = d
					best = l
		# kingdoms also fight each other for castles (slower than for yours)
		if not best.is_empty() and rng.randf() < (0.35 if mine else 0.12):
			best["target"] = sid
			world_news.emit("%s marches on %s to take it back!" % [best["name"], s["name"]])


func _may_attack(l: Dictionary, sid: String) -> bool:
	var own := owner_of(sid)
	if own == "player":
		return at_war(l["faction"])
	return own != l["faction"] and factions_at_war(l["faction"], own)


func _resolve_castle_attack(l: Dictionary, sid: String) -> void:
	var name: String = WorldDefs.get_settlement(sid)["name"]
	l["target"] = ""
	l["siege_until"] = 0.0
	var own := owner_of(sid)
	if own != "player":
		if garrison_of(sid) >= int(l["size"]):
			l["down_until"] = day + 4.0
			l["size"] = 8
			settlements[sid]["garrison"] = maxi(6, garrison_of(sid) - 6)
		else:
			settlements[sid]["owner"] = l["faction"]
			settlements[sid]["garrison"] = maxi(10, int(l["size"]) / 2)
			l["size"] = maxi(8, int(l["size"]) / 2)
			world_news.emit("%s of %s captured %s from %s!" % [l["name"], FactionDefs.short_name(l["faction"]), name, FactionDefs.short_name(own)])
		changed.emit()
		return
	if castle_defence(sid) >= float(l["size"]):
		l["down_until"] = day + 4.0
		l["size"] = 8
		var troops: Array = castle_troops(sid)
		for i in mini(troops.size(), 2):
			troops.pop_back()   # a few defenders fall
		world_news.emit("Your garrison held %s! %s retreats." % [name, l["name"]])
	else:
		settlements[sid]["owner"] = l["faction"]
		settlements[sid]["troops"] = []
		settlements[sid]["garrison"] = maxi(10, int(l["size"]) / 2)
		world_news.emit("%s has retaken %s!" % [l["name"], name])
	changed.emit()


func start_siege(settlement_id: String) -> void:
	var o := owner_of(settlement_id)
	var srng := RandomNumberGenerator.new()
	srng.seed = hash(settlement_id) + int(day)
	var enemy: Array = []
	for t in Balance.lord_composition(maxi(8, garrison_of(settlement_id)), day + 60.0, srng):
		enemy.append({"type": t, "faction": o})
	pending_battle = {"siege": settlement_id, "enemy_full": enemy, "enemy_name": "%s garrison" % WorldDefs.get_settlement(settlement_id)["name"]}
	scene_requested.emit("battle")


func _pair(a: String, b: String) -> Array:
	return [a, b] if a < b else [b, a]


func factions_at_war(a: String, b: String) -> bool:
	return _pair(a, b) in faction_wars


signal world_news(text: String)


func set_faction_war(a: String, b: String, on: bool) -> void:
	var p := _pair(a, b)
	if on and not p in faction_wars:
		faction_wars.append(p)
		world_news.emit("%s declares war on %s!" % [FactionDefs.short_name(a), FactionDefs.short_name(b)])
	elif not on and p in faction_wars:
		faction_wars.erase(p)
		world_news.emit("%s and %s make peace." % [FactionDefs.short_name(a), FactionDefs.short_name(b)])


func enemies_of(f: String) -> Array:
	var out: Array = []
	for p in faction_wars:
		if p[0] == f:
			out.append(p[1])
		elif p[1] == f:
			out.append(p[0])
	return out


const MERC_DAYS := 20.0


func merc_wage() -> int:
	return 8 + int(hero["level"]) * 2 + roster.count() / 2


## Serve a kingdom for MERC_DAYS: daily pay plus bounties, and you join its wars.
func take_contract(f: String) -> bool:
	if vassal != "" or merc["faction"] != "" or at_war(f) or enemies_of(f).is_empty():
		return false
	merc = {"faction": f, "until": day + MERC_DAYS, "wars": []}
	for e in enemies_of(f):
		if not at_war(e):
			war[e] = true
			merc["wars"].append(e)
	changed.emit()
	return true


func end_contract() -> void:
	if merc["faction"] == "":
		return
	for e in merc["wars"]:
		war.erase(e)   # the kingdom you served settles your part of its wars
	world_news.emit("Your contract with %s has ended. Thanks for your service!" % FactionDefs.short_name(merc["faction"]))
	merc = {"faction": "", "until": 0.0, "wars": []}
	changed.emit()


func merc_days_left() -> int:
	return maxi(0, int(ceil(float(merc["until"]) - day))) if merc["faction"] != "" else 0


func _merc_day() -> void:
	if merc["faction"] == "":
		return
	for l in lords:
		if l["faction"] == merc["faction"]:
			change_relation(l["id"], 1)
	gold += merc_wage()
	if day >= float(merc["until"]):
		end_contract()


func get_lord(id: String) -> Dictionary:
	for l in lords:
		if l["id"] == id:
			return l
	return {}


func lord_active(l: Dictionary) -> bool:
	return float(l.get("down_until", 0.0)) <= 0.0


func at_war(faction: String) -> bool:
	return war.get(faction, false)


func peace_cost(faction: String) -> int:
	return 150 + 25 * int(hero["level"])


func make_peace(faction: String) -> bool:
	var c := peace_cost(faction)
	if not at_war(faction) or gold < c:
		return false
	gold -= c
	war.erase(faction)
	changed.emit()
	return true


## Attacking a lord means war with their whole kingdom.
func start_lord_battle(lord_id: String) -> void:
	var l := get_lord(lord_id)
	if l.is_empty():
		return
	if not at_war(l["faction"]):
		change_relation(lord_id, -30)
		for o in lords:
			if o["faction"] == l["faction"] and o != l:
				change_relation(o["id"], -10)
	war[l["faction"]] = true
	var lrng := RandomNumberGenerator.new()
	lrng.seed = hash(lord_id) + int(day * 10)
	var enemy: Array = []
	for t in Balance.lord_composition(int(l["size"]), day, lrng):
		enemy.append({"type": t, "faction": l["faction"]})
	pending_battle = {"lord_id": lord_id, "enemy_full": enemy, "enemy_name": "%s's army" % l["name"].split(" ")[-1]}
	scene_requested.emit("battle")


# ------------------------------------------------------------------ towns: food, market, tavern

func is_hungry() -> bool:
	return food <= 0.0


func food_price_per_day() -> int:
	return price(2 + roster.count() / 6)


func buy_food(days: int) -> bool:
	var c := food_price_per_day() * days
	if gold < c or days <= 0:
		return false
	gold -= c
	food = minf(food + days, 30.0)
	changed.emit()
	return true


## One day's meals. Gentle by design (Nick): no deaths, no deserters, just slower feet.
func _eat() -> void:
	if food <= 0.0:
		return
	if has_companion("pippa") and int(day) % 4 == 0:
		return   # Pippa's spare rations
	food = maxf(0.0, food - 1.0)
	if food <= 0.0:
		world_news.emit("Out of food! Your army walks a bit slower until you buy some in a town or village.")
	elif food <= 1.0:
		world_news.emit("Food is running low (1 day left). Any town or village sells more.")


func map_speed() -> float:
	return Balance.PLAYER_MAP_SPEED * (Balance.HUNGRY_SPEED if is_hungry() else 1.0) * (1.1 if has_companion("nix") else 1.0)


func _market_key(town_id: String) -> String:
	return "%s|%d" % [town_id, int(day / Balance.MARKET_RESTOCK_DAYS)]


## A town's gear for sale. Restocks every few days; better gear shows up as the game goes on.
func market_stock(town_id: String) -> Array:
	var mr := RandomNumberGenerator.new()
	mr.seed = hash(_market_key(town_id))
	var top := clampi(1 + int(day / 12.0) + bosses_beaten.size() / 2, 1, 4)
	var pool: Array = []
	for id in ItemDefs.ITEMS:
		var it: Dictionary = ItemDefs.ITEMS[id]
		if not it.has("boss") and int(it["rarity"]) <= top:
			pool.append(id)
	pool.sort()
	var out: Array = []
	var bought: Array = market_bought.get(_market_key(town_id), [])
	for i in 4:
		if pool.is_empty():
			break
		var id: String = pool[mr.randi() % pool.size()]
		pool.erase(id)
		if not id in bought:
			out.append(id)
	return out


func buy_price(item_id: String) -> int:
	return price(int(ItemDefs.get_item(item_id).get("value", 10)) * 2)


func buy_item(town_id: String, item_id: String) -> bool:
	if not item_id in market_stock(town_id):
		return false
	var c := buy_price(item_id)
	if gold < c:
		return false
	gold -= c
	inventory.append(item_id)
	var k := _market_key(town_id)
	if not market_bought.has(k):
		market_bought[k] = []
	market_bought[k].append(item_id)
	changed.emit()
	return true


func round_cost() -> int:
	return price(10 + roster.count() * 2)


func can_buy_round(town_id: String) -> bool:
	return roster.count() > 0 and gold >= round_cost() and day - float(tavern_round.get(town_id, -99.0)) >= 1.0


## Drinks for everyone! Each soldier gains a little EXP (once a day per tavern).
func buy_round(town_id: String) -> bool:
	if not can_buy_round(town_id):
		return false
	gold -= round_cost()
	tavern_round[town_id] = day
	for s in roster.soldiers:
		roster.add_xp(s["id"], Balance.ROUND_XP)
	changed.emit()
	return true


func tavern_rumour(town_id: String) -> String:
	var lines: Array = []
	var boss := boss_on_map()
	var nb := next_boss()
	if not boss.is_empty():
		lines.append("\"%s's lot are camped near %s. Nasty bunch.\"" % [WorldDefs.get_boss(boss["boss"])["name"], WorldDefs.nearest_town(boss["pos"])["name"]])
	elif not nb.is_empty():
		lines.append("\"Word is %s will turn up in about %d minutes. Better get strong.\"" % [nb["name"], maxi(1, boss_minutes_left())])
	for p in faction_wars:
		lines.append("\"%s and %s are at war again. Lords pay well for mercenaries!\"" % [FactionDefs.short_name(p[0]), FactionDefs.short_name(p[1])])
		break
	var best := ""
	var best_c := 0
	for s in WorldDefs.SETTLEMENTS:
		if s["kind"] == "town" and s["id"] != town_id:
			var st := market_stock(s["id"])
			for it in st:
				if int(ItemDefs.get_item(it)["rarity"]) > best_c:
					best_c = int(ItemDefs.get_item(it)["rarity"])
					var rn := ItemDefs.rarity_name(it)
					best = "%s sells %s %s %s." % [s["name"], "an" if rn[0] in "AEIOU" else "a", rn, ItemDefs.get_item(it)["name"]]
	if best != "":
		lines.append("\"I heard " + best + "\"")
	var rumours: Array = FactionDefs.RUMOURS
	var k := absi(hash(town_id) + int(day))
	lines.append("\"%s\"" % rumours[k % rumours.size()])
	lines.append("\"%s\"" % rumours[(k + 7) % rumours.size()])
	return "\n".join(lines)


# ------------------------------------------------------------------ companions

func has_companion(id: String) -> bool:
	return id in companions


## The companion waiting in this town's tavern, or "".
func companion_here(town_id: String) -> String:
	for id in FactionDefs.COMPANIONS:
		if not has_companion(id) and FactionDefs.COMPANIONS[id]["faction"] == owner_of(town_id):
			return id
	return ""


func hire_companion(id: String) -> bool:
	var c: Dictionary = FactionDefs.COMPANIONS.get(id, {})
	if c.is_empty() or has_companion(id) or gold < price(c["cost"]):
		return false
	gold -= price(c["cost"])
	companions.append(id)
	changed.emit()
	return true


# ------------------------------------------------------------------ vassals

func can_swear(lord_id: String) -> bool:
	var l := get_lord(lord_id)
	return not l.is_empty() and vassal == "" and not at_war(l["faction"]) \
		and int(hero["level"]) >= Balance.HERO_CAPTAIN_LEVEL and relation(lord_id) >= Balance.VASSAL_RELATION


func swear_reason(lord_id: String) -> String:
	var l := get_lord(lord_id)
	if vassal != "":
		return "You already serve %s." % FactionDefs.short_name(vassal)
	if int(hero["level"]) < Balance.HERO_CAPTAIN_LEVEL:
		return "Reach level %d first." % Balance.HERO_CAPTAIN_LEVEL
	if relation(lord_id) < Balance.VASSAL_RELATION:
		return "They need to like you more (relation %d+)." % Balance.VASSAL_RELATION
	return ""


func vassal_pay() -> int:
	return 20 + int(hero["level"]) * 3


## Join a kingdom for good: a daily stipend, their wars become yours, their lords become friends.
func swear_loyalty(lord_id: String) -> bool:
	if not can_swear(lord_id):
		return false
	var f: String = get_lord(lord_id)["faction"]
	if merc["faction"] != "":
		end_contract()
	vassal = f
	for l in lords:
		if l["faction"] == f:
			change_relation(l["id"], 10)
	_vassal_day(false)
	world_news.emit("You kneel before %s. You are now a vassal of %s!" % [FactionDefs.get_faction(f)["ruler"], FactionDefs.short_name(f)])
	changed.emit()
	return true


func renounce() -> void:
	if vassal == "":
		return
	for l in lords:
		if l["faction"] == vassal:
			change_relation(l["id"], -25)
	world_news.emit("You leave the service of %s." % FactionDefs.short_name(vassal))
	vassal = ""
	changed.emit()


func _vassal_day(pay := true) -> void:
	if vassal == "":
		return
	if pay:
		gold += vassal_pay()
	for f in FactionDefs.FACTIONS:
		if f != vassal:
			war[f] = factions_at_war(vassal, f)
	war[vassal] = false


# ------------------------------------------------------------------ notice board quests

## The job a town's notice board offers today (deterministic per town and day).
func quest_offer(town_id: String) -> Dictionary:
	var qr := RandomNumberGenerator.new()
	qr.seed = hash(town_id) + int(day / 2.0)
	var lvl := int(hero["level"])
	var owner := owner_of(town_id)
	var foes := enemies_of(owner) if owner != "player" else []
	var roll := qr.randi() % 4
	if roll == 3:
		var towns: Array = []
		for st in WorldDefs.SETTLEMENTS:
			if st["kind"] == "town" and st["id"] != town_id and not at_war(owner_of(st["id"])):
				towns.append(st)
		if not towns.is_empty():
			var to: Dictionary = towns[qr.randi() % towns.size()]
			var dist: float = WorldDefs.get_settlement(town_id)["pos"].distance_to(to["pos"])
			var what: String = ["a sealed pie (The Pie Relay)", "a very small marching band (A Very Small Parade)"][qr.randi() % 2]
			return {"kind": "deliver", "dest": to["id"], "need": 1, "done": 0, "reward": 30 + int(dist * 0.8), "town": town_id,
				"text": "Take %s to %s" % [what, to["name"]]}
		roll = 0
	if roll == 2 and not foes.is_empty() and lvl >= 4:
		var f: String = foes[qr.randi() % foes.size()]
		return {"kind": "lord", "faction": f, "need": 1, "done": 0, "reward": 150 + 30 * lvl, "town": town_id,
			"text": "Defeat a lord of %s in battle" % FactionDefs.short_name(f)}
	if roll == 1:
		var sz := 6 + lvl * 2
		return {"kind": "big", "size": sz, "need": 1, "done": 0, "reward": 50 + 12 * lvl, "town": town_id,
			"text": "Beat a bandit gang of %d or more" % sz}
	var n := 2 + qr.randi() % 2
	return {"kind": "gangs", "need": n, "done": 0, "reward": 40 + 15 * n + 5 * lvl, "town": town_id,
		"text": "Clear %d bandit gangs" % n}


## Arriving in a town can finish a delivery job.
func quest_on_visit(town_id: String) -> String:
	if quest.get("kind", "") != "deliver" or quest.get("dest", "") != town_id:
		return ""
	quest["done"] = 1
	var r: int = quest["reward"]
	gold += r
	for l in lords:
		if l["faction"] == owner_of(town_id):
			change_relation(l["id"], 3)
	quest = {}
	changed.emit()
	return "Delivered! +%d gold." % r


func take_quest(town_id: String) -> bool:
	if not quest.is_empty():
		return false
	quest = quest_offer(town_id)
	changed.emit()
	return true


func quest_progress_text() -> String:
	if quest.is_empty():
		return ""
	return "%s (%d/%d) for %dg" % [quest["text"], quest["done"], quest["need"], quest["reward"]]


## Called after a victory. Returns a summary line when a job is finished.
func _quest_on_win(res: Dictionary, was_lord: Dictionary, was_bandit: bool) -> String:
	if quest.is_empty():
		return ""
	match quest["kind"]:
		"gangs":
			if was_bandit:
				quest["done"] += 1
		"big":
			if was_bandit and int(res.get("enemy_total", 0)) >= int(quest["size"]):
				quest["done"] += 1
		"lord":
			if not was_lord.is_empty() and was_lord["faction"] == quest["faction"]:
				quest["done"] += 1
	if int(quest["done"]) < int(quest["need"]):
		return ""
	var r: int = quest["reward"]
	gold += r
	var t: Dictionary = WorldDefs.get_settlement(quest["town"])
	for l in lords:
		if l["faction"] == owner_of(quest["town"]):
			change_relation(l["id"], 4)
	quest = {}
	return "Job done for %s! +%d gold, and its lords like you more." % [t.get("name", "the town"), r]


# ------------------------------------------------------------------ talking to lords

func relation(lord_id: String) -> int:
	return int(relations.get(lord_id, 0))


func change_relation(lord_id: String, d: int) -> void:
	relations[lord_id] = clampi(relation(lord_id) + d, -100, 100)


static func relation_word(r: int) -> String:
	if r <= -30:
		return "Hates you"
	if r < 0:
		return "Unfriendly"
	if r < 15:
		return "Neutral"
	if r < 40:
		return "Friendly"
	return "Best friends"


func lord_greeting(l: Dictionary) -> String:
	var r := relation(l["id"])
	var mood := "hostile" if at_war(l["faction"]) or r <= -15 else ("friendly" if r >= 15 else "neutral")
	var lines: Array = FactionDefs.GREETINGS.get(l["faction"], {}).get(mood, [])
	if lines.is_empty():
		return "\"Good day, traveller.\""
	return "\"%s\"" % lines[absi(hash(l["id"]) + int(day)) % lines.size()]


## A lord in the middle of a fight you could join, or {}.
func lord_fight(l: Dictionary) -> Dictionary:
	if float(l.get("fight_until", 0.0)) <= day:
		return {}
	var foe: Dictionary = l.get("foe", {})
	if foe.get("kind", "") == "bandit":
		var b := get_bandit(int(foe["id"]))
		return {} if b.is_empty() else {"kind": "bandit", "id": b["id"], "name": "a bandit gang", "size": int(b["size"])}
	if foe.get("kind", "") == "lord":
		var o := get_lord(str(foe["id"]))
		return {} if o.is_empty() else {"kind": "lord", "id": o["id"], "name": o["name"], "size": int(o["size"]), "faction": o["faction"]}
	return {}


func start_lord_fight(l: Dictionary, foe: Dictionary) -> void:
	l["fight_until"] = day + Balance.LORD_FIGHT_DAYS
	l["foe"] = foe
	if foe["kind"] == "bandit":
		get_bandit(int(foe["id"]))["held_until"] = l["fight_until"]
	else:
		var o := get_lord(str(foe["id"]))
		o["fight_until"] = l["fight_until"]
		o["foe"] = {"kind": "lord", "id": l["id"]}


## A map fight between a lord and a gang or another lord ends (the player stayed out).
func resolve_lord_fight(l: Dictionary) -> String:
	var f := _foe_now(l)
	l["fight_until"] = 0.0
	l["foe"] = {}
	if f.is_empty():
		return ""
	if f["kind"] == "bandit":
		var b := get_bandit(int(f["id"]))
		if int(l["size"]) >= int(b["size"]):
			remove_bandit(b["id"])
			l["size"] = maxi(6, int(l["size"]) - maxi(1, int(b["size"]) / 3))
			return "%s routs a bandit gang!" % l["name"]
		b.erase("held_until")
		l["down_until"] = day + 3.0
		l["size"] = 8
		return "Bandits beat %s!" % l["name"]
	var o := get_lord(str(f["id"]))
	o["fight_until"] = 0.0
	o["foe"] = {}
	var win: Dictionary = l if int(l["size"]) >= int(o["size"]) else o
	var lose: Dictionary = o if win == l else l
	win["size"] = maxi(6, int(win["size"]) - int(lose["size"]) / 2)
	lose["down_until"] = day + 4.0
	lose["size"] = 8
	return "%s defeats %s in battle!" % [win["name"], lose["name"]]


func _foe_now(l: Dictionary) -> Dictionary:
	var saved := float(l.get("fight_until", 0.0))
	l["fight_until"] = day + 1.0
	var f := lord_fight(l)
	l["fight_until"] = saved
	return f


## Fight side by side with a lord against whoever they're battling.
func join_lord_battle(lord_id: String) -> bool:
	var l := get_lord(lord_id)
	var f := lord_fight(l) if not l.is_empty() else {}
	if f.is_empty() or at_war(l["faction"]):
		return false
	var arng := RandomNumberGenerator.new()
	arng.seed = hash(lord_id) + int(day * 7)
	var allies: Array = []
	for t in Balance.lord_composition(int(l["size"]), day, arng):
		allies.append({"type": t, "soldier_id": -1, "faction": l["faction"]})
	if f["kind"] == "bandit":
		start_battle(int(f["id"]))
	else:
		start_lord_battle(str(f["id"]))
	pending_battle["allies"] = allies
	pending_battle["ally_lord"] = lord_id
	return true


func lord_news(l: Dictionary) -> String:
	var bits: Array = []
	var boss := boss_on_map()
	if not boss.is_empty():
		bits.append("They say %s is hiding near %s." % [WorldDefs.get_boss(boss["boss"])["name"], WorldDefs.nearest_town(boss["pos"])["name"]])
	var foes := enemies_of(l["faction"])
	if foes.is_empty():
		bits.append("Our kingdom is at peace, thank goodness.")
	else:
		var names: Array = []
		for f in foes:
			names.append(FactionDefs.short_name(f))
		bits.append("We're at war with %s. Mercenaries are well paid right now!" % " and ".join(names))
	var big := {}
	for b in bandits:
		if b.get("boss", "") == "" and (big.is_empty() or int(b["size"]) > int(big["size"])):
			big = b
	if not big.is_empty():
		bits.append("A big gang of %d bandits roams near %s." % [big["size"], WorldDefs.nearest_town(big["pos"])["name"]])
	var tips := ["The markets in towns sell fine gear for heroes.", "Climb a watchtower and you'll spot every gang.",
		"Lords remember who helps them in battle.", "A shrine visit makes soldiers braver and wiser."]
	bits.append(tips[int(day) % tips.size()])
	return " ".join(bits)


func gift_cost(lord_id: String) -> int:
	return 40 + maxi(0, relation(lord_id)) * 2


func gift_lord(lord_id: String) -> bool:
	var c := gift_cost(lord_id)
	if gold < c:
		return false
	gold -= c
	change_relation(lord_id, 8)
	changed.emit()
	return true


## Your strength vs theirs: the hero counts as several soldiers.
func threaten_lord(lord_id: String) -> Dictionary:
	var l := get_lord(lord_id)
	var mine := roster.count() + 3 + int(hero["level"])
	change_relation(lord_id, -15)
	if mine >= int(l["size"]) * 1.5:
		var pay := 25 + int(l["size"]) * 2
		gold += pay
		changed.emit()
		return {"ok": true, "gold": pay}
	return {"ok": false, "gold": 0}


func can_hire_via_lord(lord_id: String) -> bool:
	var l := get_lord(lord_id)
	return not l.is_empty() and relation(lord_id) >= -10 and merc["faction"] == "" and not at_war(l["faction"]) and not enemies_of(l["faction"]).is_empty()


func hire_via_lord(lord_id: String) -> bool:
	if not can_hire_via_lord(lord_id):
		return false
	var ok := take_contract(get_lord(lord_id)["faction"])
	if ok:
		change_relation(lord_id, 5)
	return ok


func get_bandit(id: int) -> Dictionary:
	for b in bandits:
		if b["id"] == id:
			return b
	return {}


func remove_bandit(id: int) -> void:
	for i in bandits.size():
		if bandits[i]["id"] == id:
			bandits.remove_at(i)
			return


# ---------------------------------------------------------------- battles

func start_battle(bandit_id: int) -> void:
	var b := get_bandit(bandit_id)
	if b.is_empty():
		return
	var brng := RandomNumberGenerator.new()
	brng.seed = hash(bandit_id * 977 + b["size"])
	var enemy := Balance.bandit_composition(b["size"], brng)
	var boss_id: String = b.get("boss", "")
	if boss_id != "":
		# the named boss leads the gang (first in line, so always on the field)
		enemy.erase("bandit_chief")
		enemy.push_front(WorldDefs.get_boss(boss_id)["type"])
	pending_battle = {"bandit_id": bandit_id, "enemy": enemy, "boss": boss_id}
	scene_requested.emit("battle")


func effective_battle_size() -> int:
	return auto_cap if battle_size == 0 else battle_size


func battle_size_label() -> String:
	return "Auto (%d per side now)" % auto_cap if battle_size == 0 else "%d vs %d" % [battle_size, battle_size]


## Auto battle size: grow when battles run smoothly, shrink when they stutter.
func report_battle_fps(avg_fps: float, soldiers_on_field: int) -> void:
	if avg_fps <= 0.0 or soldiers_on_field < auto_cap * 0.8:
		return
	if avg_fps < 40.0:
		auto_cap = maxi(Balance.AUTO_MIN, int(auto_cap * 0.75))
	elif avg_fps > 56.0:
		auto_cap = mini(Balance.AUTO_MAX, int(auto_cap * 1.25))


func start_skirmish(size: int) -> void:
	pending_battle = {"skirmish": true, "size": size}
	scene_requested.emit("battle")


## Battle config for the Battle scene, built from current state.
func make_battle_config() -> Dictionary:
	if pending_battle.get("skirmish", false):
		return _skirmish_config(int(pending_battle["size"]))
	var friendly: Array = []
	for s in roster.deployment_order():
		friendly.append({"type": s["type"], "soldier_id": s["id"]})
	# a lord fighting beside you: their troops join your side (after your own)
	friendly.append_array(pending_battle.get("allies", []))
	var enemy: Array = []
	for t in pending_battle.get("enemy", ["bandit", "bandit", "bandit"]):
		enemy.append({"type": t, "soldier_id": -1})
	if pending_battle.has("enemy_full"):
		enemy = pending_battle["enemy_full"].duplicate(true)
	var extra := {}
	if pending_battle.has("enemy_name"):
		extra["enemy_name"] = pending_battle["enemy_name"]
	if pending_battle.has("siege"):
		extra["siege"] = true
	if pending_battle.has("ally_lord"):
		extra["ally_name"] = get_lord(pending_battle["ally_lord"]).get("name", "")
	return extra.merged({
		"friendly": friendly, "enemy": enemy, "battle_size": effective_battle_size(),
		"hero": {"hp": hero_max_hp(), "damage": hero_damage(), "armor": hero_armor(), "level": hero["level"], "gear": equipped.duplicate()},
		"boss": pending_battle.get("boss", ""),
	})


## Applies a finished battle's outcome. `res` comes from Battle.make_result().
## Returns a summary dictionary for the results screen.
func apply_battle_result(res: Dictionary) -> Dictionary:
	var outcome: String = res["outcome"]
	var summary := {"outcome": outcome, "gold": 0, "loot": [], "items": [], "boss": "", "lost": [], "wounded": [], "escaped": [], "captured": [], "rescued": [],
		"xp_each": 0, "hero_levels": 0, "enemy_killed": res.get("enemy_killed", 0), "gold_lost": 0}
	var won := outcome == "victory"
	var survive_chance := Balance.WOUNDED_SURVIVE_CHANCE_WIN if won else Balance.WOUNDED_SURVIVE_CHANCE_LOSS
	var fallen: Array = res.get("fallen", [])
	for id in fallen:
		var s := roster.get_soldier(int(id))
		if s.is_empty():
			continue
		var r := rng.randf()
		if not won and r < Balance.DEFEAT_ESCAPE_CHANCE:
			# soft defeat (docs/VISION.md section 12): many slip away
			summary["escaped"].append(s["name"])
		elif not won and r < Balance.DEFEAT_ESCAPE_CHANCE + Balance.DEFEAT_CAPTURE_CHANCE:
			summary["captured"].append(s["name"])
			captured.append(s.duplicate())
			roster.remove(int(id))
		elif rng.randf() < survive_chance:
			summary["wounded"].append(s["name"])
		else:
			summary["lost"].append("%s the %s" % [s["name"], TroopDefs.display_name(s["type"])])
			roster.remove(int(id))
	var kills: Dictionary = res.get("kills", {})
	# bigger fights teach more: +1 EXP per enemy (capped), so later tiers keep pace
	var xp_base := (Balance.XP_PER_BATTLE + mini(int(res.get("enemy_total", 0)), 40)) if won else Balance.XP_PER_BATTLE / 2
	summary["xp_each"] = xp_base
	for id in res.get("deployed", []):
		var s := roster.get_soldier(int(id))
		if s.is_empty() or int(id) in fallen:
			continue
		var k: int = int(kills.get(str(id), kills.get(id, 0)))
		s["kills"] += k
		s["xp"] += int(round((xp_base + k * Balance.XP_PER_KILL) * (1.0 + 0.1 * skill("leadership"))))
	var mvp_kills := 0
	for id in kills:
		var s := roster.get_soldier(int(id))
		if not s.is_empty() and int(kills[id]) > mvp_kills:
			mvp_kills = int(kills[id])
			summary["mvp"] = "%s the %s" % [s["name"], TroopDefs.display_name(s["type"])]
	summary["mvp_kills"] = mvp_kills
	summary["hero_kills"] = int(res.get("hero_kills", 0))
	var hero_xp: int = int(res.get("hero_kills", 0)) * Balance.HERO_XP_PER_KILL
	var bandit_id: int = pending_battle.get("bandit_id", -1)
	var lord := get_lord(str(pending_battle.get("lord_id", "")))
	summary["enemy_name"] = pending_battle.get("enemy_name", "Bandits")
	if won and not captured.is_empty():
		# beating bandits frees soldiers they captured earlier
		for c in captured:
			roster.soldiers.append(c)
			summary["rescued"].append(c["name"])
		captured.clear()
	if won:
		hero_xp += Balance.HERO_XP_PER_WIN
		var g: int = int(res.get("enemy_killed", 0)) * Balance.GOLD_PER_BANDIT + rng.randi_range(5, 15)
		var loot_n := rng.randi_range(1, 3)
		for i in loot_n:
			var item: Dictionary = WorldDefs.LOOT_TABLE[rng.randi() % WorldDefs.LOOT_TABLE.size()]
			summary["loot"].append(item)
			g += item["value"]
		# hero gear drops: named bosses always drop their signature item
		var boss_id: String = pending_battle.get("boss", "")
		var size := int(res.get("enemy_total", res.get("enemy_beaten", 3)))
		var luck := clampf(size / 60.0 + play_time / 36000.0, 0.0, 1.0)
		if boss_id != "":
			var bd := WorldDefs.get_boss(boss_id)
			summary["boss"] = boss_id
			summary["items"].append(bd["drop"])
			summary["items"].append(ItemDefs.roll_drop(rng, minf(1.0, luck + 0.3)))
			g += int(bd["gold"])
			if not boss_id in bosses_beaten:
				bosses_beaten.append(boss_id)
		elif stats["battles_won"] == 0 and inventory.is_empty() and equipped.values().all(func(v): return v == ""):
			summary["items"].append(["iron_sword", "plank_shield", "padded_tunic"][rng.randi() % 3])   # first win: a gift to try on
		elif rng.randf() < Balance.GEAR_DROP_CHANCE + size * 0.01:
			summary["items"].append(ItemDefs.roll_drop(rng, luck))
		var siege_id: String = pending_battle.get("siege", "")
		if siege_id != "":
			# the castle is yours! (Phase 3 adds taxes, buildings and defence)
			var old_owner := owner_of(siege_id)
			settlements[siege_id]["owner"] = "player"
			settlements[siege_id]["garrison"] = 0
			g += 250
			summary["castle"] = WorldDefs.get_settlement(siege_id)["name"]
			world_news.emit("You captured %s from %s!" % [summary["castle"], FactionDefs.short_name(old_owner)])
		if not lord.is_empty():
			# beating a lord: a big purse, and they limp home for a few days
			g += 60 + int(res.get("enemy_beaten", 0)) * 6
			if merc["faction"] != "" and lord["faction"] in enemies_of(merc["faction"]):
				var bounty := 80 + int(res.get("enemy_beaten", 0)) * 4
				g += bounty
				summary["bounty"] = bounty
			lord["down_until"] = day + 4.0
			lord["size"] = 8
			lord["target"] = ""
			lord["siege_until"] = 0.0
			summary["lord"] = lord["name"]
		inventory.append_array(summary["items"])
		g = int(round(g * (1.0 + 0.1 * skill("trade"))))
		gold += g
		var qline := _quest_on_win(res, lord, bandit_id >= 0 and not get_bandit(bandit_id).is_empty())
		if qline != "":
			summary["quest"] = qline   # quest gold is paid on top and shown on its own line
		summary["gold"] = g
		remove_bandit(bandit_id)
		stats["battles_won"] += 1
		stats["bandits_defeated"] += int(res.get("enemy_beaten", res.get("enemy_killed", 0)))
	else:
		if not lord.is_empty():
			lord["size"] = maxi(4, int(lord["size"]) - int(res.get("enemy_killed", 0)))
		var sid: String = pending_battle.get("siege", "")
		if sid != "":
			settlements[sid]["garrison"] = maxi(6, garrison_of(sid) - int(res.get("enemy_killed", 0)))
		var b := get_bandit(bandit_id)
		if not b.is_empty():
			b["size"] = int(b["size"]) - int(res.get("enemy_killed", 0))
			if b["size"] <= 0:
				remove_bandit(bandit_id)
		if outcome == "defeat":
			var lost_gold := int(gold * Balance.DEFEAT_GOLD_LOSS)
			gold -= lost_gold
			summary["gold_lost"] = lost_gold
			var town := WorldDefs.nearest_town(party_pos)
			party_pos = town["pos"] + Vector2(0, 6)
			stats["battles_lost"] += 1
		else:
			# fled: step away from the bandits
			if not b.is_empty():
				var away: Vector2 = (party_pos - b["pos"]).normalized()
				if away == Vector2.ZERO:
					away = Vector2.DOWN
				party_pos += away * 8.0
	var ally := get_lord(str(pending_battle.get("ally_lord", "")))
	if not ally.is_empty():
		ally["fight_until"] = 0.0
		ally["foe"] = {}
		if won:
			change_relation(ally["id"], 10)
			for o in lords:
				if o["faction"] == ally["faction"] and o != ally:
					change_relation(o["id"], 3)
			ally["size"] = maxi(6, int(int(ally["size"]) * 0.85))
			summary["ally"] = "%s thanks you for the help! (relation +10, now %s)" % [ally["name"], relation_word(relation(ally["id"]))]
		else:
			ally["down_until"] = day + 3.0
			ally["size"] = 8
	if not lord.is_empty():
		lord["fight_until"] = 0.0
		lord["foe"] = {}
	summary["hero_levels"] = add_hero_xp(hero_xp)
	summary["hero_xp"] = hero_xp
	summary["ready_upgrades"] = roster.ready_to_upgrade_count()
	pending_battle = {}
	last_summary = summary
	encounter_grace = Balance.ENCOUNTER_GRACE
	changed.emit()
	return summary


func _skirmish_config(n: int) -> Dictionary:
	var srng := RandomNumberGenerator.new()
	srng.randomize()
	var friendly: Array = []
	for i in n:
		var r := srng.randf()
		var ft := "peasant"
		if r < 0.25: ft = "swordsman"
		elif r < 0.40: ft = "spearman"
		elif r < 0.60: ft = "archer"
		elif r < 0.68: ft = "royal_guard"
		elif r < 0.74: ft = "berserker"
		elif r < 0.80: ft = "pikeman"
		elif r < 0.86: ft = "longbowman"
		friendly.append({"type": ft, "soldier_id": -1})
	var enemy: Array = []
	for t in Balance.bandit_composition(n, srng):
		enemy.append({"type": t, "soldier_id": -1})
	# Equal sides. Only `effective_battle_size()` fight at once per side; the
	# rest march in as reinforcements, so huge armies stay smooth.
	return {"friendly": friendly, "enemy": enemy, "battle_size": mini(n, effective_battle_size()), "skirmish": true,
		"hero": {"hp": 400, "damage": 24, "level": 5}}


# ---------------------------------------------------------------- save / load

func to_data() -> Dictionary:
	var bl: Array = []
	for b in bandits:
		bl.append({"id": b["id"], "size": b["size"], "pos": [b["pos"].x, b["pos"].y], "boss": b.get("boss", ""),
			"home": [b["home"].x, b["home"].y], "wander": [b["wander"].x, b["wander"].y]})
	return {
		"version": SAVE_VERSION, "gold": gold, "day": day, "hero": hero.duplicate(),
		"roster": roster.to_data(), "party_pos": [party_pos.x, party_pos.y],
		"settlements": settlements.duplicate(true), "bandits": bl,
		"next_bandit_id": next_bandit_id, "last_spawn_day": last_spawn_day,
		"stats": stats.duplicate(), "pois_used": pois_used.duplicate(), "captured": captured.duplicate(true), "inventory": inventory.duplicate(), "equipped": equipped.duplicate(),
		"play_time": play_time, "companions": companions.duplicate(), "vassal": vassal, "quest": quest.duplicate(), "food": food, "market_bought": market_bought.duplicate(true), "tavern_round": tavern_round.duplicate(), "relations": relations.duplicate(), "war": war.duplicate(), "skills": skills.duplicate(), "faction_wars": faction_wars.duplicate(true), "merc": merc.duplicate(true), "lords": _lords_data(), "tutorial_step": tutorial_step, "gear_opened": gear_opened, "bosses_beaten": bosses_beaten.duplicate(), "battle_size": battle_size, "auto_cap": auto_cap, "fast_graphics": fast_graphics,
	}


func from_data(d: Dictionary) -> void:
	gold = int(d.get("gold", Balance.START_GOLD))
	day = float(d.get("day", 1.0))
	var h: Dictionary = d.get("hero", {}) if d.get("hero") is Dictionary else {}
	hero = {"name": str(h.get("name", "You")), "level": int(h.get("level", 1)), "xp": int(h.get("xp", 0))}
	roster = Roster.new()
	roster.from_data(d.get("roster", {}) if d.get("roster") is Dictionary else {})
	captured = []
	for c in _list(d, "captured"):
		if c is Dictionary and c.has("id") and TroopDefs.DEFS.has(str(c.get("type", ""))):
			captured.append({"id": int(c["id"]), "type": str(c["type"]), "name": str(c.get("name", "Soldier")), "xp": int(c.get("xp", 0)), "kills": int(c.get("kills", 0))})
	for c in captured:
		roster.next_id = maxi(roster.next_id, int(c["id"]) + 1)
	# saves from before the guided start (v0.6 and older) skip the tutorial
	tutorial_step = int(d.get("tutorial_step", 99))
	gear_opened = bool(d.get("gear_opened", true))
	inventory = []
	for it in _list(d, "inventory"):
		if ItemDefs.ITEMS.has(str(it)):
			inventory.append(str(it))
	equipped = {"weapon": "", "armour": "", "shield": ""}
	var eq: Dictionary = d.get("equipped", {}) if d.get("equipped") is Dictionary else {}
	for slot in equipped:
		if ItemDefs.ITEMS.has(str(eq.get(slot, ""))):
			equipped[slot] = str(eq[slot])
	play_time = float(d.get("play_time", 0.0))
	skills = {"combat": 0, "leadership": 0, "trade": 0}
	var sk = d.get("skills", {})
	if sk is Dictionary:
		for k in skills:
			skills[k] = clampi(int(sk.get(k, 0)), 0, SkillDefs.MAX_RANK)
	war = {}
	var wd = d.get("war", {})
	if wd is Dictionary:
		for f in wd:
			if FactionDefs.FACTIONS.has(str(f)) and wd[f]:
				war[str(f)] = true
	if d.has("faction_wars"):
		faction_wars = []
		for p in _list(d, "faction_wars"):
			if p is Array and p.size() == 2 and FactionDefs.FACTIONS.has(str(p[0])) and FactionDefs.FACTIONS.has(str(p[1])):
				faction_wars.append(_pair(str(p[0]), str(p[1])))
	else:
		faction_wars = [["moonthorn", "oakmere"], ["frostboulder", "sunwhistle"]]
	merc = {"faction": "", "until": 0.0, "wars": []}
	var md = d.get("merc", {})
	if md is Dictionary and FactionDefs.FACTIONS.has(str(md.get("faction", ""))):
		merc = {"faction": str(md["faction"]), "until": float(md.get("until", 0.0)), "wars": []}
		for e in (md.get("wars", []) if md.get("wars") is Array else []):
			merc["wars"].append(str(e))
	var saved := {}
	for l in _list(d, "lords"):
		if l is Dictionary and l.has("id"):
			saved[str(l["id"])] = l
	lords = []
	for ld in FactionDefs.LORDS:
		var home: Vector2 = WorldDefs.get_settlement(ld["home"])["pos"]
		var sl: Dictionary = saved.get(ld["id"], {})
		var p := _vec(sl.get("pos"), home + Vector2(0, 6))
		lords.append({"id": ld["id"], "faction": ld["faction"], "name": ld["name"], "home": ld["home"],
			"pos": p, "dest": _vec(sl.get("dest"), p), "size": int(sl.get("size", 14)), "down_until": float(sl.get("down_until", 0.0)),
			"target": str(sl.get("target", "")) if WorldDefs.get_settlement(str(sl.get("target", ""))).size() > 0 else "", "siege_until": float(sl.get("siege_until", 0.0))})
	food = clampf(float(d.get("food", Balance.START_FOOD)), 0.0, 30.0)
	companions = []
	for c in _list(d, "companions"):
		if FactionDefs.COMPANIONS.has(str(c)) and not str(c) in companions:
			companions.append(str(c))
	vassal = str(d.get("vassal", "")) if FactionDefs.FACTIONS.has(str(d.get("vassal", ""))) else ""
	quest = {}
	var qd = d.get("quest", {})
	if qd is Dictionary and qd.has("kind") and qd.has("need") and qd.has("reward") and not WorldDefs.get_settlement(str(qd.get("town", ""))).is_empty():
		quest = qd.duplicate()
	market_bought = {}
	var mb = d.get("market_bought", {})
	if mb is Dictionary:
		for k in mb:
			if mb[k] is Array:
				market_bought[str(k)] = mb[k].map(func(x): return str(x))
	tavern_round = {}
	var trd = d.get("tavern_round", {})
	if trd is Dictionary:
		for k in trd:
			tavern_round[str(k)] = float(trd[k])
	relations = {}
	var rd = d.get("relations", {})
	if rd is Dictionary:
		for k in rd:
			relations[str(k)] = clampi(int(rd[k]), -100, 100)
	bosses_beaten = []
	for bid in _list(d, "bosses_beaten"):
		bosses_beaten.append(str(bid))
	pois_used = {}
	var pu: Dictionary = d.get("pois_used", {}) if d.get("pois_used") is Dictionary else {}
	for k in pu:
		pois_used[str(k)] = float(pu[k])
	party_pos = _vec(d.get("party_pos"), WorldDefs.START_POS)
	settlements.clear()
	var sd: Dictionary = d.get("settlements", {}) if d.get("settlements") is Dictionary else {}
	for s in WorldDefs.SETTLEMENTS:
		var ss = sd.get(s["id"], {})
		var rec: int = int(ss.get("recruits", s["max_recruits"])) if ss is Dictionary else s["max_recruits"]
		var gar: int = int(ss.get("garrison", Balance.CASTLE_GARRISON if s["kind"] == "castle" else 0)) if ss is Dictionary else 0
		settlements[s["id"]] = {"recruits": rec, "garrison": gar}
		if ss is Dictionary and ss.get("troops") is Array:
			var tr: Array = []
			for t in ss["troops"]:
				if t is Dictionary and t.has("id") and TroopDefs.DEFS.has(str(t.get("type", ""))):
					tr.append({"id": int(t["id"]), "type": str(t["type"]), "name": str(t.get("name", "Soldier")), "xp": int(t.get("xp", 0)), "kills": int(t.get("kills", 0))})
					roster.next_id = maxi(roster.next_id, int(t["id"]) + 1)
			settlements[s["id"]]["troops"] = tr
		if ss is Dictionary and ss.has("owner") and (FactionDefs.FACTIONS.has(str(ss["owner"])) or str(ss["owner"]) == "player"):
			settlements[s["id"]]["owner"] = str(ss["owner"])
	bandits.clear()
	for b in _list(d, "bandits"):
		if not (b is Dictionary and b.has("id")):
			continue
		var bp := _vec(b.get("pos"), WorldDefs.HIDEOUTS[0])
		var boss_id := str(b.get("boss", ""))
		if boss_id != "" and WorldDefs.get_boss(boss_id).is_empty():
			boss_id = ""
		bandits.append({"id": int(b["id"]), "size": maxi(1, int(b.get("size", 5))), "boss": boss_id,
			"pos": bp, "home": _vec(b.get("home"), bp), "wander": _vec(b.get("wander"), bp)})
	next_bandit_id = int(d.get("next_bandit_id", 1))
	for b in bandits:
		next_bandit_id = maxi(next_bandit_id, int(b["id"]) + 1)
	last_spawn_day = float(d.get("last_spawn_day", day))
	var st: Dictionary = d.get("stats", {}) if d.get("stats") is Dictionary else {}
	stats = {"battles_won": int(st.get("battles_won", 0)), "battles_lost": int(st.get("battles_lost", 0)),
		"bandits_defeated": int(st.get("bandits_defeated", 0))}
	battle_size = int(d.get("battle_size", Balance.DEFAULT_BATTLE_SIZE))
	fast_graphics = bool(d.get("fast_graphics", fast_graphics))
	auto_cap = int(d.get("auto_cap", auto_cap))
	pending_battle = {}
	encounter_grace = Balance.ENCOUNTER_GRACE
	game_started = true
	changed.emit()


func _lords_data() -> Array:
	var a: Array = []
	for l in lords:
		a.append({"id": l["id"], "pos": [l["pos"].x, l["pos"].y], "dest": [l["dest"].x, l["dest"].y], "size": l["size"], "down_until": l["down_until"],
			"target": l.get("target", ""), "siege_until": l.get("siege_until", 0.0)})
	return a


## Save-file helpers: tolerate missing or damaged fields from old versions.
static func _list(d: Dictionary, key: String) -> Array:
	return d[key] if d.get(key) is Array else []


static func _vec(v, fallback: Vector2) -> Vector2:
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback


func save_game(path: String = SAVE_PATH) -> bool:
	# keep the previous good save as a backup, in case this write is cut short
	if FileAccess.file_exists(path):
		var old := FileAccess.get_file_as_string(path)
		if typeof(JSON.parse_string(old)) == TYPE_DICTIONARY:
			var bf := FileAccess.open(path + ".bak", FileAccess.WRITE)
			if bf:
				bf.store_string(old)
				bf.close()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Could not save: %s" % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(to_data()))
	f.close()
	return true


func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func load_game(path: String = SAVE_PATH) -> bool:
	if not has_save(path):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY and FileAccess.file_exists(path + ".bak"):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(path + ".bak"))   # damaged: use the backup
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	from_data(parsed)
	return true


func delete_save(path: String = SAVE_PATH) -> void:
	if has_save(path):
		DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path + ".bak"):
		DirAccess.remove_absolute(path + ".bak")


func apply_graphics(vp: Viewport) -> void:
	if vp == null:
		return
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.6 if fast_graphics else 1.0


# ---------------------------------------------------------------- points of interest

const MERCHANT_PRICES := {"swordsman": 40, "archer": 35, "spearman": 38}


func poi_ready(id: String) -> bool:
	var p := WorldDefs.get_poi(id)
	if p.is_empty():
		return false
	if not pois_used.has(id):
		return true
	return p["refresh"] > 0 and day - float(pois_used[id]) >= p["refresh"]


## Uses a point of interest. Returns a sentence describing what happened.
func use_poi(id: String) -> String:
	var p := WorldDefs.get_poi(id)
	if p.is_empty() or (p["kind"] != "merchant" and not poi_ready(id)):
		return ""
	var msg := ""
	match p["kind"]:
		"chest":
			var g := mini(40 + int(day) * 5, 150)
			gold += g
			msg = "You found %d gold!" % g
			if rng.randf() < 0.5:
				var it := ItemDefs.roll_drop(rng, clampf(play_time / 36000.0, 0.0, 0.6))
				inventory.append(it)
				msg += "\nAnd inside: %s (%s)! Equip it under Hero." % [ItemDefs.get_item(it)["name"], ItemDefs.rarity_name(it)]
		"cart":
			var item: Dictionary = WorldDefs.LOOT_TABLE[rng.randi() % WorldDefs.LOOT_TABLE.size()]
			var g: int = 25 + int(item["value"])
			gold += g
			msg = "You salvage a %s and some coins: %d gold." % [item["name"], g]
		"shrine":
			for s in roster.soldiers:
				roster.add_xp(s["id"], 10)
			add_hero_xp(15)
			msg = "A warm glow! Every soldier gains 10 EXP and you gain 15."
		"tower":
			var first := not pois_used.has(id)
			if first:
				add_hero_xp(20)
			scouted_until = day + 3.0
			var spots: Array = []
			for b in bandits:
				var near: Dictionary = WorldDefs.nearest_town(b["pos"])
				var where := "near %s" % near["name"]
				var bd := WorldDefs.get_boss(b.get("boss", ""))
				spots.append(("%s (%d) %s" % [bd["name"], b["size"], where]) if not bd.is_empty() else ("%d %s" % [b["size"], where]))
			spots.sort()
			msg = ("You gain 20 EXP for the climb. " if first else "") + "You spot %d bandit gangs, marked on your map for 3 days:\n%s" % [bandits.size(), ", ".join(spots)]
		"traveller":
			roster.add("peasant", 1, rng)
			msg = "\"Thank you! Let me join your band.\" A new peasant joins you."
	pois_used[id] = day
	changed.emit()
	return msg


func buy_from_merchant(type: String) -> bool:
	var price: int = MERCHANT_PRICES.get(type, 999)
	if gold < price or party_room() <= 0:
		return false
	gold -= price
	roster.add(type, 1, rng)
	changed.emit()
	return true
