class_name ChibiFactory
## Builds cute chibi characters out of primitive shapes (no external assets).
## Returned node layout:
##   Chibi (Node3D)  - root, faces -Z
##     Shadow, Ring  - ground decals
##     Body (Node3D) - bobs while walking
##       Arm (Node3D) - weapon pivot, rotated for attack swings

## Looks follow Nick's concept sheet (docs/concept/troops_v1.png):
## grinning straw-hat peasant in patched overalls, teal swordsman with an
## acorn shield, leaf-cap archer in a green cloak, hooded bandit with a scarf.
const OUTFITS := {
	"hero":           {"tunic": Color(0.20, 0.45, 0.95), "legs": Color(0.30, 0.25, 0.40), "hat": "circlet", "cape": Color(0.85, 0.15, 0.20), "shield": "hero", "mouth": "smile"},
	"spearman":       {"tunic": Color(0.78, 0.52, 0.28), "legs": Color(0.40, 0.30, 0.22), "hat": "helmet", "mouth": "smile"},
	"royal_guard":    {"tunic": Color(0.78, 0.20, 0.20), "legs": Color(0.30, 0.24, 0.30), "hat": "plume_helm", "trim": Palette.GOLD, "pauldrons": Palette.STEEL, "shield": "kite", "mouth": "smile"},
	"berserker":      {"tunic": Color(0.93, 0.78, 0.65), "legs": Color(0.32, 0.30, 0.40), "hat": "headband", "vest": Color(0.30, 0.38, 0.62), "beard": true, "brows": true, "mouth": "grin"},
	"longbowman":     {"tunic": Color(0.28, 0.45, 0.24), "legs": Color(0.55, 0.45, 0.32), "hat": "leafcap", "cloak": Color(0.22, 0.38, 0.20), "quiver": true, "brows": true, "mouth": "smile"},
	"pikeman":        {"tunic": Color(0.30, 0.42, 0.62), "legs": Color(0.36, 0.30, 0.26), "hat": "helmet", "pauldrons": Palette.STEEL, "trim": Palette.STEEL, "mouth": "smile"},
	# Hero stages (docs/concept/hero_stages_v1.png): same messy brown hair and bold brows,
	# the outfit grows from farm boy to captain to king as the hero levels up.
	"hero_peasant":   {"tunic": Color(0.92, 0.82, 0.64), "legs": Color(0.55, 0.42, 0.30), "hat": "messy", "laces": true, "patch": true, "pouch": true, "brows": true, "mouth": "grin", "weapon": "staff"},
	"hero_captain":   {"tunic": Color(0.24, 0.34, 0.66), "legs": Color(0.36, 0.26, 0.18), "hat": "messy", "pauldrons": Palette.STEEL, "straps": true, "crest": "swords", "cape": Color(0.22, 0.30, 0.68), "brows": true, "mouth": "smile", "weapon": "longsword"},
	"hero_king":      {"tunic": Color(0.18, 0.22, 0.46), "legs": Color(0.30, 0.24, 0.22), "hat": "crown", "pauldrons": Palette.GOLD, "trim": Palette.GOLD, "crest": "lion", "cape": Color(0.80, 0.14, 0.18), "ermine": true, "brows": true, "mouth": "smile", "weapon": "gold_sword"},
	"peasant":        {"tunic": Color(0.96, 0.90, 0.78), "legs": Color(0.45, 0.52, 0.32), "hat": "straw", "overalls": Color(0.45, 0.52, 0.32), "mouth": "grin"},
	"swordsman":      {"tunic": Color(0.38, 0.66, 0.62), "legs": Color(0.40, 0.30, 0.22), "hat": "helmet", "shield": "acorn", "mouth": "smile"},
	"archer":         {"tunic": Color(0.42, 0.60, 0.28), "legs": Color(0.72, 0.60, 0.42), "hat": "leafcap", "cloak": Color(0.36, 0.55, 0.24), "quiver": true, "mouth": "smile"},
	"bandit":         {"tunic": Color(0.48, 0.42, 0.36), "legs": Color(0.42, 0.33, 0.26), "hat": "hood", "scarf": Color(0.62, 0.22, 0.28), "mouth": "smirk"},
	"bandit_slinger": {"tunic": Color(0.55, 0.47, 0.36), "legs": Color(0.42, 0.33, 0.26), "hat": "hood", "scarf": Color(0.70, 0.35, 0.20), "mouth": "smirk"},
	# Bandit crew (docs/concept/bandits_v1.png)
	"bandit_archer":  {"tunic": Color(0.58, 0.40, 0.26), "legs": Color(0.40, 0.33, 0.28), "hat": "hood_red", "scarf": Color(0.80, 0.22, 0.20), "quiver": true, "mouth": "grin"},
	"bandit_brute":   {"tunic": Color(0.93, 0.78, 0.65), "legs": Color(0.36, 0.32, 0.28), "hat": "headband", "vest": Color(0.42, 0.28, 0.18), "belly": true, "beard": true, "brows": true, "mouth": "grin"},
	"bandit_scout":   {"tunic": Color(0.30, 0.28, 0.32), "legs": Color(0.28, 0.26, 0.28), "hat": "hood_grey", "mask": true, "scarf": Color(0.80, 0.22, 0.20), "brows": true, "mouth": "none"},
	# Named bosses (docs/concept/bosses_v1.png)
	"boss_rick":      {"tunic": Color(0.62, 0.48, 0.34), "legs": Color(0.38, 0.30, 0.24), "hat": "headband", "scarf": Color(0.85, 0.20, 0.18), "patch": true, "brows": true, "mouth": "grin"},
	"boss_tony":      {"tunic": Color(0.93, 0.78, 0.65), "legs": Color(0.34, 0.30, 0.30), "hat": "messy", "vest": Color(0.55, 0.30, 0.20), "belly": true, "beard": true, "barrel": true, "brows": true, "mouth": "grin"},
	"boss_oat":       {"tunic": Color(0.30, 0.34, 0.28), "legs": Color(0.26, 0.24, 0.22), "hat": "hood_grey", "eyepatch": true, "pauldrons": Color(0.95, 0.92, 0.84), "skull": true, "cape": Color(0.22, 0.26, 0.20), "beard": true, "brows": true, "mouth": "smirk"},
	"boss_molly":     {"tunic": Color(0.45, 0.30, 0.22), "legs": Color(0.30, 0.24, 0.22), "hat": "braids", "hair": Color(0.85, 0.28, 0.15), "bombs": true, "straps": true, "brows": true, "mouth": "grin"},
	"boss_blackfang": {"tunic": Color(0.18, 0.16, 0.20), "legs": Color(0.16, 0.14, 0.16), "hat": "horns", "pauldrons": Color(0.28, 0.26, 0.30), "trim": Color(0.75, 0.12, 0.12), "skull": true, "fur": true, "cape": Color(0.78, 0.10, 0.12), "beard": true, "brows": true, "mouth": "smirk"},
	"bandit_chief":   {"tunic": Color(0.66, 0.22, 0.18), "legs": Color(0.32, 0.24, 0.20), "hat": "topknot", "cape": Color(0.80, 0.18, 0.16), "fur": true, "skull": true, "eyepatch": true, "beard": true, "brows": true, "mouth": "grin"},
}

const HAIR := Color(0.45, 0.27, 0.14)
const BOOTS := Color(0.45, 0.30, 0.20)


## Hero look by level: farm boy, then captain, then king.
static func hero_stage(level: int) -> String:
	if level >= Balance.HERO_KING_LEVEL:
		return "hero_king"
	if level >= Balance.HERO_CAPTAIN_LEVEL:
		return "hero_captain"
	return "hero_peasant"


## `gear` (hero only): slot -> item id from ItemDefs; equipped items change the look.
static func build(type: String, team: int, show_ring := true, hero_level := 1, gear := {}, faction := "") -> Node3D:
	var look := hero_stage(hero_level) if type == "hero" else type
	var o: Dictionary = OUTFITS.get(look, OUTFITS["peasant"])
	if faction != "":
		# a kingdom's colours and gear over the same troop type (look only)
		o = o.duplicate()
		var fl := FactionDefs.outfit(faction, type)
		for k in fl:
			o[k] = fl[k]
	if type == "hero" and not gear.is_empty():
		o = o.duplicate()
		for slot in gear:
			var it := ItemDefs.get_item(str(gear[slot]))
			if it.is_empty():
				continue
			match slot:
				"weapon":
					o["weapon"] = it["look"]
				"shield":
					o["shield"] = it["look"]
				"armour":
					var lk: Dictionary = it["look"]
					for k in lk:
						o[k] = lk[k]
	var hair: Color = o.get("hair", HAIR)
	var root := Node3D.new()
	root.name = "Chibi"
	var team_col := Palette.FRIEND if team == 0 else Palette.ENEMY

	Palette.part(root, Palette.cyl(0.42, 0.42, 0.02), Color(0, 0, 0, 0.28), Vector3(0, 0.02, 0), Vector3.ONE, Vector3.ZERO, true).name = "Shadow"
	if show_ring:
		Palette.part(root, Palette.torus(0.44, 0.52), team_col, Vector3(0, 0.04, 0), Vector3(1, 0.3, 1), Vector3.ZERO, true).name = "Ring"

	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	# chunky boots + legs
	for x in [-0.13, 0.13]:
		Palette.part(body, Palette.cyl(0.11, 0.12, 0.2, 8), BOOTS, Vector3(x, 0.1, -0.02))
		Palette.part(body, Palette.sphere(0.1), BOOTS, Vector3(x, 0.05, -0.08), Vector3(1, 0.6, 1.2))
		Palette.part(body, Palette.cyl(0.09, 0.09, 0.16, 8), o["legs"], Vector3(x, 0.26, 0))
	# torso
	Palette.part(body, Palette.capsule(0.27, 0.62), o["tunic"], Vector3(0, 0.52, 0))
	if o.has("overalls"):
		var ov: Color = o["overalls"]
		Palette.part(body, Palette.cyl(0.285, 0.285, 0.3, 12), ov, Vector3(0, 0.42, 0))
		Palette.part(body, Palette.box(Vector3(0.3, 0.2, 0.08)), ov, Vector3(0, 0.6, -0.22))
		for x in [-0.12, 0.12]:
			Palette.part(body, Palette.box(Vector3(0.05, 0.25, 0.04)), ov, Vector3(x, 0.72, -0.2), Vector3.ONE, Vector3(-15, 0, 0))
			Palette.part(body, Palette.sphere(0.025), Palette.GOLD, Vector3(x, 0.66, -0.27))
		Palette.part(body, Palette.box(Vector3(0.1, 0.1, 0.03)), Color(0.78, 0.62, 0.40), Vector3(0.14, 0.38, -0.27), Vector3.ONE, Vector3(0, 0, 12))
	else:
		Palette.part(body, Palette.cyl(0.28, 0.28, 0.06), Color(0.35, 0.25, 0.15), Vector3(0, 0.4, 0)) # belt
		Palette.part(body, Palette.box(Vector3(0.1, 0.07, 0.04)), Palette.GOLD.darkened(0.2), Vector3(0, 0.4, -0.28))
	if o.get("laces", false):
		for r in [-35, 35]:
			Palette.part(body, Palette.box(Vector3(0.16, 0.025, 0.02)), Color(0.45, 0.30, 0.18), Vector3(0, 0.66, -0.27), Vector3.ONE, Vector3(0, 0, r))
	if o.get("patch", false):
		Palette.part(body, Palette.sphere(0.06), Color(0.68, 0.48, 0.28), Vector3(0.14, 0.27, -0.09), Vector3(1, 1, 0.5))
	if o.get("pouch", false):
		Palette.part(body, Palette.box(Vector3(0.14, 0.13, 0.08)), Color(0.55, 0.34, 0.18), Vector3(-0.22, 0.34, -0.16), Vector3.ONE, Vector3(0, 40, 0))
	if o.get("straps", false):
		for r in [-38, 38]:
			Palette.part(body, Palette.box(Vector3(0.05, 0.5, 0.02)), Color(0.42, 0.27, 0.15), Vector3(0, 0.6, -0.27), Vector3.ONE, Vector3(0, 0, r))
	if o.has("trim"):
		Palette.part(body, Palette.box(Vector3(0.3, 0.36, 0.03)), o["trim"], Vector3(0, 0.56, -0.265))
		Palette.part(body, Palette.box(Vector3(0.24, 0.3, 0.03)), o["tunic"].lightened(0.15), Vector3(0, 0.56, -0.275))
	match o.get("crest", ""):
		"swords":
			for r in [-40, 40]:
				Palette.part(body, Palette.box(Vector3(0.025, 0.2, 0.02)), Palette.GOLD, Vector3(0, 0.6, -0.29), Vector3.ONE, Vector3(0, 0, r))
		"lion":
			Palette.part(body, Palette.sphere(0.075), Palette.GOLD, Vector3(0, 0.6, -0.29), Vector3(1, 1, 0.5))
			Palette.part(body, Palette.sphere(0.04), Palette.GOLD.darkened(0.25), Vector3(0, 0.59, -0.32), Vector3(1, 1, 0.5))
	if o.has("vest"):
		for x in [-0.17, 0.17]:
			Palette.part(body, Palette.box(Vector3(0.16, 0.42, 0.5)), o["vest"], Vector3(x, 0.6, 0.02))
	if o.get("belly", false):
		Palette.part(body, Palette.sphere(0.24), o["tunic"], Vector3(0, 0.5, -0.12), Vector3(1.1, 1, 0.9))
	if o.get("fur", false):
		Palette.part(body, Palette.torus(0.18, 0.36), Color(0.95, 0.88, 0.72), Vector3(0, 0.78, 0.02), Vector3(1, 2.2, 1))
	if o.get("skull", false):
		Palette.part(body, Palette.sphere(0.07), Color(0.96, 0.94, 0.88), Vector3(0, 0.4, -0.3), Vector3(1, 0.9, 0.6))
	if o.has("pauldrons"):
		for x in [-0.27, 0.27]:
			Palette.part(body, Palette.sphere(0.14), o["pauldrons"], Vector3(x, 0.74, 0), Vector3(1, 0.7, 1))
	if o.has("cloak"):
		Palette.part(body, Palette.cyl(0.2, 0.36, 0.3, 10), o["cloak"], Vector3(0, 0.66, 0.02))
		Palette.part(body, Palette.sphere(0.04), Palette.GOLD, Vector3(0, 0.74, -0.2))
	if o.has("scarf"):
		Palette.part(body, Palette.torus(0.16, 0.27), o["scarf"], Vector3(0, 0.75, 0), Vector3(1, 1.6, 1))
		Palette.part(body, Palette.box(Vector3(0.1, 0.22, 0.04)), o["scarf"], Vector3(0.22, 0.66, 0.12), Vector3.ONE, Vector3(20, 0, -30))
	if o.get("barrel", false):
		# Fat Tony's barrel of gold, strapped to his back
		Palette.part(body, Palette.cyl(0.24, 0.24, 0.46, 10), Palette.WOOD, Vector3(0, 0.66, 0.36))
		for y in [0.5, 0.82]:
			Palette.part(body, Palette.cyl(0.255, 0.255, 0.04, 10), Palette.STEEL.darkened(0.2), Vector3(0, y, 0.36))
		Palette.part(body, Palette.sphere(0.22), Palette.GOLD, Vector3(0, 0.9, 0.36), Vector3(1, 0.45, 1))
	if o.get("bombs", false):
		# Mad Molly's bomb belt
		for i in 4:
			var a := PI * 0.35 + i * PI * 0.43
			Palette.part(body, Palette.sphere(0.09), Color(0.12, 0.12, 0.14), Vector3(cos(a) * 0.3, 0.4, -sin(a) * 0.3))
			Palette.part(body, Palette.cyl(0.015, 0.015, 0.08), Color(0.95, 0.7, 0.2), Vector3(cos(a) * 0.3, 0.5, -sin(a) * 0.3))
	if o.get("quiver", false):
		Palette.part(body, Palette.cyl(0.07, 0.07, 0.4, 8), Palette.WOOD, Vector3(-0.15, 0.68, 0.24), Vector3.ONE, Vector3(0, 0, 25))
		Palette.part(body, Palette.box(Vector3(0.14, 0.06, 0.06)), Color(0.95, 0.95, 0.9), Vector3(-0.24, 0.9, 0.24), Vector3.ONE, Vector3(0, 0, 25))
	# head
	var head_y := 1.04
	Palette.part(body, Palette.sphere(0.38), Palette.SKIN, Vector3(0, head_y, 0))
	Palette.part(body, Palette.sphere(0.39), hair, Vector3(0, head_y + 0.07, 0.05), Vector3(1, 0.85, 0.95))
	if o["hat"] in ["straw", "leafcap", "circlet", "messy", "crown", "braids"]:
		Palette.part(body, Palette.sphere(0.11), hair, Vector3(-0.13, head_y + 0.17, -0.28), Vector3(1.3, 0.55, 0.7))
	Palette.part(body, Palette.sphere(0.055), Palette.EYE, Vector3(-0.13, head_y + 0.02, -0.34), Vector3(1, 1.3, 0.6))
	Palette.part(body, Palette.sphere(0.055), Palette.EYE, Vector3(0.13, head_y + 0.02, -0.34), Vector3(1, 1.3, 0.6))
	Palette.part(body, Palette.sphere(0.018), Color.WHITE, Vector3(-0.115, head_y + 0.05, -0.375), Vector3.ONE, Vector3.ZERO, true)
	Palette.part(body, Palette.sphere(0.018), Color.WHITE, Vector3(0.145, head_y + 0.05, -0.375), Vector3.ONE, Vector3.ZERO, true)
	Palette.part(body, Palette.sphere(0.06), Palette.CHEEK, Vector3(-0.22, head_y - 0.09, -0.28), Vector3(1, 0.6, 0.5))
	Palette.part(body, Palette.sphere(0.06), Palette.CHEEK, Vector3(0.22, head_y - 0.09, -0.28), Vector3(1, 0.6, 0.5))
	if o.get("beard", false):
		Palette.part(body, Palette.sphere(0.24), HAIR.darkened(0.1), Vector3(0, head_y - 0.17, -0.18), Vector3(1.15, 0.8, 0.85))
	if o.get("mask", false):
		Palette.part(body, Palette.sphere(0.3), Color(0.12, 0.11, 0.13), Vector3(0, head_y - 0.12, -0.12), Vector3(1.15, 0.6, 0.9))
	if o.get("eyepatch", false):
		Palette.part(body, Palette.sphere(0.075), Color(0.1, 0.08, 0.08), Vector3(-0.13, head_y + 0.02, -0.35), Vector3(1.1, 1.1, 0.5))
		Palette.part(body, Palette.box(Vector3(0.62, 0.025, 0.03)), Color(0.1, 0.08, 0.08), Vector3(0, head_y + 0.1, -0.31), Vector3.ONE, Vector3(0, 0, -16))
	if o.get("brows", false):
		Palette.part(body, Palette.box(Vector3(0.12, 0.035, 0.03)), HAIR.darkened(0.35), Vector3(-0.13, head_y + 0.13, -0.335), Vector3.ONE, Vector3(0, 0, 8))
		Palette.part(body, Palette.box(Vector3(0.12, 0.035, 0.03)), HAIR.darkened(0.35), Vector3(0.13, head_y + 0.13, -0.335), Vector3.ONE, Vector3(0, 0, -8))
	match o.get("mouth", "smile"):
		"grin":
			Palette.part(body, Palette.sphere(0.085), Color(0.55, 0.15, 0.15), Vector3(0, head_y - 0.13, -0.33), Vector3(1.1, 0.55, 0.5))
			Palette.part(body, Palette.box(Vector3(0.13, 0.03, 0.03)), Color.WHITE, Vector3(0, head_y - 0.1, -0.37))
		"smirk":
			Palette.part(body, Palette.box(Vector3(0.12, 0.025, 0.03)), Color(0.35, 0.12, 0.1), Vector3(0.03, head_y - 0.13, -0.355), Vector3.ONE, Vector3(0, 0, 12))
			# angry brows
			Palette.part(body, Palette.box(Vector3(0.1, 0.025, 0.03)), HAIR.darkened(0.3), Vector3(-0.13, head_y + 0.12, -0.34), Vector3.ONE, Vector3(0, 0, -18))
			Palette.part(body, Palette.box(Vector3(0.1, 0.025, 0.03)), HAIR.darkened(0.3), Vector3(0.13, head_y + 0.12, -0.34), Vector3.ONE, Vector3(0, 0, 18))
		"none":
			pass
		_:
			Palette.part(body, Palette.sphere(0.05), Color(0.55, 0.18, 0.18), Vector3(0, head_y - 0.13, -0.345), Vector3(1.2, 0.45, 0.5))
	_add_hat(body, o["hat"], head_y, hair)
	if o.has("cape"):
		Palette.part(body, Palette.box(Vector3(0.5, 0.7, 0.05)), o["cape"], Vector3(0, 0.5, 0.3), Vector3.ONE, Vector3(-10, 0, 0))
		if o.get("ermine", false):
			Palette.part(body, Palette.box(Vector3(0.56, 0.08, 0.08)), Color(0.98, 0.95, 0.88), Vector3(0, 0.16, 0.36), Vector3.ONE, Vector3(-10, 0, 0))
			Palette.part(body, Palette.torus(0.2, 0.33), Color(0.98, 0.95, 0.88), Vector3(0, 0.78, 0.02), Vector3(1, 1.8, 1))
			for x in [-0.15, 0.0, 0.15]:
				Palette.part(body, Palette.sphere(0.025), Color(0.15, 0.12, 0.1), Vector3(x, 0.8, 0.29))
	if o.has("shield"):
		var sh := Node3D.new()
		sh.position = Vector3(-0.36, 0.55, -0.22)
		sh.rotation_degrees = Vector3(90, 35, 0)
		sh.scale = Vector3.ONE * 1.4
		body.add_child(sh)
		var style: String = o["shield"]
		if style in ["kite", "lion"]:
			var face := Color(0.80, 0.18, 0.18) if style == "kite" else Color(0.20, 0.32, 0.70)
			var rim := Palette.STEEL if style == "kite" else Palette.GOLD
			Palette.part(sh, Palette.box(Vector3(0.46, 0.05, 0.42)), face, Vector3(0, 0, -0.06))
			Palette.part(sh, Palette.prism(Vector3(0.46, 0.3, 0.05)), face, Vector3(0, 0, 0.29), Vector3.ONE, Vector3(-90, 0, 0))
			Palette.part(sh, Palette.box(Vector3(0.52, 0.03, 0.06)), rim, Vector3(0, 0.01, -0.28))
			Palette.part(sh, Palette.sphere(0.08 if style == "kite" else 0.11), Palette.GOLD, Vector3(0, -0.03, 0.0), Vector3(1, 0.5, 1))
		elif style == "plank":
			for x in [-0.14, 0.0, 0.14]:
				Palette.part(sh, Palette.box(Vector3(0.13, 0.05, 0.5)), Palette.WOOD.lightened(0.05 + x), Vector3(x, 0, 0))
			Palette.part(sh, Palette.box(Vector3(0.46, 0.06, 0.06)), Palette.WOOD.darkened(0.3), Vector3(0, -0.01, 0.12))
		elif style == "sun":
			Palette.part(sh, Palette.cyl(0.27, 0.27, 0.05, 14), Color(0.98, 0.84, 0.30))
			for i in 8:
				var a := i * PI / 4
				Palette.part(sh, Palette.cyl(0.0, 0.07, 0.14, 4), Color(1.0, 0.92, 0.5), Vector3(cos(a) * 0.32, 0, sin(a) * 0.32), Vector3.ONE, Vector3(sin(a) * -90, 0, cos(a) * 90))
			Palette.part(sh, Palette.sphere(0.12), Color(1.0, 0.55, 0.15), Vector3(0, -0.03, 0), Vector3(1, 0.5, 1), Vector3.ZERO, true)
		else:
			Palette.part(sh, Palette.cyl(0.25, 0.25, 0.05, 14), Color(0.62, 0.42, 0.24))
			Palette.part(sh, Palette.torus(0.23, 0.28), Palette.STEEL if style == "acorn" else Palette.GOLD, Vector3.ZERO, Vector3(1, 1.5, 1))
			if style == "acorn":
				Palette.part(sh, Palette.sphere(0.08), Color(0.85, 0.62, 0.32), Vector3(0, -0.03, 0.03), Vector3(0.9, 0.5, 1.1))
				Palette.part(sh, Palette.sphere(0.08), Color(0.45, 0.30, 0.16), Vector3(0, -0.03, -0.06), Vector3(1.05, 0.5, 0.6))
			else:
				Palette.part(sh, Palette.sphere(0.07), team_col, Vector3(0, -0.03, 0), Vector3(1, 0.5, 1))

	var arm := Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(0.33, 0.55, 0)
	body.add_child(arm)
	Palette.part(arm, Palette.sphere(0.09), Palette.SKIN, Vector3.ZERO)
	_add_weapon(arm, o.get("weapon", TroopDefs.get_def(type)["weapon"]))

	if type == "bandit_chief":
		root.scale = Vector3.ONE * 1.2
	elif TroopDefs.get_def(type).get("boss", false):
		root.scale = Vector3.ONE * (1.0 if type == "boss_rick" else 1.25)
	return root


static func _add_hat(body: Node3D, hat: String, y: float, hair := HAIR) -> void:
	match hat:
		"braids":
			# two big red braids and goggles pushed up on the forehead
			for x in [-1.0, 1.0]:
				Palette.part(body, Palette.sphere(0.12), hair, Vector3(x * 0.36, y - 0.08, 0.08))
				Palette.part(body, Palette.sphere(0.1), hair, Vector3(x * 0.4, y - 0.26, 0.1))
				Palette.part(body, Palette.sphere(0.08), hair, Vector3(x * 0.42, y - 0.42, 0.1))
				Palette.part(body, Palette.sphere(0.05), Color(0.30, 0.55, 0.85), Vector3(x * 0.42, y - 0.52, 0.1))
			Palette.part(body, Palette.torus(0.36, 0.42), Color(0.35, 0.25, 0.18), Vector3(0, y + 0.2, 0.02), Vector3(1, 1.4, 1), Vector3(-12, 0, 0))
			for x in [-0.12, 0.12]:
				Palette.part(body, Palette.cyl(0.09, 0.09, 0.06, 10), Color(0.62, 0.55, 0.30), Vector3(x, y + 0.27, -0.33), Vector3.ONE, Vector3(80, 0, 0))
				Palette.part(body, Palette.cyl(0.065, 0.065, 0.07, 10), Color(0.55, 0.85, 0.95), Vector3(x, y + 0.27, -0.34), Vector3.ONE, Vector3(80, 0, 0), true)
		"straw":
			Palette.part(body, Palette.cyl(0.52, 0.55, 0.05, 14), Palette.STRAW, Vector3(0, y + 0.28, 0), Vector3.ONE, Vector3(-6, 0, 4))
			Palette.part(body, Palette.sphere(0.3), Palette.STRAW, Vector3(0, y + 0.33, 0.02), Vector3(1, 0.75, 1))
			Palette.part(body, Palette.cyl(0.305, 0.305, 0.05), Palette.STRAW.darkened(0.2), Vector3(0, y + 0.33, 0.02))
		"helmet":
			Palette.part(body, Palette.sphere(0.42), Palette.STEEL, Vector3(0, y + 0.08, 0.02), Vector3(1, 0.8, 1))
			Palette.part(body, Palette.torus(0.38, 0.46), Palette.STEEL.darkened(0.15), Vector3(0, y + 0.0, 0.02), Vector3(1, 1.2, 1))
			Palette.part(body, Palette.box(Vector3(0.05, 0.42, 0.05)), Palette.STEEL.darkened(0.1), Vector3(0, y + 0.3, 0.02), Vector3.ONE, Vector3(-90, 0, 0))
		"plume_helm":
			Palette.part(body, Palette.sphere(0.42), Palette.STEEL, Vector3(0, y + 0.08, 0.02), Vector3(1, 0.8, 1))
			Palette.part(body, Palette.torus(0.38, 0.46), Palette.GOLD, Vector3(0, y + 0.0, 0.02), Vector3(1, 1.2, 1))
			Palette.part(body, Palette.sphere(0.16), Color(0.85, 0.15, 0.15), Vector3(0, y + 0.42, 0.12), Vector3(0.6, 1.0, 1.6))
		"leafcap":
			Palette.part(body, Palette.cyl(0.42, 0.44, 0.05, 12), Color(0.36, 0.55, 0.24), Vector3(0, y + 0.22, 0.02), Vector3(1, 1, 1.1), Vector3(-8, 0, 0))
			Palette.part(body, Palette.cyl(0.08, 0.34, 0.36, 8), Color(0.42, 0.62, 0.28), Vector3(0, y + 0.38, 0.06), Vector3.ONE, Vector3(-18, 0, 0))
			Palette.part(body, Palette.box(Vector3(0.05, 0.42, 0.12)), Color(0.98, 0.96, 0.9), Vector3(0.24, y + 0.52, 0.12), Vector3.ONE, Vector3(-30, 0, -28))
		"hood", "hood_red", "hood_grey":
			var hc: Color = {"hood": Color(0.40, 0.48, 0.32), "hood_red": Color(0.72, 0.26, 0.22), "hood_grey": Color(0.34, 0.32, 0.36)}[hat]
			Palette.part(body, Palette.sphere(0.43), hc, Vector3(0, y + 0.06, 0.08), Vector3(1, 0.95, 1))
			Palette.part(body, Palette.cyl(0.0, 0.28, 0.35, 8), hc, Vector3(0, y + 0.42, 0.14), Vector3.ONE, Vector3(-35, 0, 0))
			if hat == "hood_red":
				Palette.part(body, Palette.box(Vector3(0.14, 0.12, 0.04)), Color(0.85, 0.68, 0.42), Vector3(-0.18, y + 0.3, -0.3), Vector3.ONE, Vector3(-20, 0, 15))
		"headband":
			_messy_hair(body, y)
			Palette.part(body, Palette.torus(0.34, 0.42), Color(0.82, 0.18, 0.16), Vector3(0, y + 0.17, 0.02), Vector3(1, 1.6, 1))
			Palette.part(body, Palette.box(Vector3(0.06, 0.2, 0.05)), Color(0.82, 0.18, 0.16), Vector3(0.1, y + 0.05, 0.42), Vector3.ONE, Vector3(20, 0, 20))
		"topknot":
			Palette.part(body, Palette.sphere(0.15), HAIR, Vector3(0, y + 0.42, 0.08))
			Palette.part(body, Palette.torus(0.05, 0.09), Palette.GOLD, Vector3(0, y + 0.33, 0.08), Vector3(1, 1.5, 1))
		"horns":
			Palette.part(body, Palette.sphere(0.41), Color(0.45, 0.45, 0.5), Vector3(0, y + 0.1, 0.02), Vector3(1, 0.75, 1))
			Palette.part(body, Palette.cyl(0.0, 0.08, 0.35), Color(0.98, 0.95, 0.85), Vector3(-0.35, y + 0.3, 0), Vector3.ONE, Vector3(0, 0, 40))
			Palette.part(body, Palette.cyl(0.0, 0.08, 0.35), Color(0.98, 0.95, 0.85), Vector3(0.35, y + 0.3, 0), Vector3.ONE, Vector3(0, 0, -40))
		"messy":
			_messy_hair(body, y)
		"crown":
			_messy_hair(body, y)
			Palette.part(body, Palette.cyl(0.3, 0.27, 0.14, 12), Palette.GOLD, Vector3(0, y + 0.36, 0.03))
			Palette.part(body, Palette.sphere(0.2), Color(0.70, 0.12, 0.16), Vector3(0, y + 0.42, 0.03), Vector3(1, 0.6, 1))
			for i in 5:
				var a := PI + (i - 2) * 0.55
				var p := Vector3(sin(a) * 0.29, y + 0.47, cos(a) * 0.29 + 0.03)
				Palette.part(body, Palette.cyl(0.0, 0.06, 0.14, 4), Palette.GOLD, p)
				Palette.part(body, Palette.sphere(0.035), Color(0.9, 0.12, 0.15), Vector3(p.x, y + 0.37, p.z) * Vector3(1.08, 1, 1.08) + Vector3(0, 0, -0.002))
		"circlet":
			Palette.part(body, Palette.torus(0.33, 0.4), Palette.GOLD, Vector3(0, y + 0.25, 0), Vector3(1, 1.4, 1))
			Palette.part(body, Palette.sphere(0.06), Color(0.3, 0.7, 1.0), Vector3(0, y + 0.27, -0.37))


## Spiky tufts on top of the hair sphere (hero stages).
static func _messy_hair(body: Node3D, y: float) -> void:
	var tufts := [Vector3(-0.18, 0.3, -0.12), Vector3(0.05, 0.36, -0.18), Vector3(0.22, 0.28, -0.08), Vector3(-0.05, 0.38, 0.08), Vector3(0.2, 0.25, 0.18), Vector3(-0.24, 0.22, 0.14)]
	for t in tufts:
		Palette.part(body, Palette.sphere(0.13), HAIR, Vector3(t.x, y + t.y, t.z), Vector3(1, 0.8, 1))
	Palette.part(body, Palette.sphere(0.1), HAIR, Vector3(0.14, y + 0.15, -0.3), Vector3(1.4, 0.55, 0.7), Vector3(0, 0, -20))


static func _add_weapon(arm: Node3D, weapon: String) -> void:
	match weapon:
		"staff":
			Palette.part(arm, Palette.cyl(0.035, 0.03, 1.25, 6), Palette.WOOD, Vector3(0, 0.28, -0.05))
			Palette.part(arm, Palette.sphere(0.06), Palette.WOOD.darkened(0.15), Vector3(0, 0.9, -0.05))
		"spear", "pike":
			var ln := 1.5 if weapon == "spear" else 2.0
			Palette.part(arm, Palette.cyl(0.04, 0.04, ln), Palette.WOOD, Vector3(0, ln / 2 - 0.25, -0.05))
			Palette.part(arm, Palette.cyl(0.0, 0.08, 0.28, 4), Palette.STEEL, Vector3(0, ln - 0.1, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.14, 0.12, 0.03)), Color(0.85, 0.15, 0.15), Vector3(0.07, ln - 0.32, -0.05), Vector3.ONE, Vector3(0, 0, -25))
			Palette.part(arm, Palette.cyl(0.05, 0.05, 0.08), Palette.GOLD, Vector3(0, -0.2, -0.05))
		"longbow":
			Palette.part(arm, Palette.box(Vector3(0.07, 0.75, 0.07)), Palette.WOOD.lightened(0.1), Vector3(0.12, 0.38, -0.12), Vector3.ONE, Vector3(0, 0, -18))
			Palette.part(arm, Palette.box(Vector3(0.07, 0.75, 0.07)), Palette.WOOD.lightened(0.1), Vector3(0.12, -0.3, -0.12), Vector3.ONE, Vector3(0, 0, 18))
			Palette.part(arm, Palette.cyl(0.06, 0.06, 0.16, 8), Color(0.45, 0.25, 0.15), Vector3(0, 0.04, -0.12))
			Palette.part(arm, Palette.box(Vector3(0.015, 1.4, 0.015)), Color(1, 0.95, 0.8), Vector3(0.3, 0.04, -0.12), Vector3.ONE, Vector3.ZERO, true)
		"gold_sword":
			Palette.part(arm, Palette.box(Vector3(0.15, 1.15, 0.045)), Palette.STEEL.lightened(0.3), Vector3(0, 0.75, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.04, 1.05, 0.055)), Color(1.0, 0.85, 0.35), Vector3(0, 0.72, -0.05), Vector3.ONE, Vector3.ZERO, true)
			Palette.part(arm, Palette.box(Vector3(0.46, 0.09, 0.1)), Palette.GOLD, Vector3(0, 0.16, -0.05))
			Palette.part(arm, Palette.sphere(0.05), Color(0.9, 0.12, 0.15), Vector3(0, 0.16, -0.11))
			Palette.part(arm, Palette.box(Vector3(0.07, 0.26, 0.07)), Palette.GOLD.darkened(0.3), Vector3(0, 0.0, -0.05))
		"sword":
			# oversized so it reads from the battle camera
			Palette.part(arm, Palette.box(Vector3(0.13, 0.8, 0.04)), Palette.STEEL.lightened(0.15), Vector3(0, 0.55, -0.05))
			Palette.part(arm, Palette.prism(Vector3(0.13, 0.14, 0.04)), Palette.STEEL.lightened(0.15), Vector3(0, 1.02, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.36, 0.07, 0.09)), Palette.GOLD, Vector3(0, 0.14, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.06, 0.16, 0.06)), Palette.WOOD.darkened(0.2), Vector3(0, 0.04, -0.05))
		"longsword":
			Palette.part(arm, Palette.box(Vector3(0.14, 1.15, 0.045)), Palette.STEEL.lightened(0.2), Vector3(0, 0.75, -0.05))
			Palette.part(arm, Palette.prism(Vector3(0.14, 0.16, 0.045)), Palette.STEEL.lightened(0.2), Vector3(0, 1.4, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.44, 0.08, 0.1)), Palette.GOLD, Vector3(0, 0.16, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.07, 0.28, 0.07)), Palette.WOOD.darkened(0.25), Vector3(0, 0.0, -0.05))
		"pitchfork":
			Palette.part(arm, Palette.cyl(0.045, 0.045, 1.3), Palette.WOOD.lightened(0.1), Vector3(0, 0.4, -0.05))
			for y in [0.0, 0.95]:
				Palette.part(arm, Palette.cyl(0.06, 0.06, 0.08), Palette.GOLD, Vector3(0, y, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.36, 0.06, 0.06)), Palette.STEEL.darkened(0.1), Vector3(0, 1.08, -0.05))
			for x in [-0.15, 0.0, 0.15]:
				Palette.part(arm, Palette.box(Vector3(0.045, 0.34, 0.045)), Palette.STEEL.darkened(0.1), Vector3(x, 1.27, -0.05))
		"bow":
			# curved bow held side-on so its shape reads from the camera
			Palette.part(arm, Palette.box(Vector3(0.07, 0.55, 0.07)), Palette.WOOD, Vector3(0.1, 0.3, -0.12), Vector3.ONE, Vector3(0, 0, -22))
			Palette.part(arm, Palette.box(Vector3(0.07, 0.55, 0.07)), Palette.WOOD, Vector3(0.1, -0.22, -0.12), Vector3.ONE, Vector3(0, 0, 22))
			Palette.part(arm, Palette.cyl(0.055, 0.055, 0.14, 8), Palette.GOLD.darkened(0.2), Vector3(0, 0.04, -0.12))
			Palette.part(arm, Palette.box(Vector3(0.015, 1.0, 0.015)), Color(1, 0.95, 0.8), Vector3(0.28, 0.04, -0.12), Vector3.ONE, Vector3.ZERO, true)
		"spiked_club":
			Palette.part(arm, Palette.cyl(0.17, 0.06, 0.95), Palette.WOOD, Vector3(0, 0.47, -0.05))
			for k in 4:
				var a := k * PI / 2
				Palette.part(arm, Palette.cyl(0.0, 0.045, 0.12, 4), Palette.STEEL, Vector3(cos(a) * 0.16, 0.7 + (k % 2) * 0.15, -0.05 + sin(a) * 0.16), Vector3.ONE, Vector3(sin(a) * 90, 0, -cos(a) * 90))
		"daggers":
			Palette.part(arm, Palette.box(Vector3(0.05, 0.28, 0.02)), Palette.STEEL, Vector3(0, 0.2, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.12, 0.03, 0.04)), Palette.WOOD.darkened(0.3), Vector3(0, 0.05, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.05, 0.28, 0.02)), Palette.STEEL, Vector3(-0.66, 0.1, -0.12), Vector3.ONE, Vector3(-30, 0, 0))
		"double_axe":
			Palette.part(arm, Palette.cyl(0.04, 0.04, 1.25), Palette.WOOD, Vector3(0, 0.52, -0.05))
			for x in [-0.2, 0.2]:
				Palette.part(arm, Palette.box(Vector3(0.32, 0.42, 0.05)), Palette.STEEL, Vector3(x, 1.0, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.1, 0.16, 0.07)), Palette.GOLD, Vector3(0, 1.0, -0.05))
		"cleaver":
			Palette.part(arm, Palette.box(Vector3(0.07, 0.36, 0.07)), Palette.WOOD.darkened(0.2), Vector3(0, 0.1, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.42, 0.5, 0.04)), Palette.STEEL.lightened(0.1), Vector3(0.12, 0.52, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.05, 0.5, 0.05)), Palette.STEEL.darkened(0.2), Vector3(-0.08, 0.52, -0.05))
			Palette.part(arm, Palette.sphere(0.04), Color(0.1, 0.1, 0.1), Vector3(0.22, 0.68, -0.08))
		"battle_axe":
			Palette.part(arm, Palette.cyl(0.045, 0.045, 1.35), Palette.WOOD.darkened(0.1), Vector3(0, 0.55, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.5, 0.56, 0.05)), Palette.STEEL, Vector3(0.26, 1.02, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.06, 0.6, 0.06)), Palette.STEEL.lightened(0.3), Vector3(0.5, 1.02, -0.05))
			Palette.part(arm, Palette.cyl(0.0, 0.07, 0.2, 4), Palette.STEEL, Vector3(-0.1, 1.05, -0.05), Vector3.ONE, Vector3(0, 0, 90))
			Palette.part(arm, Palette.box(Vector3(0.12, 0.16, 0.08)), Color(0.95, 0.92, 0.84), Vector3(0, 1.02, -0.05))
		"bomb", "boom_dagger":
			if weapon == "boom_dagger":
				Palette.part(arm, Palette.box(Vector3(0.09, 0.5, 0.03)), Palette.STEEL.lightened(0.2), Vector3(0, 0.36, -0.05))
				Palette.part(arm, Palette.box(Vector3(0.24, 0.05, 0.06)), Color(0.85, 0.28, 0.15), Vector3(0, 0.1, -0.05))
				Palette.part(arm, Palette.sphere(0.1), Color(0.12, 0.12, 0.14), Vector3(0, -0.05, -0.05))
			else:
				Palette.part(arm, Palette.sphere(0.2), Color(0.12, 0.12, 0.14), Vector3(0, 0.22, -0.08))
			Palette.part(arm, Palette.cyl(0.02, 0.02, 0.14), Color(0.95, 0.7, 0.2), Vector3(0.05, 0.45 if weapon == "bomb" else 0.02, -0.08), Vector3.ONE, Vector3(0, 0, -30))
			Palette.part(arm, Palette.sphere(0.05), Color(1.0, 0.55, 0.1), Vector3(0.09, 0.52 if weapon == "bomb" else 0.09, -0.08), Vector3.ONE, Vector3.ZERO, true)
		"greatsword":
			# Blackfang's huge dark blade with a glowing red edge
			Palette.part(arm, Palette.box(Vector3(0.2, 1.45, 0.05)), Color(0.20, 0.18, 0.22), Vector3(0, 0.9, -0.05))
			Palette.part(arm, Palette.prism(Vector3(0.2, 0.2, 0.05)), Color(0.20, 0.18, 0.22), Vector3(0, 1.72, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.05, 1.35, 0.06)), Color(1.0, 0.25, 0.18), Vector3(0, 0.88, -0.05), Vector3.ONE, Vector3.ZERO, true)
			Palette.part(arm, Palette.box(Vector3(0.56, 0.1, 0.11)), Color(0.32, 0.28, 0.30), Vector3(0, 0.16, -0.05))
			for x in [-0.28, 0.28]:
				Palette.part(arm, Palette.cyl(0.0, 0.06, 0.16, 4), Color(0.95, 0.92, 0.84), Vector3(x, 0.24, -0.05))
			Palette.part(arm, Palette.sphere(0.06), Color(1.0, 0.2, 0.15), Vector3(0, 0.16, -0.12), Vector3.ONE, Vector3.ZERO, true)
			Palette.part(arm, Palette.box(Vector3(0.08, 0.3, 0.08)), Color(0.15, 0.12, 0.12), Vector3(0, -0.02, -0.05))
		"club":
			Palette.part(arm, Palette.cyl(0.13, 0.05, 0.8), Palette.WOOD, Vector3(0, 0.4, -0.05))
		"sling":
			Palette.part(arm, Palette.box(Vector3(0.02, 0.35, 0.02)), Color(0.4, 0.3, 0.2), Vector3(0, 0.15, -0.05))
			Palette.part(arm, Palette.sphere(0.06), Color(0.5, 0.5, 0.5), Vector3(0, 0.33, -0.05))
		"axe":
			Palette.part(arm, Palette.cyl(0.03, 0.03, 0.8), Palette.WOOD, Vector3(0, 0.35, -0.05))
			Palette.part(arm, Palette.box(Vector3(0.28, 0.22, 0.04)), Palette.STEEL, Vector3(0.1, 0.65, -0.05))


# ------------------------------------------------------------------ crowd meshes

static var _crowd_cache := {}
static var _crowd_mat: StandardMaterial3D


## Merges a chibi into two vertex-coloured meshes, [body, arm], so a whole
## army of one troop type draws in two batched draw calls.
static func crowd_meshes(type: String, team: int, faction := "") -> Array:
	var key := "%s|%d|%s" % [type, team, faction]
	if _crowd_cache.has(key):
		return _crowd_cache[key]
	Palette.low = true
	var model := build(type, team, true, 1, {}, faction)
	Palette.low = false
	var body: Node3D = model.get_node("Body")
	var arm: Node3D = body.get_node("Arm")
	var shadow: Node = model.get_node("Shadow")
	var res := [_merge(model, [arm, shadow]), _merge(arm, [])]
	model.free()
	_crowd_cache[key] = res
	return res


static func crowd_material() -> StandardMaterial3D:
	if _crowd_mat == null:
		_crowd_mat = StandardMaterial3D.new()
		_crowd_mat.vertex_color_use_as_albedo = true
		_crowd_mat.vertex_color_is_srgb = true
		_crowd_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		_crowd_mat.roughness = 0.9
	return _crowd_mat


static func _merge(root: Node3D, exclude: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	_collect(root, root, Transform3D.IDENTITY, exclude, verts, normals, colors, indices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


static func _collect(root: Node3D, n: Node, xf: Transform3D, exclude: Array, verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	for c in n.get_children():
		if c in exclude or not c is Node3D:
			continue
		var cxf: Transform3D = xf * c.transform
		if c is MeshInstance3D and c.mesh:
			var a: Array = c.mesh.surface_get_arrays(0)
			var col: Color = c.material_override.albedo_color if c.material_override else Color.WHITE
			col.a = 1.0
			var base := verts.size()
			var nb := cxf.basis.inverse().transposed()
			for v in a[Mesh.ARRAY_VERTEX]:
				verts.append(cxf * v)
				colors.append(col)
			for nn in a[Mesh.ARRAY_NORMAL]:
				normals.append((nb * nn).normalized())
			var idx = a[Mesh.ARRAY_INDEX]
			if idx == null or idx.is_empty():
				for i in a[Mesh.ARRAY_VERTEX].size():
					indices.append(base + i)
			else:
				for i in idx:
					indices.append(base + i)
		_collect(root, c, cxf, exclude, verts, normals, colors, indices)
