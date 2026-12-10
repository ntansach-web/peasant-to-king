class_name SkillDefs
## Hero skill tree: one point per level, spent in three branches of five ranks.
## Plain stat bonuses only (no counters, docs/VISION.md).

const MAX_RANK := 5
const BRANCHES := {
	"combat": {"name": "Combat", "color": Color(0.85, 0.30, 0.25),
		"ranks": ["Strong Arm", "Thick Skin", "Battle Hardened", "Champion", "Living Legend"],
		"each": "+3 damage and +25 HP"},
	"leadership": {"name": "Leadership", "color": Color(0.25, 0.50, 0.90),
		"ranks": ["Loud Voice", "Drill Sergeant", "Inspiring", "Warlord", "Born to Rule"],
		"each": "+3 army size and +10% troop EXP"},
	"trade": {"name": "Trade", "color": Color(0.85, 0.65, 0.15),
		"ranks": ["Haggler", "Penny Wise", "Bargain Hunter", "Merchant Prince", "Golden Touch"],
		"each": "-8% recruit and upgrade costs, +10% battle gold"},
}
const ORDER := ["combat", "leadership", "trade"]
