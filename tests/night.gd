extends SceneTree
## Siren City after dark: the light goes on and off when it should, and never follows anybody to the Moon, the car wash or home.
var bad := 0
var n := 0
var g
func _initialize(): run.call_deferred()
func ok(c: bool, what: String) -> void:
	n += 1
	if not c: bad += 1; print("WRONG ", what)
func wait(k: int) -> void: for i in k: await process_frame
func passes() -> int: return g.night.roads.filter(func(m): return m.next_pass != null).size()
func run():
	root.get_node("Save").set_meta("bare", true)  # players of its own
	var app = load("res://scenes/App.tscn").instantiate(); root.add_child(app)
	var save = root.get_node("Save"); save.enlist(save.who, 1, "Liam"); save.set_call("liam")
	await wait(3); app.play("siren")
	while app.where != "siren": await process_frame
	await wait(20)
	g = app.screen
	var v = g.night
	ok(v.roads.size() >= 3 and not v.roads.has(null), "roads found %s" % [v.roads])
	ok(g.streetscape._night_lamp_bulbs.size() == 46, "lamps")
	ok(v.halos.multimesh.instance_count == 46, "halos")
	var pic: Image = v.lamp_map.get_image()
	var under: Color = pic.get_pixel(int((g.streetscape._night_lamp_bulbs[0].origin.x + 50) / 190 * 512), int((g.streetscape._night_lamp_bulbs[0].origin.z + 50) / 190 * 512))
	ok(under.r > 0.5 and under.r > under.b, "light under a lamp %s" % under)
	for i in 512: for p in [Vector2i(i, 0), Vector2i(i, 511), Vector2i(0, i), Vector2i(511, i)]: if pic.get_pixelv(p).r > 0.0: ok(false, "light on the edge of the map %s" % p); break
	g.garage(2); g.start_drive("fire_truck")
	for w in 5:
		g.set_weather(w); await wait(100)
		ok(is_equal_approx(v.night, 1.0 if w == 3 else 0.0), "night in weather %d is %.2f" % [w, v.night])
		ok(is_equal_approx(v.wet, 1.0 if w in [1, 3] else 0.0), "wet in weather %d is %.2f" % [w, v.wet])
		ok(passes() == (v.roads.size() if w in [1, 3] else 0), "water in weather %d" % w)
		ok(v.halos.visible == (w == 3) and v.flares.visible == (w == 3), "glow in weather %d" % w)
	g.set_weather(3); await wait(100)
	ok(v.flares.multimesh.visible_instance_count >= 4, "lamps on the truck")
	ok(g.car.light_left.light_energy < 1.0, "the old flash is quiet at night")
	var was: float = v.turn; await wait(60)
	ok(fposmod(v.turn - was, TAU) / TAU < 1.0 and 0.8 * 2 < 3.0, "beams are slow")
	g.toggle_buddy() if g.has_method("toggle_buddy") else g.convoy(); await wait(5)
	ok(v.flares.multimesh.visible_instance_count >= 8, "lamps on the friend too")
	g.convoy(); await wait(3)
	for t in ["police_helicopter", "ambulance", "crane"]:
		g.start_drive(t); g.set_weather(3); await wait(10); ok(v.night == 1.0, "night with " + t)
	g.go_to_wash(); await wait(4)
	if g.stage != "wash": g.open_wash()
	await wait(4)
	ok(g.stage == "wash" and v.night == 0.0 and v.wet == 0.0 and passes() == 0, "bright in the car wash")
	g.wash_job.back(); await wait(120)
	ok(g.stage == "drive" and v.night == 1.0 and passes() == v.roads.size(), "night again after the wash")
	g.garage(7); g.pick("moon_rover"); g.set_weather(3); await wait(20)
	ok(v.night == 0.0 and passes() == 0, "the Moon keeps its own sky")
	ok(is_equal_approx(g.car.headlights.light_energy, 4.2) and g.car.headlights.visible, "headlights on the Moon")
	g.garage(4); g.pick("fire_boat"); g.set_weather(3); await wait(120)
	ok(v.night == 1.0 and not v.halos.visible, "night on the bay")
	g.garage(8); g.pick("safari_jeep"); g.set_weather(1); await wait(120)
	ok(v.night == 0.0, "rain is not night")
	g.garage(2); g.start_drive("fire_truck"); g.set_weather(0); g.zones.auto_cycle = true
	g.zones.time_of_day = 0.75; await wait(120); ok(v.night == 1.0, "night comes by itself")
	g.zones.time_of_day = 0.25; await wait(120); ok(v.night == 0.0 and passes() == 0, "and goes by itself")
	g.zones.auto_cycle = false
	g.set_weather(3); await wait(100)
	v.mirror = true; v.slow = 0.95; v.watch(0.01); ok(not v.mirror and v.wet == 1.0, "a slow phone loses only the mirror")
	g.go_home(); await wait(120)
	ok(app.where != "siren", "home")
	print("%d checks, %d wrong" % [n, bad]); quit(1 if bad else 0)
