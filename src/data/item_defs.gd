class_name ItemDefs
## Hero gear (docs/VISION.md: loot rarities that change the hero's look).
## Three slots: weapon (+damage), armour (+HP), shield (+HP and armour).
## "look" tells ChibiFactory how the hero changes when it is equipped.

const SLOTS := ["weapon", "armour", "shield"]
const SLOT_NAMES := {"weapon": "Weapon", "armour": "Armour", "shield": "Shield"}
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color(0.50, 0.48, 0.45), Color(0.20, 0.62, 0.25), Color(0.18, 0.45, 0.88), Color(0.62, 0.28, 0.82), Color(0.95, 0.55, 0.08)]

const ITEMS := {
	# weapons
	"iron_sword":      {"name": "Iron Sword", "slot": "weapon", "rarity": 0, "damage": 3, "value": 30, "look": "sword"},
	"woodcutter_axe":  {"name": "Woodcutter's Axe", "slot": "weapon", "rarity": 0, "damage": 4, "value": 35, "look": "axe"},
	"rick_club":       {"name": "Rick's Spiked Club", "slot": "weapon", "rarity": 1, "damage": 7, "value": 80, "look": "spiked_club", "boss": "rick"},
	"knight_longsword": {"name": "Knight's Longsword", "slot": "weapon", "rarity": 2, "damage": 9, "value": 140, "look": "longsword"},
	"tony_cleaver":    {"name": "Fat Tony's Meat Cleaver", "slot": "weapon", "rarity": 2, "damage": 11, "value": 180, "look": "cleaver", "boss": "tony"},
	"oat_axe":         {"name": "One-Eye Oat's Battle Axe", "slot": "weapon", "rarity": 3, "damage": 15, "value": 320, "look": "battle_axe", "boss": "oat"},
	"molly_dagger":    {"name": "Mad Molly's Boom Dagger", "slot": "weapon", "rarity": 3, "damage": 17, "value": 380, "look": "boom_dagger", "boss": "molly"},
	"royal_blade":     {"name": "Royal Blade", "slot": "weapon", "rarity": 3, "damage": 16, "value": 360, "look": "gold_sword"},
	"blackfang_sword": {"name": "Blackfang Greatsword", "slot": "weapon", "rarity": 4, "damage": 26, "value": 900, "look": "greatsword", "boss": "blackfang"},
	# armour
	"padded_tunic":    {"name": "Padded Tunic", "slot": "armour", "rarity": 0, "hp": 25, "value": 30, "look": {"straps": true}},
	"leather_vest":    {"name": "Leather Vest", "slot": "armour", "rarity": 1, "hp": 50, "value": 70, "look": {"vest": Color(0.50, 0.32, 0.18)}},
	"chainmail":       {"name": "Chainmail", "slot": "armour", "rarity": 2, "hp": 85, "value": 150, "look": {"pauldrons": Color(0.72, 0.74, 0.78), "trim": Color(0.72, 0.74, 0.78)}},
	"steel_plate":     {"name": "Steel Plate", "slot": "armour", "rarity": 3, "hp": 130, "value": 330, "look": {"tunic": Color(0.70, 0.73, 0.80), "pauldrons": Color(0.85, 0.87, 0.92), "trim": Color(0.95, 0.78, 0.25)}},
	"royal_plate":     {"name": "Royal Golden Plate", "slot": "armour", "rarity": 4, "hp": 200, "value": 850, "look": {"tunic": Color(0.95, 0.80, 0.35), "pauldrons": Color(0.98, 0.84, 0.30), "trim": Color(0.80, 0.14, 0.18), "cape": Color(0.80, 0.14, 0.18), "ermine": true}},
	# shields
	"plank_shield":    {"name": "Plank Shield", "slot": "shield", "rarity": 0, "hp": 15, "armor": 1, "value": 25, "look": "plank"},
	"acorn_shield":    {"name": "Acorn Shield", "slot": "shield", "rarity": 1, "hp": 30, "armor": 1, "value": 60, "look": "acorn"},
	"kite_shield":     {"name": "Red Kite Shield", "slot": "shield", "rarity": 2, "hp": 45, "armor": 2, "value": 140, "look": "kite"},
	"lion_shield":     {"name": "Lion Shield", "slot": "shield", "rarity": 3, "hp": 70, "armor": 3, "value": 300, "look": "lion"},
	"sun_shield":      {"name": "Sunburst Shield", "slot": "shield", "rarity": 4, "hp": 110, "armor": 4, "value": 800, "look": "sun"},
}


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func rarity_name(id: String) -> String:
	return RARITY_NAMES[int(get_item(id).get("rarity", 0))]


static func rarity_color(id: String) -> Color:
	return RARITY_COLORS[int(get_item(id).get("rarity", 0))]


## "+7 damage" / "+50 HP, +2 armour"
static func stat_text(id: String) -> String:
	var it := get_item(id)
	var parts: Array = []
	if it.get("damage", 0) > 0:
		parts.append("+%d damage" % it["damage"])
	if it.get("hp", 0) > 0:
		parts.append("+%d HP" % it["hp"])
	if it.get("armor", 0) > 0:
		parts.append("+%d armour" % it["armor"])
	return ", ".join(parts)


## Random battle/chest drop, ignoring boss signature items. `luck` 0..1 pushes
## rarer results (bigger gangs, later game).
static func roll_drop(rng: RandomNumberGenerator, luck: float) -> String:
	var r := rng.randf()
	var rarity := 0
	if r < luck * luck * 0.03:
		rarity = 4
	elif r < 0.02 + luck * 0.05:
		rarity = 3
	elif r < 0.12 + luck * 0.15:
		rarity = 2
	elif r < 0.45 + luck * 0.15:
		rarity = 1
	var pool: Array = []
	for id in ITEMS:
		if int(ITEMS[id]["rarity"]) == rarity and not ITEMS[id].has("boss"):
			pool.append(id)
	return pool[rng.randi() % pool.size()]
