class_name SettlementMenu
## Town / village / castle window: recruit troops, open party, save.

static func open(parent: Control, id: String, open_party: Callable) -> void:
	var s := WorldDefs.get_settlement(id)
	var kind_name: String = {"town": "Town", "village": "Village", "castle": "Castle"}[s["kind"]]
	var m := UITheme.modal(parent, s["name"], 800)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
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
		pr.add_child(UITheme.label("You are at war with this kingdom. Nobody here will join you.", 22, Color(0.65, 0.15, 0.1)))
		pr.add_child(UITheme.button("Make peace (%dg)" % GameState.peace_cost(owner), func():
			if GameState.make_peace(owner):
				Sfx.play("coin")
				root.queue_free(), UITheme.ACCENT, Vector2(260, 60)))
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
	var row2 := HBoxContainer.new()
	vb.add_child(row2)
	row2.add_child(UITheme.button("Army and upgrades", func(): open_party.call(), UITheme.BLUE, Vector2(300, 68)))
	row2.add_child(UITheme.button("Leave", func():
		GameState.save_game()
		root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(200, 68)))
	GameState.save_game()
