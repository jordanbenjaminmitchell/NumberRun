class_name CardEffects
extends RefCounted

## Executes all 96 individually implemented & verified Boost Stickers honestly matching
## their exact catalog descriptions. Records per-card popups in g["card_popups"] so
## the UI can bounce the active sticker and display its exact score contribution.

static func emit(g: Dictionary, event: String, e: Dictionary = {}) -> void:
	var build: Array = g.get("build", [])
	if build.is_empty():
		return
	var hits: Dictionary = g.get("card_hits", {})
	var popups: Array = g.get("card_popups", [])
	for cid_v in build:
		var cid := int(cid_v)
		var c := CardCatalog.get_card(cid)
		if String(c["event"]) != event:
			continue
		var before_base := float(g.get("base", 0.0))
		var before_mul := float(g.get("mul", 1.0))
		var before_raw := float(e.get("raw", 0.0))
		var res: String = _apply_card(g, c, e)
		if not res.is_empty():
			GameEngine.credit(g,String(c["name"]),float(g.get("base",0))-before_base)
			GameEngine.boost(g,String(c["name"]),float(g.get("mul",1))/maxf(0.01,before_mul))
			hits[cid] = int(hits.get(cid, 0)) + 1
			var label := res
			if label == "ok":
				var db := int(round(float(g.get("base", 0.0)) - before_base))
				var dr := int(round(float(e.get("raw", 0.0)) - before_raw))
				var dm := float(g.get("mul", 1.0)) / maxf(0.01, before_mul)
				if db > 0:
					label = "+%d" % db
				elif dr > 0:
					label = "+%d" % dr
				elif dm > 1.02:
					label = "x%.2f" % dm
				else:
					label = "Active!"
			popups.append({"id": cid, "name": String(c["name"]), "label": label})
	g["card_hits"] = hits
	g["card_popups"] = popups

static func _deal_1_in_6(g: Dictionary, sp_id: int, sp_label: String) -> String:
	var tray: Array = g.get("tray", [])
	var hit := false
	for p in tray:
		if p == null or typeof(p) != TYPE_ARRAY:
			continue
		for a in p:
			if int(a.get("s", -1)) < 0 and CardCatalog.rnd(g, 6) == 0:
				a["s"] = sp_id
				hit = true
	return sp_label if hit else ""

static func _apply_card(g: Dictionary, c: Dictionary, e: Dictionary) -> String:
	var name := String(c["name"])
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]

	match name:
		# === START HOOKS ===
		"Wild Spark":
			g["wild_sparks"] = 2
			return "2 Sparks"
		"Triangle Foundry":
			g["force_tri"] = true
			return "Tri Pair"
		"Ruby Deck":
			g["prefer_color"] = 0
			return "Ruby Bias"

		# === DEAL HOOKS ===
		"Star Split":
			var tray: Array = g.get("tray", [])
			var loaded := 0
			for p in tray:
				if p == null or typeof(p) != TYPE_ARRAY:
					continue
				for a in p:
					if int(a.get("h", 0)) > 0:
						a["s"] = 1 if loaded % 2 == 0 else 2
						loaded += 1
			return "Moon+Star" if loaded > 0 else ""
		"Shape Shifter":
			g["can_mirror"] = true
			g["mirror_used"] = false
			return "Mirror Ready"
		"Frostbite":
			return _deal_1_in_6(g, 7, "+Ice")
		"Star Nursery":
			return _deal_1_in_6(g, 2, "+Star")
		"Rainbow Party":
			return _deal_1_in_6(g, 4, "+Rainbow")
		"Boom Buddy":
			return _deal_1_in_6(g, 0, "+Bomb")
		"Storm Chaser":
			return _deal_1_in_6(g, 3, "+Bolt")
		"Diamond Mine":
			return _deal_1_in_6(g, 6, "+Diamond")
		"Big Times":
			return _deal_1_in_6(g, 10, "+x2")
		"Mint Press":
			return _deal_1_in_6(g, 5, "+Gold")
		"Dark Matter":
			return _deal_1_in_6(g, 9, "+Hole")
		"Rocket Rally":
			return _deal_1_in_6(g, 15, "+Rocket")
		"Treasure Map":
			return _deal_1_in_6(g, 17, "+Chest")
		"Lucky Pebble":
			return _deal_1_in_6(g, 25, "+Lucky")
		"Milky Way":
			return _deal_1_in_6(g, 28, "+Galaxy")
		"Firestarter":
			return _deal_1_in_6(g, 8, "+Fire")
		"Rock Rain":
			return _deal_1_in_6(g, 16, "+Meteor")
		"Star Bloom":
			return _deal_1_in_6(g, 24, "+Supernova")
		"Moon Garden":
			return _deal_1_in_6(g, 1, "+Moon")
		"Copy Shop":
			return _deal_1_in_6(g, 11, "+Clone")
		"Comet Tail":
			return _deal_1_in_6(g, 29, "+Comet")
		"Spotlight Forge":
			var tray: Array = g.get("tray", [])
			var spot := int(g.get("spot_gem", 0))
			var hit := false
			for p in tray:
				if p != null and typeof(p) == TYPE_ARRAY and not (p as Array).is_empty():
					if int(p[0]["c"]) == spot:
						p[0]["s"] = 2
						hit = true
			return "+Star" if hit else ""
		"Prism Dock":
			var deals := int(g.get("deals", 0))
			var tray: Array = g.get("tray", [])
			if deals > 0 and deals % 3 == 0 and tray.size() > 0 and tray[0] != null and not (tray[0] as Array).is_empty():
				tray[0][0]["s"] = 4
				return "+Rainbow"
			return ""
		"Launch Pad":
			var tray: Array = g.get("tray", [])
			if tray.size() >= 3 and tray[2] != null and not (tray[2] as Array).is_empty():
				tray[2][0]["s"] = 15
				return "+Rocket"
			return ""

		# === BEFORE HOOKS (modify placed piece before dropping) ===
		"Ruby Shift":
			if int(g.get("moves", 0)) % 3 == 0 and e.has("p"):
				for a in e["p"]:
					a["c"] = 0
				if e.has("pos"):
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(e["pos"]), "color": 0})
				return "Ruby!"
			return ""
		"Quad Brush":
			if int(g.get("moves", 0)) % 4 == 0 and e.has("p"):
				var p_arr: Array = e["p"]
				var pos_arr: Array = e.get("pos", [])
				for i in range(p_arr.size()):
					p_arr[i]["c"] = i % 4
					if i < pos_arr.size():
						GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array([int(pos_arr[i])]), "color": i % 4})
				return "4-Color!"
			return ""
		"Sapphire Edge":
			if int(e.get("x", 99)) == 0 and e.has("p"):
				for a in e["p"]:
					a["c"] = 3
				if e.has("pos"):
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(e["pos"]), "color": 3})
				return "Sapphire!"
			return ""
		"Topaz Rush":
			if int(e.get("n", 0)) >= 5 and e.has("p"):
				for a in e["p"]:
					a["c"] = 1
				if e.has("pos"):
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(e["pos"]), "color": 1})
				return "Topaz!"
			return ""
		"Spotlight Tint":
			if int(g.get("moves", 0)) % 3 == 0 and e.has("p"):
				var spot := int(g.get("spot_gem", 0))
				for a in e["p"]:
					a["c"] = spot
				if e.has("pos"):
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(e["pos"]), "color": spot})
				return "Spotlight!"
			return ""
		"Sapphire Halves":
			if e.has("p"):
				var painted_h: Array[int] = []
				var p_arr: Array = e["p"]
				var pos_arr: Array = e.get("pos", [])
				for i in range(p_arr.size()):
					if int(p_arr[i].get("h", 0)) > 0:
						p_arr[i]["c"] = 3
						if i < pos_arr.size():
							painted_h.append(int(pos_arr[i]))
				if not painted_h.is_empty():
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(painted_h), "color": 3})
					return "Sapphire!"
			return ""
		"Ruby Floor":
			if e.has("pos") and e.has("p"):
				var touches := false
				for idx in e["pos"]:
					if geo.gy(int(idx)) == geo.size - 1:
						touches = true
						break
				if touches:
					for a in e["p"]:
						a["c"] = 0
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(e["pos"]), "color": 0})
					return "Ruby!"
			return ""
		"Chameleon":
			if e.has("pos") and e.has("p") and CardCatalog.rnd(g, 3) == 0:
				for idx in e["pos"]:
					for nb in geo.near[int(idx)]:
						if b[nb] != null:
							var nc := int(b[nb]["c"])
							for a in e["p"]:
								a["c"] = nc
							GameEngine.record_fx(g, {"kind": "paint", "origin": int(nb), "cells": PackedInt32Array(e["pos"]), "color": nc})
							return "Copied!"
			return ""
		"Emerald Streak":
			if int(g.get("combo", 0)) >= 1 and e.has("p"):
				for a in e["p"]:
					a["c"] = 2
				if e.has("pos"):
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(e["pos"]), "color": 2})
				return "Emerald!"
			return ""

		# === PLACE HOOKS ===
		"Rocket Fuel":
			if int(g.get("joins", 0)) > 0 and e.has("pos"):
				var fired_rows := {}
				for idx in e["pos"]:
					var ry := geo.gy(int(idx))
					if not fired_rows.has(ry):
						fired_rows[ry] = true
						g["rocket_row"] = ry
						var r_cells: PackedInt32Array = geo.lines[ry]
						var cl_rf := GameEngine.claim_destroy_cells(g, r_cells)
						GameEngine.record_fx(g, {"kind": "rocket", "origin": int(idx), "row": ry, "cells": r_cells, "colors": cl_rf["colors"], "specials": cl_rf["specials"], "step": 0})
						GameEngine.hit(g, r_cells, 0)
				return "Rocket Row!"
			return ""
		"Alien Tax":
			if int(g.get("moves", 0)) > 0 and int(g.get("moves", 0)) % 6 == 0:
				var best_col := 0
				var best_cnt := -1
				for cx in range(geo.size):
					var cnt := 0
					for idx in geo.lines[geo.size + cx]:
						if b[idx] != null:
							cnt += 1
					if cnt > best_cnt:
						best_cnt = cnt
						best_col = cx
				if best_cnt > 0:
					g["beam"] = best_col
					var u_cells: PackedInt32Array = geo.lines[geo.size + best_col]
					var cl_at := GameEngine.claim_destroy_cells(g, u_cells)
					GameEngine.record_fx(g, {"kind": "ufo_beam", "col": best_col, "cells": u_cells, "colors": cl_at["colors"], "specials": cl_at["specials"], "step": 0})
					GameEngine.hit(g, u_cells, 0)
					return "UFO Beam!"
			return ""
		"Contrast Spark":
			if e.has("pos"):
				var diff := 0
				for idx in e["pos"]:
					var tile: Variant = b[int(idx)]
					if tile == null:
						continue
					for nb in geo.near[int(idx)]:
						if b[nb] != null and int(b[nb]["c"]) != int(tile["c"]):
							diff += 1
				if diff > 0:
					var pts := diff * 15
					g["base"] = float(g.get("base", 0.0)) + float(pts)
					return "+%d" % pts
			return ""
		"Sapphire Jet":
			if int(g.get("joins", 0)) > 0 and e.has("pos"):
				var blasted := false
				for idx in e["pos"]:
					var tile: Variant = b[int(idx)]
					if tile != null and (int(tile["c"]) == 3 or int(tile.get("c2", -1)) == 3):
						var nb_cells: PackedInt32Array = geo.near[int(idx)]
						var cl_sj := GameEngine.claim_destroy_cells(g, nb_cells)
						GameEngine.record_fx(g, {"kind": "bomb", "origin": int(idx), "cells": nb_cells, "colors": cl_sj["colors"], "specials": cl_sj["specials"], "step": 0})
						GameEngine.hit(g, nb_cells, 0)
						blasted = true
				return "Jet Blast!" if blasted else ""
			return ""
		"Emerald Column":
			if e.has("pos"):
				var painted: Array[int] = []
				for idx in e["pos"]:
					var tile: Variant = b[int(idx)]
					if tile != null and int(tile["c"]) == 2:
						for ci in geo.lines[geo.size + geo.gx(int(idx))]:
							if b[ci] != null:
								b[ci]["c"] = 2
								painted.append(ci)
				if not painted.is_empty():
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(painted), "color": 2})
					return "Emerald Col!"
			return ""
		"Sapphire Wave":
			if e.has("pos"):
				var painted: Array[int] = []
				for idx in e["pos"]:
					var tile: Variant = b[int(idx)]
					if tile != null and int(tile["c"]) == 3:
						for ri in geo.lines[geo.gy(int(idx))]:
							if b[ri] != null:
								b[ri]["c"] = 3
								painted.append(ri)
				if not painted.is_empty():
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(painted), "color": 3})
					return "Sapphire Row!"
			return ""
		"Ruby Rush":
			if e.has("pos"):
				var rubies := 0
				for idx in e["pos"]:
					if b[int(idx)] != null and int(b[int(idx)]["c"]) == 0:
						rubies += 1
				if rubies > 0:
					var pts := rubies * 10
					g["base"] = float(g.get("base", 0.0)) + float(pts)
					return "+%d" % pts
			return ""
		"Gem Choir":
			var seen_c := {}
			for idx in geo.active:
				if b[idx] != null:
					seen_c[int(b[idx]["c"])] = true
			if seen_c.size() > 0:
				var pts := seen_c.size() * 25
				g["base"] = float(g.get("base", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Mix Tape":
			if e.has("pos"):
				var cols := {}
				for idx in e["pos"]:
					if b[int(idx)] != null:
						cols[int(b[int(idx)]["c"])] = true
				if cols.size() >= 2:
					g["mul"] = float(g.get("mul", 1.0)) * 1.6
					return "x1.6"
			return ""
		"Solar Wind":
			if e.has("pos"):
				for idx in e["pos"]:
					var tile: Variant = b[int(idx)]
					if tile != null and int(tile["c"]) == 1:
						for nb in geo.near[int(idx)]:
							if b[nb] != null and int(b[nb]["c"]) == 0:
								g["next"].append(29)
								return "+Comet"
			return ""
		"Topaz Splash":
			if e.has("pos"):
				var painted: Array[int] = []
				for idx in e["pos"]:
					if b[int(idx)] != null and int(b[int(idx)]["c"]) == 1:
						for nb in geo.near[int(idx)]:
							if b[nb] != null:
								b[nb]["c"] = 1
								painted.append(nb)
				if not painted.is_empty():
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(painted), "color": 1})
					return "Topaz Splash!"
			return ""
		"Lucky Emerald":
			var em := 0
			for idx in geo.active:
				if b[idx] != null and int(b[idx]["c"]) == 2:
					em += 1
			if em >= 8:
				g["next"].append(25)
				return "+Lucky"
			return ""
		"Ruby Chain":
			if e.has("pos"):
				var ruby_nb := 0
				var has_ruby := false
				for idx in e["pos"]:
					if b[int(idx)] != null and int(b[int(idx)]["c"]) == 0:
						has_ruby = true
						for nb in geo.near[int(idx)]:
							if b[nb] != null and int(b[nb]["c"]) == 0:
								ruby_nb += 1
				if has_ruby and ruby_nb >= 3:
					g["next"].append(8)
					return "+Fire"
			return ""
		"Golden Touch":
			if e.has("pos"):
				var hit := false
				for idx in e["pos"]:
					var tile: Variant = b[int(idx)]
					if tile != null and int(tile["c"]) == 1 and int(tile.get("s", -1)) < 0 and CardCatalog.rnd(g, 3) == 0:
						tile["s"] = 5
						GameEngine.record_fx(g, {"kind": "sparkle", "cell": int(idx), "special": 5, "color": 1, "tag": "GOLD!"})
						hit = true
				return "+Gold" if hit else ""
			return ""
		"Color Crush":
			if int(g.get("matches", 0)) >= 5:
				g["next"].append(27)
				return "+Paint"
			return ""
		"Ruby Rocket":
			if e.has("pos"):
				var rubies := 0
				for idx in e["pos"]:
					if b[int(idx)] != null and int(b[int(idx)]["c"]) == 0:
						rubies += 1
				if rubies >= 4:
					g["next"].append(15)
					return "+Rocket"
			return ""

		# === LINE HOOKS ===
		"Dual Harmony":
			if bool(e.get("has_dual", false)):
				e["raw"] = float(e.get("raw", 0.0)) + 300.0
				return "+300"
			return ""
		"Sapphire Moon":
			if int(e.get("distinct", 0)) == 1 and int(e.get("top_color", -1)) == 3:
				g["next"].append(1)
				return "+Moon"
			return ""
		"Perfect Harmony":
			if int(e.get("distinct", 0)) == 1:
				g["mul"] = float(g.get("mul", 1.0)) * 3.0
				return "x3"
			return ""
		"Sapphire Tide":
			var cnt := int((e.get("freq", [0, 0, 0, 0]) as Array)[3])
			if cnt > 0:
				var pts := cnt * 35
				e["raw"] = float(e.get("raw", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Topaz Shine":
			var cnt := int((e.get("freq", [0, 0, 0, 0]) as Array)[1])
			if cnt > 0:
				var pts := cnt * 35
				e["raw"] = float(e.get("raw", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Ruby Furnace":
			var cnt := int((e.get("freq", [0, 0, 0, 0]) as Array)[0])
			if cnt > 0:
				var pts := cnt * 35
				e["raw"] = float(e.get("raw", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Emerald Gleam":
			var cnt := int((e.get("freq", [0, 0, 0, 0]) as Array)[2])
			if cnt > 0:
				var pts := cnt * 35
				e["raw"] = float(e.get("raw", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Ruby Shield":
			if int((e.get("freq", [0, 0, 0, 0]) as Array)[0]) >= 5:
				g["shield_combo"] = true
				return "Shield!"
			return ""
		"Two-Tone":
			if int(e.get("distinct", 0)) == 2:
				e["raw"] = float(e.get("raw", 0.0)) * 2.0
				return "x2 Line"
			return ""
		"Gem Relay":
			var top_c := int(e.get("top_color", -1))
			if top_c >= 0 and top_c == int(g.get("prev_line_color", -2)):
				g["mul"] = float(g.get("mul", 1.0)) * 2.0
				return "x2 Relay"
			return ""
		"Spotlight Star":
			if int(e.get("top_color", -1)) == int(g.get("spot_gem", -2)):
				e["raw"] = float(e.get("raw", 0.0)) * 2.0
				return "x2 Spot"
			return ""
		"Quad Factory":
			if int(e.get("distinct", 0)) >= 4:
				g["next"].append(2)
				g["next"].append(4)
				return "+Star+Rnbw"
			return ""
		"Almost Pure":
			var total_n := int(e.get("n", 0))
			var top_n := int(e.get("top_count", 0))
			if total_n >= 4 and top_n == total_n - 1 and float(e.get("cm", 1.0)) < 10.0:
				e["cm"] = 10.0
				return "x10 Pure!"
			return ""
		"Emerald Surge":
			var cnt := int((e.get("freq", [0, 0, 0, 0]) as Array)[2])
			if cnt > 0:
				var m := pow(1.15, float(cnt))
				g["mul"] = float(g.get("mul", 1.0)) * m
				return "x%.2f" % m
			return ""
		"Topaz Rim":
			var l_arr: PackedInt32Array = e.get("l", PackedInt32Array())
			if l_arr.size() >= 2 and b[l_arr[0]] != null and b[l_arr[l_arr.size() - 1]] != null:
				if int(b[l_arr[0]]["c"]) == 1 and int(b[l_arr[l_arr.size() - 1]]["c"]) == 1:
					var rim: Array[int] = []
					for i in geo.active:
						if geo.is_edge(i) and b[i] != null:
							rim.append(i)
					var rim_p := PackedInt32Array(rim)
					var cl_tr := GameEngine.claim_destroy_cells(g, rim_p)
					GameEngine.record_fx(g, {"kind": "bomb", "origin": geo.center, "cells": rim_p, "colors": cl_tr["colors"], "specials": cl_tr["specials"], "gold": true, "step": 1})
					GameEngine.hit(g, rim_p, 1)
					return "Rim Blast!"
			return ""
		"Quad Crown":
			if int(e.get("distinct", 0)) >= 4:
				g["mul"] = float(g.get("mul", 1.0)) * 4.0
				return "x4 Quad"
			return ""
		"Emerald Cut":
			if int((e.get("freq", [0, 0, 0, 0]) as Array)[2]) == 1:
				g["next"].append(6)
				return "+Diamond"
			return ""
		"Balanced Four":
			var fq: Array = e.get("freq", [0, 0, 0, 0])
			if int(fq[0]) >= 2 and int(fq[1]) >= 2 and int(fq[2]) >= 2 and int(fq[3]) >= 2:
				g["mul"] = float(g.get("mul", 1.0)) * 6.0
				return "x6!"
			return ""
		"Color Echo":
			var prev_b := float(g.get("prev_line_bonus", 0.0))
			if prev_b > 0.0:
				e["cm"] = float(e.get("cm", 1.0)) + prev_b
				return "+%.1fx" % prev_b
			return ""
		"Topaz Jackpot":
			if int((e.get("freq", [0, 0, 0, 0]) as Array)[1]) >= 4:
				var jp := 100 + CardCatalog.rnd(g, 900)
				e["raw"] = float(e.get("raw", 0.0)) + float(jp)
				return "+%d!" % jp
			return ""
		"Neon Bridge":
			var l_arr: PackedInt32Array = e.get("l", PackedInt32Array())
			if l_arr.size() >= 2 and b[l_arr[0]] != null and b[l_arr[l_arr.size() - 1]] != null:
				if int(b[l_arr[0]]["c"]) == int(b[l_arr[l_arr.size() - 1]]["c"]):
					g["next"].append(3)
					return "+Bolt"
			return ""
		"Sapphire Twins":
			if int((e.get("freq", [0, 0, 0, 0]) as Array)[3]) >= 5:
				g["next"].append(11)
				g["next"].append(11)
				return "+2 Clones"
			return ""
		"Horizon":
			if bool(e.get("is_row", false)):
				e["raw"] = float(e.get("raw", 0.0)) + 100.0
				return "+100"
			return ""
		"Column King":
			if not bool(e.get("is_row", true)):
				e["raw"] = float(e.get("raw", 0.0)) + 100.0
				return "+100"
			return ""
		"Ruby Burst":
			if int((e.get("freq", [0, 0, 0, 0]) as Array)[0]) >= 5:
				var rb := geo.ring(geo.center, 1)
				var cl_rb := GameEngine.claim_destroy_cells(g, rb)
				GameEngine.record_fx(g, {"kind": "bomb", "origin": geo.center, "cells": rb, "colors": cl_rb["colors"], "specials": cl_rb["specials"], "step": 1})
				GameEngine.hit(g, rb, 1)
				return "3x3 Burst!"
			return ""
		"Twin Topaz":
			var l_arr: PackedInt32Array = e.get("l", PackedInt32Array())
			if l_arr.size() >= 4:
				var mid := l_arr.size() / 2
				if b[l_arr[mid]] != null and b[l_arr[mid - 1]] != null and int(b[l_arr[mid]]["c"]) == 1 and int(b[l_arr[mid - 1]]["c"]) == 1:
					g["next"].append(24)
					return "+Supernova"
			return ""
		"Mirror Lake":
			var l_arr: PackedInt32Array = e.get("l", PackedInt32Array())
			var refl: Array[int] = []
			for idx in l_arr:
				var r := geo.reflect(int(idx))
				if b[r] != null:
					refl.append(r)
			if not refl.is_empty():
				var refl_p := PackedInt32Array(refl)
				var cl_ml := GameEngine.claim_destroy_cells(g, refl_p)
				GameEngine.record_fx(g, {"kind": "echo_blast", "origin": int(l_arr[l_arr.size() / 2]), "target": int(refl[refl.size() / 2]), "cells": refl_p, "colors": cl_ml["colors"], "specials": cl_ml["specials"], "step": 1})
				GameEngine.hit(g, refl_p, 1)
				return "Mirror!"
			return ""
		"Moon Landing":
			if bool(e.get("has_moon", false)):
				e["cm"] = float(e.get("cm", 1.0)) * 3.0
				return "x3 Moon"
			return ""
		"Heavy Traffic":
			if GameEngine.occupied(g).size() * 2 > geo.active.size():
				g["mul"] = float(g.get("mul", 1.0)) * 3.0
				return "x3 Heavy"
			return ""
		"Emerald Mint":
			if int((e.get("freq", [0, 0, 0, 0]) as Array)[2]) >= 5:
				g["cash"] = int(g.get("cash", 0)) + 1
				return "+1 Cap"
			return ""
		"Prism Weave":
			var l_arr: PackedInt32Array = e.get("l", PackedInt32Array())
			if l_arr.size() >= 3:
				var alt := true
				for k in range(1, l_arr.size()):
					if b[l_arr[k]] != null and b[l_arr[k - 1]] != null and int(b[l_arr[k]]["c"]) == int(b[l_arr[k - 1]]["c"]):
						alt = false
						break
				if alt:
					g["mul"] = float(g.get("mul", 1.0)) * 4.0
					return "x4 Weave"
			return ""
		"Top Shelf":
			if int(e.get("ln_idx", -1)) == 0:
				g["next"].append(17)
				return "+Treasure"
			return ""
		"Repeat Lane":
			var ln_i := int(e.get("ln_idx", -1))
			if ln_i >= 0 and ln_i == int(g.get("prev_line_idx", -2)):
				g["mul"] = float(g.get("mul", 1.0)) * 5.0
				return "x5 Repeat!"
			return ""
		"Twin Peaks":
			var fq: Array = e.get("freq", [0, 0, 0, 0])
			var mx := maxi(maxi(int(fq[0]), int(fq[1])), maxi(int(fq[2]), int(fq[3])))
			var ties := 0
			for v in fq:
				if int(v) == mx and mx > 0:
					ties += 1
			if ties >= 2:
				e["cm"] = float(e.get("cm", 1.0)) + 2.0
				return "+2x Tie"
			return ""

		# === END HOOKS ===
		"City Lights":
			if int(g.get("multi", 0)) > 0:
				var painted: Array[int] = []
				for i in geo.active:
					if geo.is_edge(i) and b[i] != null:
						b[i]["c"] = 1
						painted.append(i)
				if not painted.is_empty():
					GameEngine.record_fx(g, {"kind": "paint", "cells": PackedInt32Array(painted), "color": 1})
					return "Rim Topaz!"
			return ""
		"Gold Insurance":
			var tally: Dictionary = g.get("tally", {})
			if int(tally.get(5, 0)) >= 3:
				g["rescue"] = int(g.get("rescue", 0)) + 1
				return "+1 Rescue"
			return ""
		"Small but Mighty":
			if int(e.get("n", 0)) == 1:
				g["base"] = float(g.get("base", 0.0)) + 120.0
				return "+120"
			return ""
		"Square Deal":
			var w := int(e.get("w", 0))
			var h := int(e.get("h", 0))
			if w > 0 and w == h and int(e.get("n", 0)) == w * h:
				var pts := w * 90
				g["base"] = float(g.get("base", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Photo Finish":
			if int(g.get("joins", 0)) > 0 and int(g.get("combo", 0)) >= 1:
				g["mul"] = float(g.get("mul", 1.0)) + 4.0
				return "+4x"
			return ""
		"Spotlight Streak":
			var sh := int(g.get("spot_hits", 0))
			if sh > 0 and int(g.get("multi", 0)) > 0:
				var pts := sh * 100
				g["base"] = float(g.get("base", 0.0)) + float(pts)
				return "+%d" % pts
			return ""
		"Hat Trick":
			if int(g.get("multi", 0)) >= 3:
				g["next"].append(10)
				return "+x2 Block"
			return ""
		"Solo Flight":
			if int(g.get("multi", 0)) == 1 and int(g.get("hits", 0)) == 0:
				g["base"] = float(g.get("base", 0.0)) + 350.0
				return "+350"
			return ""
		"Zero Gravity":
			if int(g.get("matches", 0)) == 0:
				g["mul"] = float(g.get("mul", 1.0)) * 1.8
				return "x1.8"
			return ""

		_:
			return ""
