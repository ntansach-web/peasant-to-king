class_name PartyPanel
## Lists the hero and every soldier, with EXP bars and upgrade buttons.

static func open(parent: Control) -> void:
	var m := UITheme.modal(parent, "Your Army", 1040)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var header := UITheme.label("", 22)
	vb.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(980, 300)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var row2 := HBoxContainer.new()
	var fns := {}   # holds rebuild so earlier lambdas can call it
	# Bulk upgrade buttons: one per upgrade path that someone is ready for.
	var refresh_all := func():
		for c in row2.get_children():
			if c.has_meta("bulk"):
				row2.remove_child(c)
				c.queue_free()
		var ready_to := {}   # target type -> [count, cost each]
		var waiting := 0
		for s in GameState.roster.soldiers:
			var d := TroopDefs.get_def(s["type"])
			if d["upgrades"].is_empty():
				continue
			if GameState.roster.is_ready_to_upgrade(s):
				for to in d["upgrades"]:
					var e: Array = ready_to.get(to, [0, GameState.price(d["upgrade_cost"])])
					e[0] += 1
					ready_to[to] = e
			else:
				waiting += 1
		if ready_to.is_empty():
			var none := UITheme.label("Nobody is ready yet: peasants need %d EXP. Win fights to earn EXP!" % TroopDefs.get_def("peasant")["upgrade_xp"] if waiting > 0 else "", 20, Color(0.45, 0.35, 0.3))
			none.set_meta("bulk", true)
			none.autowrap_mode = TextServer.AUTOWRAP_OFF
			row2.add_child(none)
			row2.move_child(none, 0)
		var i := 0
		for to in ready_to:
			var cnt: int = ready_to[to][0]
			var cost: int = ready_to[to][1]
			var btn := UITheme.button("All %d to %s (%dg each)" % [cnt, TroopDefs.display_name(to), cost], func():
				var n := 0
				for s in GameState.roster.soldiers.duplicate():
					if GameState.roster.is_ready_to_upgrade(s) and to in TroopDefs.upgrades_for(s["type"]):
						if GameState.upgrade_soldier(s["id"], to):
							n += 1
				if n > 0:
					Sfx.play("recruit")
				fns["rebuild"].call()
				header.text = ("Upgraded %d soldiers to %s!" % [n, TroopDefs.display_name(to)]) if n > 0 else "Not enough gold to upgrade.", UITheme.GREEN, Vector2(0, 60))
			btn.add_theme_font_size_override("font_size", 18)
			btn.disabled = GameState.gold < cost
			btn.set_meta("bulk", true)
			row2.add_child(btn)
			row2.move_child(btn, i)
			i += 1
	var rebuild: Callable
	rebuild = func():
		refresh_all.call()
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
		var h := GameState.hero
		var comp: Array = GameState.companions.map(func(c): return FactionDefs.COMPANIONS[c]["name"].split(" ")[0])
		header.text = ("Companions: %s\n" % ", ".join(comp) if not comp.is_empty() else "") + "You: level %d (%d/%d EXP), %d HP, %d damage.   Gold %d   Wages %dg a day" % [h["level"], h["xp"], Balance.hero_xp_to_next(h["level"]), GameState.hero_max_hp(), GameState.hero_damage(), GameState.gold, GameState.daily_wages()]
		if GameState.roster.count() == 0:
			list.add_child(UITheme.label("No soldiers yet. Visit a town or village to recruit peasants!", 22))
		var ready_types := {}
		# soldiers ready to upgrade are listed first, with a star
		var order: Array = GameState.roster.soldiers.duplicate()
		# stable order: ready first, then highest tier, then type and name
		order.sort_custom(func(a, b):
			var ra := GameState.roster.is_ready_to_upgrade(a)
			var rb := GameState.roster.is_ready_to_upgrade(b)
			if ra != rb:
				return ra
			var ta: int = TroopDefs.get_def(a["type"])["tier"]
			var tb: int = TroopDefs.get_def(b["type"])["tier"]
			if ta != tb:
				return ta > tb
			if a["type"] != b["type"]:
				return a["type"] < b["type"]
			return a["name"] < b["name"])
		for s in order:
			var row := HBoxContainer.new()
			list.add_child(row)
			var d := TroopDefs.get_def(s["type"])
			var nm := UITheme.label(("★ " if GameState.roster.is_ready_to_upgrade(s) else "") + "%s the %s" % [s["name"], d["name"]], 22)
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
					var b := UITheme.button("%s (%dg)" % [TroopDefs.display_name(to), GameState.price(d["upgrade_cost"])], func():
						if GameState.upgrade_soldier(s["id"], to):
							Sfx.play("recruit")
						fns["rebuild"].call(), UITheme.GREEN if to == "swordsman" else UITheme.BLUE, Vector2(0, 52))
					b.add_theme_font_size_override("font_size", 20)
					b.disabled = GameState.gold < GameState.price(d["upgrade_cost"])
					row.add_child(b)
			else:
				var xl := UITheme.label("%d/%d EXP, then %dg to upgrade" % [s["xp"], d["upgrade_xp"], GameState.price(d["upgrade_cost"])], 20, Color(0.4, 0.3, 0.25))
				xl.autowrap_mode = TextServer.AUTOWRAP_OFF
				row.add_child(xl)
	fns["rebuild"] = rebuild
	var bulk_scroll := ScrollContainer.new()
	bulk_scroll.custom_minimum_size = Vector2(980, 72)
	bulk_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(bulk_scroll)
	bulk_scroll.add_child(row2)
	rebuild.call()
	var close := UITheme.button("Close", func(): root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(200, 60))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(close)
