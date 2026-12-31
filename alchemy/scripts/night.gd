extends Control
## The workshop at night. Two candles, so two things to do. Every list is the same page: cards on the left, one card up close on the right.
const P := preload("res://alchemy/scripts/paper.gd")
const Key := preload("res://alchemy/scripts/key.gd")
const Ready := preload("res://alchemy/engine/readiness.gd")
const Prep := preload("res://alchemy/engine/preparation.gd")
const Trick := {quick_fuse = "g_cork", long_steam = "g_steam", last_salvo = "g_whole"}
const SHOP_PIC := {repair = "g_hammer", armor = "g_armor", mana = "g_mana", core = "g_whole", range = "g_scope", rate = "g_gear", belt = "g_belt", haste = "g_cork", planning = "g_candle", laser = "g_lens", grimoireOption = "g_book", dice = "g_dice"}
const MOD_PIC := {turret_damage = "g_lens", turret_range = "g_scope", turret_rate = "g_gear", turret_slow = "i_Water", turret_poison = "i_Acid", turret_armor = "g_hour", turret_overcharge = "m_ArcBattery"}
const ANCHOR_PIC := {anchor_master_candle = "g_candle", anchor_random_potions = "g_belt", anchor_extra_pages = "g_book", anchor_mana_regen = "g_mana", anchor_starter_gold = "g_coin", anchor_extra_core = "g_whole", anchor_bigger_batches = "b_Fire", anchor_quick_corks = "g_cork", anchor_deep_well = "i_Water", anchor_margin_reroll = "g_dice"}
## A picture for a page of the grimoire, by the first thing it does.
const PAGE_PIC := [["spellPush", "i_Air"], ["spellChain", "m_Chain"], ["spellEcho", "m_EchoOrb"], ["bruiserSpell", "i_Iron"], ["brewOutput", "g_belt"], ["splitBrewBonus", "g_belt"], ["freeComboTest", "g_steam"], ["startTurretCore", "g_whole"], ["manaOnKill", "g_mana"], ["scouting", "g_scope"], ["rerolls", "g_dice"], ["potion_field_time", "g_hour"], ["shatterDamage", "i_Vitriol"], ["spellGold", "g_coin"], ["killHaste", "g_hour"], ["potionHaste", "g_cork"], ["lanceDamage", "m_Lance"], ["lanceDiscount", "m_Lance"], ["lanceBurn", "m_Lance"], ["spellBurn", "i_Fire"], ["spellSlow", "i_Water"], ["spellCrit", "g_lens"], ["spellCooldown", "g_hour"], ["spellRadius", "g_lens"], ["spellDamage", "m_Lance"], ["maxMana", "g_mana"]]
## What happens behind each door, in a few words.
const SUB := {brew = "Make %d bottles", gather = "Find a new one", mix = "Two make a new one", read = "Learn a power", turret = "Make it better", shop = "Spend your gold", deal = "Win extra gold", tech = "Learn one trick", book = "All you found"}
const NAMES := {brew = "Brew", gather = "Gather", mix = "Mix", read = "Read", turret = "Turret", shop = "Shop", book = "My Book", tonight = "Tonight", deal = "A Deal", tech = "One Trick", anchor = "Time Anchor"}
var g
var s
var mode := "home"
var t := 0.0
var items: Array = []        # {id, pic, name, line, good, more, star, off, voice, tag}
var at := ""                 # the card that is up close
var leaf := 0
var shelf := "bottles"       # which part of the book
var half := ""               # the first kind of a half and half brew
var pot: Array = []          # what is in the cauldron
var pop := {}                # {pic, name, line, t}
var act: Button
var keys: Array = []
var list_at := Rect2()
var near := Rect2()

func _ready() -> void:
	s = g.sim
	g.sounds.tune("night")
	resized.connect(build)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if mode == "home":
		g.keep()
		g.say(["u_night"] if s.actions > 1 else ["u_last"] if s.actions == 1 else ["u_ready"])
	elif mode == "anchor": g.say(["u_anchor"])
	build()

func open(what: String) -> void:
	mode = what
	leaf = 0
	at = ""
	half = ""
	pot = []
	if NAMES.has(what) and g.words.ui.has(what): g.say(["u_" + what])
	build()

func back() -> bool:
	if not pop.is_empty():
		pop = {}
		return true
	if mode in ["home", "anchor"]: return false
	open("home")
	return true

# ---------------------------------------------------------------- what is on the cards
## Something for tonight: this bottle is good against somebody who is coming.
func foes_for(kind: String) -> Array:
	var out: Array = []
	var p: Dictionary = s.POTIONS[kind]
	var danger: Dictionary = Prep.threats(s)
	for q in danger:
		if not danger[q] or not Ready.matches(p, q): continue
		for e in s.schedule:
			var i: Dictionary = s.ENEMIES[e.kind]
			var role: String = i.get("role", "")
			var is_it: bool = {phase = role == "phase", fuse = role == "bomb", wards = i.get("shield", 0) > 0 or role == "ward", armor = i.armor > 4, recovery = i.get("regen", 0) > 0 or i.get("heal_aura", 0) > 0, channel = role in s.Roles.SEALABLE_CHANNELS, charge = role in ["charge", "dive"], burrow = role == "burrow", air = i.get("air", false)}.get(q, false)
			if is_it and not e.kind in out: out.append(e.kind)
	if p.get("slow", 0) >= 0.3 and s.schedule.any(func(e): return e.kind == "runner") and not "runner" in out: out.append("runner")
	return out

func bottle(k: String) -> Dictionary:
	var w: Array = g.words.potions[k]
	var foes := foes_for(k)
	return {id = k, pic = "b_" + k, name = s.POTIONS[k].label, line = w[0], good = w[1], foes = foes, star = foes.size() > 0, voice = "p_" + k, tag = str(int(s.stock.get(k, 0))) if s.stock.get(k, 0) > 0 else ""}

func page_pic(e: Dictionary) -> String:
	if e.has("unlockSpell"): return "m_" + e.unlockSpell
	if e.has("unlockEssence"): return "b_" + e.unlockEssence
	for q in PAGE_PIC: if e.has(q[0]): return q[1]
	return "g_book"

func fill() -> void:
	items = []
	match mode:
		"gather":
			for k in s.Campaign.canonical():
				if k in s.active_essences: continue
				var q := bottle(k)
				q.pic = "i_" + k
				q.link = k
				items.append(q)
		"brew":
			for k in s.POTIONS:
				if s.can_brew(k): items.append(bottle(k))
		"read":
			for o in s.get_offers("read"):
				var w: Array = g.words.pages[o.id]
				items.append({id = o.id, pic = page_pic(o.effect), name = w[0], line = w[1], small = Prep.preview(s, "read", o), star = false, voice = "g_" + o.id})
		"turret":
			for o in s.get_offers("turret"):
				var w: Array = g.words.mods[o.id]
				items.append({id = o.id, pic = MOD_PIC[o.id], name = w[0], line = w[1], small = Prep.preview(s, "turret", o), star = false, voice = "t_" + o.id})
		"shop":
			for o in s.Night.SHOP:
				var w: Array = g.words.shop[o.id]
				items.append({id = o.id, pic = SHOP_PIC[o.id], name = w[0], line = w[1], small = Ready.shop_preview(s, o), star = false, off = not s.can_buy(o), price = s.shop_cost(o), voice = "s_" + o.id})
		"tonight":
			for f in s.night_forecast(): items.append({id = f.kind, pic = "f_" + f.kind, name = g.words.foes[f.kind][0] if f.kind != "rival" else s.route + " Rival", line = g.words.foes[f.kind][1], tag = str(f.count), star = false, voice = "f_" + f.kind})
		"deal":
			for o in s.Contracts.offers(s): items.append({id = o.id, pic = "f_" + o.units[0], name = "%d gold" % o.gold, line = g.words.deals[o.id][0], star = s.night_contract == o.id, voice = "d_" + o.id})
		"tech":
			for k in s.TECHNIQUES: items.append({id = k, pic = Trick[k], name = s.TECHNIQUES[k].title, line = g.words.tech[k][0], star = s.field_technique == k, voice = "k_" + k})
		"anchor":
			for o in s.anchor_choices():
				var w: Array = g.words.anchors[o.id]
				items.append({id = o.id, pic = ANCHOR_PIC[o.id], name = w[0], line = w[1], star = false, voice = "a_" + o.id})
		"mix":
			for k in s.active_essences: items.append({id = k, pic = "i_" + k, name = k, line = "", star = false, voice = ""})
		"book":
			match shelf:
				"bottles":
					for k in s.POTIONS:
						var known: bool = k in s.discovered_essences or s.known_recipes.get(k, false)
						var q := bottle(k)
						q.star = false
						q.foes = []
						if not known: q.merge({name = "?", line = "You have not made this one yet.", good = "", dark = true, voice = "", tag = ""}, true)
						items.append(q)
				"foes": for k in g.words.foes: items.append({id = k, pic = "f_" + k, name = g.words.foes[k][0], line = g.words.foes[k][1], star = false, voice = "f_" + k})
				"magic": for k in g.words.magic: items.append({id = k, pic = "m_" + k, name = s.Night.SPELLS[k].label, line = g.words.magic[k][0], small = "Costs %d mana" % s.Night.SPELLS[k].cost, star = k in s.unlocked_spells, voice = "m_" + k})
	if mode in ["gather", "brew"]:
		# Only the three that help the most tonight get a star, and they come first
		for i in items.size(): items[i].rank = worth(items[i].foes) - i * 0.001
		items.sort_custom(func(a, b): return a.rank > b.rank)
		for i in items.size(): items[i].star = i < 3 and items[i].foes.size() > 0

## How many of tonight's foes this is good against.
func worth(foes: Array) -> int: return s.schedule.filter(func(e): return e.kind in foes).size()

## A good next thing to do, for whoever does not know where to start.
func idea() -> String:
	if s.hp <= 60 and locked("shop") == 0 and s.Night.SHOP.any(func(o): return o.id == "repair" and s.can_buy(o)): return "shop"
	if s.actions <= 0: return "door"
	if not Prep.ready_experiment(s).is_empty() and s.actions >= s.test_cost(): return "mix"
	if Ready.total(s) < 9: return "brew"
	if locked("read") == 0 and s.pages.size() < s.day - 1: return "read"
	return "gather" if s.active_essences.size() < s.day + 3 else "brew"

func item(id: String) -> Dictionary:
	for q in items: if q.id == id: return q
	return {}

# ---------------------------------------------------------------- the page
func locked(what: String) -> int:
	# The first time through, the workshop opens up night by night
	if s.bound_essences.size() > 0: return 0
	var n: int = {read = 2, turret = 2, shop = 2, deal = 4, tech = 4}.get(what, 0)
	if what in ["deal", "tech"]: return n if s.day < n else 0
	return n if maxi(s.furthest_night, s.day) < n else 0

func add(b: Button) -> Button:
	add_child(b)
	return b

func tap(sound := "tap") -> void: g.sounds.play(sound)

func build() -> void:
	for c in get_children(): c.queue_free()
	act = null
	keys = []
	if s == null: return
	if mode == "home": return home()
	fill()
	var top := 108.0
	add(Key.make(Rect2(20, 16, 84, 84), "back" if mode != "anchor" else "home", "", P.RED, func():
		tap()
		if mode == "anchor": g.go("title")
		else: open("home")))
	if mode == "mix": return mix()
	near = Rect2(size.x - 440, top + 8, 420, size.y - top - 28)
	list_at = Rect2(20, top + 8, size.x - 480, size.y - top - 28)
	if mode == "book":
		var tabs := [["bottles", "Bottles", P.BLUE], ["foes", "Foes", P.RED], ["magic", "Magic", P.PURPLE]]
		for i in 3:
			var b := add(Key.make(Rect2(size.x - 600 + i * 196, 18, 184, 76), "", tabs[i][1], tabs[i][2], func():
				tap()
				shelf = tabs[i][0]
				leaf = 0
				at = ""
				build()))
			b.picked = shelf == tabs[i][0]
			b.size_px = 30
	if items.is_empty(): return
	if at == "" or item(at).is_empty(): at = items[0].id
	# As many cards as fit, never smaller than a thumb
	var n := items.size()
	var cols := 3
	var rows := 1
	if n > 3:
		cols = clampi(int(list_at.size.x / 172), 3, 8)
		if n <= 6: cols = 3
		rows = 2 if n <= cols * 2 else 3
	var each := cols * rows
	if n > each: list_at.size.y -= 92
	var gap := 14.0
	var w := (list_at.size.x - gap * (cols - 1)) / cols
	var h := minf((list_at.size.y - gap * (rows - 1)) / rows, w * 1.35 if rows == 1 else 400.0)
	var pages := ceili(n / float(each))
	leaf = clampi(leaf, 0, pages - 1)
	for i in each:
		var j := leaf * each + i
		if j >= n: break
		var q: Dictionary = items[j]
		var r := Rect2(list_at.position + Vector2((i % cols) * (w + gap), int(i / cols) * (h + gap) + (maxf(0, (list_at.size.y - h) / 2 - 20) if rows == 1 else 0.0)), Vector2(w, h))
		var b := add(Key.make(r, "", "", Color("f3e2bd"), func(): choose(q.id)))
		b.picked = q.id == at
		b.set_meta("id", q.id)
		b.draw_more = card.bind(q, w, h)
		keys.append(b)
	if pages > 1:
		var y := size.y - 104
		add(Key.make(Rect2(20, y, 130, 84), "back", "", P.BLUE, func(): turn(-1)))
		add(Key.make(Rect2(20 + list_at.size.x - 130, y, 130, 84), "next", "", P.BLUE, func(): turn(1)))
	button()

func turn(d: int) -> void:
	tap()
	leaf = posmod(leaf + d, maxi(1, ceili(items.size() / float(maxi(1, keys.size() if leaf == 0 else shown())))))
	at = ""
	var keep_leaf := leaf
	build()
	if leaf != keep_leaf: leaf = keep_leaf
	if keys.size(): choose(keys[0].get_meta("id"), true)

func shown() -> int:
	var n := items.size()
	var cols := 3 if n <= 6 else clampi(int(list_at.size.x / 172), 3, 8)
	return cols * (1 if n <= 3 else 2 if n <= cols * 2 else 3)

func choose(id: String, quiet := false) -> void:
	if not quiet: tap()
	at = id
	for b in keys:
		b.picked = b.get_meta("id") == id
		b.queue_redraw()
	var v: String = item(id).get("voice", "")
	if v != "": g.say([v])
	else: g.sounds.hush()
	button()

func card(q: Button, m: Vector2, it: Dictionary, w: float, h: float) -> void:
	var dip := m.y - (h - 7) / 2
	var name_h := clampf(h * 0.24, 30, 62)
	var off: bool = it.get("off", false)
	P.fit(q, it.pic, Vector2(w / 2, dip + (h - name_h) / 2 + 2), Vector2(w - 26, h - name_h - 16), Color(0.16, 0.13, 0.25) if it.get("dark", false) else Color(1, 1, 1, 0.45) if off else Color.WHITE)
	P.text(q, it.name, Vector2(w / 2, h - name_h / 2 - 8 + dip), P.size_for(it.name, w - 20, 27), P.INK)
	if it.get("tag", "") != "":
		q.draw_circle(Vector2(w - 26, 28 + dip), 22, P.RED, true, -1, true)
		P.text(q, it.tag, Vector2(w - 26, 28 + dip), 26, P.CREAM)
	if it.star: P.star(q, Vector2(28, 30 + dip), 20)
	if it.has("price"):
		P.panel(q, Rect2(w / 2 - 52, 10 + dip, 104, 34), P.GOLD if not off else Color("cfc8b8"), false)
		P.fit(q, "g_coin", Vector2(w / 2 - 34, 27 + dip), Vector2(30, 30))
		P.text(q, str(it.price), Vector2(w / 2 + 12, 27 + dip), 26, P.INK)

## The button on the card that is up close.
func button() -> void:
	if act: act.queue_free()
	act = null
	for c in get_children(): if c.has_meta("extra"): c.queue_free()
	var it := item(at)
	if it.is_empty(): return
	var r := Rect2(near.position.x + 24, near.end.y - 118, near.size.x - 48, 98)
	var out: bool = s.actions <= 0
	match mode:
		"gather":
			act = Key.make(r, "", "Take it!", P.GREEN, func(): if s.choose_offer("gather", at): got(it, "u_got"))
			act.faint = out
		"brew":
			if half == "" or half == at:
				act = Key.make(r, "", "Brew %d" % s.brew_output(), P.GREEN, func(): if s.brew(at): got(it, "u_brewed"))
				if items.size() > 1 and not out:
					var two := Key.make(Rect2(r.position - Vector2(0, 90), Vector2(r.size.x, 78)), "", "Two kinds" if half == "" else "Pick the other one", P.TEAL, func():
						tap()
						half = at if half == "" else ""
						button())
					two.size_px = 28
					two.set_meta("extra", true)
					add(two)
			else:
				var total: int = s.split_brew_output()
				act = Key.make(r, "", "%d %s, %d %s" % [ceili(total / 2.0), half, total - ceili(total / 2.0), at], P.GREEN, func(): if s.brew_split(half, at): got(it, "u_brewed"))
			act.faint = out
		"read", "turret":
			act = Key.make(r, "", "Keep it!", P.GREEN, func(): if s.choose_offer(mode, at): got(it, "u_got"))
			act.faint = out
			if s.fate > 0 and not out:
				var dice := Key.make(Rect2(r.position - Vector2(0, 90), Vector2(r.size.x, 78)), "", "New ones  (%d)" % s.fate, P.PURPLE, func():
					if s.reroll(mode):
						tap("trade")
						at = ""
						g.keep()
						build()
					else: tap("knock"))
				dice.size_px = 28
				dice.set_meta("extra", true)
				add(dice)
		"shop":
			act = Key.make(r, "", "Buy it", P.GREEN, func():
				if s.buy(at):
					tap("coin")
					g.keep()
					var was := at
					build()
					at = was
				else:
					tap("knock")
					g.say(["u_poor"]))
			act.faint = it.off
		"deal":
			if s.night_contract != "":
				if s.night_contract != at: return
				act = Key.make(r, "", "Deal!", P.GOLD, func(): tap())
			else: act = Key.make(r, "", "It's a deal", P.GREEN, func():
				if s.accept_contract(at): got(it, "u_got"))
		"tech":
			if s.field_technique != "":
				if s.field_technique != at: return
				act = Key.make(r, "", "You have this", P.GOLD, func(): tap())
			else:
				act = Key.make(r, "", "Learn it", P.GREEN, func(): if s.learn_technique(at): got(it, "u_got"))
				act.faint = out
		"anchor": act = Key.make(r, "", "Keep it forever", P.GREEN, func():
			if not s.claim_anchor(at): return
			g.keep()
			g.reward(3)
			tap("win")
			g.carry_on())
	if act: add(act)

func got(it: Dictionary, line: String) -> void:
	tap("sparkle")
	g.keep()
	for e in s.events: if e.type == "synergy_discovered": it.line = "New trick: %s!" % s.Synergies.DATA[e.id].title
	s.events.clear()
	pop = {pic = it.pic, name = it.name, line = it.line, t = 0.0}
	g.say([line])
	open_quiet("home")

func open_quiet(what: String) -> void:
	mode = what
	leaf = 0
	at = ""
	half = ""
	pot = []
	build()

# ---------------------------------------------------------------- the workshop
func home() -> void:
	add(Key.make(Rect2(20, 16, 84, 84), "home", "", P.RED, func():
		tap()
		g.go("title")))
	var set_of := [["brew", "b_Steam", P.GREEN], ["gather", "i_Air", P.TEAL], ["mix", "cauldron", P.PURPLE], ["read", "g_book", P.RED], ["turret", "g_whole", P.ORANGE], ["shop", "g_coin", P.GOLD]]
	var gap := 16.0
	var w := (size.x - 40 - gap * 5) / 6
	var y := 118.0
	var h := (size.y - y) * 0.42
	for i in 6: station(set_of[i], Rect2(20 + i * (w + gap), y, w, h))
	var y2 := y + h + 18
	var h2 := (size.y - y2) * 0.44
	var w2 := (size.x - 40 - gap * 5) / 6
	station(["tonight", "", Color("2a2550")], Rect2(20, y2, w2 * 3 + gap * 2, h2))
	station(["deal", "g_scroll", P.PINK], Rect2(20 + (w2 + gap) * 3, y2, w2, h2))
	station(["tech", "g_dice", P.BLUE], Rect2(20 + (w2 + gap) * 4, y2, w2, h2))
	station(["book", "g_book", Color("8a5a3a")], Rect2(20 + (w2 + gap) * 5, y2, w2, h2))
	var y3 := y2 + h2 + 18
	var go_on := add(Key.make(Rect2(size.x - 380, y3, 360, size.y - y3 - 16), "", "", P.GREEN, func():
		tap("bong")
		g.go("field")))
	go_on.picked = idea() == "door"
	go_on.set_meta("id", "door")
	go_on.draw_more = func(q, m):
		P.fit(q, "tower", Vector2(62, m.y), Vector2(90, q.size.y - 26))
		P.text(q, "Guard the", Vector2(232, m.y - 24), 34, P.CREAM)
		P.text(q, "tower!", Vector2(232, m.y + 18), 42, P.CREAM)

func station(q: Array, r: Rect2) -> void:
	var what: String = q[0]
	var shut := locked(what)
	var b := add(Key.make(r, "", "", q[2], func():
		if shut:
			tap("knock")
			g.say(["u_locked"])
		else:
			tap()
			open(what)))
	b.set_meta("id", what)
	b.faint = shut > 0
	b.picked = what == idea()
	b.draw_more = func(z: Button, m: Vector2):
		var dip := m.y - (r.size.y - 7) / 2
		var tall := r.size.y - 74
		if what == "tonight":
			P.text(z, "Tonight", Vector2(76, 34 + dip), 32, P.CREAM)
			# The new faces first, then the biggest crowds. Tap to see everybody
			var list: Array = s.night_forecast()
			var met: Array = g.set_up.get("met", [])
			list.sort_custom(func(a, c): return [a.kind in met, -a.count] < [c.kind in met, -c.count])
			var more: int = maxi(0, list.size() - 6)
			if list.any(func(a): return not a.kind in met):
				P.star(z, Vector2(176, 33 + dip), 12)
				P.text(z, "new", Vector2(212, 34 + dip), 24, P.CREAM)
			if more: P.text(z, "and %d more" % more, Vector2(r.size.x - 84, 34 + dip), 24, P.CREAM)
			list = list.slice(0, 6)
			var each := minf(100, (r.size.x - 30) / maxi(1, list.size()))
			for i in list.size():
				var c := Vector2(20 + each * (i + 0.5), 58 + (r.size.y - 76) / 2 + dip)
				P.fit(z, "f_" + list[i].kind, c, Vector2(each - 4, r.size.y - 78))
				P.text(z, "x%d" % list[i].count, Vector2(c.x + each * 0.3, r.size.y - 24 + dip), 24, P.CREAM)
				if not list[i].kind in met: P.star(z, c + Vector2(-each * 0.3, -r.size.y * 0.2), 13)
			return
		P.fit(z, q[1], Vector2(r.size.x / 2, 14 + tall / 2 + dip), Vector2(r.size.x - 40, tall - 16), Color(1, 1, 1, 0.35 if shut else 1.0))
		if what == "mix": P.fit(z, "g_steam", Vector2(r.size.x / 2, 34 + dip + (0.0 if P.calm else sin(t * 2) * 5)), Vector2(64, 50), Color(1, 1, 1, 0.8))
		P.text(z, {deal = "Deal", tech = "Trick", book = "Book"}.get(what, NAMES[what]), Vector2(r.size.x / 2, r.size.y - 52 + dip), 34, P.INK if q[2] == P.GOLD else P.CREAM)
		var sub: String = SUB[what] % s.brew_output() if what == "brew" else SUB[what]
		P.text(z, sub, Vector2(r.size.x / 2, r.size.y - 24 + dip), P.size_for(sub, r.size.x - 16, 21, 14), P.INK if q[2] == P.GOLD else P.CREAM)
		if what == idea(): P.text(z, "Good idea!", Vector2(r.size.x / 2 - 18, 20 + dip), 21, P.INK, true)
		if shut: P.text(z, "Night %d" % shut, Vector2(r.size.x / 2, 14 + tall / 2 + dip), 30, P.INK, true)
		elif what in ["brew", "gather", "mix", "read", "turret", "tech"] and not (what == "tech" and s.field_technique != ""): P.fit(z, "g_candle" if s.actions > 0 and not (what == "mix" and s.test_cost() == 0) else "g_candle_out", Vector2(r.size.x - 26, 32 + dip), Vector2(46, 46))
		if what == "deal" and s.night_contract != "" or what == "tech" and s.field_technique != "": P.star(z, Vector2(30, 32 + dip), 20)

# ---------------------------------------------------------------- the cauldron
func mix() -> void:
	var cols := 4 if items.size() <= 16 else 5 if items.size() <= 25 else 6
	var wide := size.x * 0.52 - 30
	var rows := maxi(3, ceili(items.size() / float(cols)))
	var gap := 12.0
	var w := (wide - gap * (cols - 1)) / cols
	var h := minf(w, (size.y - 130 - gap * (rows - 1)) / rows)
	for i in items.size():
		var q: Dictionary = items[i]
		var b := add(Key.make(Rect2(20 + (i % cols) * (w + gap), 118 + int(i / cols) * (h + gap), w, h), "", "", Color("f3e2bd"), func(): drop(q.id)))
		b.picked = q.id in pot
		b.set_meta("id", q.id)
		b.draw_more = card.bind(q, w, h)
		keys.append(b)
	var x := size.x * 0.52 + 20
	var m := add(Key.make(Rect2(x + 30, size.y - 118, size.x - x - 160, 98), "", "Mix!", P.GREEN, stir))
	m.size_px = 46
	m.faint = pot.size() < 2 or s.actions < s.test_cost() or tried(pot) != ""
	act = m
	add(Key.make(Rect2(size.x - 118, size.y - 118, 98, 98), "bulb", "", P.PURPLE, func():
		# A pair that makes something, when there is one
		var q: Dictionary = Prep.ready_experiment(s)
		if q.is_empty():
			tap("knock")
			g.say(["u_gather"])
			return
		tap("sparkle")
		pot = q.ingredients.duplicate()
		build()))

func tried(p: Array) -> String:
	if p.size() < 2: return ""
	var a := p.duplicate()
	a.sort()
	return s.tried_combos.get("+".join(a), "")

func drop(k: String) -> void:
	if k in pot: pot.erase(k)
	else:
		if pot.size() >= 2: pot.pop_front()
		pot.append(k)
		tap("splash")
	if tried(pot) != "": g.say(["u_known"])
	build()

func stir() -> void:
	if pot.size() < 2 or s.actions < s.test_cost():
		tap("knock")
		return
	var a: String = pot[0]
	var b: String = pot[1]
	var made: String = s.test_combo(a, b)
	if made in ["Unavailable", "Already recorded"]:
		tap("knock")
		return
	g.keep()
	if made == "No stable recipe":
		tap("boing")
		pop = {pic = "g_steam", name = "Poof!", line = "Nothing new. You keep one bottle of each.", t = 0.0}
		g.say(["u_nothing"])
	else:
		tap("win")
		pop = {pic = "b_" + made, name = s.POTIONS[made].label, line = g.words.potions[made][0], t = 0.0, big = true}
		g.say(["u_made", "p_" + made])
	open_quiet("home")

# ---------------------------------------------------------------- drawing
func _process(d: float) -> void:
	t += d
	if not pop.is_empty():
		pop.t += d
		if pop.t > (12.0 if pop.has("big") else 7.0): pop = {}
		if not over: make_over()
	if over: over.queue_redraw()
	if over and pop.is_empty():
		over.queue_free()
		over = null
	queue_redraw()
	if mode == "home": for c in get_children(): if c.get_meta("id", "") == "mix": c.queue_redraw()

var over: Control
func make_over() -> void:
	over = Control.new()
	over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	over.z_index = 10
	over.mouse_filter = MOUSE_FILTER_STOP
	over.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and pop.get("t", 0) > 0.35: pop = {})
	over.draw.connect(func():
		if pop.is_empty(): return
		var c := size / 2
		var q := minf(1, pop.t * 4)
		over.draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.08, 0.2, 0.55 * q))
		for i in 14:
			var a := TAU * i / 14 + (0.0 if P.calm else t * 0.4)
			over.draw_colored_polygon(PackedVector2Array([c - Vector2(0, 40), c - Vector2(0, 40) + Vector2.from_angle(a - 0.1) * 420 * q, c - Vector2(0, 40) + Vector2.from_angle(a + 0.1) * 420 * q]), Color(P.GOLD, 0.28))
		P.panel(over, Rect2(c - Vector2(290, 215) * q, Vector2(580, 430) * q), P.CREAM)
		P.fit(over, pop.pic, c - Vector2(0, 74), Vector2(230, 230) * q * (1.0 + 0.12 * maxf(0, sin(pop.t * 5) * (1 - pop.t))))
		if q < 1: return
		P.text(over, pop.name, c + Vector2(0, 74), P.size_for(pop.name, 520, 50), P.RED)
		P.para(over, pop.line, Rect2(c.x - 250, c.y + 110, 500, 88), 28, P.INK, true)
		if pop.t > 1.2: P.text(over, "Tap to go on", c + Vector2(0, 252), 26, P.CREAM))
	add_child(over)

func _draw() -> void:
	if s == null: return
	var bg := P.pic("shop")
	var z := maxf(size.x / bg.get_width(), size.y / bg.get_height())
	draw_texture_rect(bg, Rect2((size.x - bg.get_width() * z) / 2, 0, bg.get_width() * z, bg.get_height() * z), false, Color(0.82, 0.8, 0.9) if mode == "home" else Color(0.6, 0.56, 0.72))
	head()
	if mode == "home": return belt()
	if mode == "mix": return kettle()
	if at != "": closeup(item(at))

func head() -> void:
	var words: String = "Night %d of 9" % s.day if mode == "home" else NAMES[mode]
	P.title(self, words, Vector2(126 + P.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x * 0.56, 58), 54, t)
	if mode == "home":
		# The name this run is for
		var at_x := 126 + P.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x * 1.12 + 24
		P.panel(self, Rect2(at_x, 24, 66, 66), P.CREAM)
		P.fit(self, "i_" + s.route, Vector2(at_x + 33, 57), Vector2(54, 54))
	if mode in ["book", "anchor"]: return
	var x := size.x - 20
	x = chip(x, "g_coin", str(int(s.gold)), P.GOLD)
	x = chip(x, "g_heart", str(ceili(s.hp)), P.RED)
	# The candles that are left
	var most: int = maxi(2 + int(s.bonuses.get("night_actions", 0)), s.actions)
	for i in most: P.fit(self, "g_candle" if most - i <= s.actions else "g_candle_out", Vector2(x - 40 - i * 56, 54 + (0.0 if P.calm else sin(t * 3 + i) * 2)), Vector2(76, 80))
	if mode in ["home", "gather", "brew", "read", "turret", "mix", "tech"]: P.text(self, ["No candles left", "1 thing to do", "2 things to do", "3 things to do"][mini(3, s.actions)], Vector2(x - 40 - (most - 1) * 28, 102), 21, P.INK, true)

func chip(x: float, pic: String, words: String, col: Color) -> float:
	var w := 74 + P.wide(words, 32)
	P.panel(self, Rect2(x - w, 24, w, 66), P.CREAM)
	P.fit(self, pic, Vector2(x - w + 34, 57), Vector2(50, 50))
	P.text(self, words, Vector2(x - w + 62 + (w - 72) / 2, 57), 32, col.darkened(0.15))
	return x - w - 12

func belt() -> void:
	# The bottles that are packed, on a shelf at the bottom
	var y := size.y - 16 - 0.0
	var h := (size.y - 118) * 0.58 * 0.56 - 44
	var r := Rect2(20, size.y - 16 - h, size.x - 420, h)
	P.panel(self, r, Color("8a5a3a"))
	P.panel(self, r.grow_individual(-8, -8, -8, -8), Color("6b4228"), false)
	var list: Array = s.stock.keys().filter(func(k): return s.stock[k] > 0)
	list.sort_custom(func(a, b): return s.stock[a] > s.stock[b])
	var each := minf(minf(h - 10, 104), (r.size.x - 30) / maxi(1, list.size()))
	for i in list.size():
		var c := Vector2(r.position.x + 18 + each * (i + 0.5), r.get_center().y)
		P.fit(self, "b_" + list[i], c, Vector2(each - 4, h - 22))
		draw_circle(c + Vector2(each * 0.3, h * 0.26), 15, P.RED, true, -1, true)
		P.text(self, str(int(s.stock[list[i]])), c + Vector2(each * 0.3, h * 0.26), 20, P.CREAM)

func closeup(it: Dictionary) -> void:
	if it.is_empty(): return
	var r := near
	P.panel(self, r, P.CREAM)
	var x := r.position.x + 26
	var w := r.size.x - 52
	var y := r.position.y + 18
	var big := clampf(r.size.y * 0.27, 110, 190)
	P.fit(self, it.pic, Vector2(r.get_center().x, y + big / 2), Vector2(w, big), Color(0.16, 0.13, 0.25) if it.get("dark", false) else Color.WHITE)
	y += big + 26
	P.text(self, it.name, Vector2(r.get_center().x, y), P.size_for(it.name, w, 42), P.RED)
	y += 32
	y += P.para(self, it.line, Rect2(x, y, w, 104), 27, P.INK, true) + 8
	if it.get("good", "") != "": y += P.para(self, "Good for " + it.good + ".", Rect2(x, y, w, 60), 21, P.GREEN.darkened(0.15), true) + 6
	if it.has("link"): links(it.link, Vector2(r.get_center().x, y + 28), w)
	elif it.get("foes", []).size():
		var n: int = mini(5, it.foes.size())
		P.text(self, "Tonight:", Vector2(x + 48, y + 26), 22, P.GREY)
		for i in n: P.fit(self, "f_" + it.foes[i], Vector2(x + 130 + i * 56, y + 26), Vector2(54, 54))
	elif it.get("small", "") != "":
		# The exact numbers, for those who want them, when there is room above the buttons
		var end := r.end.y - 16
		if act: end = act.position.y - 6
		for c in get_children(): if c.has_meta("extra") and not c.is_queued_for_deletion(): end = minf(end, c.position.y - 6)
		var words: String = it.small.replace(" with continuous targets", "").replace("px", "").replace("→", "to").replace(" · ", ", ").trim_suffix(", ")
		if end - y > 24: P.para(self, words, Rect2(x, y, w, end - y), 19, P.GREY, true, 14)

## What a new thing could be mixed with.
func links(k: String, c: Vector2, _w: float) -> void:
	var list := []
	for q in s.Night.RECIPES:
		if not k in q.ingredients: continue
		var other: String = q.ingredients[1] if q.ingredients[0] == k else q.ingredients[0]
		list.append([other, q.id if s.known_recipes.get(q.id, false) else "", other in s.active_essences])
	list.sort_custom(func(a, b): return a[2] and not b[2])
	for i in mini(2, list.size()):
		var x := c.x + (i - (mini(2, list.size()) - 1) / 2.0) * 186
		var a: float = 1.0 if list[i][2] else 0.35
		P.fit(self, "i_" + k, Vector2(x - 58, c.y), Vector2(42, 42), Color(1, 1, 1, a))
		P.text(self, "+", Vector2(x - 28, c.y), 30, Color(P.INK, a))
		P.fit(self, "i_" + list[i][0], Vector2(x + 2, c.y), Vector2(42, 42), Color(1, 1, 1, a))
		if list[i][1] != "": P.fit(self, "b_" + list[i][1], Vector2(x + 56, c.y), Vector2(52, 52), Color(1, 1, 1, a))
		else: P.text(self, "= ?", Vector2(x + 52, c.y), 32, Color(P.RED, a))

func kettle() -> void:
	var c := Vector2(size.x * 0.76 - 6, size.y * 0.55)
	var w := minf(size.x * 0.42, 500)
	var h := w * 470 / 560
	draw_texture_rect(P.pic("cauldron"), Rect2(c.x - w / 2, c.y - h * 0.42, w, h), false)
	var col := Color("8fc0c4")
	if pot.size() == 1: col = s.POTIONS[pot[0]].color
	elif pot.size() == 2: col = s.POTIONS[pot[0]].color.lerp(s.POTIONS[pot[1]].color, 0.5)
	draw_texture_rect(P.pic("brew"), Rect2(c.x - w / 2, c.y - h * 0.42, w, h), false, col)
	var top := c.y - h * 0.42 + h * 130 / 470
	if not P.calm:
		for i in 7:
			var f := fposmod(t * 0.6 + i * 0.143, 1.0)
			draw_colored_polygon(P.snipped(Vector2(c.x + (i - 3) * w * 0.095, top - f * 70), 13 * (1 - f) + 4, 9), Color(col.lightened(0.25), 0.85 * (1 - f)))
	for i in 2:
		var p := Vector2(c.x + (i * 2 - 1) * 92, top - 108 + (0.0 if P.calm else sin(t * 2.4 + i * 2) * 8))
		if i < pot.size(): P.fit(self, "i_" + pot[i], p, Vector2(124, 124))
		else:
			P.ring(self, p, 50, Color(P.CREAM, 0.7), 5)
			P.text(self, "?", p, 54, Color(P.CREAM, 0.8))
	P.text(self, "+", Vector2(c.x, top - 108), 50, P.CREAM)
	var was := tried(pot)
	if was != "": P.text(self, "You know this one" if was != "No stable recipe" else "That made nothing", Vector2(c.x, c.y + h * 0.3), 30, P.INK, true)
