class_name CraftFonts
extends RefCounted

## The same two typefaces as the other games.
## - heading and craft_brush: Grandstander, cut-out letters for names, buttons and scores
## - everything else: Andika, made for people learning to read
static var heading: Font = null
static var button: Font = null
static var body: Font = null
static var body_bold: Font = null
static var hand: Font = null
static var craft_brush: Font = null
static var craft_hand: Font = null
static var _loaded: bool = false

static func _load_ttf(path: String) -> Font:
	var res: Variant = ResourceLoader.load(path)
	if res is Font:
		return res
	push_warning("CraftFonts: could not load " + path)
	return ThemeDB.fallback_font

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var big := _load_ttf("res://fonts/Grandstander-Black.ttf")
	var small := _load_ttf("res://fonts/Andika-Bold.ttf")
	heading = big
	craft_brush = big
	button = small
	body = small
	body_bold = small
	hand = small
	craft_hand = small
