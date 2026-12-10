class_name SettlementMenu
## Town / village / castle window: recruit troops, open party, save.

static func open(parent: Control, id: String, open_party: Callable) -> void:
	var s := WorldDefs.get_settlement(id)
	var kind_name: String = {"town": "Town", "village": "Village", "castle": "Castle"}[s["kind"]]
	var m := UITheme.modal(parent, s["name"], 800)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var delivered := GameState.quest_on_visit(id)
	if delivered != "":
		Sfx.play("coin")
		vb.add_child(UITheme.label(delivered, 24, Color(0.2, 0.5, 0.2), HORIZONTAL_ALIGNMENT_CENTER))
	# Nick's market-square painting behind the window (docs/concept/town_bg_v1.png)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/town_bg.webp")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	root.move_child(bg, 0)
	var dim: ColorRect = root.get_child(1)
	dim.color = Color(0, 0, 0, 0.15)
	var owner: String = GameState.owner_of(id)
	if owner == "player":
		vb.add_child(UITheme.label("Your %s! It pays you %d gold a day. Kingdoms at war with you will try to take it back, so leave a garrison." % [kind_name.to_lower(), Balance.CASTLE_INCOME], 21, Color(0.2, 0.45, 0.2)))
		var gl := UITheme.label("", 21)
		vb.add_child(gl)
		var gr := HBoxContainer.new()
		vb.add_child(gr)
		var upd := func():
			gl.text = "Garrison: %d soldiers (defence %d)   With you: %d" % [GameState.castle_troops(id).size(), int(GameState.castle_defence(id)), GameState.roster.count()]
		upd.call()
		gr.add_child(UITheme.button("Leave 5 here", func():
			GameState.station_troops(id, 5)
			upd.call(), UITheme.GREEN, Vector2(220, 60)))
		gr.add_child(UITheme.button("Take them with me", func():
			GameState.take_troops(id)
			upd.call(), UITheme.BLUE, Vector2(260, 60)))
	elif owner != "":
		var fac := FactionDefs.get_faction(owner)
		vb.add_child(UITheme.label("%s of the %s (ruler: %s)" % [kind_name, fac["name"], fac["ruler"]], 20, FactionDefs.color(owner).darkened(0.2)))
	vb.add_child(UITheme.label("%s. %s" % [kind_name, s["blurb"]], 22))
	if owner != "" and owner != "player" and not GameState.at_war(owner):
		var foes: Array = GameState.enemies_of(owner)
		if GameState.merc["faction"] == owner:
			vb.add_child(UITheme.label("You serve %s as a mercenary: %d gold a day, %d days left. Beat their enemies' lords for bounties!" % [FactionDefs.short_name(owner), GameState.merc_wage(), GameState.merc_days_left()], 20, Color(0.2, 0.45, 0.2)))
		elif GameState.merc["faction"] == "" and not foes.is_empty():
			var names := ", ".join(foes.map(func(f): return FactionDefs.short_name(f)))
			var cr := HBoxContainer.new()
			vb.add_child(cr)
			var cl := UITheme.label("Mercenary work: fight for %s against %s for %d days. Pay: %d gold a day plus bounties for beaten lords." % [FactionDefs.short_name(owner), names, int(GameState.MERC_DAYS), GameState.merc_wage()], 20)
			cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cr.add_child(cl)
			cr.add_child(UITheme.button("Sign contract", func():
				if GameState.take_contract(owner):
					Sfx.play("coin")
					root.queue_free(), UITheme.ACCENT, Vector2(220, 60)))
	if GameState.can_siege(id):
		var sr := HBoxContainer.new()
		vb.add_child(sr)
		var sl := UITheme.label("Its gates are shut against you. %d defenders stand on the walls. Break the gate and take the castle!" % GameState.garrison_of(id), 21, Color(0.55, 0.2, 0.1))
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sr.add_child(sl)
		sr.add_child(UITheme.button("Lay siege!", func():
			root.queue_free()
			GameState.start_siege(id), UITheme.RED, Vector2(220, 64)))
	elif s["kind"] == "castle" and owner != "player" and owner != "":
		vb.add_child(UITheme.label("To take this castle you must be at war with %s (attack one of their lords, or fight for their enemies as a mercenary)." % FactionDefs.short_name(owner), 19, Color(0.45, 0.35, 0.3)))
	if GameState.at_war(owner):
		var pr := HBoxContainer.new()
		vb.add_child(pr)
		var wl := UITheme.label("You are at war with this kingdom. Nobody here will join you.", 22, Color(0.65, 0.15, 0.1))
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # iPhone bug: without this the text wrapped one letter per line
		pr.add_child(wl)
		if GameState.vassal == "":
			var pb := UITheme.button("Make peace (%dg)" % GameState.peace_cost(owner), func():
				if GameState.make_peace(owner):
					Sfx.play("coin")
					root.queue_free(), UITheme.ACCENT, Vector2(260, 60))
			pb.disabled = GameState.gold < GameState.peace_cost(owner)
			pr.add_child(pb)
	var status := UITheme.label("", 24)
	vb.add_child(status)
	var row := HBoxContainer.new()
	vb.add_child(row)
	var unit_name := TroopDefs.display_name(s["recruit_type"])
	var one := UITheme.button("Recruit 1", func(): pass, UITheme.GREEN, Vector2(220, 68))
	var many := UITheme.button("Recruit all I can", func(): pass, UITheme.GREEN, Vector2(300, 68))
	for rb in [one, many]:
		rb.icon = Icons.get_icon("recruit")
		rb.add_theme_constant_override("icon_max_width", 54)
	row.add_child(one)
	row.add_child(many)
	var refresh := func():
		var avail := GameState.recruits_available(id)
		status.text = "%s for hire: %d   (%d gold each)   You have %d gold\nYour army: %d of %d" % [unit_name + "s", avail, GameState.price(s["recruit_cost"]), GameState.gold, GameState.roster.count(), GameState.party_limit()]
		if GameState.party_room() <= 0:
			status.text += "  (full! Level up or beat a boss to lead more)"
		one.disabled = avail <= 0 or GameState.gold < GameState.price(s["recruit_cost"]) or GameState.party_room() <= 0 or GameState.at_war(owner)
		many.disabled = one.disabled
	one.pressed.connect(func():
		if GameState.recruit(id, 1) > 0:
			Sfx.play("recruit")
		refresh.call())
	many.pressed.connect(func():
		if GameState.recruit(id, 99) > 0:
			Sfx.play("recruit")
			Sfx.play("coin", -4.0)
		refresh.call())
	refresh.call()
	if s["max_recruits"] > 0:
		vb.add_child(UITheme.label("Two new recruits arrive every day.", 20, Color(0.45, 0.35, 0.3)))
	# v0.15: towns have a market and a tavern; every place sells food
	var row3 := HBoxContainer.new()
	vb.add_child(row3)
	if s["kind"] == "town" and not GameState.at_war(owner):
		row3.add_child(UITheme.button("Market (gear)", func(): open_market(parent, id), Color(0.75, 0.55, 0.2), Vector2(240, 64)))
		row3.add_child(UITheme.button("Tavern", func(): open_tavern(parent, id), Color(0.55, 0.35, 0.25), Vector2(170, 64)))
		row3.add_child(UITheme.button("Jobs", func(): open_jobs(parent, id), Color(0.35, 0.45, 0.6), Vector2(130, 64)))
	var food_btn := UITheme.button("", func(): pass, Color(0.4, 0.6, 0.3), Vector2(330, 64))
	row3.add_child(food_btn)
	var food_upd := func():
		food_btn.text = "Food: %dd. Buy 5 more (%dg)" % [int(ceil(GameState.food)), GameState.food_price_per_day() * 5]
		food_btn.disabled = GameState.gold < GameState.food_price_per_day() * 5 or GameState.food >= 25.0 or GameState.at_war(owner)
	food_btn.pressed.connect(func():
		if GameState.buy_food(5):
			Sfx.play("coin", -4.0)
		food_upd.call()
		refresh.call())
	food_upd.call()
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	row2.add_child(UITheme.button("Army and upgrades", func(): open_party.call(), UITheme.BLUE, Vector2(300, 68)))
	row2.add_child(UITheme.button("Leave", func():
		GameState.save_game()
		root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(200, 68)))
	GameState.save_game()


static func open_market(parent: Control, id: String) -> void:
	var m := UITheme.modal(parent, "Market", 860)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var info := UITheme.label("", 21, Color(0.4, 0.3, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(info)
	var list := VBoxContainer.new()
	vb.add_child(list)
	var fns := {}
	fns["rebuild"] = func():
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
		info.text = "You have %d gold. New stock arrives every %d days, and finer gear appears as you grow stronger." % [GameState.gold, int(Balance.MARKET_RESTOCK_DAYS)]
		var stock := GameState.market_stock(id)
		if stock.is_empty():
			list.add_child(UITheme.label("Sold out! Come back in a few days.", 22, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
		for it in stock:
			var row := HBoxContainer.new()
			list.add_child(row)
			var d := ItemDefs.get_item(it)
			var nm := UITheme.label("%s  (%s, %s)%s" % [d["name"], ItemDefs.rarity_name(it), ItemDefs.stat_text(it), "  ★ upgrade!" if GameState.is_upgrade(it) else ""], 21, ItemDefs.rarity_color(it))
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(nm)
			var c := GameState.buy_price(it)
			var b := UITheme.button("Buy %dg" % c, func():
				if GameState.buy_item(id, it):
					Sfx.play("coin")
					if GameState.is_upgrade(it):
						GameState.equip(it)
					fns["rebuild"].call(), UITheme.GREEN, Vector2(170, 56))
			b.disabled = GameState.gold < c
			row.add_child(b)
	fns["rebuild"].call()
	vb.add_child(UITheme.label("Upgrades are put on right away. Sell old gear under Hero.", 19, Color(0.45, 0.35, 0.3), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UITheme.button("Back", func(): root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(0, 60)))


static func open_tavern(parent: Control, id: String) -> void:
	var m := UITheme.modal(parent, "The Tavern", 820)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	vb.add_child(UITheme.label("Warm stew, loud songs and louder gossip.", 21, Color(0.45, 0.35, 0.3), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UITheme.label(GameState.tavern_rumour(id), 22))
	var cid := GameState.companion_here(id)
	if cid != "":
		var c: Dictionary = FactionDefs.COMPANIONS[cid]
		var cr := HBoxContainer.new()
		vb.add_child(cr)
		var cl := UITheme.label("%s is here. %s\n%s" % [c["name"], c["about"], c["perk"]], 20, Color(0.25, 0.4, 0.55))
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cr.add_child(cl)
		var hb := UITheme.button("Hire (%dg)" % GameState.price(c["cost"]), func():
			if GameState.hire_companion(cid):
				Sfx.play("recruit")
				root.queue_free()
				open_tavern(parent, id), UITheme.GREEN, Vector2(190, 64))
		hb.disabled = GameState.gold < GameState.price(c["cost"])
		cr.add_child(hb)
	var b := UITheme.button("", func(): pass, Color(0.75, 0.55, 0.2), Vector2(0, 64))
	var upd := func():
		b.text = "Buy a round for the army (%dg): everyone gains %d EXP" % [GameState.round_cost(), Balance.ROUND_XP]
		b.disabled = not GameState.can_buy_round(id)
		if GameState.day - float(GameState.tavern_round.get(id, -99.0)) < 1.0:
			b.text = "Cheers! (come back tomorrow for another round)"
	b.pressed.connect(func():
		if GameState.buy_round(id):
			Sfx.play("coin")
		upd.call())
	upd.call()
	vb.add_child(b)
	vb.add_child(UITheme.button("Back", func(): root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(0, 60)))


static func open_jobs(parent: Control, id: String) -> void:
	var m := UITheme.modal(parent, "Notice Board", 780)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	if not GameState.quest.is_empty():
		vb.add_child(UITheme.label("Your current job: " + GameState.quest_progress_text() + "\nFinish it first. You get paid the moment it's done.", 22))
	else:
		var q := GameState.quest_offer(id)
		vb.add_child(UITheme.label("WANTED: %s.\nReward: %d gold, and the local lords will like you more." % [q["text"], q["reward"]], 23))
		vb.add_child(UITheme.button("Take the job", func():
			GameState.take_quest(id)
			Sfx.play("coin", -6.0)
			root.queue_free(), UITheme.GREEN, Vector2(0, 64)))
	vb.add_child(UITheme.button("Back", func(): root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(0, 60)))
