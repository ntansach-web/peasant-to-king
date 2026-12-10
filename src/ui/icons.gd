class_name Icons
## Round badge icons cropped from Nick's sheet (docs/concept/ui_icons_v1.png).
## Each badge has its label baked in, so buttons using them need no text.

static var _cache := {}


static func get_icon(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://assets/icons/%s.png" % name)
	return _cache[name]


## A small fixed-size icon for HUD rows.
static func rect(name: String, px := 40) -> TextureRect:
	var t := TextureRect.new()
	t.texture = get_icon(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
