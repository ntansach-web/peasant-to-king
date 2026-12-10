class_name FactionDefs
## The Four Kingdoms (docs/FACTIONS.md). Data only for now: Phase 2 will
## read this to colour settlements and give each nation's troops their look.
## Troop stats stay in TroopDefs (no faction counters, docs/VISION.md).

const FACTIONS := {
	"oakmere": {
		"name": "Oakmere Kingdom", "colors": [Color(0.27, 0.48, 0.33), Color(0.89, 0.74, 0.38), Color(0.95, 0.91, 0.80)],
		"banner": "golden oak", "ruler": "King Tater the Third", "region": "farmland",
		"towns": 3, "castles": 4, "player_start": true,
		# outfit overrides merged over ChibiFactory.OUTFITS (look only)
		"look": {"tunic": Color(0.30, 0.55, 0.32), "trim": Color(0.89, 0.74, 0.38), "cape": Color(0.89, 0.74, 0.38)},
	},
	"frostboulder": {
		"name": "Frostboulder Dominion", "colors": [Color(0.27, 0.42, 0.68), Color(0.78, 0.80, 0.84), Color(0.95, 0.97, 1.0)],
		"banner": "white bear with a hammer", "ruler": "King Bjorn", "region": "snowy mountains",
		"towns": 2, "castles": 5,
		"look": {"tunic": Color(0.40, 0.58, 0.82), "fur": true, "pauldrons": Color(0.78, 0.80, 0.84), "cape": Color(0.92, 0.95, 1.0)},
	},
	"sunwhistle": {
		"name": "Sunwhistle Realm", "colors": [Color(0.86, 0.55, 0.25), Color(0.25, 0.62, 0.62), Color(0.93, 0.84, 0.50)],
		"banner": "smiling sun with crossed swords", "ruler": "Queen Penny Pinch", "region": "desert oases",
		"towns": 4, "castles": 3,
		"look": {"tunic": Color(0.90, 0.60, 0.28), "scarf": Color(0.25, 0.62, 0.62), "trim": Color(0.80, 0.55, 0.25), "cape": Color(0.25, 0.62, 0.62)},
	},
	"moonthorn": {
		"name": "Moonthorn Empire", "colors": [Color(0.44, 0.28, 0.60), Color(0.18, 0.18, 0.22), Color(0.78, 0.70, 0.88)],
		"banner": "raven beneath a crescent moon", "ruler": "Emperor Doombert", "region": "misty swamps",
		"towns": 3, "castles": 4,
		"look": {"tunic": Color(0.25, 0.24, 0.30), "cape": Color(0.44, 0.28, 0.60), "pauldrons": Color(0.30, 0.28, 0.36)},
	},
}


static func get_faction(id: String) -> Dictionary:
	return FACTIONS.get(id, {})


## Look overrides for one troop type of a nation. Melee troops also get the
## nation's helmet and weapon style; archers keep their caps and bows.
static func outfit(faction: String, type: String) -> Dictionary:
	var lk: Dictionary = get_faction(faction).get("look", {}).duplicate()
	var d := TroopDefs.get_def(type)
	if not d["ranged"] and type != "peasant":
		match faction:
			"frostboulder":
				lk["hat"] = "helmet"
				if type in ["swordsman", "berserker"]:
					lk["weapon"] = "double_axe"
			"moonthorn":
				lk["hat"] = "plume_helm"
			"sunwhistle":
				lk["hat"] = "hood"
	return lk


## Roaming lords (Phase 2 step 1). Each leads an army of their nation's troops.
const LORDS := [
	{"id": "l_barley", "faction": "oakmere", "name": "Sir Barley Butterworth", "home": "brindleford"},
	{"id": "l_pudding", "faction": "oakmere", "name": "Lady Pudding", "home": "thornwall"},
	{"id": "l_crumpet", "faction": "oakmere", "name": "Baron Crumpet von Scone", "home": "acornhold"},
	{"id": "l_wigglesby", "faction": "oakmere", "name": "Squire Wigglesby", "home": "greenbarrow"},
	{"id": "l_gloom", "faction": "moonthorn", "name": "Count Gloomsworth", "home": "oakhaven"},
	{"id": "l_hex", "faction": "moonthorn", "name": "Baroness Hexley", "home": "mossyhollow"},
	{"id": "l_mope", "faction": "moonthorn", "name": "Duke Mopeington", "home": "ravenmoor"},
	{"id": "l_sulk", "faction": "moonthorn", "name": "Viscount Sulkbottom", "home": "murkspire"},
	{"id": "l_coin", "faction": "sunwhistle", "name": "Emir Coinsworth", "home": "marrowgate"},
	{"id": "l_sandals", "faction": "sunwhistle", "name": "Lady Sunny Sandals", "home": "sunspire"},
	{"id": "l_sizzle", "faction": "sunwhistle", "name": "Sheikh Sizzlebeard", "home": "toasty"},
	{"id": "l_brr", "faction": "frostboulder", "name": "Jarl Brrrnhilda", "home": "frostholm"},
	{"id": "l_frostnose", "faction": "frostboulder", "name": "Thane Frostnose", "home": "brrrhold"},
	{"id": "l_mittens", "faction": "frostboulder", "name": "Lady Mittens McFreeze", "home": "chillwick"},
]


static func color(faction: String) -> Color:
	var f := get_faction(faction)
	return f["colors"][0] if not f.is_empty() else Color(0.5, 0.5, 0.5)


static func short_name(faction: String) -> String:
	return str(get_faction(faction).get("name", "")).split(" ")[0]
