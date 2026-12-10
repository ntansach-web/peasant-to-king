class_name Balance
## Tunable numbers in one place so gameplay can be balanced without hunting.

const START_GOLD := 60
const START_PEASANTS := 3

# Campaign map
const DAY_SECONDS := 24.0            # real seconds per in-game day on the map
const PLAYER_MAP_SPEED := 15.0
const BANDIT_WANDER_SPEED := 3.5   # slow, so players can catch them
const BANDIT_CHASE_SPEED := 10.0
const BANDIT_SIGHT := 15.0
const ENCOUNTER_RADIUS := 3.2
const SETTLEMENT_RADIUS := 4.5
const MAX_BANDIT_PARTIES := 14       # Nick: more bandits to fight; v0.13 map is ~3x bigger
const BANDIT_RESPAWN_DAYS := 0.3
const ENCOUNTER_GRACE := 3.0         # seconds of safety after menus / battles
const BRIBE_COST := 20

# Battles
const DEFAULT_BATTLE_SIZE := 10      # max soldiers per side on the field at once
const BATTLE_SIZES := [0, 10, 20, 40, 80, 150]   # 0 = Auto (adapts to your phone)
const AUTO_MIN := 20
const AUTO_MAX := 200
const SKIRMISH_SIZES := [25, 50, 100, 150, 200]
const XP_PER_BATTLE := 12           # + 1 per enemy in the fight (bigger fights teach more)
const XP_PER_KILL := 6
const GOLD_PER_BANDIT := 8
const WOUNDED_SURVIVE_CHANCE_WIN := 0.4
const WOUNDED_SURVIVE_CHANCE_LOSS := 0.2
const DEFEAT_GOLD_LOSS := 0.2
const DEFEAT_ESCAPE_CHANCE := 0.4    # downed soldiers who slip away after a loss
const DEFEAT_CAPTURE_CHANCE := 0.15  # taken by bandits; freed by your next win
const WAGE_PER_TIER := 0.5          # daily pay per soldier per tier (gold sink)
const GEAR_DROP_CHANCE := 0.25      # + 1% per bandit; bosses always drop
const ROUT_FRACTION := 0.25          # bandits flee when this fraction remains

# Hero progression
const HERO_HP_PER_LEVEL := 25
const HERO_DAMAGE_PER_LEVEL := 2
const HERO_XP_PER_KILL := 10
const HERO_XP_PER_WIN := 30


static func hero_xp_to_next(level: int) -> int:
	# steeper later on: ~lv5 by Runt Rick (30 min), captain look (lv8) around 2-3 h
	return 60 + level * 30 + level * level * 12


## Bandit parties grow as days pass, so armies get bigger over time.
static func bandit_party_size(day: float, rng: RandomNumberGenerator) -> int:
	# paced to the vision targets: ~4 at the start, ~12 by Runt Rick (30 min)
	var base := 3.0 + day * 0.3
	return clampi(int(round(base * rng.randf_range(0.8, 1.25))), 3, 80)


const CASTLE_GARRISON := 24          # defenders in a castle at the start
const CASTLE_INCOME := 40            # gold a day from a castle you hold


## Lords lead armies that grow over time (bigger than bandit gangs).
static func lord_size(day: float, rng: RandomNumberGenerator) -> int:
	return clampi(int(round((12.0 + day * 0.35) * rng.randf_range(0.85, 1.15))), 10, 90)


## A lord's army: their nation's troops, more veterans as the days pass.
static func lord_composition(size: int, day: float, rng: RandomNumberGenerator) -> Array:
	var vet := clampf(day / 120.0, 0.05, 0.4)     # share of tier 3
	var troops: Array = []
	for i in size:
		var r := rng.randf()
		var t := "peasant"
		if r < vet:
			t = ["royal_guard", "berserker", "longbowman", "pikeman"][rng.randi() % 4]
		elif r < vet + 0.22:
			t = "swordsman"
		elif r < vet + 0.4:
			t = "archer"
		elif r < vet + 0.55:
			t = "spearman"
		troops.append(t)
	return troops


## How many soldiers the hero can lead: grows with level and with every boss
## beaten (fame). Phase 2 adds more (castles, lords).
static func party_limit(level: int, bosses_beaten: int) -> int:
	return 4 + level * 2 + bosses_beaten * 5


static func bandit_composition(size: int, rng: RandomNumberGenerator) -> Array:
	# Mixed gangs so orders matter: archers to rush, brutes to hold off,
	# scouts that dash for your archers, and a boss leading big gangs.
	var troops: Array = []
	if size >= 8:
		troops.append("bandit_chief")
	while troops.size() < size:
		var r := rng.randf()
		var t := "bandit"
		if r < 0.2:
			t = "bandit_archer"
		elif r < 0.3:
			t = "bandit_slinger"
		elif r < 0.42 and size >= 4:
			t = "bandit_brute"
		elif r < 0.54 and size >= 4:
			t = "bandit_scout"
		troops.append(t)
	return troops


# Hero looks: farm boy -> captain -> king (placeholder until kingship exists)
const HERO_CAPTAIN_LEVEL := 8    # ~2-3 hours (vision: captain at 3h)
const HERO_KING_LEVEL := 14

## A lord's map fight lasts this long (days) so you can walk over and join in.
const LORD_FIGHT_DAYS := 0.6

## Towns (v0.15). Food is gentle: running out only slows map travel a little.
const START_FOOD := 6.0
const HUNGRY_SPEED := 0.8
const MARKET_RESTOCK_DAYS := 5.0
const ROUND_XP := 5
const VASSAL_RELATION := 15   # "Friendly" with the lord you swear to
