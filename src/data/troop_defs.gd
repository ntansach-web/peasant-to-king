class_name TroopDefs
## Static troop definitions. Add new troop types here; everything else
## (battle units, roster, upgrade menus, art) reads from this table.

const DEFS := {
	"hero": {
		"name": "You", "hp": 260, "damage": 18, "armor": 2, "range": 1.7,
		"cooldown": 0.7, "speed": 5.2, "ranged": false, "weapon": "sword",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"peasant": {
		"name": "Peasant", "hp": 80, "damage": 6, "armor": 0, "range": 1.5,
		"cooldown": 1.0, "speed": 3.8, "ranged": false, "weapon": "pitchfork",
		"upgrades": ["swordsman", "archer"], "upgrade_xp": 25, "upgrade_cost": 15, "tier": 1,
	},
	"swordsman": {
		"name": "Swordsman", "hp": 170, "damage": 12, "armor": 3, "range": 1.5,
		"cooldown": 0.95, "speed": 3.6, "ranged": false, "weapon": "sword",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 2,
	},
	"archer": {
		"name": "Archer", "hp": 90, "damage": 9, "armor": 0, "range": 11.0,
		"cooldown": 1.6, "speed": 3.8, "ranged": true, "weapon": "bow",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 2,
	},
	"bandit": {
		"name": "Bandit", "hp": 84, "damage": 7, "armor": 0, "range": 1.5,
		"cooldown": 1.1, "speed": 3.7, "ranged": false, "weapon": "club",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 1,
	},
	"bandit_slinger": {
		"name": "Slinger", "hp": 68, "damage": 6, "armor": 0, "range": 9.0,
		"cooldown": 1.8, "speed": 3.7, "ranged": true, "weapon": "sling",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 1,
	},
	"bandit_chief": {
		"name": "Bandit Chief", "hp": 240, "damage": 12, "armor": 2, "range": 1.6,
		"cooldown": 1.0, "speed": 3.6, "ranged": false, "weapon": "axe",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, DEFS["peasant"])


static func display_name(id: String) -> String:
	return get_def(id)["name"]


static func upgrades_for(id: String) -> Array:
	return get_def(id)["upgrades"]
