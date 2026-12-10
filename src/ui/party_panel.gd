class_name PartyPanel
## Lists the hero and every soldier, with EXP bars and upgrade buttons.

static func open(parent: Control) -> void:
	var m := UITheme.modal(parent, "Your Army", 1040)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var header := UITheme.label("", 22)
	vb.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(980, 360)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var all_btns := {}
	var refresh_all := func():
		var ready := 0
		for s in GameState.roster.soldiers:
			if GameState.roster.is_ready_to_upgrade(s):
				ready += 1
		var pd := TroopDefs.get_def("peasant")
		for to in all_btns:
			var btn: Button = all_btns[to]
			var plural: String = {"swordsman": "Swordsmen", "archer": "Archers"}[to]
			if ready == 0:
				btn.text = "%s: need %d EXP" % [plural, pd["upgrade_xp"]]
				btn.disabled = true
			else:
				btn.text = "Make %d %s (%dg each)" % [ready, plural, pd["upgrade_cost"]]
				btn.disabled = GameState.gold < pd["upgrade_cost"]
	var rebuild: Callable
	rebuild = func():
		refresh_all.call()
		for c in list.get_children():
			c.queue_free()
		var h := GameState.hero
		header.text = "You: level %d (%d/%d EXP), %d HP, %d damage.   Gold %d" % [h["level"], h["xp"], Balance.hero_xp_to_next(h["level"]), GameState.hero_max_hp(), GameState.hero_damage(), GameState.gold]
		if GameState.roster.count() == 0:
			list.add_child(UITheme.label("No soldiers yet. Visit a town or village to recruit peasants!", 22))
		var ready_types := {}
		for s in GameState.roster.soldiers:
			var row := HBoxContainer.new()
			list.add_child(row)
			var d := TroopDefs.get_def(s["type"])
			var nm := UITheme.label("%s the %s" % [s["name"], d["name"]], 22)
			nm.custom_minimum_size.x = 330
			nm.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(nm)
			var info := UITheme.label("Kills %d" % s["kills"], 20, Color(0.4, 0.3, 0.25))
			info.custom_minimum_size.x = 110
			info.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(info)
			if d["upgrades"].is_empty():
				var ft := UITheme.label("Fully trained", 20, Color(0.3, 0.55, 0.3))
				ft.autowrap_mode = TextServer.AUTOWRAP_OFF
				row.add_child(ft)
				continue
			var bar := ProgressBar.new()
			bar.custom_minimum_size = Vector2(150, 22)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.max_value = d["upgrade_xp"]
			bar.value = mini(s["xp"], d["upgrade_xp"])
			bar.show_percentage = false
			row.add_child(bar)
			if GameState.roster.is_ready_to_upgrade(s):
				for to in d["upgrades"]:
					ready_types[to] = true
					var b := UITheme.button("%s (%dg)" % [TroopDefs.display_name(to), d["upgrade_cost"]], func():
						if GameState.upgrade_soldier(s["id"], to):
							Sfx.play("recruit")
						rebuild.call(), UITheme.GREEN if to == "swordsman" else UITheme.BLUE, Vector2(0, 52))
					b.add_theme_font_size_override("font_size", 20)
					b.disabled = GameState.gold < d["upgrade_cost"]
					row.add_child(b)
			else:
				var xl := UITheme.label("%d/%d EXP, then %dg to upgrade" % [s["xp"], d["upgrade_xp"], d["upgrade_cost"]], 20, Color(0.4, 0.3, 0.25))
				xl.autowrap_mode = TextServer.AUTOWRAP_OFF
				row.add_child(xl)
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	for to in ["swordsman", "archer"]:
		var btn := UITheme.button("", func():
			var n := 0
			for s in GameState.roster.soldiers.duplicate():
				if GameState.roster.is_ready_to_upgrade(s) and to in TroopDefs.upgrades_for(s["type"]):
					if GameState.upgrade_soldier(s["id"], to):
						n += 1
			if n > 0:
				Sfx.play("recruit")
			rebuild.call()
			header.text = ("Upgraded %d soldiers!" % n) if n > 0 else "Not enough gold to upgrade.", UITheme.GREEN if to == "swordsman" else UITheme.BLUE, Vector2(0, 64))
		btn.add_theme_font_size_override("font_size", 20)
		all_btns[to] = btn
		row2.add_child(btn)
	rebuild.call()
	row2.add_child(UITheme.button("Close", func(): root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(160, 64)))
