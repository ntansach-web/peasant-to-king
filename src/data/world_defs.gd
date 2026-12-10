class_name WorldDefs
## Static campaign-map layout. Positions are Vector2(x, z) on the ground plane.

const MAP_HALF := Vector2(130, 90)   # v0.13: the Four Kingdoms (was 70x50)
const START_POS := Vector2(-36, 24)

## Rough kingdom regions for ground tint (centre, radius). Oakmere is the green west.
const REGIONS := [
	{"faction": "frostboulder", "center": Vector2(-20, -78), "radius": 62.0, "tint": Color(0.86, 0.92, 0.95)},
	{"faction": "sunwhistle", "center": Vector2(85, 55), "radius": 58.0, "tint": Color(0.93, 0.84, 0.56)},
	{"faction": "moonthorn", "center": Vector2(80, -45), "radius": 52.0, "tint": Color(0.66, 0.63, 0.74)},
]

const SETTLEMENTS := [
	# --- Oakmere (green farmland, west) ---
	{"id": "brindleford", "name": "Brindleford", "kind": "town", "pos": Vector2(-42, 18),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8, "owner": "oakmere",
		"blurb": "A cosy river town famous for honey cakes and loud geese."},
	{"id": "appleby", "name": "Appleby-on-Mud", "kind": "town", "pos": Vector2(-96, 44),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8, "owner": "oakmere",
		"blurb": "Orchards as far as you can see. The mud is free."},
	{"id": "greenbarrow", "name": "Greenbarrow", "kind": "town", "pos": Vector2(-80, -14),
		"recruit_type": "peasant", "recruit_cost": 11, "max_recruits": 9, "owner": "oakmere",
		"blurb": "The royal granary town. King Tater visits for the potato fair."},
	{"id": "thornwall", "name": "Castle Thornwall", "kind": "castle", "pos": Vector2(4, 8),
		"recruit_type": "swordsman", "recruit_cost": 45, "max_recruits": 2, "owner": "oakmere",
		"blurb": "A stern stone castle guarding the crossroads of the realm."},
	{"id": "acornhold", "name": "Acornhold", "kind": "castle", "pos": Vector2(-112, 4),
		"recruit_type": "swordsman", "recruit_cost": 45, "max_recruits": 2, "owner": "oakmere",
		"blurb": "Built around one enormous oak. Squirrels pay no taxes here."},
	{"id": "pebblebrook", "name": "Pebblebrook", "kind": "village", "pos": Vector2(-20, -12),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4, "owner": "oakmere",
		"blurb": "A sleepy farming village. The farmers here are tough and cheap to hire."},
	{"id": "turnipton", "name": "Turnipton", "kind": "village", "pos": Vector2(-62, 62),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4, "owner": "oakmere",
		"blurb": "Home of the giant turnip contest. Last year's winner needed a cart."},
	# --- Moonthorn (misty swamps, north-east) ---
	{"id": "oakhaven", "name": "Oakhaven", "kind": "town", "pos": Vector2(18, -36),
		"recruit_type": "peasant", "recruit_cost": 10, "max_recruits": 8, "owner": "moonthorn",
		"blurb": "Woodcutters under great old oaks, now flying purple flags."},
	{"id": "gloomfen", "name": "Gloomfen", "kind": "town", "pos": Vector2(92, -52),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 9, "owner": "moonthorn",
		"blurb": "Foggy streets, glowing mushrooms and very dramatic poets."},
	{"id": "ravenmoor", "name": "Castle Ravenmoor", "kind": "castle", "pos": Vector2(56, -24),
		"recruit_type": "swordsman", "recruit_cost": 48, "max_recruits": 2, "owner": "moonthorn",
		"blurb": "Ravens on every tower. Nobody knows who feeds them."},
	{"id": "murkspire", "name": "Murkspire", "kind": "castle", "pos": Vector2(116, -78),
		"recruit_type": "swordsman", "recruit_cost": 48, "max_recruits": 2, "owner": "moonthorn",
		"blurb": "A crooked keep sinking very slowly into the bog."},
	{"id": "mossyhollow", "name": "Mossy Hollow", "kind": "village", "pos": Vector2(30, -4),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4, "owner": "moonthorn",
		"blurb": "Mushroom farmers in a damp green dell."},
	# --- Frostboulder (snowy mountains, north) ---
	{"id": "frostholm", "name": "Frostholm", "kind": "town", "pos": Vector2(-46, -72),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 8, "owner": "frostboulder",
		"blurb": "Miners, bears and the warmest soup in the north."},
	{"id": "snowbottom", "name": "Snowbottom", "kind": "town", "pos": Vector2(22, -82),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 8, "owner": "frostboulder",
		"blurb": "Everyone here sleds to work. Even the mayor."},
	{"id": "brrrhold", "name": "Castle Brrrhold", "kind": "castle", "pos": Vector2(-94, -62),
		"recruit_type": "swordsman", "recruit_cost": 50, "max_recruits": 2, "owner": "frostboulder",
		"blurb": "Thick walls of ice-blue stone. Bring a scarf."},
	{"id": "chillwick", "name": "Chillwick Keep", "kind": "castle", "pos": Vector2(-12, -54),
		"recruit_type": "swordsman", "recruit_cost": 50, "max_recruits": 2, "owner": "frostboulder",
		"blurb": "A border keep that watches Oakmere with icy suspicion."},
	{"id": "mittens", "name": "Mittensdale", "kind": "village", "pos": Vector2(-70, -40),
		"recruit_type": "peasant", "recruit_cost": 7, "max_recruits": 4, "owner": "frostboulder",
		"blurb": "Knitters' village. Every fence post wears a little hat."},
	# --- Sunwhistle (sandy south-east) ---
	{"id": "marrowgate", "name": "Marrowgate", "kind": "town", "pos": Vector2(46, 20),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 10, "owner": "sunwhistle",
		"blurb": "A busy market town at the crossroads. Everyone is selling something."},
	{"id": "sandypants", "name": "Sandypants Oasis", "kind": "town", "pos": Vector2(104, 52),
		"recruit_type": "peasant", "recruit_cost": 12, "max_recruits": 10, "owner": "sunwhistle",
		"blurb": "Palm trees, camels and sand in absolutely everything."},
	{"id": "dunesworth", "name": "Dunesworth", "kind": "town", "pos": Vector2(56, 76),
		"recruit_type": "peasant", "recruit_cost": 11, "max_recruits": 9, "owner": "sunwhistle",
		"blurb": "Queen Penny Pinch's counting houses. Mind your purse."},
	{"id": "sunspire", "name": "Sunspire Keep", "kind": "castle", "pos": Vector2(96, 10),
		"recruit_type": "swordsman", "recruit_cost": 46, "max_recruits": 2, "owner": "sunwhistle",
		"blurb": "Golden domes that glare so bright, attackers squint."},
	{"id": "toasty", "name": "Fort Toasty", "kind": "castle", "pos": Vector2(18, 58),
		"recruit_type": "swordsman", "recruit_cost": 46, "max_recruits": 2, "owner": "sunwhistle",
		"blurb": "The hottest fort in the land. The guards sell iced tea."},
	{"id": "datepalm", "name": "Date Palm Dell", "kind": "village", "pos": Vector2(122, 28),
		"recruit_type": "peasant", "recruit_cost": 6, "max_recruits": 4, "owner": "sunwhistle",
		"blurb": "A sleepy oasis village with the sweetest dates around."},
]

## Roads between settlement ids.
const ROADS := [
	["brindleford", "pebblebrook"], ["pebblebrook", "thornwall"], ["thornwall", "oakhaven"], ["thornwall", "mossyhollow"],
	["mossyhollow", "marrowgate"], ["oakhaven", "mossyhollow"], ["brindleford", "thornwall"], ["brindleford", "turnipton"],
	["brindleford", "appleby"], ["appleby", "acornhold"], ["acornhold", "greenbarrow"], ["greenbarrow", "brindleford"],
	["greenbarrow", "mittens"], ["mittens", "frostholm"], ["frostholm", "brrrhold"], ["frostholm", "chillwick"],
	["chillwick", "pebblebrook"], ["chillwick", "snowbottom"], ["snowbottom", "oakhaven"], ["oakhaven", "ravenmoor"],
	["ravenmoor", "gloomfen"], ["gloomfen", "murkspire"], ["ravenmoor", "sunspire"], ["marrowgate", "sunspire"],
	["sunspire", "datepalm"], ["datepalm", "sandypants"], ["sandypants", "dunesworth"], ["dunesworth", "toasty"],
	["toasty", "marrowgate"], ["toasty", "turnipton"],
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
	{"id": "chest_n", "kind": "chest", "pos": Vector2(-30, -84), "refresh": 7},
	{"id": "chest_e", "kind": "chest", "pos": Vector2(120, -20), "refresh": 7},
	{"id": "chest_sw", "kind": "chest", "pos": Vector2(-118, 78), "refresh": 7},
	{"id": "cart_e", "kind": "cart", "pos": Vector2(80, 84), "refresh": 6},
	{"id": "shrine_w", "kind": "shrine", "pos": Vector2(-120, -34), "refresh": 3},
	{"id": "tower_e", "kind": "tower", "pos": Vector2(74, 30), "refresh": 0},
	{"id": "tower_n", "kind": "tower", "pos": Vector2(40, -70), "refresh": 0},
	{"id": "traveller_w", "kind": "traveller", "pos": Vector2(-86, 76), "refresh": 5},
	{"id": "merchant_e", "kind": "merchant", "pos": Vector2(76, -6), "refresh": 0},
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
## The first five are boss lairs (see BOSSES "hideout"); Rick's (2) is near the start.
const HIDEOUTS := [Vector2(-58, -34), Vector2(44, -56), Vector2(-14, 40), Vector2(82, 66), Vector2(112, -34),
	Vector2(-112, 62), Vector2(-56, -84), Vector2(6, -80), Vector2(118, 72), Vector2(30, 82), Vector2(-120, -40), Vector2(70, 2)]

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
