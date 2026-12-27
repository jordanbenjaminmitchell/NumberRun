class_name Result
const Fam := preload("res://scripts/Fam.gd")
## The star card shown when a level is finished.
static func open(host: Control, at: Vector2, stars: int, to_map: Callable, again: Callable, next: Callable) -> void:
	var main = host.main
	Save.fam_tick("numbers")
	var custom: bool = host.get("custom") is Dictionary and not host.custom.is_empty()
	var tour: bool = main.tour
	if tour:
		if main.trail: Save.path_stop(stars)
		else: Save.daily_step()
		to_map = main.tour_home
	if tour or custom: next = to_map
	var box := Control.new()
	box.size = Vector2(700, 380)
	box.position = at
	box.draw.connect(func():
		# The crew from the other two games stands on the card and cheers
		for i in 2:
			var hop := 0.0 if Art.calm() else absf(sin(Time.get_ticks_msec() * 0.006 + i * 1.4)) * 16
			Fam.stand(box, "res://blocky/assets/art/pilot_%d.png" % [Fam.kid_pilot(), 2 if Fam.kid_pilot() != 2 else 3][i], Vector2(84 + i * 532, 10 - hop), 118)
		Art.panel(box, Rect2(Vector2.ZERO, box.size), Color("fbf3e0"), 44, 8)
		for i in 3: Art.star(box, Vector2(350 + (i - 1) * 150, 134 - (12 if i == 1 else 0)), 74 if i == 1 else 62, i < stars)
		Art.star(box, Vector2(590, 36), 17)
		Art.text(box, str(Save.wallet()), Vector2(640, 36), 32, Art.INK))
	host.add_child(box)
	var again_t := Timer.new()
	again_t.wait_time = 0.033
	again_t.autostart = true
	again_t.timeout.connect(box.queue_redraw)
	box.add_child(again_t)
	box.add_child(Btn.make(Rect2(50, 234, 130, 116), "grid", "", Color("2a7f7a"), to_map))
	if not tour: box.add_child(Btn.make(Rect2(206, 234, 130, 116), "again", "", Color("e07a2f"), again))
	box.add_child(Btn.make(Rect2(362, 234, 288, 116) if not tour else Rect2(206, 234, 444, 116), "next", "", Color("4e7f4b"), next))
