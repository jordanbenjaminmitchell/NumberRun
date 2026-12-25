extends Control
## Paint any digit or the clock face. The runner wears it in every mode.
const COLORS := ["d23b2a", "ee8a2c", "f3c33c", "5c9a48", "2a8f88", "2c6db0", "6b4aa8", "d9588a", "8a5a3a", "fbf3e0", "9b948a", "2a2622"]
const STAMPS := ["star", "heart", "flower"]
const S := 512
var main
var who := "1"
var color := Color(COLORS[0])
var tool_name := "brush"
var radius := 26
var rainbow := false
var hue := 0.0
var undo: Array = []
var cache := {}
var blank := Image.create_empty(68, 68, false, Image.FORMAT_RGBA8)    # has to be just as big as the eraser
var pic := TextureRect.new()
var edge := TextureRect.new()
var shine := TextureRect.new()
var live: ImageTexture
var last := Vector2.INF
var painting := false
var canvas: Rect2
var btns := {}

func _ready() -> void:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform sampler2D mask; uniform vec4 base : source_color; void fragment(){vec4 p=texture(TEXTURE,UV); COLOR=vec4(mix(base.rgb,p.rgb,p.a),texture(mask,UV).a);}"
	pic.material = ShaderMaterial.new()
	pic.material.shader = sh
	for n in [pic, shine, edge]:
		n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(n)
	edge.draw.connect(func():
		if who != "clock": return
		for i in 12:
			var d := Vector2.from_angle(TAU * i / 12)
			var c := edge.size / 2
			edge.draw_line(c + d * c.x * 0.67, c + d * c.x * 0.78, Art.INK, 16 if i % 3 == 0 else 9, true))
	resized.connect(build)
	build()
	choose(who)

func build() -> void:
	for c in get_children(): if c is Btn: c.queue_free()
	btns.clear()
	var side := minf(size.y - 134, size.x - 640)
	canvas = Rect2(size.x / 2 - side / 2, 118 + (size.y - 118 - side) / 2, side, side)
	for n in [pic, shine, edge]:
		n.position = canvas.position
		n.size = canvas.size
	add_child(Btn.make(Rect2(48, 16, 88, 88), "home", "", Color("2a7f7a"), func(): main.open("menu")))
	var tw := 82.0
	var x0 := size.x / 2 - tw * 5.5 + 50
	for i in Art.NAMES.size():
		var n: String = Art.NAMES[i]
		var b := Btn.make(Rect2(x0 + i * tw, 16, tw - 8, 88), "", "", Color("fbf3e0"), choose.bind(n))
		b.draw_more = func(q: Btn, c: Vector2):
			if n == "clock": Art.clock(q, c, 29, 180)
			else: q.draw_texture_rect(Art.tex[n], Rect2(c - Vector2(31, 31), Vector2(62, 62)), false)
		add_child(b)
		btns["n" + n] = b
	var top := canvas.get_center().y - 280
	for i in 12:
		var c := Color(COLORS[i])
		var b := Btn.make(Rect2(48 + (i % 3) * 84, top + (i / 3) * 92, 76, 84), "", "", c, func():
			color = c
			rainbow = false
			if tool_name == "erase": tool_name = "brush"
			marks())
		add_child(b)
		btns["c%d" % i] = b
	var rb := Btn.make(Rect2(48, top + 4 * 92 + 6, 244, 84), "", "", Color.WHITE, func():
		rainbow = true
		if tool_name == "erase": tool_name = "brush"
		marks())
	rb.draw_more = func(q: Btn, c: Vector2):
		for k in 24: q.draw_rect(Rect2(14 + k * 9, c.y - 22, 9.5, 44), Color.from_hsv(k / 24.0, 0.75, 1))
	add_child(rb)
	btns.rainbow = rb
	var rx := size.x - 48 - 244
	for i in 3:
		var r: int = [12, 26, 50][i]
		var b := Btn.make(Rect2(rx + i * 84, top, 76, 84), "", "", Color("4a4e8a"), func():
			tool_name = "brush"
			radius = r
			marks())
		b.draw_more = func(q: Btn, c: Vector2): q.draw_circle(c, 7 + i * 8, Color.WHITE, true, -1, true)
		add_child(b)
		btns["b%d" % r] = b
		var st: String = STAMPS[i]
		var s := Btn.make(Rect2(rx + i * 84, top + 92, 76, 84), "", "", Color("b0476a"), func():
			tool_name = st
			marks())
		s.draw_more = func(q: Btn, c: Vector2): q.draw_colored_polygon(shape(st, c, 24), Color.WHITE)
		add_child(s)
		btns[st] = s
	add_child(Btn.make(Rect2(rx, top + 184, 118, 84), "fill", "", Color("e07a2f"), fill))
	var er := Btn.make(Rect2(rx + 126, top + 184, 118, 84), "", "", Color("e07a2f"), func():
		tool_name = "erase"
		marks())
	er.draw_more = func(q: Btn, c: Vector2):
		q.poly(c, 22, [[-1.4, .4], [-.2, -.8], [1.3, -.8], [.1, .4]], Color("ff9ec4"))
		q.poly(c, 22, [[-1.4, .4], [.1, .4], [.1, 1], [-1.4, 1]])
	add_child(er)
	btns.erase = er
	add_child(Btn.make(Rect2(rx, top + 276, 118, 84), "undo", "", Color("2a7f7a"), step_back))
	add_child(Btn.make(Rect2(rx + 126, top + 276, 118, 84), "trash", "", Color("c4472d"), func():
		push()
		Art.paint[who].fill(Color.TRANSPARENT)
		done()))
	var allb := Btn.make(Rect2(rx, top + 4 * 92 + 6, 244, 84), "", "", Color("4e7f4b"), all_of_them)
	allb.draw_more = func(q: Btn, c: Vector2):
		var im: Texture2D = Art.tex[who]
		for k in 3: q.draw_texture_rect(im, Rect2(c + Vector2(-98 + k * 66, -32), Vector2(64, 64)), false)
	add_child(allb)
	btns.all = allb
	marks()

func marks() -> void:
	for k in btns:
		var on := false
		if k.begins_with("n"): on = k == "n" + who
		elif k.begins_with("c"): on = not rainbow and Color(COLORS[int(k.substr(1))]) == color
		elif k == "rainbow": on = rainbow
		elif k.begins_with("b"): on = tool_name == "brush" and k == "b%d" % radius
		else: on = k == tool_name
		btns[k].picked = on
		btns[k].queue_redraw()

func choose(n: String) -> void:
	# A second finger can switch numbers in the middle of a stroke
	if painting:
		painting = false
		Art.keep(who)
	who = n
	undo.clear()
	live = ImageTexture.create_from_image(Art.paint[n])
	pic.texture = live
	pic.material.set_shader_parameter("mask", ImageTexture.create_from_image(Art.masks[n]))
	pic.material.set_shader_parameter("base", Color(Art.BASE[n]))
	edge.queue_redraw()
	shine.texture = ImageTexture.create_from_image(Art.gloss[n])
	edge.texture = ImageTexture.create_from_image(Art.edges[n])
	marks()

func push() -> void:
	undo.append(Art.paint[who].duplicate())
	if undo.size() > 12: undo.pop_front()

func step_back() -> void:
	if undo.is_empty(): return
	Art.paint[who].copy_from(undo.pop_back())
	done()

func done() -> void:
	live.update(Art.paint[who])
	Art.keep(who)
	for k in btns: btns[k].queue_redraw()

func fill() -> void:
	push()
	var im: Image = Art.paint[who]
	if rainbow:
		for y in S: im.fill_rect(Rect2i(0, y, S, 1), Color.from_hsv(float(y) / S, 0.72, 1))
	else: im.fill(color)
	done()

func all_of_them() -> void:
	for n in Art.NAMES:
		if n == who or n == "clock": continue
		Art.paint[n].copy_from(Art.paint[who])
		Art.keep(n)
	Sound.play("win")
	done()

static func shape(kind: String, c: Vector2, r: float) -> PackedVector2Array:
	if kind == "star": return Btn.star(c, r)
	var p := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48
		if kind == "heart":
			p.append(c + Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * r / 17)
		else:
			p.append(c + Vector2(cos(a), sin(a)) * r * (0.72 + 0.28 * cos(a * 5)))
	return p

func dab(kind: String, r: int, c: Color) -> Image:
	var key := "%s%d%s" % [kind, r, c.to_html()]
	if cache.has(key): return cache[key]
	var im := Image.create_empty(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	var pts := PackedVector2Array() if kind == "round" else shape(kind, Vector2(r, r), r - 1)
	for y in r * 2:
		for x in r * 2:
			var q := Vector2(x + 0.5, y + 0.5)
			var a := clampf(r - q.distance_to(Vector2(r, r)), 0, 1) if kind == "round" else float(Geometry2D.is_point_in_polygon(q, pts))
			if a > 0: im.set_pixel(x, y, Color(c, a))
	cache[key] = im
	return im

func ink() -> Color:
	if not rainbow: return color
	hue = fmod(hue + 1.0 / 36, 1)
	return Color.from_hsv(floorf(hue * 24) / 24, 0.75, 1)

func put(p: Vector2) -> void:
	var im: Image = Art.paint[who]
	if tool_name == "erase":
		var d := dab("round", 34, Color.WHITE)
		im.blit_rect_mask(blank, d, Rect2i(Vector2i.ZERO, d.get_size()), Vector2i(p) - d.get_size() / 2)
	else:
		var d := dab("round", radius, ink()) if tool_name == "brush" else dab(tool_name, 56, ink())
		im.blend_rect(d, Rect2i(Vector2i.ZERO, d.get_size()), Vector2i(p) - d.get_size() / 2)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and canvas.grow(20).has_point(e.position):
			painting = true
			push()
			last = (e.position - canvas.position) / canvas.size * S
			put(last)
			live.update(Art.paint[who])
			if tool_name in STAMPS: Sound.play("tap")
		elif not e.pressed and painting:
			painting = false
			done()
	elif e is InputEventMouseMotion and painting and not (tool_name in STAMPS):
		var p: Vector2 = (e.position - canvas.position) / canvas.size * S
		var r := 34 if tool_name == "erase" else radius
		var n := maxi(1, int(ceil(last.distance_to(p) / (r * 0.35))))
		for i in n: put(last.lerp(p, float(i + 1) / n))
		last = p
		live.update(Art.paint[who])

func _draw() -> void:
	draw_texture_rect(Art.pic("desk"), Rect2(Vector2.ZERO, size), false)
	Art.panel(self, canvas.grow(4), Color.WHITE, 36, 6)

func _exit_tree() -> void:
	if painting: Art.keep(who)
