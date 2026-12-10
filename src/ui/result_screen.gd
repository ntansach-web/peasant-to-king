class_name ResultScreen
## End-of-battle screen: coloured banner, reward cards with a gold count-up,
## the battle's MVP, losses, and a shortcut to upgrade troops.

const STYLE := {
	"victory": {"title": "Victory!", "color": Color(0.95, 0.68, 0.18), "sound": "victory"},
	"defeat": {"title": "Defeated...", "color": Color(0.62, 0.36, 0.36), "sound": "defeat"},
	"fled": {"title": "You escaped", "color": Color(0.38, 0.52, 0.72), "sound": "defeat"},
}


static func open(parent: Control, res: Dictionary, summary: Dictionary) -> void:
	var st: Dictionary = STYLE[res["outcome"]]
	Sfx.play(st["sound"])
	Sfx.play_music("victory" if res["outcome"] == "victory" else "")
	var m := UITheme.modal(parent, "", 900)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]

	var banner := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = st["color"]
	bsb.set_corner_radius_all(16)
	bsb.content_margin_top = 8
	bsb.content_margin_bottom = 8
	banner.add_theme_stylebox_override("panel", bsb)
	vb.add_child(banner)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 0)
	banner.add_child(bv)
	var t := UITheme.label(st["title"], 46, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t.add_theme_constant_override("outline_size", 10)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	bv.add_child(t)
	var sub := "%s beaten: %d of %d" % [summary.get("enemy_name", "Bandits"), res.get("enemy_beaten", res["enemy_killed"]), res["enemy_total"]]
	if res["outcome"] == "defeat":
		sub = "They took %d gold. You wake up near %s." % [summary["gold_lost"], WorldDefs.nearest_town(GameState.party_pos)["name"]]
	elif res["outcome"] == "fled":
		sub = "You slipped away with your troops."
	bv.add_child(UITheme.label(sub, 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	vb.add_child(cards)
	var gold_label := _card(cards, "Gold", ("+%d" % summary["gold"]) if res["outcome"] == "victory" else "-%d" % summary["gold_lost"], Color(0.98, 0.85, 0.35), 30, "gold")
	var loot_text := "Nothing this time"
	if not summary["loot"].is_empty():
		var names: Array = []
		for it in summary["loot"]:
			names.append(it["name"])
		loot_text = "\n".join(names)
	_card(cards, "Loot sold", loot_text, Color(0.85, 0.75, 0.95), 20)
	var hero_text := "+%d EXP" % summary.get("hero_xp", 0)
	if summary["hero_levels"] > 0:
		hero_text += "\nLevel %d!" % GameState.hero["level"]
	_card(cards, "You", hero_text, Color(0.7, 0.85, 1.0), 30, "exp")
	if res["outcome"] == "victory" and summary["gold"] > 0:
		Sfx.play("coin")
		gold_label.pivot_offset = gold_label.size / 2.0
		var tw := gold_label.create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
		tw.tween_property(gold_label, "scale", Vector2(1.25, 1.25), 0.15).set_delay(0.2)
		tw.tween_property(gold_label, "scale", Vector2.ONE, 0.2)

	if summary.get("bounty", 0) > 0:
		vb.add_child(UITheme.label("Mercenary bounty: +%d gold!" % summary["bounty"], 24, Color(0.2, 0.45, 0.2), HORIZONTAL_ALIGNMENT_CENTER))
	if summary.get("boss", "") != "":
		var bd := WorldDefs.get_boss(summary["boss"])
		vb.add_child(UITheme.label("You beat %s! The whole realm is talking about it." % bd["name"], 26, Color(0.75, 0.35, 0.05), HORIZONTAL_ALIGNMENT_CENTER))
	for id in summary.get("items", []):
		var gl := UITheme.label("New gear: %s  (%s, %s)  Equip it under Hero" % [ItemDefs.get_item(id)["name"], ItemDefs.rarity_name(id), ItemDefs.stat_text(id)], 24, ItemDefs.rarity_color(id), HORIZONTAL_ALIGNMENT_CENTER)
		gl.add_theme_constant_override("outline_size", 6)
		gl.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.8))
		vb.add_child(gl)
	var lines: Array = []
	lines.append("Every surviving soldier gained %d EXP, plus %d for each kill." % [summary["xp_each"], Balance.XP_PER_KILL])
	if summary.get("quest", "") != "":
		lines.append(summary["quest"])
	if summary.get("ally", "") != "":
		lines.append(summary["ally"])
	if summary.get("mvp_kills", 0) > 0:
		lines.append("Hero of the day: %s with %d kill%s!" % [summary["mvp"], summary["mvp_kills"], "" if summary["mvp_kills"] == 1 else "s"])
	if not summary["lost"].is_empty():
		lines.append("Fallen: " + ", ".join(summary["lost"]))
	if not summary["wounded"].is_empty():
		lines.append("Wounded but alive: " + ", ".join(summary["wounded"]))
	if not summary.get("escaped", []).is_empty():
		lines.append("Escaped and back with you: " + ", ".join(summary["escaped"]))
	if not summary.get("captured", []).is_empty():
		lines.append("Captured by bandits (win a fight to free them): " + ", ".join(summary["captured"]))
	if not summary.get("rescued", []).is_empty():
		lines.append("Rescued from the bandits: " + ", ".join(summary["rescued"]))
	for l in lines:
		vb.add_child(UITheme.label(l, 20))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	var ready: int = summary.get("ready_upgrades", 0)
	if ready > 0:
		row.add_child(UITheme.button("Upgrade %d soldier%s" % [ready, "" if ready == 1 else "s"], func():
			GameState.open_party_on_map = true
			GameState.scene_requested.emit("map"), UITheme.BLUE, Vector2(340, 70)))
	row.add_child(UITheme.button("Back to the map", func(): GameState.scene_requested.emit("map"), UITheme.GREEN, Vector2(300, 70)))


static func _card(parent: Control, title: String, value: String, color: Color, value_size := 30, icon := "") -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color, 0.35)
	sb.border_color = color.darkened(0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	parent.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	pc.add_child(v)
	if icon != "":
		var ic := Icons.rect(icon, 52)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
	v.add_child(UITheme.label(title, 18, UITheme.INK.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER))
	var val := UITheme.label(value, value_size, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(val)
	return val
