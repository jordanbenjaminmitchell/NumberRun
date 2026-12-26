extends SceneTree
## Draws the papers and the board grids of Blocky Blaster once, so the phone does not have to. Run it after changing one of them, then import.
func _initialize() -> void:
	var to := "res://blocky/assets/art/baked/"
	DirAccess.make_dir_recursive_absolute(to)
	var all := {navy_paper = CraftTextures._make_navy_paper(), kraft_cardboard = CraftTextures._make_kraft_cardboard(), notebook_paper = CraftTextures._make_notebook_paper(), plain_kraft = _make_plain_kraft_texture()}
	for geo in BoardGeo.get_all(): all["grid_%d" % geo.id] = _make_pencil_grid_texture(geo)
	for n in all:
		var im: Image = all[n].get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_png(ProjectSettings.globalize_path(to + n + ".png"))
	print(all.size(), " papers")
	quit()

func _make_plain_kraft_texture() -> ImageTexture:
	var sz := 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var base := Color("#9e815e")
	for y in range(sz):
		for x in range(sz):
			var flute := sin(float(x) * 0.42) * 0.022
			var grain := (CraftTextures._hash(x, y, 31) - 0.5) * 0.048
			var speck := -0.058 if CraftTextures._hash(x, y, 71) > 0.985 else 0.0
			var v := flute + grain + speck
			img.set_pixel(x, y, Color(
				clampf(base.r + v, 0.0, 1.0),
				clampf(base.g + v * 0.90, 0.0, 1.0),
				clampf(base.b + v * 0.78, 0.0, 1.0),
				1.0
			))
	return ImageTexture.create_from_image(img)


func _make_pencil_grid_texture(geo: BoardGeo) -> ImageTexture:
	var tex_sz := 512
	var img := Image.create(tex_sz, tex_sz, false, Image.FORMAT_RGBA8)
	var base := Color("#9e815e")
	var s := geo.size
	var cell_px := float(tex_sz) / float(s)

	for y in range(tex_sz):
		for x in range(tex_sz):
			var flute := sin(float(x) * 0.42) * 0.022
			var grain := (CraftTextures._hash(x, y, 31) - 0.5) * 0.048
			var speck := -0.058 if CraftTextures._hash(x, y, 71) > 0.985 else 0.0
			var ao := 0.0
			if y < 24:
				ao -= (1.0 - float(y) / 24.0) * 0.13
			if x < 22:
				ao -= (1.0 - float(x) / 22.0) * 0.10
			var v := flute + grain + speck + ao
			img.set_pixel(x, y, Color(
				clampf(base.r + v, 0.0, 1.0),
				clampf(base.g + v * 0.90, 0.0, 1.0),
				clampf(base.b + v * 0.78, 0.0, 1.0),
				1.0
			))

	for gy in range(s):
		for gx in range(s):
			if geo.mask[gx + s * gy] == 0:
				var x0 := int(float(gx) * cell_px)
				var y0 := int(float(gy) * cell_px)
				var x1 := mini(tex_sz, int(float(gx + 1) * cell_px))
				var y1 := mini(tex_sz, int(float(gy + 1) * cell_px))
				for py in range(y0, y1):
					for px in range(x0, x1):
						var cur := img.get_pixel(px, py)
						img.set_pixel(px, py, cur.darkened(0.28))

	# Crisp hand-drawn graphite pencil grid lines aligned strictly on exact cell edges
	var pencil := Color("#3d2d1e")
	for g_i in range(s + 1):
		var pos_f := clampf(float(g_i) * cell_px, 1.0, float(tex_sz - 2))
		for py in range(1, tex_sz - 1):
			var wob := sin(float(py) * 0.045 + float(g_i) * 2.1) * 0.35
			var px := clampi(int(round(pos_f + wob)), 1, tex_sz - 2)
			var gx_l := mini(s - 1, maxi(0, g_i - 1))
			var gx_r := mini(s - 1, g_i)
			var gy_c := mini(s - 1, int(float(py) / cell_px))
			if geo.mask[gx_l + s * gy_c] == 1 or geo.mask[gx_r + s * gy_c] == 1:
				var alpha := 0.52 + (CraftTextures._hash(px, py, 97) - 0.5) * 0.10
				img.set_pixel(px, py, img.get_pixel(px, py).lerp(pencil, alpha))
				img.set_pixel(px + 1, py, img.get_pixel(px + 1, py).lerp(pencil, alpha * 0.30))
		for px in range(1, tex_sz - 1):
			var wob := cos(float(px) * 0.042 + float(g_i) * 1.7) * 0.35
			var py := clampi(int(round(pos_f + wob)), 1, tex_sz - 2)
			var gy_t := mini(s - 1, maxi(0, g_i - 1))
			var gy_b := mini(s - 1, g_i)
			var gx_c := mini(s - 1, int(float(px) / cell_px))
			if geo.mask[gx_c + s * gy_t] == 1 or geo.mask[gx_c + s * gy_b] == 1:
				var alpha := 0.52 + (CraftTextures._hash(px, py, 103) - 0.5) * 0.10
				img.set_pixel(px, py, img.get_pixel(px, py).lerp(pencil, alpha))
				img.set_pixel(px, py + 1, img.get_pixel(px, py + 1).lerp(pencil, alpha * 0.30))

	return ImageTexture.create_from_image(img)
