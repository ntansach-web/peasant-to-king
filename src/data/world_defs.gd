class_name WorldDefs
## Static campaign-map layout. Positions are Vector2(x, z) on the ground plane.

const MAP_HALF := Vector2(70, 50)
const START_POS := Vector2(-36, 24)

const SETTLEMENTS := [
	{"id": "brindleford", "name": "Brindleford", "kind": "town", "pos": Vector2(-42, 18),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8,
		"blurb": "A cosy river town famous for honey cakes and loud geese."},
	{"id": "oakhaven", "name": "Oakhaven", "kind": "town", "pos": Vector2(6, -32),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8,
		"blurb": "Woodcutters and carpenters live under the great old oaks."},
	{"id": "marrowgate", "name": "Marrowgate", "kind": "town", "pos": Vector2(46, 20),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 10,
		"blurb": "A busy market town at the crossroads. Everyone is selling something."},
	{"id": "thornwall", "name": "Castle Thornwall", "kind": "castle", "pos": Vector2(4, 8),
		"recruit_type": "swordsman", "recruit_cost": 45, "max_recruits": 2,
		"blurb": "The stern stone seat of old Lord Aldwin. Sieges and lordship will come in a later update."},
	{"id": "pebblebrook", "name": "Pebblebrook", "kind": "village", "pos": Vector2(-20, -12),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4,
		"blurb": "A sleepy farming village. The farmers here are tough and cheap to hire."},
	{"id": "mossyhollow", "name": "Mossy Hollow", "kind": "village", "pos": Vector2(28, -4),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4,
		"blurb": "Mushroom farmers in a damp green dell."},
]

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
