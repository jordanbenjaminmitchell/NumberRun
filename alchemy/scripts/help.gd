extends RefCounted
## Which bottles work on whom. The results page, the new foe card and the field all ask here.
static func answers(s, kind: String, only_packed := false) -> Array:
	var i: Dictionary = s.ENEMIES[kind]
	var role: String = i.get("role", "")
	var all: Array = ["Fire", "Steam", "Water", "Air"]
	if kind == "runner": all = ["Water", "Steam", "Sand", "Gum", "Air"]
	if i.armor > 4: all = ["Acid", "Iron", "Digestion", "PicklingAcid", "CausticLime", "Cannonball", "Steam", "Fire"]
	if i.get("shield", 0) > 0: all = ["Salt", "Sun", "Aether", "Vitriol", "Steam", "Fire"]
	if i.get("regen", 0) > 0 or i.get("heal_aura", 0) > 0: all = ["Vinegar", "Sulfur", "Salt", "Fire", "Steam"]
	if role in ["bomb", "spit", "burrow"]: all = ["Water", "Liquid", "Flood"]
	if role == "phase" or i.get("veiled", false): all = ["Sun", "Dye", "Steam", "Fire"]
	if role in ["ward", "summon", "siphon"]: all = ["Moon", "Air", "Salt", "Fire"]
	if kind == "rival": all = ["Fire", "Air", "Quicksilver"]
	var packed: Array = all.filter(func(b): return s.stock.get(b, 0) > 0)
	if only_packed: return packed.slice(0, 2)
	# What is packed comes first, then what can be brewed
	var out: Array = packed.duplicate()
	for b in all: if not b in out and s.can_brew(b): out.append(b)
	for b in all: if not b in out: out.append(b)
	return out.slice(0, 2)
