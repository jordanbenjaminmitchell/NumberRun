extends SceneTree
## Draws the papers and the board grids of Blocky Blaster once, so the phone does not have to. Run it after changing one of them, then import.
func _initialize() -> void:
	var to := "res://blocky/assets/art/baked/"
	DirAccess.make_dir_recursive_absolute(to)
	var d := Diorama3D.new()
	var all := {navy_paper = CraftTextures._make_navy_paper(), kraft_cardboard = CraftTextures._make_kraft_cardboard(), notebook_paper = CraftTextures._make_notebook_paper(), plain_kraft = d._make_plain_kraft_texture()}
	for geo in BoardGeo.get_all(): all["grid_%d" % geo.id] = d._make_pencil_grid_texture(geo)
	for n in all:
		var im: Image = all[n].get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_png(ProjectSettings.globalize_path(to + n + ".png"))
	print(all.size(), " papers")
	d.free()
	quit()
