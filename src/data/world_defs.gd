class_name WorldDefs
## Static campaign-map layout. Positions are Vector2(x, z) on the ground plane.

const MAP_HALF := Vector2(70, 50)
const START_POS := Vector2(-36, 24)

const SETTLEMENTS := [
	{"id": "brindleford", "name": "Brindleford", "kind": "town", "pos": Vector2(-42, 18),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8, "owner": "oakmere",
		"blurb": "A cosy river town famous for honey cakes and loud geese."},
	{"id": "oakhaven", "name": "Oakhaven", "kind": "town", "pos": Vector2(6, -32),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8, "owner": "moonthorn",
		"blurb": "Woodcutters and carpenters live under the great old oaks."},
	{"id": "marrowgate", "name": "Marrowgate", "kind": "town", "pos": Vector2(46, 20),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 10, "owner": "sunwhistle",
		"blurb": "A busy market town at the crossroads. Everyone is selling something."},
	{"id": "thornwall", "name": "Castle Thornwall", "kind": "castle", "pos": Vector2(4, 8),
		"recruit_type": "swordsman", "recruit_cost": 45, "max_recruits": 2, "owner": "oakmere",
		"blurb": "The stern stone seat of old Lord Aldwin. Sieges and lordship will come in a later update."},
	{"id": "pebblebrook", "name": "Pebblebrook", "kind": "village", "pos": Vector2(-20, -12),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4, "owner": "frostboulder",
		"blurb": "A sleepy farming village. The farmers here are tough and cheap to hire."},
	{"id": "mossyhollow", "name": "Mossy Hollow", "kind": "village", "pos": Vector2(28, -4),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4, "owner": "moonthorn",
		"blurb": "Mushroom farmers in a damp green dell."},
]

## Points of interest from Nick's sheet (docs/concept/map_pois_v1.png).
## refresh: days before it can be used again (0 = always open).
const POIS := [
	{"id": "chest_w", "kind": "chest", "pos": Vector2(-60, 4), "refresh": 7},
	{"id": "chest_s", "kind": "chest", "pos": Vector2(20, 44), "refresh": 7},
	{"id": "cart", "kind": "cart", "pos": Vector2(26, 32), "refresh": 6},
	{"id": "merchant", "kind": "merchant", "pos": Vector2(-22, 6), "refresh": 0},
	{"id": "shrine", "kind": "shrine", "pos": Vector2(32, -22), "refresh": 3},
	{"id": "tower", "kind": "tower", "pos": Vector2(-34, -34), "refresh": 0},
	{"id": "traveller", "kind": "traveller", "pos": Vector2(62, 0), "refresh": 5},
]

const POI_TEXT := {
	"chest": {"title": "Treasure Chest", "blurb": "Half buried under a rock, a chest glitters with coins."},
	"cart": {"title": "Abandoned Cart", "blurb": "A broken cart, left behind in a hurry. Some of its goods are still here."},
	"merchant": {"title": "Wandering Merchant", "blurb": "\"Fine fighters for hire! Only the best, friend!\" His donkey nods along."},
	"shrine": {"title": "Old Shrine", "blurb": "A blue stone hums softly. Resting here makes everyone feel braver."},
	"tower": {"title": "Ruined Watchtower", "blurb": "From the top you can see far across the land."},
	"traveller": {"title": "Lost Traveller", "blurb": "A tired traveller warms up by a small fire."},
}


static func get_poi(id: String) -> Dictionary:
	for p in POIS:
		if p["id"] == id:
			return p
	return {}


## Bandit hideouts: parties spawn near these and wander around them.
const HIDEOUTS := [Vector2(-52, -30), Vector2(48, -34), Vector2(-14, 36), Vector2(58, 42), Vector2(-58, 40)]

const LOOT_TABLE := [
	{"name": "Rusty Dagger", "value": 8},
	{"name": "Copper Ring", "value": 15},
	{"name": "Muddy Boots", "value": 6},
	{"name": "Sack of Turnips", "value": 5},
	{"name": "Silver Brooch", "value": 30},
	{"name": "Stolen Cheese Wheel", "value": 12},
	{"name": "Dented Helmet", "value": 14},
]


static func get_settlement(id: String) -> Dictionary:
	for s in SETTLEMENTS:
		if s["id"] == id:
			return s
	return {}


static func nearest_town(pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for s in SETTLEMENTS:
		if s["kind"] != "town":
			continue
		var d: float = pos.distance_to(s["pos"])
		if d < best_d:
			best_d = d
			best = s
	return best


## Named bandit bosses (docs/concept/bosses_v1.png), in order. Each one shows
## up once you have played `unlock_min` minutes and beaten the one before.
## Signature drops rise in rarity from Rick to Blackfang.
const BOSSES := [
	{"id": "rick", "type": "boss_rick", "name": "Runt Rick", "stars": 1, "tagline": "A loud little pest with big dreams.",
		"gang": 10, "unlock_min": 30, "drop": "rick_club", "gold": 120, "hideout": 2},
	{"id": "tony", "type": "boss_tony", "name": "Fat Tony the Hoarder", "stars": 2, "tagline": "Fights for food, gold and another nap.",
		"gang": 18, "unlock_min": 90, "drop": "tony_cleaver", "gold": 250, "hideout": 0},
	{"id": "oat", "type": "boss_oat", "name": "One-Eye Oat", "stars": 3, "tagline": "Ruthless leader who never misses a chance for loot.",
		"gang": 28, "unlock_min": 180, "drop": "oat_axe", "gold": 400, "hideout": 1},
	{"id": "molly", "type": "boss_molly", "name": "Mad Molly", "stars": 4, "tagline": "Explosives, chaos and a lot of screaming.",
		"gang": 40, "unlock_min": 300, "drop": "molly_dagger", "gold": 600, "hideout": 3},
	{"id": "blackfang", "type": "boss_blackfang", "name": "Blackfang the Warlord", "stars": 5, "tagline": "The bandit king who wants the whole realm.",
		"gang": 60, "unlock_min": 480, "drop": "blackfang_sword", "gold": 1200, "hideout": 4},
]


static func get_boss(id: String) -> Dictionary:
	for b in BOSSES:
		if b["id"] == id:
			return b
	return {}


static func stars(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)
