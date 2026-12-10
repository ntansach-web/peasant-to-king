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


## Lord greetings by kingdom and mood (ChatGPT writing pack 1).
const GREETINGS := {
	"oakmere": {
		"friendly": ["Come in! I saved you the good chair. It has all four legs.", "My cooks named a stew after you. That's a compliment this time.", "There you are! Even the drawbridge perks up when you visit."],
		"neutral": ["State your business. The goose will take minutes.", "Are you here for an audience or the pie queue? Both start here.", "That mud looks familiar. Which road did you borrow it from?"],
		"hostile": ["You're off the guest list. The goose took it personally.", "Turn around. I'd hate to waste a perfectly good warning.", "I was saving this frown for the tax collector. You can have it."],
	},
	"frostboulder": {
		"friendly": ["Take my warmest welcome. It's the mitten on the left.", "Sit by the fire. The throne's frozen to the floor again."],
		"neutral": ["You may approach. Small steps. We waxed the floor by mistake.", "State your name before your moustache freezes to your scarf."],
		"hostile": ["One more step and I'll give you the cold shoulder. I've got two.", "You can leave now or wait for the snow to spell it out."],
	},
	"sunwhistle": {
		"friendly": ["My trumpeter's at lunch. Would a cheerful whistle do?", "You made it! I told the parade to go around twice.", "I saved you a slice. Don't ask how big the cake was."],
		"neutral": ["Welcome. Please stand on the yellow tile. That's the flattering light.", "Did you make an appointment, or did the gate just like your hat?", "Business first. The fancy bow is optional, but I do score it."],
		"hostile": ["That trumpet means leave. We only know the one tune.", "Take your quarrel outside. I just swept the courtyard. Actually, farther than that."],
	},
	"moonthorn": {
		"friendly": ["The owls said you'd come. They also said you'd bring mice.", "Come in quietly. The castle cat thinks this is her court."],
		"neutral": ["Your shadow may wait outside. We're short on chairs.", "The owl at the gate nodded. That's the closest we get to paperwork."],
		"hostile": ["Even your shadow looks like it wants to leave.", "The owls voted. You lost by a hoot.", "I've had friendlier dealings with a door that sticks."],
	},
}

## Tavern gossip (ChatGPT writing pack 1).
const RUMOURS := ["Oakmere's baker hides spare coins in the dud pies. You'll know one by the clang.", "The miller's goose won at dice. Nobody's sure how it held the cup.", "The tollkeeper accepts turnips on Tuesdays. Wednesdays he remembers the rules.", "Frostboulder's bell rings by itself when it freezes. The bell ringer still clocks in.", "There's a chest by the frozen ford. Bring a shovel. Last fellow brought a spoon.", "A sled got to market without its rider. The cabbages looked relieved.", "Sunwhistle's trumpeter practises at dawn. The roosters have filed a complaint.", "The tailor's offering a reward for a banner caught in the old windmill.", "A merchant swears the yellow road is faster. He sells yellow paint.", "Moonthorn's ferryman can be found by the lantern with the little green flame.", "Someone pins lost-property notices to the wrong side of the noticeboard.", "If the bridge owl hoots twice, your boots squeak. Once means it wants a mouse.", "Two lords sent each other identical hats as peace gifts. Neither will wear one first.", "The travelling stew judge rides a donkey that stops at every kitchen.", "My cousin found a shortcut to Thornwall. It takes longer, but nobody there knows him."]

## Companions (ChatGPT writing pack 1). Hire them in a tavern of their kingdom.
const COMPANIONS := {
	"pippa": {"name": "Pippa Rootboot", "faction": "oakmere", "cost": 120, "about": "A bossy gardener who names every turnip.",
		"perk": "Spare Rations: every 4th day your army eats for free."},
	"bram": {"name": "Bram Thawthumb", "faction": "frostboulder", "cost": 150, "about": "A stoic repairer who apologises to broken things.",
		"perk": "Field Repairs: old gear sells for 25% more (he polishes it first)."},
	"nix": {"name": "Nix Wickwhisper", "faction": "moonthorn", "cost": 150, "about": "A shy lamplighter who talks big to owls.",
		"perk": "Night Guide: your army walks 10% faster on the map."},
}
