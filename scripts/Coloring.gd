extends Control
## Color by Number. Every picture is made of pieces, and every piece says which paint it wants: with a number, with dots to count,
## with a little sum, with tens and ones, with a letter or with the name of a color. Nothing is timed, a wrong paint only gives a hint,
## and a picture that is half done waits until next time.
const SHADER := preload("res://scripts/coloring.gdshader")
const GRAIN := preload("res://siren/art/grain.png")
const PAINT := {"red": "c4472d", "orange": "e07a2f", "yellow": "e9b23b", "green": "5f8f4f", "blue": "6aa5c9", "purple": "7f63a3", "pink": "e4919b", "brown": "8a5a3a", "black": "35343c", "gray": "9da3a8", "white": "ffffff",
	"light blue": "a9d0e2", "dark blue": "3f74a3", "dark red": "943325", "coral": "e2826c", "peach": "f0b184", "rust": "b5602a", "light yellow": "f5da8c", "gold": "cf9226", "light green": "9cbf74", "dark green": "3f6b44", "lavender": "b3a0cc", "dark purple": "5a4580",
	"light pink": "f3c3c4", "rose": "c9667c", "tan": "c9a077", "dark brown": "5f3d28", "dark gray": "5b5c66", "night blue": "34456b", "silver": "cfd3d4", "steel blue": "75879a", "cream": "f3e6c6", "ice blue": "d9ebf0"}
const ALL_POTS := 11                   # the first eleven, for painting without rules
## id, name on the button, color, standards
const KINDS := [["num", "Numbers", "2f5d8a", ["K.CC.3"]], ["count", "Count", "4e7f4b", ["K.CC.5"]], ["add", "Add", "c4472d", ["K.OA.5", "1.OA.6"]], ["sub", "Take away", "7a3e5d", ["K.OA.5", "1.OA.6"]],
	["tens", "Tens and ones", "2a7f7a", ["1.NBT.2"]], ["abc", "Letters", "b0476a", ["RF.K.1d"]], ["words", "Color words", "8a5a3a", ["RF.K.3c"]], ["free", "Any colors", "4a4e8a", []]]
const LETTERS := "ABDEFGHJKMNQRTY"
const WORLD := Vector2(1000, 750)
static var pages: Dictionary = {}
static var maps: Dictionary = {}

var main
var state := "list"                    # list, paint, done
var kind := "num"
var small := false                     # pictures in many small pieces
var crayon := false                    # coloring with the finger, instead of a tap that fills
var side := 0                          # which part of the list
var id := ""
var page: Dictionary
var order: Array = []                  # the paints of this picture, in the order of the buttons
var key := {}                          # paint: what stands on it
var say := []                          # what each piece says
var done := {}                         # piece (from 1): paint
var pick := ""                         # the paint in the hand
var slips := 0
var t := 0.0
var idle := 0.0
var show_t := 0.0                      # seconds left to show where the paint goes
var nudge := ""                        # the paint that is asked for
var nudge_t := 0.0
var won := 0
var easel := TextureRect.new()
var over := Control.new()              # the numbers, above the picture
var look: ShaderMaterial
var paints: ImageTexture
var sheet: Image
var runs: Array = []                   # paint that is still running: [piece, uv, how far]
var hands := {}
var bits: Array = []
var buttons := {}
var wake := 0.0
var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- the pictures
static func all() -> Dictionary:
	if pages.is_empty(): pages = JSON.parse_string(FileAccess.get_file_as_string("res://data/color.json"))
	return pages
static func map_of(n: String) -> Image:
	if not maps.has(n):
		var im := Image.new()
		im.load_png_from_buffer(Marshalls.base64_to_raw(all()[n].map))
		im.convert(Image.FORMAT_R8)
		maps[n] = im
	return maps[n]
## Which pictures go with a kind. Squares are too small for a word or a heap of dots.
static func plain(k: String) -> bool: return k in ["words", "count"]
static func shelf(k: String, tiny := false) -> Array:
	var some := all().keys().filter(func(n): return not all()[n].grid and all()[n].get("small", false) == (tiny and not plain(k)))
	return some if plain(k) else some + all().keys().filter(func(n): return all()[n].grid)
static func paints_of(n: String) -> Array:
	var out: Array = []
	for q in all()[n].pieces: if not q[0] in out: out.append(q[0])
	return out
static func stored(n: String, k: String) -> Dictionary: return Save.cfg.get_value("color", n + "/" + k, {})
static func finished(n: String, k := "") -> bool:
	var had: Array = Save.cfg.get_value("color", "won", {}).get(n, [])
	return not had.is_empty() if k == "" else k in had
static func drawn_at(n: String, k: String) -> String: return Save.folder() + "color/%s_%s.png" % [n, k]
## What the crayon left on a picture, if anything.
static func drawn(n: String, k: String) -> Image:
	var at := drawn_at(n, k)
	if not FileAccess.file_exists(at): return null
	var im := Image.load_from_file(ProjectSettings.globalize_path(at))
	if im == null or im.get_size() != map_of(n).get_size(): return null
	im.convert(Image.FORMAT_RGBA8)
	return im
static func dress(n: String, paint: Dictionary, small: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("pieces", ImageTexture.create_from_image(map_of(n)))
	m.set_shader_parameter("grain", GRAIN)
	if small: m.set_shader_parameter("paints", ImageTexture.create_from_image(sheet_of(paint)))
	return m
static func sheet_of(paint: Dictionary) -> Image:
	var im := Image.create_empty(256, 2, false, Image.FORMAT_RGBA8)
	for p in paint: im.set_pixel(int(p), 0, Color(PAINT[paint[p]]))
	return im

func _ready() -> void:
	rng.randomize()
	easel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	easel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	easel.mouse_filter = Control.MOUSE_FILTER_STOP
	easel.gui_input.connect(touch)
	easel.add_child(over)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(paint_over)
	add_child(easel)
	add_child(scratch)
	var loop: AudioStreamWAV = load("res://sfx/crayon.wav").duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	scratch.stream = loop
	scratch.volume_db = -60
	small = Save.cfg.get_value("color", "small", false)
	crayon = Save.cfg.get_value("color", "crayon", false)
	kind = Save.cfg.get_value("color", "kind", "num")
	Sound.tune("meadow")
	resized.connect(build)
	build()
	Sound.say(["co_hi"])

func rules() -> Array:
	for q in KINDS: if q[0] == kind: return q
	return KINDS[0]
func room() -> Rect2:
	# The picture as big as it goes, with the paints on its right
	var wide := size.x - 128 - 250
	var tall := size.y - 28
	var w := minf(wide, tall * 4.0 / 3.0)
	return Rect2(Vector2(124, (size.y - w * 0.75) / 2), Vector2(w, w * 0.75))

func build() -> void:
	for c in get_children(): if c != easel and c != scratch: c.queue_free()
	buttons.clear()
	hands.clear()
	easel.visible = state != "list"
	add_child(Btn.make(Rect2(20, 16, 88, 88), "back", "", Color("2a7f7a"), leave))
	match state:
		"list": build_list()
		_: build_paint()
	queue_redraw()
	over.queue_redraw()

# ---------------------------------------------------------------- choosing
func build_list() -> void:
	add_child(Reader.button(Rect2(120, 16, 88, 88)))
	var n := KINDS.size()
	var cols := n if size.x > 1500 else n / 2
	var h := 88.0 if cols == n else 60.0
	var w := (size.x - 232 - 20) / cols - 8
	for i in n:
		var q: Array = KINDS[i]
		var b := Btn.make(Rect2(228 + (i % cols) * (w + 8), 16 + (i / cols) * (h + 8), w, h), "", "", Color(q[2]), pick_kind.bind(q[0]))
		b.picked = kind == q[0]
		b.set_meta("read", q[1])
		b.draw_more = func(on: Btn, c: Vector2):
			if h > 80:
				token(on, q[0], c - Vector2(0, 14), 25)
				Art.text(on, q[1], c + Vector2(0, 24), fit(q[1], w - 18, 25), Art.CREAM)
			else:
				token(on, q[0], Vector2(44, c.y), 21)
				Art.text(on, q[1], Vector2(44 + w / 2, c.y), fit(q[1], w - 104, 26), Art.CREAM)
		add_child(b)
	# How big the pieces are, and how the color goes on
	var row := 114.0 if h > 80 else 156.0
	var opts := [["Big pieces", not small, set_small.bind(false)], ["Small pieces", small, set_small.bind(true)], ["Fill", not crayon, set_crayon.bind(false)], ["Crayon", crayon, set_crayon.bind(true)]]
	if plain(kind): opts = opts.slice(2)
	var ow := minf(236, (size.x - 60) / opts.size() - 14)
	var ox := size.x / 2 - (ow * opts.size() + 8 * (opts.size() - 2) + 30) / 2
	for i in opts.size():
		if opts[i][0] == "Fill" and i > 0: ox += 22
		var b := Btn.make(Rect2(ox, row, ow, 54), "", "", Color("2a7f7a") if opts[i][1] else Color("b9b0a0"), opts[i][2])
		b.picked = opts[i][1]
		b.set_meta("read", opts[i][0])
		b.draw_more = func(on: Btn, c: Vector2):
			var ink := Art.CREAM if opts[i][1] else Art.INK
			sign_of(on, opts[i][0], Vector2(34, c.y))
			Art.text(on, opts[i][0], Vector2(28 + ow / 2, c.y), fit(opts[i][0], ow - 84, 26), ink)
		add_child(b)
		buttons[opts[i][0]] = b
		ox += ow + 8
	var top := row + 66
	var across := 5 if size.x / size.y > 1.65 else 4
	var down := 2
	var list := shelf(kind, small)
	var per := across * down
	var parts := ceili(list.size() / float(per))
	side = clampi(side, 0, parts - 1)
	var cw := minf((size.x - 230) / across - 14, (size.y - top - 12) / down * 1.13)
	var ch := (size.y - top - 12) / down - 12
	ch = minf(ch, (cw - 20) * 0.75 + 70)
	var x0 := size.x / 2 - (cw + 14) * across / 2 + 7
	for i in per:
		var at := side * per + i
		if at >= list.size(): break
		card(list[at], Rect2(x0 + (i % across) * (cw + 14), top + (i / across) * (ch + 12), cw, ch))
	if side > 0: add_child(Btn.make(Rect2(18, top + (size.y - top) / 2 - 60, 80, 116), "back", "", Color("e07a2f"), turn.bind(-1)))
	if side < parts - 1: add_child(Btn.make(Rect2(size.x - 98, top + (size.y - top) / 2 - 60, 80, 116), "next", "", Color("e07a2f"), turn.bind(1)))
func sign_of(on: CanvasItem, what: String, c: Vector2) -> void:
	match what:
		"Big pieces": on.draw_rect(Rect2(c - Vector2(14, 14), Vector2(28, 28)), Color("e9b23b"))
		"Small pieces": for i in 9: on.draw_rect(Rect2(c + Vector2(i % 3 * 10 - 14, i / 3 * 10 - 14), Vector2(8, 8)), Color(["e9b23b", "e07a2f", "6aa5c9"][(i + i / 3) % 3]))
		"Fill": on.draw_colored_polygon(Art.snipped(c, 16, 12), Color("e07a2f"))
		"Crayon": wax(on, c + Vector2(-13, 13), Color("c4472d"), 0.42)
## A crayon with its tip at a point.
func wax(on: CanvasItem, tip: Vector2, c: Color, k: float) -> void:
	var a := Vector2(1, -1).normalized()
	var b := Vector2(-a.y, a.x)
	var P := func(l: float, w: float) -> Vector2: return tip + (a * l + b * w) * k
	on.draw_colored_polygon(PackedVector2Array([P.call(6, 3), P.call(30, 15), P.call(110, 15), P.call(110, -15), P.call(30, -15), P.call(6, -3)]), Color("2a2622"))
	on.draw_colored_polygon(PackedVector2Array([P.call(9, 1), P.call(31, 11), P.call(106, 11), P.call(106, -11), P.call(31, -11), P.call(9, -1)]), c)
	for l in [40, 92]: on.draw_colored_polygon(PackedVector2Array([P.call(l, 11), P.call(l + 7, 11), P.call(l + 7, -11), P.call(l, -11)]), Color("2a2622"))
func set_small(v: bool) -> void:
	small = v
	side = 0
	Save.cfg.set_value("color", "small", v)
	Sound.say(["co_small" if v else "co_big"])
	build()
func set_crayon(v: bool) -> void:
	crayon = v
	Save.cfg.set_value("color", "crayon", v)
	Sound.say(["co_crayon" if v else "co_fill"])
	build()
func fit(s: String, w: float, px: int) -> int:
	while px > 14 and Art.read.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w: px -= 1
	return px
## A little sign for each kind.
func token(on: CanvasItem, k: String, c: Vector2, px: int) -> void:
	match k:
		"num": Art.text(on, "1 2 3", c, px + 6, Art.CREAM)
		"count": for i in 5: on.draw_circle(c + Vector2((i - 2) * px * 0.62, (-0.25 if i % 2 else 0.25) * px), px * 0.24, Art.CREAM)
		"add": Art.text(on, "2+3", c, px + 6, Art.CREAM)
		"sub": Art.text(on, "5-2", c, px + 6, Art.CREAM)
		"tens": Art.text(on, "10+4", c, px + 4, Art.CREAM)
		"abc": Art.text(on, "A a", c, px + 8, Art.CREAM)
		"words": Art.text(on, "red", c, px + 6, Color("f6b3a4"))
		"free": for i in 4: on.draw_circle(c + Vector2((i - 1.5) * px * 0.95, 0), px * 0.42, Color(PAINT[["red", "yellow", "green", "blue"][i]]))
func card(n: String, r: Rect2) -> void:
	var p: Dictionary = all()[n]
	var secret: bool = p.grid and not finished(n)
	var words: String = "Mystery" if secret else p.title
	var b := Btn.make(r, "", "", Color("fbf3e0"), open_page.bind(n))
	b.set_meta("read", words)
	var had: Dictionary = stored(n, kind).get("done", {})
	var full: bool = finished(n, kind)
	b.draw_more = func(on: Btn, c: Vector2):
		Art.text(on, words, Vector2(c.x, r.size.y - 27 + (c.y - (r.size.y - 7) / 2)), fit(words, r.size.x - 70, 29), Art.INK)
		if full: Art.star(on, Vector2(r.size.x - 28, r.size.y - 30), 17)
	add_child(b)
	var win := TextureRect.new()
	var h := minf(r.size.y - 58, (r.size.x - 20) * 0.75)
	win.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	win.size = Vector2(h / 0.75, h)
	win.position = Vector2((r.size.x - win.size.x) / 2, 9)
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.texture = load("res://art/color/%s_small.png" % n)
	win.material = dress(n, had, true)
	var wax_on := drawn(n, kind)
	if wax_on: win.material.set_shader_parameter("scribble", ImageTexture.create_from_image(wax_on))
	b.add_child(win)
	if secret and had.is_empty():
		var q := Control.new()
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.draw.connect(func(): Art.text(q, "?", win.size / 2, 110, Color("c4472d")))
		win.add_child(q)
	buttons[n] = b
func pick_kind(k: String) -> void:
	kind = k
	Save.cfg.set_value("color", "kind", k)
	Sound.say(["co_" + k])
	build()
func turn(d: int) -> void:
	side += d
	build()

# ---------------------------------------------------------------- one picture
func open_page(n: String) -> void:
	id = n
	page = all()[n]
	var had := stored(n, kind)
	done = {}
	slips = int(had.get("slips", 0))
	rng.seed = int(had.get("seed", randi() % 100000))
	if had.is_empty(): rng.seed = randi() % 100000
	if kind != "free" and finished(n, kind) and int(had.get("done", {}).size()) >= page.pieces.size(): 
		# Paint it again from the start
		rng.seed = randi() % 100000
		had = {}
		DirAccess.remove_absolute(drawn_at(n, kind))
	else: for p in had.get("done", {}): done[int(p)] = had.done[p]
	var from := rng.seed
	set_up()
	set_meta("seed", from)
	state = "paint"
	wake = 0.0
	won = 0
	runs.clear()
	bits.clear()
	easel.texture = load("res://art/color/%s.png" % n)
	look = dress(n, {}, false)
	easel.material = look
	sheet = sheet_of(done)
	start_wax(had)
	paints = ImageTexture.create_from_image(sheet)
	look.set_shader_parameter("paints", paints)
	pick = ""
	for p in order:
		if left(p) > 0:
			pick = p
			break
	shine()
	build()
	Sound.say((["co_" + kind] + (["co_crayon"] if crayon else [])) if done.is_empty() else ["co_more"])

## Gives every paint its key and every piece its riddle. The same seed gives the same picture again.
func set_up() -> void:
	order = paints_of(id)
	key.clear()
	say.clear()
	if kind == "free":
		order = PAINT.keys().slice(0, ALL_POTS)
		for q in page.pieces: say.append({text = "", dots = 0})
		return
	var n := order.size()
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var was = order[i]
		order[i] = order[j]
		order[j] = was
	var pool: Array = []
	match kind:
		"num", "count", "sub": pool = range(1, n + 1)
		"add":
			pool = range(2, 11 if n <= 9 else 21)
			while pool.size() > n: pool.remove_at(rng.randi_range(0, pool.size() - 1))
		"tens":
			while pool.size() < n:
				var v := rng.randi_range(1, 9) * 10 + rng.randi_range(1, 9)
				# Not 34 next to 43 on every page, but often enough to look twice
				if not v in pool: pool.append(v)
			pool.sort()
		"abc":
			pool = Array(LETTERS.split(""))
			while pool.size() > n: pool.remove_at(rng.randi_range(0, pool.size() - 1))
		"words": pool = order.duplicate()
	for i in n: key[order[i]] = pool[i]
	for q in page.pieces: say.append(riddle(key[q[0]], q))
func riddle(k, q: Array) -> Dictionary:
	# A small piece gets the plain number, so that nobody has to read tiny sums
	var tiny: bool = q[3] < (27 if page.get("small", false) else 21)
	match kind:
		"count": return {text = str(k) if tiny else "", dots = 0 if tiny else k}
		"add":
			var a: int = k - rng.randi_range(1, mini(10, k - 1))
			return {text = str(k) if tiny else "%d+%d" % [a, k - a], a = a, b = k - a, dots = 0}
		"sub":
			var b := rng.randi_range(1, 10 - k if order.size() <= 9 else mini(10, 20 - k))
			return {text = str(k) if tiny else "%d-%d" % [k + b, b], a = k + b, b = b, dots = 0}
		"tens": return {text = str(k) if tiny else "%d+%d" % [k / 10 * 10, k % 10], dots = 0}
		"abc": return {text = str(k).to_lower(), dots = 0}
		"words": return {text = str(k), dots = 0}
	return {text = str(k), dots = 0}
func left(p: String) -> int:
	if kind == "free": return 1
	var n := 0
	for i in page.pieces.size(): if page.pieces[i][0] == p and not done.has(i + 1): n += 1
	return n

func build_paint() -> void:
	var r := room()
	easel.position = r.position
	easel.size = r.size
	easel.pivot_offset = r.size / 2
	over.size = r.size
	if state == "done":
		var x := r.end.x + 24
		var w := size.x - x - 20
		var h := minf(130, (size.y - 60) / 4)
		big(Rect2(x, size.y / 2 - h - 70, w, h), "next", "More pictures", Color("4e7f4b"), to_list)
		big(Rect2(x, size.y / 2 - 58, w, h), "again", "Again", Color("2f5d8a"), again)
		return
	add_child(Reader.button(Rect2(20, 116, 88, 88)))
	if kind != "free": add_child(Btn.make(Rect2(20, 216, 88, 88), "hint", "", Color("e07a2f"), hint))
	else:
		# Without rules it is finished whenever they say so
		var ok := Btn.make(Rect2(20, 216, 88, 88), "star", "", Color("4e7f4b"), func(): if not done.is_empty() or waxed: finish())
		ok.set_meta("read", "All done")
		add_child(ok)
	add_child(Btn.make(Rect2(20, size.y - 104, 88, 88), "trash", "", Color("7a3e5d"), wash_out))
	var x := r.end.x + 18
	var room_w := size.x - x - 14
	var cols := 3 if room_w > 420 else 2
	var rows := ceili(order.size() / float(cols))
	var w := minf(190, room_w / cols - 10)
	var h := minf(128, (size.y - 28) / rows - 10)
	var y0 := (size.y - rows * (h + 10)) / 2 + 5
	for i in order.size():
		var p: String = order[i]
		var b := Btn.make(Rect2(x + (room_w - cols * (w + 10)) / 2 + 5 + (i % cols) * (w + 10), y0 + (i / cols) * (h + 10), w, h), "", "", Color(PAINT[p]) if p != "white" else Color("fffdf6"), take.bind(p))
		b.picked = pick == p
		b.set_meta("read", p.capitalize())
		b.draw_more = func(on: Btn, c: Vector2): pot(on, c, p)
		add_child(b)
		buttons[p] = b
func big(r: Rect2, icon: String, words: String, c: Color, act: Callable) -> void:
	var b := Btn.make(r, icon, words, c, act)
	while b.size_px > 18 and Art.read.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, b.size_px).x > r.size.x - 40: b.size_px -= 1
	add_child(b)
	buttons[words] = b
## One pot of paint: its key on a scrap of paper, or a star when nothing wants it any more.
func pot(on: Btn, c: Vector2, p: String) -> void:
	if pick == p:
		# The brush stands in the paint that is in the hand
		var at := Vector2(on.size.x - 22, 20)
		on.draw_circle(at, 21, Art.INK)
		on.glyph_named("brush", at, 12)
	if kind == "free": return
	var n := left(p)
	if n == 0:
		on.draw_colored_polygon(Art.snipped(c, on.size.y * 0.36, 16), Color("fbf3e0"))
		Art.star(on, c, on.size.y * 0.25)
		return
	if kind == "words":
		if nudge == p and nudge_t > 0: Art.halo(on, c, on.size.y * 0.34)
		return
	var s := on.size.y * 0.62
	var beat := 1.0 + (0.12 * sin(t * 9) if nudge == p and nudge_t > 0 else 0.0)
	Art.panel(on, Rect2(c - Vector2(s * 0.62, s * 0.5) * beat, Vector2(s * 1.24, s) * beat), Color("fbf3e0"))
	Art.text(on, str(key[p]), c, int(s * 0.74 * beat), Art.INK)
func take(p: String) -> void:
	pick = p
	idle = 0
	show_t = 0
	nudge_t = 0
	shine()
	for q in order:
		buttons[q].picked = q == p
		buttons[q].queue_redraw()
	Sound.say(names(p))
## How a paint is called: by its number, its letter or its color.
func names(p: String) -> Array:
	match kind:
		"abc": return ["lt_" + str(key[p]).to_lower()]
		"words", "free": return ["ui_" + p]
	return ["n_%d" % key[p]]

# ---------------------------------------------------------------- painting
func touch(e: InputEvent) -> void:
	if state != "paint": return
	if e is InputEventScreenTouch:
		if e.pressed: stroke(e.index, e.position, true)
		else: lift(e.index)
	elif e is InputEventScreenDrag: stroke(e.index, e.position, false)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: stroke(-1, e.position, true)
		else: lift(-1)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and hands.has(-1): stroke(-1, e.position, false)
func lift(i: int) -> void:
	hands.erase(i)
	held.erase(i)
	over.queue_redraw()
	if not crayon or fresh_done: keep()
	fresh_done = false
func piece_at(at: Vector2) -> int:
	var im := map_of(id)
	var p := at / easel.size * Vector2(im.get_size())
	if p.x < 0 or p.y < 0 or p.x >= im.get_width() or p.y >= im.get_height(): return 0
	return int(round(im.get_pixelv(Vector2i(p)).r * 255.0))
func wants(i: int) -> bool:
	if i < 1 or pick == "": return false
	if kind == "free": return done.get(i, "") != pick
	return not done.has(i) and page.pieces[i - 1][0] == pick
func stroke(who: int, at: Vector2, first: bool) -> void:
	if not first and not hands.has(who): return
	var from: Vector2 = at if first else hands[who]
	hands[who] = at
	idle = 0
	if crayon:
		scribble(who, from, at, first)
		return
	if first:
		var i := piece_at(at)
		if not wants(i):
			# A finger is wide. Take the piece right beside it if that is the one that fits.
			for a in 12:
				var near := piece_at(at + Vector2.RIGHT.rotated(a * TAU / 12) * 22)
				if wants(near):
					i = near
					break
		if wants(i): fill(i, at)
		elif i > 0 and not done.has(i) and kind != "free": help(i)
		elif i > 0 and kind != "free": Sound.play("tap")
		return
	# A finger that slides paints whatever fits along the way
	var n := maxi(1, int(from.distance_to(at) / 9.0))
	for q in range(1, n + 1):
		if state != "paint": return
		var p := from.lerp(at, q / float(n))
		var i := piece_at(p)
		if wants(i) and (kind != "free" or first): fill(i, p)
func fill(i: int, at: Vector2) -> void:
	var more := not done.has(i)
	done[i] = pick
	fresh_done = true
	sheet.set_pixel(i, 0, Color(PAINT[pick]))
	runs.append([i, at / easel.size, 0.02])
	if runs.size() > 8: runs.pop_front()
	shine()
	Sound.play("pop", 0.9 + 0.05 * (done.size() % 9))
	for k in 5: bits.append([easel.position + at, Vector2(rng.randf_range(-190, 190), rng.randf_range(-260, -40)), pick, 0.0])
	if bits.size() > 90: bits = bits.slice(bits.size() - 90)
	if kind == "free":
		if more and done.size() >= page.pieces.size(): finish()
		return
	var q: Dictionary = say[i - 1]
	if kind in ["add", "sub"] and q.text != str(key[pick]) and Sound.quiet(): Sound.say(["eq_%d_%s%d" % [q.a, "p" if kind == "add" else "m", q.b]])
	if buttons.has(pick): buttons[pick].queue_redraw()
	if left(pick) == 0:
		if done.size() >= page.pieces.size(): finish()
		else:
			Sound.play("sparkle")
			Sound.say(["co_next"])
			nudge = ""
	over.queue_redraw()
## The wrong paint: read the piece out loud and point at the right one.
func help(i: int) -> void:
	slips += 1
	var p: String = page.pieces[i - 1][0]
	nudge = p
	nudge_t = 2.6
	Sound.play("bump")
	var q: Dictionary = say[i - 1]
	if kind in ["add", "sub"] and q.text != str(key[p]): Sound.say(["eq_%d_%s%d" % [q.a, "p" if kind == "add" else "m", q.b]])
	else: Sound.say(["co_that"] + names(p))
	buttons[p].queue_redraw()
func hint() -> void:
	idle = 0
	if pick == "" or left(pick) == 0:
		for p in order:
			if left(p) > 0:
				take(p)
				break
	show_t = 4.0
	shine()
	Sound.say(["co_look"])
## Tells the picture what to show.
func shine() -> void:
	for i in page.pieces.size(): sheet.set_pixel(i + 1, 1, Color.WHITE if show_t > 0 and wants(i + 1) else Color.BLACK)
	paints.update(sheet)
	look.set_shader_parameter("glow", Color(PAINT[pick] if pick != "" and pick != "white" else "e9b23b", 1.0))
	over.queue_redraw()
func keep() -> void:
	if id == "" or state != "paint" or (done.is_empty() and not waxed): return
	if wax_new:
		wax_new = false
		DirAccess.make_dir_recursive_absolute(Save.folder() + "color")
		canvas.save_png(drawn_at(id, kind))
	var list := {}
	for p in done: list[str(p)] = done[p]
	Save.cfg.set_value("color", id + "/" + kind, {seed = get_meta("seed", 0), done = list, slips = slips})
	Save.write()
func finish() -> void:
	keep()
	var fresh := not finished(id, kind)
	var had: Dictionary = Save.cfg.get_value("color", "won", {}).duplicate(true)
	if fresh: had[id] = had.get(id, []) + [kind]
	Save.cfg.set_value("color", "won", had)
	won = 3 if fresh else 1
	Save.earn(won)
	if not rules()[3].is_empty() and slips <= 3: Save.note_std(rules()[3], true)
	Save.write()
	state = "done"
	hands.clear()
	show_t = 0
	shine()
	Sound.play("win")
	Sound.say(["co_done", "ui_" + Reader.slug(page.title)])
	build.call_deferred()
func again() -> void:
	Save.cfg.set_value("color", id + "/" + kind, null)
	DirAccess.remove_absolute(drawn_at(id, kind))
	open_page(id)
## The picture starts over. It asks first.
var sure := 0.0
func wash_out() -> void:
	if done.is_empty() and not waxed: return
	if sure > 0:
		sure = 0
		again()
		return
	sure = 4.0
	Sound.say(["co_wash"])
	queue_redraw()
func to_list() -> void:
	keep()
	state = "list"
	bits.clear()
	id = ""
	Sound.hush()
	build()
func step_back() -> bool:
	if state == "list": return false
	to_list.call_deferred()
	return true
func leave() -> void: if not step_back(): main.open("menu")
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready(): keep()
func _exit_tree() -> void:
	keep()
	wait_masks()

# ---------------------------------------------------------------- the crayon
var scratch := AudioStreamPlayer.new()
var canvas: Image                      # everything the crayon drew, as big as the map
var canvas_tex: ImageTexture
var canvas_new := false                # it has to go to the screen
var wax_new := false                   # it has to be saved
var waxed := false
var fresh_done := false
var masks := {}                        # piece: {at, img}, the shape of each piece
var dots := {}                         # piece: places that have no wax yet
var many := {}                         # piece: how many places there were
var job := -1
var held := {}                         # finger: piece. The crayon stays in the piece where it started.
var tips := {}
var rubbed := 0.0

func start_wax(had: Dictionary) -> void:
	wait_masks()
	masks = {}
	dots = {}
	many = {}
	held.clear()
	var old := drawn(id, kind) if not had.is_empty() or kind == "free" else null
	waxed = old != null
	canvas = old if old else Image.create_empty(map_of(id).get_width(), map_of(id).get_height(), false, Image.FORMAT_RGBA8)
	canvas_tex = ImageTexture.create_from_image(canvas)
	look.set_shader_parameter("scribble", canvas_tex)
	canvas_new = false
	wax_new = false
	if crayon: job = WorkerThreadPool.add_task(cut_masks.bind(map_of(id).get_data(), map_of(id).get_width(), map_of(id).get_height(), page.pieces.size()))
func wait_masks() -> void:
	if job < 0: return
	WorkerThreadPool.wait_for_task_completion(job)
	job = -1
## Cuts out the shape of every piece. This runs beside the game, because it goes over every point of the picture.
func cut_masks(b: PackedByteArray, w: int, h: int, n: int) -> void:
	var x0 := PackedInt32Array(); var y0 := PackedInt32Array(); var x1 := PackedInt32Array(); var y1 := PackedInt32Array(); var area := PackedInt32Array()
	x0.resize(n + 1)
	x0.fill(9999); y0.resize(n + 1); y0.fill(9999); x1.resize(n + 1); x1.fill(-1); y1.resize(n + 1); y1.fill(-1); area.resize(n + 1)
	var i := 0
	for y in h:
		var x := 0
		while x < w:
			var p := b[i + x]
			var from := x
			while x < w and b[i + x] == p: x += 1
			area[p] += x - from
			if from < x0[p]: x0[p] = from
			if x - 1 > x1[p]: x1[p] = x - 1
			if y < y0[p]: y0[p] = y
			if y > y1[p]: y1[p] = y
		i += w
	var bytes: Array = []
	var step := PackedInt32Array()
	step.resize(n + 1)
	var found := {}
	for p in n + 1:
		var a := PackedByteArray()
		if x1[p] >= 0: a.resize((x1[p] - x0[p] + 1) * (y1[p] - y0[p] + 1) * 2)
		bytes.append(a)
		step[p] = maxi(4, int(sqrt(area[p] / 200.0)))
		found[p] = PackedVector2Array()
	i = 0
	for y in h:
		var x := 0
		while x < w:
			var p := b[i + x]
			var a: PackedByteArray = bytes[p]
			var at := ((y - y0[p]) * (x1[p] - x0[p] + 1) + x - x0[p]) * 2 + 1
			var st := step[p]
			var spots: PackedVector2Array = found[p]
			var on := y % st == st / 2
			while x < w and b[i + x] == p:
				a[at] = 255
				at += 2
				if on and x % st == st / 2: spots.append(Vector2(x, y))
				x += 1
			bytes[p] = a
			found[p] = spots
		i += w
	var out := {}
	for p in range(1, n + 1):
		if x1[p] < 0: continue
		out[p] = {at = Vector2i(x0[p], y0[p]), img = Image.create_from_data(x1[p] - x0[p] + 1, y1[p] - y0[p] + 1, false, Image.FORMAT_LA8, bytes[p])}
	masks = out
	dots = found
## The end of the crayon: round, with a rough edge.
func tip_of(p: String, r: int) -> Image:
	var name_of := "%s%d%d" % [p, r, randi() % 3]
	if tips.has(name_of): return tips[name_of]
	var im := Image.create_empty(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_RGBA8)
	var c := Color(PAINT[p])
	for y in r * 2 + 1:
		for x in r * 2 + 1:
			var d := Vector2(x - r, y - r).length() / r
			var a := clampf((1.02 - d) * 5.0, 0, 1) * randf_range(0.45, 1.0)
			if a > 0: im.set_pixel(x, y, Color(c, a))
	tips[name_of] = im
	return im
func wax_size(i: int) -> int: return int(clampf(sqrt(page.pieces[i - 1][4] * 0.49) * 0.12, 13, 42))
func scribble(who: int, from: Vector2, at: Vector2, first: bool) -> void:
	wait_masks()
	var scale_to := Vector2(canvas.get_size()) / easel.size
	if first:
		var i := piece_at(at)
		if not may_wax(i):
			for a in 12:
				var near := piece_at(at + Vector2.RIGHT.rotated(a * TAU / 12) * 20)
				if may_wax(near):
					i = near
					break
		if may_wax(i): held[who] = i
		else:
			if i > 0 and not done.has(i): help(i)
			return
	if not held.has(who): return
	var i: int = held[who]
	if not may_wax(i):
		# That one is full. The same crayon may go on in the next piece that wants it.
		var next := piece_at(at)
		if next == i or not may_wax(next): return
		i = next
		held[who] = i
	var r := wax_size(i)
	var n := maxi(1, int((at - from).length() * scale_to.x / (r * 0.45)))
	for q in range(1, n + 1):
		dab(i, from.lerp(at, q / float(n)) * scale_to, r)
		if state != "paint" or not may_wax(i): break
	rubbed = 0.12
	over.queue_redraw()
	if many.get(i, 0) > 0 and dots[i].size() <= many[i] * 0.12 and not (kind == "free" and done.has(i)):
		if kind == "free":
			var more := not done.has(i)
			done[i] = pick
			Sound.play("pop", 1.1)
			if more and done.size() >= page.pieces.size():
				keep()
				finish()
		else:
			waxed = true
			fill(i, at)
func may_wax(i: int) -> bool:
	if i < 1 or pick == "": return false
	return kind == "free" or wants(i)
## One dab of wax, cut off at the edge of the piece.
func dab(i: int, p: Vector2, r: int) -> void:
	var tip := tip_of(pick, r)
	var corner := Vector2i(p) - Vector2i(r, r)
	var m: Dictionary = masks[i]
	var shape: Image = Image.create_empty(r * 2 + 1, r * 2 + 1, false, Image.FORMAT_LA8)
	shape.blit_rect(m.img, Rect2i(corner - m.at, Vector2i(r * 2 + 1, r * 2 + 1)).intersection(Rect2i(Vector2i.ZERO, m.img.get_size())), (m.at - corner).maxi(0))
	canvas.blend_rect_mask(tip, shape, Rect2i(Vector2i.ZERO, tip.get_size()), corner)
	canvas_new = true
	wax_new = true
	waxed = true
	if not many.has(i): many[i] = dots[i].size()
	var left_over := PackedVector2Array()
	var far := r * r * 0.9
	for d in dots[i]: if d.distance_squared_to(p) > far: left_over.append(d)
	dots[i] = left_over

# ---------------------------------------------------------------- every moment
func _process(d: float) -> void:
	t += d
	for b in bits:
		b[3] += d
		b[1].y += 900 * d
		b[0] += b[1] * d
	if not bits.is_empty():
		bits = bits.filter(func(b): return b[3] < 0.9)
		queue_redraw()
	rubbed = maxf(0.0, rubbed - d)
	if rubbed > 0 and not scratch.playing: scratch.play()
	scratch.volume_db = move_toward(scratch.volume_db, -13.0 if rubbed > 0 else -60.0, d * (400.0 if rubbed > 0 else 220.0))
	if scratch.volume_db <= -59 and scratch.playing: scratch.stop()
	if state == "list": return
	if canvas_new:
		canvas_new = false
		canvas_tex.update(canvas)
	if not runs.is_empty():
		for r in runs: r[2] += d * (0.5 + r[2] * 3.4)
		runs = runs.filter(func(r): return r[2] < 1.7)
		var out: Array[Vector4] = []
		for i in 8: out.append(Vector4(runs[i][0], runs[i][1].x, runs[i][1].y, runs[i][2]) if i < runs.size() else Vector4.ZERO)
		look.set_shader_parameter("splash", PackedVector4Array(out))
	if show_t > 0:
		show_t -= d
		if show_t <= 0: shine()
	if nudge_t > 0:
		nudge_t -= d
		if buttons.has(nudge): buttons[nudge].queue_redraw()
	if sure > 0:
		sure -= d
		queue_redraw()
	if state == "paint" and hands.is_empty():
		idle += d
		if idle > 14 and kind != "free" and show_t <= 0:
			idle = 0
			hint()
	if state == "done":
		wake = minf(1.0, wake + d * 0.8)
		look.set_shader_parameter("alive", 0.0 if Art.calm() else wake)
		look.set_shader_parameter("when", t)
		easel.scale = Vector2.ONE * (1.0 + (0.0 if Art.calm() else 0.05 * sin(minf(1.0, wake * 1.6) * PI)))
		if wake < 1.0 and int(t * 20) % 3 == 0: bits.append([Vector2(rng.randf_range(easel.position.x, easel.get_rect().end.x), 20), Vector2(rng.randf_range(-60, 60), 60), PAINT.keys()[rng.randi() % 8], -0.6])
		queue_redraw()
	else: easel.scale = Vector2.ONE

func paint_over() -> void:
	if state != "paint": return
	if crayon and pick != "": for w in held: if hands.has(w): wax(over, hands[w], Color(PAINT[pick]), 1.0)
	if kind == "free": return
	var k := over.size.x / WORLD.x
	for i in page.pieces.size():
		if done.has(i + 1): continue
		var q: Array = page.pieces[i]
		tell(over, say[i], Vector2(q[1], q[2]) * k, q[3] * k * (0.86 if page.grid else 1.0), q[5] == 1)
## What a piece wants, as big as fits in it.
func tell(on: CanvasItem, w: Dictionary, at: Vector2, r: float, tag: bool) -> void:
	if w.dots > 0:
		var g := clampf(r * 0.42, 11, 21)
		for q in spots(w.dots): on.draw_circle(at + q * g, g * 0.36, Art.INK)
		return
	var f := Art.font
	var px := int(clampf(r * 1.15, 20, 46))
	while px > 20 and f.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r * 1.85: px -= 1
	var wide := f.get_string_size(w.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if tag or wide > r * 1.95 or px * 0.8 > r * 1.9: Art.panel(on, Rect2(at - Vector2(wide / 2 + 9, px * 0.62), Vector2(wide + 18, px * 1.24)), Color("fbf3e0"))
	Art.text(on, w.text, at, px, Art.INK)
## Dots the way they are on a ten frame: rows of five.
static func spots(n: int) -> Array:
	var out: Array = []
	var first := mini(n, 5)
	for i in n:
		var row := i / 5
		out.append(Vector2(i % 5 - (first - 1) / 2.0, 0.0 if n <= 5 else row - 0.5))
	return out

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("efe0c2"))
	if state != "list":
		var r := easel.get_rect()
		Art.panel(self, Rect2(easel.position - Vector2(12, 12), easel.size + Vector2(24, 24)), Color("8a5a3a"))
		if state == "done":
			var x := (r.end.x + 24 + size.x - 20) / 2
			for i in won: Art.star(self, Vector2(x + (i - (won - 1) / 2.0) * 62, size.y / 2 + 120), 27)
			Art.text(self, page.title, Vector2(x, 66), fit(page.title, size.x - r.end.x - 50, 44), Art.INK)
		if sure > 0:
			Art.panel(self, Rect2(120, size.y - 100, 330, 80), Color("fbf3e0"))
			Art.text(self, "Tap again to start over", Vector2(285, size.y - 62), 26, Art.INK)
	for b in bits: draw_circle(b[0], 7, Color(PAINT[b[2]]))
