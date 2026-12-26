extends SceneTree
## Writes data/path.json: which standards every level practices. Run after changing a question maker:
## godot --headless --script tools/path_std.gd
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var lv = load("res://scripts/Levels.gd")
	var kit = load("res://scripts/k2/Kit.gd")
	var out := {}
	for mode in lv.PLACES:
		out[mode] = []
		for level in range(1, lv.count(mode) + 1):
			var a: String = lv.act(mode, level)
			var got: Array = []
			if a == "": got = lv.standards(mode, level).duplicate()
			else:
				for salt in 6: for r in kit.call(a.to_lower(), (level - 1) % 6 + 1, salt * 977):
					for c in r.get("std", []): if not c in got: got.append(c)
			got.sort()
			out[mode].append(got)
	var f := FileAccess.open("res://data/path.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	for m in out: for p in range(0, out[m].size(), 6): print(m, p / 6, " ", lv.PLACES[m][p / 6][1], " | ", " / ".join(out[m].slice(p, p + 6).map(func(x): return ",".join(x))))
	quit()
