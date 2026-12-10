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
		"upgrades": ["swordsman", "archer", "spearman"], "upgrade_xp": 30, "upgrade_cost": 25, "tier": 1,
	},
	"swordsman": {
		"name": "Swordsman", "hp": 170, "damage": 12, "armor": 3, "range": 1.5,
		"cooldown": 0.95, "speed": 3.6, "ranged": false, "weapon": "sword",
		"upgrades": ["royal_guard", "berserker"], "upgrade_xp": 60, "upgrade_cost": 40, "tier": 2,
	},
	"archer": {
		"name": "Archer", "hp": 90, "damage": 9, "armor": 0, "range": 11.0,
		"cooldown": 1.6, "speed": 3.8, "ranged": true, "weapon": "bow",
		"upgrades": ["longbowman"], "upgrade_xp": 60, "upgrade_cost": 40, "tier": 2,
	},
	# Tier 2 third path + tier 3 (docs/VISION.md section 8). Stats only, no counters.
	"spearman": {
		"name": "Spearman", "hp": 145, "damage": 11, "armor": 2, "range": 2.1,
		"cooldown": 1.0, "speed": 3.6, "ranged": false, "weapon": "spear",
		"upgrades": ["pikeman"], "upgrade_xp": 60, "upgrade_cost": 40, "tier": 2,
	},
	"royal_guard": {
		"name": "Royal Guard", "hp": 290, "damage": 16, "armor": 5, "range": 1.6,
		"cooldown": 0.95, "speed": 3.4, "ranged": false, "weapon": "sword",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"berserker": {
		"name": "Berserker", "hp": 240, "damage": 23, "armor": 1, "range": 1.7,
		"cooldown": 0.8, "speed": 4.0, "ranged": false, "weapon": "spiked_club",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"longbowman": {
		"name": "Longbowman", "hp": 125, "damage": 14, "armor": 1, "range": 14.0,
		"cooldown": 1.6, "speed": 3.8, "ranged": true, "weapon": "longbow",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"pikeman": {
		"name": "Pikeman", "hp": 220, "damage": 16, "armor": 4, "range": 2.6,
		"cooldown": 1.05, "speed": 3.5, "ranged": false, "weapon": "pike",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	# Named bosses (WorldDefs.BOSSES). Tougher with every star; stats only.
	"boss_rick": {
		"name": "Runt Rick", "hp": 420, "damage": 14, "armor": 1, "range": 1.7,
		"cooldown": 0.85, "speed": 4.2, "ranged": false, "weapon": "spiked_club", "boss": true,
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"boss_tony": {
		"name": "Fat Tony", "hp": 760, "damage": 18, "armor": 3, "range": 1.8,
		"cooldown": 1.1, "speed": 3.2, "ranged": false, "weapon": "cleaver", "boss": true,
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"boss_oat": {
		"name": "One-Eye Oat", "hp": 1100, "damage": 24, "armor": 4, "range": 1.9,
		"cooldown": 1.0, "speed": 3.9, "ranged": false, "weapon": "battle_axe", "boss": true,
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"boss_molly": {
		"name": "Mad Molly", "hp": 950, "damage": 22, "armor": 2, "range": 8.0,
		"cooldown": 1.9, "speed": 4.1, "ranged": true, "weapon": "bomb", "boss": true, "bomb": true,
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
	"boss_blackfang": {
		"name": "Blackfang", "hp": 1900, "damage": 34, "armor": 6, "range": 2.0,
		"cooldown": 0.95, "speed": 3.9, "ranged": false, "weapon": "greatsword", "boss": true,
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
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
	# Bandit crew from Nick's sheet (docs/concept/bandits_v1.png)
	"bandit_archer": {
		"name": "Bandit Archer", "hp": 60, "damage": 8, "armor": 0, "range": 10.0,
		"cooldown": 1.7, "speed": 3.7, "ranged": true, "weapon": "bow",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 1,
	},
	"bandit_brute": {
		"name": "Brute", "hp": 210, "damage": 14, "armor": 1, "range": 1.7,
		"cooldown": 1.5, "speed": 3.0, "ranged": false, "weapon": "spiked_club",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 2,
	},
	"bandit_scout": {
		"name": "Scout", "hp": 70, "damage": 7, "armor": 0, "range": 1.4,
		"cooldown": 0.65, "speed": 5.0, "ranged": false, "weapon": "daggers",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 1,
	},
	"bandit_chief": {
		"name": "Gang Leader", "hp": 300, "damage": 15, "armor": 2, "range": 1.8,
		"cooldown": 1.1, "speed": 3.5, "ranged": false, "weapon": "double_axe",
		"upgrades": [], "upgrade_xp": 0, "upgrade_cost": 0, "tier": 3,
	},
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, DEFS["peasant"])


static func display_name(id: String) -> String:
	return get_def(id)["name"]


static func upgrades_for(id: String) -> Array:
	return get_def(id)["upgrades"]
