class_name SkillPanel
## Hero skill tree: three branches, five ranks each, one point per level.

static func open(parent: Control, on_close := Callable()) -> void:
	var m := UITheme.modal(parent, "Skills", 1120)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var head := UITheme.label("", 24, UITheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(head)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)
	var fns := {}
	fns["rebuild"] = func():
		var pts := GameState.skill_points()
		head.text = ("You have %d skill point%s to spend!" % [pts, "" if pts == 1 else "s"]) if pts > 0 else "No points right now: you get one every time your hero levels up."
		for c in cols.get_children():
			c.queue_free()
		for key in SkillDefs.ORDER:
			var br: Dictionary = SkillDefs.BRANCHES[key]
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(col)
			col.add_child(UITheme.label(br["name"], 30, br["color"], HORIZONTAL_ALIGNMENT_CENTER))
			col.add_child(UITheme.label("Each rank: " + br["each"], 18, Color(0.4, 0.33, 0.28), HORIZONTAL_ALIGNMENT_CENTER))
			var rank := GameState.skill(key)
			for i in SkillDefs.MAX_RANK:
				var have := i < rank
				var l := UITheme.label(("● " if have else "○ ") + br["ranks"][i], 21, br["color"].darkened(0.2) if have else Color(0.6, 0.56, 0.52))
				col.add_child(l)
			var learn := UITheme.button("Learn %s" % br["ranks"][rank] if rank < SkillDefs.MAX_RANK else "Mastered!", func():
				if GameState.learn_skill(key):
					Sfx.play("recruit")
				fns["rebuild"].call(), br["color"], Vector2(0, 60))
			learn.add_theme_font_size_override("font_size", 19)
			learn.disabled = pts <= 0 or rank >= SkillDefs.MAX_RANK
			col.add_child(learn)
	fns["rebuild"].call()
	var close := UITheme.button("Close", func():
		root.queue_free()
		if on_close.is_valid():
			on_close.call(), UITheme.BLUE, Vector2(220, 64))
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(close)
