class_name Credits
## Credits window (Menu and title screen).

static func open(parent: Control) -> void:
	var m := UITheme.modal(parent, "Credits", 780)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	for line in [
		"Peasant to King: a prototype dreamed up by Nick.",
		"Game design, code, characters and art: made for this game by Nick and Claude, built from simple shapes in Godot 4.7.",
		"Music: original tunes composed for this game (map theme, battle theme and victory fanfare).",
		"Sound effects: generated in code for this game.",
		"Engine: Godot Engine (MIT licence), godotengine.org.",
		"No ads, no energy timers, no pay-to-win. Just you and your peasants.",
	]:
		vb.add_child(UITheme.label(line, 21))
	vb.add_child(UITheme.button("Close", func(): root.queue_free(), UITheme.GREEN))
