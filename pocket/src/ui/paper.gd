class_name PocketPaper
extends RefCounted
## Dresses Pocket Science in the cut paper of the family games. The rules and the table know nothing of this:
## main.gd asks for a panel, a label or a button in the colors of its old dark screen, and gets paper and ink.

const INK := Color("2a2622")
const SOFT := Color("6b6258")
const CREAM := Color("fbf3e0")
const NIGHT := Color("2f3f5c")
const SHADE := Color(0.13, 0.09, 0.12, 0.28)

## A piece of cut paper. An accent is a second sheet underneath that looks out all around.
class Box extends StyleBox:
	var fill := Color("fbf3e0")
	var under := Color(0, 0, 0, 0)
	var out := 0.0           # how far the sheet underneath looks out
	var lift := true
	var push := 0.0          # a pressed button goes down
	var thick := 0.0         # a button has a darker side below

	static func big(c: Color, shadow: bool) -> StyleBoxTexture:
		var key := c.to_html() + str(shadow)
		if not kept.has(key):
			var b := StyleBoxTexture.new()
			b.texture = load("res://art/card.png" if shadow else "res://art/card_flat.png")
			b.set_texture_margin_all(34)
			b.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			b.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			b.expand_margin_left = 14
			b.expand_margin_top = 12
			b.expand_margin_right = 18
			b.expand_margin_bottom = 20
			b.modulate_color = c
			kept[key] = b
		return kept[key]
	static var kept := {}

	func sheet(ci: RID, r: Rect2, c: Color, shadow: bool) -> void:
		if minf(r.size.x, r.size.y) >= 72 and c.a > 0.95:
			big(c, shadow).draw(ci, r)
			return
		# Too small for torn edges: four cuts with scissors, none of them quite straight
		var k := minf(3.0, minf(r.size.x, r.size.y) * 0.06)
		var q := PackedVector2Array([r.position + Vector2(k * 0.3, k), Vector2(r.end.x - k, r.position.y), r.end - Vector2(0, k * 0.8), Vector2(r.position.x + k * 0.8, r.end.y)])
		if shadow:
			var s := PackedVector2Array()
			for p in q: s.append(p + Vector2(1, 3))
			RenderingServer.canvas_item_add_polygon(ci, s, PackedColorArray([Color(0.13, 0.09, 0.12, 0.28 * c.a)]))
		RenderingServer.canvas_item_add_polygon(ci, q, PackedColorArray([c]))

	func _draw(ci: RID, r: Rect2) -> void:
		if r.size.x < 2 or r.size.y < 2: return
		if thick > 0:
			sheet(ci, Rect2(r.position + Vector2(0, thick), r.size - Vector2(0, thick)), fill.darkened(0.3), true)
			sheet(ci, Rect2(r.position + Vector2(0, push), r.size - Vector2(0, thick + 1)), fill, false)
			return
		if under.a > 0 and out > 0:
			# The lower sheet has straight edges, or the notches of both would leave holes
			var u := r.grow(1.0)
			var q := PackedVector2Array([u.position + Vector2(1, 3), Vector2(u.position.x + u.size.x * 0.45, u.position.y), Vector2(u.end.x - 3, u.position.y + 2), u.end - Vector2(0, 3), Vector2(u.position.x + u.size.x * 0.6, u.end.y), Vector2(u.position.x + 3, u.end.y - 1)])
			if lift:
				var s := PackedVector2Array()
				for p in q: s.append(p + Vector2(2, 5))
				RenderingServer.canvas_item_add_polygon(ci, s, PackedColorArray([Color(0.13, 0.09, 0.12, 0.28)]))
			RenderingServer.canvas_item_add_polygon(ci, q, PackedColorArray([under]))
			sheet(ci, r.grow(-out), fill, false)
		else: sheet(ci, r, fill, lift)

static func pad(b: StyleBox, x := 12.0, y := 8.0) -> StyleBox:
	b.content_margin_left = x
	b.content_margin_right = x
	b.content_margin_top = y
	b.content_margin_bottom = y
	return b

## The family color nearest to a neon one.
static func dye(c: Color) -> Color:
	if c.s < 0.14: return Color("8d867b") if c.v < 0.93 else Color("d8cbb0")
	var h := c.h
	if h < 0.035 or h > 0.93: return Color("c4472d")
	if h < 0.095: return Color("d9692a")
	if h < 0.18: return Color("e9b23b")
	if h < 0.42: return Color("4e7f4b")
	if h < 0.5: return Color("3d8279")
	if h < 0.68: return Color("2f5d8a")
	if h < 0.82: return Color("6a4a86")
	return Color("b0476a")

## Words that were bright on black, as ink on cream. The hue stays, so red is still a warning and gold is still money.
static func ink(c: Color) -> Color:
	var out := INK
	if c.s < 0.2: out = INK if c.v > 0.72 else SOFT
	else:
		out = dye(c)
		if out == Color("e9b23b"): out = Color("8f5a08")
		var n := 0
		while contrast(out, CREAM) < 4.8 and n < 20:
			out = out.darkened(0.07)
			n += 1
	out.a = c.a
	return out

## The paper of the game's cards: a deep color that light letters stand out on.
static func deep(c: Color) -> Color: return Color.from_hsv(c.h, minf(c.s, 0.75) * 0.72, 0.27)

static func bright(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)

static func contrast(a: Color, b: Color) -> float:
	var x := bright(a) + 0.05
	var y := bright(b) + 0.05
	return maxf(x, y) / minf(x, y)

## The paper for a panel that used to be bg with a border.
static func panel(bg: Color, border: Color, bw: int) -> StyleBox:
	var b := Box.new()
	var tint := dye(border) if border.a > 0.3 and bw > 0 else Color(0, 0, 0, 0)
	if bg.a < 0.5:
		# An empty place: only a hollow in the paper
		b.fill = Color(0.2, 0.13, 0.08, 0.1)
		b.lift = false
	else:
		b.fill = CREAM.lerp(tint, 0.12) if tint.a > 0 and bg.v > 0.09 else CREAM
		b.fill.a = 1.0
		if tint.a > 0:
			b.under = tint
			b.out = 2.0 + bw
	return pad(b, 15.0, 10.0)

## Dark paper, for the little pictures that are drawn in light lines.
static func dark(border: Color, bw := 2) -> StyleBox:
	var b := Box.new()
	b.fill = NIGHT
	b.under = dye(border)
	b.out = bw
	return pad(b)

static func button(accent: Color, how := "normal") -> StyleBox:
	var b := Box.new()
	b.fill = dye(accent)
	b.thick = 5.0
	match how:
		"hover": b.fill = b.fill.lightened(0.1)
		"pressed": b.push = 4.0
		"disabled": b.fill = Color("cfc4ae")
		"focus":
			var f := StyleBoxFlat.new()
			f.draw_center = false
			f.border_color = INK
			f.set_border_width_all(3)
			f.set_corner_radius_all(4)
			f.set_expand_margin_all(3)
			return pad(f)
	pad(b)
	b.content_margin_bottom = 12
	return b

static func on(c: Color) -> Color: return INK if dye(c).get_luminance() > 0.62 else CREAM

## A paper tag on the table with a colored sheet behind it.
static func tag(ci: CanvasItem, r: Rect2, accent: Color, a := 1.0) -> void:
	for q in [[r.grow(3), SHADE, Vector2(1, 4)], [r.grow(3), dye(accent), Vector2.ZERO], [r, CREAM, Vector2.ZERO]]:
		var b: Rect2 = q[0]
		b.position += q[2]
		var c: Color = q[1]
		ci.draw_colored_polygon(PackedVector2Array([b.position + Vector2(1, 2), Vector2(b.end.x - 2, b.position.y), b.end - Vector2(0, 2), Vector2(b.position.x + 2, b.end.y)]), Color(c, c.a * a))

## Sliders, switches, lists and tooltips.
static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://pocket/fonts/reg.tres")
	t.default_font_size = 16
	var flat := func(c: Color, x := 8.0, y := 5.0) -> StyleBox:
		var b := Box.new()
		b.fill = c
		b.lift = false
		return pad(b, x, y)
	var line := StyleBoxFlat.new()
	line.bg_color = Color("cdbf9f")
	line.set_corner_radius_all(4)
	line.content_margin_top = 5
	line.content_margin_bottom = 5
	var full: StyleBoxFlat = line.duplicate()
	full.bg_color = Color("d9692a")
	t.set_stylebox("slider", "HSlider", line)
	t.set_stylebox("grabber_area", "HSlider", full)
	t.set_stylebox("grabber_area_highlight", "HSlider", full)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(n, "HSlider", disc(26, Color("2f5d8a")))
	t.set_icon("checked", "CheckButton", switch(true))
	t.set_icon("unchecked", "CheckButton", switch(false))
	for n in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		for k in ["CheckButton", "OptionButton", "PopupMenu"]: t.set_color(n, k, INK)
	for n in ["normal", "hover", "pressed", "focus", "hover_pressed"]: t.set_stylebox(n, "CheckButton", StyleBoxEmpty.new())
	for n in ["normal", "pressed"]: t.set_stylebox(n, "OptionButton", flat.call(Color("e6d9ba")))
	t.set_stylebox("hover", "OptionButton", flat.call(Color("f0e2bf")))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_icon("arrow", "OptionButton", arrow())
	t.set_stylebox("panel", "PopupMenu", flat.call(CREAM))
	t.set_stylebox("hover", "PopupMenu", flat.call(Color("f0d9a0")))
	t.set_constant("v_separation", "PopupMenu", 8)
	for n in ["normal", "focus"]: t.set_stylebox(n, "LineEdit", flat.call(Color("e6d9ba")))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", SOFT)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(0.2, 0.13, 0.08, 0.12)
	rail.set_corner_radius_all(5)
	rail.content_margin_left = 6
	rail.content_margin_right = 6
	var knob: StyleBoxFlat = rail.duplicate()
	knob.bg_color = Color("a48f6c")
	t.set_stylebox("scroll", "VScrollBar", rail)
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(n, "VScrollBar", knob)
	var tip := Box.new()
	tip.fill = CREAM
	tip.under = Color("e9b23b")
	tip.out = 3
	t.set_stylebox("panel", "TooltipPanel", pad(tip))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_color("font_color", "Label", INK)
	return t

static func draw_icon(w: int, h: int, f: Callable) -> ImageTexture:
	var i := Image.create_empty(w * 4, h * 4, false, Image.FORMAT_RGBA8)
	for y in h * 4: for x in w * 4: i.set_pixel(x, y, f.call(Vector2(x, y) / 4.0))
	i.resize(w, h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(i)
static func disc(d: int, c: Color) -> ImageTexture:
	return draw_icon(d, d, func(p): return Color(c.lightened(0.12) if p.y < d * 0.42 else c, 1.0) if p.distance_to(Vector2(d, d) / 2) < d / 2.0 - 2 else (CREAM if p.distance_to(Vector2(d, d) / 2) < d / 2.0 else Color(CREAM, 0)))
static func switch(yes: bool) -> ImageTexture:
	return draw_icon(52, 28, func(p):
		var knob := Vector2(38 if yes else 14, 14)
		if p.distance_to(knob) < 10: return CREAM
		var base := Color("4e7f4b") if yes else Color("a89c86")
		return base if p.distance_to(Vector2(clampf(p.x, 14, 38), 14)) < 13 else Color(base, 0))
static func arrow() -> ImageTexture:
	return draw_icon(18, 12, func(p): return INK if p.y > 2 and p.y < 10 and absf(p.x - 9) < 10 - p.y else Color(INK, 0))

## Headings are cut out letter by letter, like the names of the other games. The text stays a normal label for reading.
class Title extends Label:
	func _ready() -> void:
		add_theme_color_override("font_color", Color(0, 0, 0, 0))
		add_theme_font_override("font", load("res://pocket/fonts/title.tres"))
	func _draw() -> void:
		var f := get_theme_font("font")
		var sz := get_theme_font_size("font_size")
		var words := text.capitalize() if text == text.to_upper() else text
		var wide := 0.0
		var gap := sz * 0.06
		for ch in words: wide += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap
		var k := minf(1.0, size.x / maxf(wide, 1.0)) if size.x > 20 else 1.0
		var x := (size.x - wide * k) / 2 if horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else sz * 0.1
		for i in words.length():
			var ch := words[i]
			var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			if ch != " ":
				var o := Vector2(-w / 2, sz * 0.33)
				draw_set_transform(Vector2(x + w * k / 2, size.y * 0.5), sin(i * 2.3) * 0.07, Vector2.ONE * k)
				draw_string_outline(f, o + Vector2(2, 4), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(sz * 0.24), Color(0.13, 0.09, 0.12, 0.3))
				draw_string_outline(f, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(sz * 0.24), Color.WHITE)
				draw_string(f, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(["c4472d", "2f5d8a", "4e7f4b", "d9692a", "7a3e5d"][i % 5]))
			x += (w + gap) * k
		draw_set_transform(Vector2.ZERO)

## Every player has their own run, records and settings. Outside the app (in the tests) it is the plain user folder.
static func home(file: String) -> String:
	var loop := Engine.get_main_loop() as SceneTree
	var save: Node = loop.root.get_node_or_null("Save") if loop else null
	if save == null or not loop.has_meta("pocket_app"): return "user://" + file
	return folder_of(save, save.who) + file
static func folder_of(save: Node, id: int) -> String:
	var dir: String = save.folder(id) + "pocket/"
	DirAccess.make_dir_recursive_absolute(dir)
	return dir
