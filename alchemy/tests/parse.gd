extends SceneTree
## Every script loads.
func _initialize() -> void:
	var bad := 0
	for d in ["scripts", "engine"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd"):
				var s: GDScript = load("res://%s/%s" % [d, f])
				if s == null or not s.can_instantiate(): bad += 1; print("BAD ", f)
	print("PARSE: %d bad" % bad)
	quit(bad)
