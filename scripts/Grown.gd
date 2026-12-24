extends Control
## For grown-ups: which facts are solid, which need work, and family cheers.
var main
var recording := -1
var left := 0.0

func _ready() -> void:
	resized.connect(build)
	build()

func build() -> void:
	for c in get_children(): c.queue_free()
	add_child(Btn.make(Rect2(48, 24, 88, 88), "back", "", Color("18b8c4"), func(): main.open("settings")))
	for i in 3:
		var x := size.x / 2 - 560 + i * 380
		var y := size.y - 116
		var rec := recording == i
		add_child(Btn.make(Rect2(x, y, 84, 84), "mic", "", Color("e8334a") if rec else Color("8a45d6"), func(): record(i)))
		if Sound.has_cheer(i) and recording < 0:
			add_child(Btn.make(Rect2(x + 94, y, 84, 84), "next", "", Color("1f9e55"), func(): Sound.play_cheer(i)))
			add_child(Btn.make(Rect2(x + 188, y, 84, 84), "trash", "", Color("6d6a80"), func():
				Sound.erase_cheer(i)
				build.call_deferred()))
	queue_redraw()

func record(i: int) -> void:
	if recording >= 0:
		finish()
	elif Sound.start_recording():
		recording = i
		left = 4.0
		build.call_deferred()

func finish() -> void:
	var i := recording
	recording = -1
	Sound.stop_recording(i)
	build.call_deferred()

func _process(d: float) -> void:
	if recording >= 0:
		left -= d
		queue_redraw()
		if left <= 0: finish()

func _exit_tree() -> void:
	if recording >= 0: Sound.stop_recording(recording)

static func words(k: String) -> String:
	var s := k.replace("-", "\u2212")
	if not k.begins_with("clock"): return s
	s = s.trim_prefix("clock").replace(" over", "")
	s = s[0] + ("1 hour" if s.substr(1) == "60" else s.substr(1) + " min")
	return s + (" into a new hour" if k.ends_with("over") else "")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("fff6df"))
	Art.text(self, "For grown-ups", Vector2(size.x / 2, 60), 56, Art.INK)
	var all: Dictionary = Save.facts()
	var got := {solid = [], shaky = [], new = []}
	for k in all: got[Save.grade(all[k])].append(k)
	var titles := [["solid", "Solid", "Last 3 right", Color("1f9e55")], ["shaky", "Needs practice", "Comes back more often", Color("c2410c")], ["new", "Just started", "Fewer than 3 tries", Color("1f6fe5")]]
	var h := size.y - 330
	var rows := int((h - 104) / 38)
	for i in 3:
		var q: Array = titles[i]
		var r := Rect2(size.x / 2 - 570 + i * 385, 118, 370, h)
		Art.panel(self, r, Color.WHITE, 26, 5)
		Art.text(self, "%s: %d" % [q[1], got[q[0]].size()], r.position + Vector2(185, 34), 34, q[3])
		Art.text(self, q[2], r.position + Vector2(185, 70), 22, Color("55526e"))
		var list: Array = got[q[0]]
		list.sort()
		for j in mini(list.size(), rows * 2):
			var one := list.size() <= rows
			var wide: bool = list[j].begins_with("clock")
			Art.text(self, words(list[j]), r.position + Vector2(185 if one else 98 + (j / rows) * 174, 112 + (j % rows) * 38), (26 if one else 17) if wide else 28, Art.INK)
		if list.size() > rows * 2: Art.text(self, "and %d more" % (list.size() - rows * 2), r.position + Vector2(185, h - 14), 20, Color("55526e"))
	if all.is_empty(): Art.text(self, "Play with Guess first turned on and facts show up here.", Vector2(size.x / 2, 118 + h / 2), 30, Art.INK, 12, Color("fff6df"))
	var s := "Family cheers: record your voice for when a level is won. It stays on this device."
	if recording >= 0: s = "Recording... %d" % int(ceil(left))
	Art.text(self, s, Vector2(size.x / 2, size.y - 154), 26, Art.INK)
