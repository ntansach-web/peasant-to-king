class_name GearPanel
## Hero gear: a turning 3D preview of the hero, the three equipped slots, and
## the bag of found items (equip or sell). Rarity colours from ItemDefs.

static func open(parent: Control) -> void:
	GameState.gear_opened = true
	var m := UITheme.modal(parent, "Your Hero", 1120)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var stats := UITheme.label("", 22, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(stats)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)

	# 3D preview in its own little world
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(270, 360)
	svc.stretch = true
	hb.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.size = Vector2i(270, 360)
	svc.add_child(sv)
	var stage := Node3D.new()
	sv.add_child(stage)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	stage.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.environment.ambient_light_energy = 0.8
	stage.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.3, 5.6)
	stage.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))
	var spin := Node3D.new()
	stage.add_child(spin)
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:y", -TAU, 8.0).from(0.0)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(right)
	var slots_box := VBoxContainer.new()
	right.add_child(slots_box)
	right.add_child(UITheme.label("Bag (tap Equip to wear it, or sell what you don't need)", 20, Color(0.45, 0.35, 0.3)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(800, 200)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var bag := VBoxContainer.new()
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(bag)

	var fns := {}
	fns["rebuild"] = func():
		for c in spin.get_children():
			c.queue_free()
		var model := ChibiFactory.build("hero", 0, false, int(GameState.hero["level"]), GameState.equipped)
		model.rotation.y = PI   # face the camera
		spin.add_child(model)
		stats.text = "Level %d   %d HP   %d damage   %d armour   Gold %d" % [GameState.hero["level"], GameState.hero_max_hp(), GameState.hero_damage(), GameState.hero_armor(), GameState.gold]
		for c in slots_box.get_children():
			c.queue_free()
		for slot in ItemDefs.SLOTS:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			slots_box.add_child(row)
			var sl := UITheme.label(ItemDefs.SLOT_NAMES[slot] + ":", 22)
			sl.custom_minimum_size.x = 120
			row.add_child(sl)
			var id: String = GameState.equipped[slot]
			if id == "":
				var e := UITheme.label("(empty: beat bandits and open chests to find gear)", 20, Color(0.55, 0.5, 0.45))
				e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(e)
				continue
			var nl := UITheme.label("%s  (%s)  %s" % [ItemDefs.get_item(id)["name"], ItemDefs.rarity_name(id), ItemDefs.stat_text(id)], 21, ItemDefs.rarity_color(id))
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(nl)
			row.add_child(UITheme.button("Take off", func():
				GameState.unequip(slot)
				fns["rebuild"].call(), Color(0.55, 0.5, 0.48), Vector2(140, 52)))
		for c in bag.get_children():
			c.queue_free()
		if GameState.inventory.is_empty():
			bag.add_child(UITheme.label("Empty for now. Bosses always drop something special!", 20, Color(0.55, 0.5, 0.45)))
		var items: Array = GameState.inventory.duplicate()
		items.sort_custom(func(a, b): return ItemDefs.get_item(a)["value"] > ItemDefs.get_item(b)["value"])
		for id in items:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			bag.add_child(row)
			var up := GameState.is_upgrade(id)
			var nl := UITheme.label("%s%s  (%s %s)  %s" % ["★ " if up else "", ItemDefs.get_item(id)["name"], ItemDefs.rarity_name(id), ItemDefs.SLOT_NAMES[ItemDefs.get_item(id)["slot"]].to_lower(), ItemDefs.stat_text(id)], 20, ItemDefs.rarity_color(id))
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(nl)
			row.add_child(UITheme.button("Equip", func():
				GameState.equip(id)
				Sfx.play("recruit")
				fns["rebuild"].call(), UITheme.GREEN, Vector2(120, 52)))
			row.add_child(UITheme.button("Sell %dg" % ItemDefs.get_item(id)["value"], func():
				GameState.sell_item(id)
				fns["rebuild"].call(), UITheme.ACCENT, Vector2(130, 52)))
	fns["rebuild"].call()
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 16)
	vb.add_child(brow)
	var pts := GameState.skill_points()
	brow.add_child(UITheme.button("Skills (%d new!)" % pts if pts > 0 else "Skills", func():
		root.queue_free()
		SkillPanel.open(parent, func(): GearPanel.open(parent)), Color(0.55, 0.35, 0.75), Vector2(240, 64)))
	brow.add_child(UITheme.button("Close", func(): root.queue_free(), UITheme.BLUE, Vector2(220, 64)))
