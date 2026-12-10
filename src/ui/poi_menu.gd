class_name PoiMenu
## Popup for map points of interest (chest, cart, merchant, shrine, tower, traveller).

const ACTION := {"chest": "Open the chest", "cart": "Search the cart", "shrine": "Rest at the shrine",
	"tower": "Climb the tower", "traveller": "Welcome them"}


static func open(parent: Control, id: String) -> void:
	var p := WorldDefs.get_poi(id)
	var txt: Dictionary = WorldDefs.POI_TEXT[p["kind"]]
	var m := UITheme.modal(parent, txt["title"], 820)
	var root: Control = m[0]
	var vb: VBoxContainer = m[1]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	vb.add_child(row)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/pois/%s.webp" % p["kind"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(240, 240)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	row.add_child(col)
	col.add_child(UITheme.label(txt["blurb"], 22))
	var status := UITheme.label("", 22, Color(0.25, 0.45, 0.2))
	col.add_child(status)
	if p["kind"] == "merchant":
		for t in GameState.MERCHANT_PRICES:
			var price: int = GameState.MERCHANT_PRICES[t]
			col.add_child(UITheme.button("Hire a %s (%dg)" % [TroopDefs.display_name(t), price], func():
				if GameState.buy_from_merchant(t):
					Sfx.play("recruit")
					status.text = "A %s joins your army!" % TroopDefs.display_name(t)
				else:
					status.text = "Your army is full (level up to lead more)." if GameState.party_room() <= 0 else "Not enough gold.", UITheme.GREEN if t == "swordsman" else UITheme.BLUE, Vector2(0, 64)))
	elif GameState.poi_ready(id):
		var act := UITheme.button(ACTION[p["kind"]], func(): pass, UITheme.GREEN, Vector2(0, 64))
		act.pressed.connect(func():
			status.text = GameState.use_poi(id)
			Sfx.play("coin" if p["kind"] in ["chest", "cart"] else "recruit")
			act.disabled = true)
		col.add_child(act)
	else:
		var left := int(ceil(p["refresh"] - (GameState.day - float(GameState.pois_used[id])))) if p["refresh"] > 0 else -1
		status.text = "Nothing more here." if left < 0 else "Come back in %d day%s." % [left, "" if left == 1 else "s"]
	col.add_child(UITheme.button("Leave", func(): root.queue_free(), Color(0.55, 0.5, 0.48), Vector2(0, 60)))
