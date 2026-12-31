extends SceneTree
## Pictures of every page in the middle of a campaign. OUT=folder
var m
var out := OS.get_environment("OUT")
func _initialize() -> void: go()
func wait(n: int) -> void: for i in n: await process_frame
func snap(n: String, settle := 26) -> void:
	await wait(settle)
	RenderingServer.render_loop_enabled = true
	await wait(5)
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	RenderingServer.render_loop_enabled = false
func page(what: String, id := "") -> void:
	m.page.open(what)
	await wait(3)
	if id != "": m.page.choose(id)
func go() -> void:
	RenderingServer.render_loop_enabled = false
	m = load("res://alchemy/main.tscn").instantiate()
	root.add_child(m)
	await wait(5)
	var s = m.sim
	m.set_up.tale = true
	m.set_up.coached = true
	s.furthest_night = 9
	for k in ["Acid", "Salt", "Moon", "Air", "Liquid", "Sun", "Iron"]: s.active_essences.append(k)
	for k in ["Steam", "Flood"]: s.known_recipes[k] = true
	s.phase = "victory"
	for i in 5:
		s.next_night()
		s.phase = "victory"
	s.phase = "planning"
	s.gold = 214
	s.fate = 3
	s.hp = 71
	s.stock = {"Fire": 4, "Water": 3, "Steam": 6, "Acid": 2, "Salt": 4, "Moon": 2, "Air": 1, "Flood": 4}
	s.unlocked_spells.append_array(["Nova", "Snowfall", "NeedlewingConstruct"])
	m.go("night")
	await snap("a_home")
	await page("gather", "Vinegar")
	await snap("b_gather")
	await page("brew", "Flood")
	await snap("c_brew")
	await page("read")
	await snap("d_read")
	await page("turret")
	await snap("e_turret")
	await page("shop", "planning")
	await snap("f_shop")
	await page("tonight", "rival")
	await snap("g_tonight")
	await page("deal")
	await snap("h_deal")
	await page("tech")
	await snap("i_tech")
	await page("mix")
	await snap("j_mix")
	await page("book")
	await snap("k_book")
	m.page.shelf = "magic"
	await page("book", "Lance")
	await snap("l_magic")
	m.go("stone")
	await snap("m_stone")
	m.go("title")
	await snap("n_title")
	m.page.cog = true
	m.page.build()
	await snap("o_settings")
	s.cast_cooldown = 0
	m.go("field")
	await wait(3)
	for i in 20 * 60:
		await process_frame
		if i == 700: m.page.use("NeedlewingConstruct", Vector2(520, 430))
		if i == 800: m.page.use("Steam", Vector2(480, 430))
		if i == 760: s.place_turret(1)
		if i == 860: m.page.use("Snowfall", Vector2(480, 430))
	m.page.chosen = "Flood"
	m.page.aim = Vector2(430, 430)
	m.page.finger = -1
	await snap("p_battle", 1)
	m.page.rest()
	await snap("q_pause")
	s.phase = "defeat"
	s.stats.tower_damage.bomber = 60
	m.go("dawn")
	await snap("r_lost")
	s.phase = "victory"
	s.pending_anchor_claim = "fire_acolyte_day3"
	m.go("night", {mode = "anchor"})
	await snap("s_anchor")
	s.pending_anchor_claim = ""
	s.pending_binding = "Fire"
	m.go("stone", {binding = true})
	await snap("t_bind")
	m.page.bind()
	await snap("u_next")
	m.page.ending = true
	m.page.build()
	await snap("v_end")
	m.sim.bound_essences = m.sim.Campaign.canonical().slice(0, 19)
	m.page.ending = false
	m.page.build()
	await snap("w_half")
	quit()
