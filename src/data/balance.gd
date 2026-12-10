class_name Balance
## Tunable numbers in one place so gameplay can be balanced without hunting.

const START_GOLD := 120
const START_PEASANTS := 3

# Campaign map
const DAY_SECONDS := 12.0            # real seconds per in-game day on the map
const PLAYER_MAP_SPEED := 9.0
const BANDIT_WANDER_SPEED := 2.5   # slow, so players can catch them
const BANDIT_CHASE_SPEED := 7.0
const BANDIT_SIGHT := 15.0
const ENCOUNTER_RADIUS := 3.2
const SETTLEMENT_RADIUS := 4.5
const MAX_BANDIT_PARTIES := 4
const BANDIT_RESPAWN_DAYS := 0.75
const ENCOUNTER_GRACE := 3.0         # seconds of safety after menus / battles
const BRIBE_COST := 20

# Battles
const DEFAULT_BATTLE_SIZE := 10      # max soldiers per side on the field at once
const BATTLE_SIZES := [0, 10, 20, 40, 80, 150]   # 0 = Auto (adapts to your phone)
const AUTO_MIN := 20
const AUTO_MAX := 200
const SKIRMISH_SIZES := [25, 50, 100, 150, 200]
const XP_PER_BATTLE := 15
const XP_PER_KILL := 6
const GOLD_PER_BANDIT := 8
const WOUNDED_SURVIVE_CHANCE_WIN := 0.4
const WOUNDED_SURVIVE_CHANCE_LOSS := 0.2
const DEFEAT_GOLD_LOSS := 0.2
const DEFEAT_ESCAPE_CHANCE := 0.4    # downed soldiers who slip away after a loss
const DEFEAT_CAPTURE_CHANCE := 0.15  # taken by bandits; freed by your next win
const GEAR_DROP_CHANCE := 0.25      # + 1% per bandit; bosses always drop
const ROUT_FRACTION := 0.25          # bandits flee when this fraction remains

# Hero progression
const HERO_HP_PER_LEVEL := 25
const HERO_DAMAGE_PER_LEVEL := 2
const HERO_XP_PER_KILL := 10
const HERO_XP_PER_WIN := 30


static func hero_xp_to_next(level: int) -> int:
	return 60 + level * 40


## Bandit parties grow as days pass, so armies get bigger over time.
static func bandit_party_size(day: float, rng: RandomNumberGenerator) -> int:
	var base := 4.0 + day * 0.6
	return clampi(int(round(base * rng.randf_range(0.8, 1.25))), 3, 100)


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
const HERO_CAPTAIN_LEVEL := 5
const HERO_KING_LEVEL := 10
