extends Control

## Game screens, run checkpoints and touch controls.
## Every player has their own runs, bests and stickers.
var SAVE_PATH: String:
	get: return Save.folder() + "blocky.json"
## The Mitchell Fam Games home screen, when the game was opened from there.
var app: Node = null

var view: String = "home"
var settings_return_view: String = "home"
var chosen_mode: int = 0
var run: Dictionary = {}
var g: Dictionary = {}
var save_data: Dictionary = {
	"best": [0, 0, 0, 0],
	"found": [],
	"settings": {"sfx": true, "music": true, "beacon_sfx": true, "tts": true, "reduced_motion": false},
	"active_run": {},
	"active_g": {}
}

var audio: CraftAudio = null
var paper: BoardPaper = null
var pilot_stage: PilotStage = null
var board_overlay: Control = null
var block_fx: BlockEffects = BlockEffects.new()
var pending_legendary_celebration: bool = false
var anim_time: float = 0.0
var idle_time: float = 0.0
var dirty: bool = true

var toast_msg: String = ""
var toast_timer: float = 0.0
var pilot_quip: String = ""
var pilot_quip_timer: float = 0.0
var pilot_react_timer: float = 0.0
var snap_anim_timer: float = 0.0
var snap_cells: Array = []
var score_index := -1
var score_page := 0
var active_popups: Array = []
var clear_bursts: Array = [] # [{pos, vel, col, life, max_life, size}]
var fail_reason: String = "Out of moves!"
var last_stars: int = 2
var card_voice: AudioStreamPlayer = null

# Active sticker scrapbook drawer & tap-to-inspect modal
var sticker_drawer_open: bool = false
var drawer_page: int = 0
var sticker_scroll_x: float = 0.0
var inspected_card_id: int = -1
var vault_page: int = 0

# Hint highlight on board
var hint_slot: int = -1
var hint_cells: Dictionary = {}

# Mouse hover & thumb tooltip state
var tooltip_zones: Array = []          # [{rect, title, desc, sticker_id}]
var hover_tooltip: Dictionary = {}     # live cursor/thumb hover tooltip
var sticky_tooltip: Dictionary = {}    # tapped board-special tooltip (stays briefly above thumb)
var sticky_tooltip_timer: float = 0.0
var thumb_scrubbing_board: bool = false
var drag_hold_time: float = 0.0

# Interactive hit-targets rebuilt every draw pass
var hit_rects: Array = []
var overlay_hit_rects: Array = []
var board_rect: Rect2 = Rect2()
var board_inner_rect: Rect2 = Rect2()
var board_cell: float = 40.0
var board_origin: Vector2 = Vector2.ZERO
var tray_y_pos: float = 900.0
var tray_rects: Array[Rect2] = []

# Drag-and-drop state
var dragging_slot: int = -1
var touch_drag := false
var drag_pos: Vector2 = Vector2.ZERO
var drag_start_pos: Vector2 = Vector2.ZERO
var drag_moved: bool = false
var hover_grid: Vector2i = Vector2i(-1, -1)
var hover_valid: bool = false
var hover_clear_cells: Dictionary = {}

func _ready() -> void:
	CraftFonts.ensure_loaded()
	CraftTextures.dress(Save.wearing("block"))
	CraftDraw.place = Save.wearing("sky")
	CardCatalog.get_cards()
	BoardGeo.get_all()
	Pieces.get_shapes()
	_load_save()
	# Music and voice are switched once, for all three games
	save_data["settings"]["music"] = Save.on("music")
	save_data["settings"]["tts"] = Save.on("voice")

	audio = CraftAudio.new()
	var st_init: Dictionary = save_data.get("settings", {})
	audio.set_sfx_enabled(bool(st_init.get("sfx", true)))
	audio.set_music_enabled(bool(st_init.get("music", true)))
	audio.set_beacon_sfx_enabled(bool(st_init.get("beacon_sfx", true)))
	add_child(audio)

	# The inside of the box, with the wooden blocks
	paper = BoardPaper.new()
	paper.visible = false
	add_child(paper)

	# Native Godot 2.5D animated cutout Pilot stage (stands on cardboard podiums above board!)
	pilot_stage = PilotStage.new()
	pilot_stage.audio_ref = audio
	pilot_stage.set_reduced_motion(bool(st_init.get("reduced_motion", false)) or Crumbs.simple > 1)
	add_child(pilot_stage)

	# Top overlay layer rendering above the board & PilotStage (stickers, tooltips, dragged pieces, modals)
	# Note: Pilot.tscn sprites use z_as_relative = false (z_index 0..26), so keep board_overlay at z_index = 50!
	board_overlay = Control.new()
	board_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_overlay.z_index = 50
	board_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	board_overlay.draw.connect(_draw_board_overlay)
	add_child(board_overlay)
	move_child(paper, 0)
	move_child(pilot_stage, 1)

	_mark_dirty()

func _pilot_portrait(idx: int) -> Texture2D:
	if idx >= 0 and idx < CraftTextures.art_pilots.size():
		return CraftTextures.art_pilots[idx]
	return null

## How far the notch reaches down. Android is only asked when the window changes, a moment later once more, and never while drawing:
## asking on every frame reads the phone's window from the wrong thread sixty times a second, and that could stop the whole app.
var notch := 0
var notch_for := Vector2i.ZERO
var notch_wait := 0.0
func _look_for_notch(delta: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var now := get_window().size
	if now != notch_for:
		notch_for = now
		notch_wait = 0.6
	elif notch_wait > 0.0:
		notch_wait -= delta
		if notch_wait <= 0.0:
			notch = maxi(0, DisplayServer.get_display_safe_area().position.y)
			_mark_dirty()

func _safe_top_inset(vp: Vector2) -> float:
	if notch <= 0 or notch_for.y <= 1: return 0.0
	return clampf(notch * (vp.y / notch_for.y), 0.0, 56.0)

## What was going on, for the problem report.
var beat := 0
func trail() -> String:
	var music := audio.where() if audio != null else ""
	return "idle %.1f, moves %d, board %d, dragging %s, %s" % [idle_time, int(g.get("moves", 0)) if not g.is_empty() else 0, int(g.get("board", -1)) if not g.is_empty() else -1, dragging_slot >= 0, music]

func _mark_dirty() -> void:
	dirty = true
	queue_redraw()
	if board_overlay != null:
		board_overlay.queue_redraw()

func _process(delta: float) -> void:
	_look_for_notch(delta)
	var needs_redraw := false
	var reduced := bool(save_data.get("settings", {}).get("reduced_motion", false))

	if not reduced:
		anim_time += delta
		if view == "home" or view == "play" or view == "reward" or view == "victory":
			needs_redraw = true
	else:
		anim_time += delta

	if parade_t < 4.0:
		parade_t += delta
		needs_redraw = true
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		needs_redraw = true
	if pilot_quip_timer > 0.0:
		pilot_quip_timer = maxf(0.0, pilot_quip_timer - delta)
		needs_redraw = true
	if pilot_react_timer > 0.0:
		pilot_react_timer = maxf(0.0, pilot_react_timer - delta)
		needs_redraw = true
	if snap_anim_timer > 0.0:
		snap_anim_timer = maxf(0.0, snap_anim_timer - delta)
		needs_redraw = true
	if sticky_tooltip_timer > 0.0:
		sticky_tooltip_timer = maxf(0.0, sticky_tooltip_timer - delta)
		if sticky_tooltip_timer <= 0.0:
			sticky_tooltip.clear()
		needs_redraw = true

	# Update dynamic per-block visual effects (rockets, UFO beams, shattering wood chunks, flames, ice shards, shake!)
	if block_fx != null and not g.is_empty():
		block_fx.update(delta, g)
		if block_fx.is_active() or view == "play":
			needs_redraw = true

	# Update paper-star clear celebration bursts
	if not clear_bursts.is_empty():
		var alive: Array = []
		for pt in clear_bursts:
			pt["life"] = float(pt["life"]) - delta
			if float(pt["life"]) > 0.0:
				pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
				pt["vel"] = (pt["vel"] as Vector2) + Vector2(0.0, 260.0 * delta)
				alive.append(pt)
		clear_bursts = alive
		needs_redraw = true

	# Long-press on a coaster piece shows its special tooltip right above thumb!
	if dragging_slot >= 0 and not drag_moved:
		drag_hold_time += delta
		if drag_hold_time >= 0.30 and hover_tooltip.is_empty():
			var tip := _lookup_tooltip_at(drag_start_pos)
			if not tip.is_empty():
				hover_tooltip = tip
				_say_tip(tip)
				needs_redraw = true

	if view == "play" and not g.is_empty() and not sticker_drawer_open and inspected_card_id < 0 and score_index < 0:
		idle_time += delta
		if idle_time > 10.0 and idle_time - delta <= 10.0:
			needs_redraw = true
		if int(g["mode"]) == 2:
			needs_redraw = true
			var prev_clock := float(g.get("clock", 60.0))
			var timed_out := GameEngine.tick_clock(g, delta)
			if prev_clock > 12.0 and float(g.get("clock", 60.0)) <= 12.0 and pilot_stage != null:
				pilot_stage.on_event("board_pressure", {"nearly_full": true})
			if timed_out:
				fail_reason = "Time's up!"
				_check_stage_end()

	if not act.is_empty() or not shown.is_empty(): needs_redraw = true
	_move_crew(delta)
	if view == "play" and int(g.get("mode", 1)) == 0 and idle_time > 14.0 and idle_time - delta <= 14.0 and hint_slot < 0 and act.is_empty(): _nudge()
	if view == "play" and not g.is_empty(): _move_hand(delta)
	elif not hand.is_empty(): hand = {}
	if not hand.is_empty() or view == "play" and lively(): needs_redraw = true

	if save_wait > 0.0:
		save_wait -= delta
		if save_wait <= 0.0 or snap_anim_timer <= 0.0 and clear_bursts.is_empty() and not block_fx.is_active(): _write_save()

	# On a phone where this game stopped before, less is drawn: half as often, or only now and then.
	# But never while blocks burst, land or fly: those moments are short, and they have to be smooth.
	beat += 1
	if Crumbs.simple and not lively() and beat % (2 if Crumbs.simple == 1 else 6): needs_redraw = false

	if dragging_slot >= 0 or dirty:
		needs_redraw = true
		dirty = false

	if needs_redraw:
		queue_redraw()
		if board_overlay != null:
			board_overlay.queue_redraw()

# ---- the friend on the podium: shows a sticker that works, points at a good place, and comes down to the board to help
var act := {}                          # {t, cells, gone, auto}
var shown: Array = []                  # the stickers that just worked: [{id, label, t}]
var picked := -1                       # the sticker that was tapped once, on the page with three of them

func help_ready() -> bool: return view == "play" and int(g.get("mode", 1)) == 0 and int(g.get("help", 0)) >= GameEngine.HELP_AT and act.is_empty()

## Nothing was tapped for a while: the friend looks at a place that fits, and it glows.
func _nudge() -> void:
	var m: Variant = GameEngine.best_move(g)
	if m == null: return
	hint_slot = int(m[0])
	hint_cells.clear()
	var geo := BoardGeo.get_board(int(g["board"]))
	for a in g["tray"][hint_slot]: hint_cells[(int(m[1]) + int(a["x"])) + geo.size * (int(m[2]) + int(a["y"]))] = true
	if pilot_stage != null and pilot_stage.primary_actor != null and paper != null: pilot_stage.primary_actor.set_look_target(paper.project_cell_top_center(int(m[1]), int(m[2]), geo.size))

func _start_help(auto: bool) -> void:
	if not act.is_empty(): return
	var cells := GameEngine.help_cells(g)
	if cells.is_empty() and not auto: return
	if block_fx != null: block_fx.finish_before_next_move()
	dragging_slot = -1
	hint_slot = -1
	hint_cells.clear()
	act = {t = 0.0, cells = cells, gone = 0, auto = auto}
	_cheer("bb_help_%d" % int(g["pilot"]))
	if pilot_stage != null:
		pilot_stage.set_dragging(false)
		pilot_stage.on_event("special_activated", {"combo": 2})
	if _calm(): act.t = 9.0

const FLY := 0.7
const WORK := 1.3
func _move_crew(delta: float) -> void:
	if not shown.is_empty():
		shown[0].t += delta
		if shown[0].t > (1.5 if shown.size() == 1 else 0.8): shown.pop_front()
	if act.is_empty(): return
	if g.is_empty() or not view in ["play", "pause", "settings"]:
		_help_over()
		return
	if view != "play": return
	act.t += minf(delta, 0.05)
	var cells: PackedInt32Array = act.cells
	var geo := BoardGeo.get_board(int(g["board"]))
	var due := int(clampf((act.t - FLY) / WORK, 0.0, 1.0) * cells.size() + 0.001)
	while act.gone < due:
		var i := cells[act.gone]
		act.gone += 1
		var tile: Variant = g["b"][i]
		if tile == null: continue
		g["b"][i] = null
		(g["armor"] as Dictionary).erase(i)
		if block_fx != null and paper != null:
			var r := paper.project_top_rect(geo.gx(i), geo.gy(i), geo.size)
			block_fx._spawn_wood_shatter(r, int(tile["c"]), r.get_center() + Vector2(0, r.size.y), 1.0, 0.0, false)
		if audio != null and act.gone % 2 == 1: audio.play_wood_drop()
	if pilot_stage != null and paper != null: pilot_stage.away = _help_pose(geo)
	if act.t >= FLY * 2 + WORK: _help_over()
	_mark_dirty()

func _help_over() -> void:
	if act.is_empty(): return
	var cells: PackedInt32Array = act.cells
	act = {}
	if pilot_stage != null: pilot_stage.away = {}
	if g.is_empty(): return
	GameEngine.crew_help(g, cells)
	if pilot_stage != null: pilot_stage.on_event("board_pressure", {"nearly_full": false})
	idle_time = 0.0
	_write_save()
	_mark_dirty()

## Where the friend is, and how he moves while he works.
func _help_pose(geo: BoardGeo) -> Dictionary:
	var cells: PackedInt32Array = act.cells
	if cells.is_empty(): return {}
	var spot := func(i: int) -> Vector2: return paper.project_cell_top_center(geo.gx(i), geo.gy(i), geo.size)
	var who := int(g["pilot"])
	var first: Vector2 = spot.call(cells[0])
	var last: Vector2 = spot.call(cells[-1])
	var mid := Vector2.ZERO
	for i in cells: mid += spot.call(i) as Vector2
	mid /= cells.size()
	var w := clampf((act.t - FLY) / WORK, 0.0, 1.0)
	var at := mid
	var turn := 0.0
	var big := 1.3
	match who:
		0: at = mid + Vector2(sin(act.t * 20.0) * 5.0, 44.0 - absf(sin(act.t * 13.0)) * 16.0)   # he hops while Jack digs
		1:   # flies along the row
			at = first.lerp(last, w) + Vector2(0, 14.0 + sin(act.t * 9.0) * 5.0)
			turn = 0.22
		2: at = first.lerp(last, w) + Vector2(sin(act.t * 7.0) * 7.0, 20.0)
		3: at = (spot.call(cells[mini(cells.size() - 1, int(w * cells.size()))]) as Vector2) + Vector2(0, 34.0)
		4:   # slides on his belly
			var left := first
			var right: Vector2 = spot.call(cells[0])
			for i in cells: right = right if (spot.call(i) as Vector2).x < right.x else spot.call(i)
			at = left.lerp(right, w) + Vector2(-46.0, 20.0)
			turn = 1.35
		_:   # glides in a big loop
			at = mid + Vector2.from_angle(w * TAU - PI / 2) * Vector2(110, 80) + Vector2(0, 40)
			turn = sin(w * TAU) * 0.3
	var home := _podium_top()
	if act.t < FLY:
		var f := smoothstep(0.0, 1.0, act.t / FLY)
		return {at = home.lerp(at, f) - Vector2(0, sin(f * PI) * 60.0), size = lerpf(1.0, big, f), turn = turn * f}
	if act.t > FLY + WORK:
		var f := smoothstep(0.0, 1.0, (act.t - FLY - WORK) / FLY)
		return {at = at.lerp(home, f) - Vector2(0, sin(f * PI) * 60.0), size = lerpf(big, 1.0, f), turn = turn * (1.0 - f)}
	return {at = at, size = big, turn = turn}

var podium := Rect2()
func _podium_top() -> Vector2: return Vector2(podium.get_center().x, podium.position.y + 7.0)

## The goal of a board for a child who can not read yet: a light for every line, and three stars that fill up.
func _draw_kids_goal(r: Rect2) -> void:
	CraftDraw.draw_torn_kraft_strip(self, r, true, "", 21, true, true, -1.0)
	var part := clampf(float(g["score"]) / maxf(1.0, 2.0 * float(g["target"])), 0.0, 1.0)
	var bar := Rect2(r.position + Vector2(26, r.size.y / 2 - 6), Vector2(r.size.x - 58, 12))
	draw_rect(bar.grow(2), Color("#7d5a38"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * part, bar.size.y)), Color("#f2b632"))
	var have := StageGen.stars(g)
	for i in 3:
		var c := Vector2(bar.position.x + bar.size.x * i / 2.0, bar.get_center().y)
		draw_circle(c, 17.0, Color("#7d5a38") if i >= have else Color("#fff3c4"))
		if i < have: CraftDraw.draw_foil_star(self, c, 15.0)
		else: draw_circle(c, 13.0, Color("#a98660"))
	# The lines
	var n := int(g.get("line_goal", 0))
	var w := minf(58.0, (r.size.x - 10.0) / n - 8.0)
	for i in n:
		var q := Rect2(r.get_center().x + (i - n / 2.0) * (w + 8.0) + 4.0, r.end.y + 8.0, w, w / 3.0)
		var lit := i < int(g["lines"])
		draw_rect(q.grow(3), Color("#f2b632") if lit else Color(0.1, 0.16, 0.24, 0.75))
		for k in 3:
			var b := Rect2(q.position + Vector2(k * w / 3.0, 0), Vector2.ONE * w / 3.0).grow(-1)
			if lit: StickerPic.block(self, b, "rgb"[k])
			else: draw_rect(b, Color(0.9, 0.86, 0.76, 0.28))
	_add_hit(Rect2(r.position, Vector2(r.size.x, r.size.y + 34)), "score_history")

## The sticker that just worked is held up over the friend.
func _draw_shown(ci: CanvasItem) -> void:
	if shown.is_empty() or podium.size.x < 1: return
	var s: Dictionary = shown[0]
	var f := 1.0 if _calm() else minf(1.0, s.t * 5.0)
	var grow := f + 0.25 * sin(f * PI)
	var c := podium.position + Vector2(podium.size.x * 0.5, -140.0)
	ci.draw_circle(c + Vector2(2, 4), 33.0 * grow, Color(0, 0, 0, 0.25))
	ci.draw_circle(c, 33.0 * grow, Color("#f2b632"))
	ci.draw_circle(c, 29.0 * grow, CraftDraw.COL_PAPER)
	StickerPic.sticker(ci, c, 25.0 * grow, int(CardCatalog.get_card(s.id).get("icon", 2)))
	var w := CraftFonts.button.get_string_size(s.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	if f >= 1.0 and s.label != "Active!":
		var q := Rect2(c + Vector2(30, -13), Vector2(w + 18, 26))
		ci.draw_rect(q, CraftDraw.COL_PAPER)
		ci.draw_string(CraftFonts.button, q.position + Vector2(9, 19), s.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#3f7f57"))

# ---- the piece in the hand: it grows out of the tray, leans while it moves, clicks into a place that fits, and goes home when it is let go
var hand := {}                         # {slot, p, at, speed, size, lean, home, t}
var spin := [0.0, 0.0, 0.0]            # a tapped piece turns a quarter
var land := [1.0, 1.0, 1.0]            # a new piece drops onto its coaster
var laid: Array = [null, null, null]

func _fit(font: Font, words: String, room: float, most: int) -> int:
	while most > 9 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, most).x > room: most -= 1
	return most

func _calm() -> bool: return bool(save_data.get("settings", {}).get("reduced_motion", false))

func tray_size(p: Array, r: Rect2) -> float:
	return minf(34.0, minf((r.size.x - 22.0) / maxf(1.0, Pieces.piece_width(p)), (r.size.y - 28.0) / maxf(1.0, Pieces.piece_height(p))))

func tray_middle(r: Rect2) -> Vector2: return r.position + Vector2(r.size.x, r.size.y - 12.0) * 0.5

func _move_hand(delta: float) -> void:
	var d := minf(delta, 0.05)
	var tray: Array = g.get("tray", [])
	for k in 3:
		var p: Variant = tray[k] if k < tray.size() else null
		if p != null and (laid[k] == null or not is_same(laid[k], p)): land[k] = 1.0 if _calm() else -0.22 * k
		laid[k] = p
		land[k] = minf(1.0, land[k] + d * 3.4)
		spin[k] = 0.0 if _calm() else move_toward(spin[k], 0.0, d * 7.0)
	if dragging_slot >= 0 and drag_moved and dragging_slot < tray.size() and tray[dragging_slot] != null and dragging_slot < tray_rects.size():
		var p: Array = tray[dragging_slot]
		var r: Rect2 = tray_rects[dragging_slot]
		if hand.is_empty() or hand.home or hand.slot != dragging_slot:
			hand = {slot = dragging_slot, p = p, at = tray_middle(r), speed = Vector2.ZERO, size = tray_size(p, r), lean = 0.0, home = false, t = 0.0}
		var want := _drag_center(drag_pos, p)
		if hover_valid: want = _seat(p)
		var before: Vector2 = hand.at
		hand.t += d
		# Quick enough to stay under the finger, soft enough to glide from one place to the next
		var k := 1.0 if _calm() else 1.0 - exp(-d * 30.0)
		hand.at = before.lerp(want, k)
		hand.size = lerpf(hand.size, board_cell, k)
		hand.speed = (hand.speed as Vector2).lerp((hand.at - before) / maxf(d, 0.001), 0.35)
		var tilt := 0.0 if hover_valid or _calm() else clampf(hand.speed.x * 0.0005, -0.2, 0.2)
		hand.lean = lerpf(hand.lean, tilt, 1.0 - exp(-d * 16.0))
	elif not hand.is_empty():
		var k: int = hand.slot
		if not hand.home or view != "play" or k >= tray.size() or tray[k] == null or k >= tray_rects.size() or _calm():
			hand = {}
			return
		var r: Rect2 = tray_rects[k]
		var f := 1.0 - exp(-d * 15.0)
		hand.at = (hand.at as Vector2).lerp(tray_middle(r), f)
		hand.size = lerpf(hand.size, tray_size(tray[k], r), f)
		hand.lean = lerpf(hand.lean, 0.0, f)
		if (hand.at as Vector2).distance_to(tray_middle(r)) < 2.0: hand = {}

## The middle of the piece when it sits in the place under the finger.
func _seat(p: Array) -> Vector2:
	var geo := BoardGeo.get_board(int(g["board"]))
	var last := hover_grid + Vector2i(int(Pieces.piece_width(p)) - 1, int(Pieces.piece_height(p)) - 1)
	if paper != null and paper.visible: return (paper.project_floor_rect(hover_grid.x, hover_grid.y, geo.size).position + paper.project_floor_rect(last.x, last.y, geo.size).end) * 0.5
	return board_origin + (Vector2(hover_grid) + Vector2(last) + Vector2.ONE) * 0.5 * board_cell

## A piece out of real blocks, turned and scaled around its middle.
func _draw_piece(ci: CanvasItem, p: Array, at: Vector2, size_px: float, lean: float, scale_by := 1.0, lift := 0.0) -> void:
	var half := Vector2(Pieces.piece_width(p), Pieces.piece_height(p)) * size_px * 0.5
	var list := p.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["y"]) < int(b["y"]) if int(a["y"]) != int(b["y"]) else int(a["x"]) < int(b["x"]))
	var rects: Array[Rect2] = []
	for a in list: rects.append(Rect2(Vector2(int(a["x"]), int(a["y"])) * size_px - half, Vector2(size_px, size_px)))
	if lift > 0.0:
		ci.draw_set_transform(at + Vector2(lift * 0.5, lift), lean, Vector2.ONE * scale_by)
		for i in list.size():
			var h := int(list[i].get("h", 0))
			if h == 0: ci.draw_rect(rects[i], Color(0.05, 0.04, 0.06, 0.26))
			else: ci.draw_colored_polygon(CraftDraw._triangle_pts(rects[i], h), Color(0.05, 0.04, 0.06, 0.26))
	ci.draw_set_transform(at, lean, Vector2.ONE * scale_by)
	if lift <= 0.0: CraftDraw.draw_polyomino_shadow(ci, rects, 0.0, 1.0)
	for i in list.size():
		var a: Dictionary = list[i]
		CraftDraw.draw_wood_cube(ci, rects[i], int(a["c"]), int(a.get("h", 0)), -1, "none", 0, -1, 1.0, false)
	ci.draw_set_transform(Vector2.ZERO)
	# The stickers go on last, because each of them turns by itself
	for i in list.size():
		var sp := int(list[i].get("s", -1))
		if sp < 0 or sp >= CardCatalog.SPECIAL_NAMES.size(): continue
		var h := int(list[i].get("h", 0))
		var c := rects[i].position + Vector2(0.5, 0.48) * size_px
		if h != 0:
			var pts := CraftDraw._triangle_pts(rects[i], h)
			c = (pts[0] + pts[1] + pts[2]) / 3.0
		CraftStickers.draw_special_sticker(ci, at + (c * scale_by).rotated(lean), size_px * scale_by * (0.36 if h == 0 else 0.24), sp, lean, 1.0)

## Something short is moving on the board.
func lively() -> bool:
	return not hand.is_empty() or view == "play" and (land.min() < 1.0 or spin.max() > 0.0) or parade_t < 4.0 or snap_anim_timer > 0.0 or not act.is_empty() or not shown.is_empty() or not clear_bursts.is_empty() or block_fx != null and block_fx.is_active()

func _flush_block_fx(geo: BoardGeo) -> void:
	if block_fx == null or g.is_empty():
		return
	var on_paper := paper != null and paper.visible
	var cell_fn := func(gx: int, gy: int) -> Rect2:
		return paper.project_top_rect(gx, gy, geo.size) if on_paper else Rect2(board_origin + Vector2(float(gx) * board_cell, float(gy) * board_cell), Vector2(board_cell, board_cell))
	var red_mot := bool(save_data.get("settings", {}).get("reduced_motion", false))
	block_fx.consume_engine_events(g, geo, cell_fn, red_mot)

func _spawn_clear_bursts(cells: Array) -> void:
	if bool(save_data.get("settings", {}).get("reduced_motion", false)):
		return
	if g.is_empty():
		return
	var geo := BoardGeo.get_board(int(g["board"]))
	var on_paper := paper != null and paper.visible
	var palette := [Color("#f2d558"), Color("#e0625b"), Color("#77bd86"), Color("#66a8d1"), Color("#faf5e8")]
	for i_idx in range(mini(cells.size(), 16)):
		var cell_v: Vector2i = cells[i_idx]
		var origin_p := paper.project_cell_top_center(cell_v.x, cell_v.y, geo.size) if on_paper else (board_origin + Vector2((float(cell_v.x) + 0.5) * board_cell, (float(cell_v.y) + 0.5) * board_cell))
		for k in range(3):
			var ang := randf() * TAU
			var spd := 70.0 + randf() * 130.0
			clear_bursts.append({
				"pos": origin_p,
				"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 90.0),
				"col": palette[randi() % palette.size()],
				"life": 0.45 + randf() * 0.28,
				"max_life": 0.72,
				"size": 5.0 + randf() * 4.5
			})

static func _normalize_int_keys(d: Variant) -> Dictionary:
	var out := {}
	if typeof(d) == TYPE_DICTIONARY:
		for k in (d as Dictionary).keys():
			out[int(k)] = (d as Dictionary)[k]
	return out

func _normalize_loaded_game_dicts() -> void:
	if not g.is_empty():
		g["armor"] = _normalize_int_keys(g.get("armor", {}))
		g["card_hits"] = _normalize_int_keys(g.get("card_hits", {}))
		for arr_k in ["options", "star_tiles", "conduit_tiles", "vault_tiles", "warp_pads", "next", "build"]:
			if g.has(arr_k) and typeof(g[arr_k]) == TYPE_ARRAY:
				var ints: Array = []
				for v in (g[arr_k] as Array):
					ints.append(int(v))
				g[arr_k] = ints
		var la: Array = g.get("layer_armors", [])
		for li in range(la.size()):
			la[li] = _normalize_int_keys(la[li])
		if not la.is_empty():
			GameEngine.sync_active_layer(g)
	if not run.is_empty():
		run["card_totals"] = _normalize_int_keys(run.get("card_totals", {}))
		if run.has("build") and typeof(run["build"]) == TYPE_ARRAY:
			var r_ints: Array = []
			for v in (run["build"] as Array):
				r_ints.append(int(v))
			run["build"] = r_ints

## What a save file holds, or nothing when it is missing or damaged.
static func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary else null

func _load_save() -> void:
	var parsed: Variant = _read_save(SAVE_PATH)
	if parsed == null:
		parsed = _read_save(SAVE_PATH + ".bak")
	if typeof(parsed) == TYPE_DICTIONARY:
		var pd: Dictionary = parsed
		var found_ids: Array = []
		for item in pd.get("found", []):
			if int(item) >= 0 and int(item) < CardCatalog.get_cards().size() and not found_ids.has(int(item)):
				found_ids.append(int(item))
		pd["found"] = found_ids
		for k in pd.keys():
			if k == "settings" and typeof(pd[k]) == TYPE_DICTIONARY:
				var cur_st: Dictionary = save_data.get("settings", {})
				for sk in (pd[k] as Dictionary).keys():
					cur_st[sk] = (pd[k] as Dictionary)[sk]
				save_data["settings"] = cur_st
			else:
				save_data[k] = pd[k]

## A turn is written down as soon as its blocks have come to rest: writing while they burst made the board stutter.
var save_wait := 0.0
func _exit_tree() -> void:
	if save_wait > 0.0: _write_save()

func _write_save() -> void:
	save_wait = 0.0
	if view in ["play", "pause", "reward", "fail"] and not run.is_empty() and not g.is_empty():
		GameEngine.sync_active_layer(g)
		save_data["active_view"] = "play" if view == "pause" else view
		save_data["active_reason"] = fail_reason
		save_data["active_run"] = run.duplicate(true)
		save_data["active_g"] = g.duplicate(true)
	elif view == "victory":
		save_data["active_run"] = {}
		save_data["active_g"] = {}
	var f := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(save_data))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	# The last good save stays beside the new one
	if ok and _read_save(SAVE_PATH) != null:
		DirAccess.copy_absolute(SAVE_PATH, SAVE_PATH + ".bak")
	if not ok or DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH) != OK:
		notify("Couldn’t save this turn. Check free space.")

func has_saved_run() -> bool:
	var ar: Variant = save_data.get("active_run", {})
	var ag: Variant = save_data.get("active_g", {})
	return typeof(ar) == TYPE_DICTIONARY and not (ar as Dictionary).is_empty() and typeof(ag) == TYPE_DICTIONARY and not (ag as Dictionary).is_empty()

func resume_saved_run() -> bool:
	if not has_saved_run():
		return false
	run = (save_data["active_run"] as Dictionary).duplicate(true)
	g = (save_data["active_g"] as Dictionary).duplicate(true)
	_normalize_loaded_game_dicts()
	if block_fx != null:
		block_fx.clear_all()
	chosen_mode = int(run.get("mode", 0))
	view = str(save_data.get("active_view", "play"))
	if view not in ["reward", "fail"]:
		view = "play"
	fail_reason = str(save_data.get("active_reason", "Stage ended"))
	dragging_slot = -1
	hover_valid = false
	hint_slot = -1
	hint_cells.clear()
	inspected_card_id = -1
	if pilot_stage != null:
		pilot_stage.set_paused(false)
		pilot_stage.set_dragging(false)
	sticker_drawer_open = false
	hover_tooltip.clear()
	sticky_tooltip.clear()
	_mark_dirty()
	return true

func notify(msg: String) -> void:
	toast_msg = msg
	toast_timer = 2.0
	_mark_dirty()

## Stickers are read by the same voice as everything else. Every sticker has a recording, so the phone's own voice is never used.
func _speak(_text: String, cid: int = -1) -> void: _speak_clip("card_%d" % cid)

func _speak_clip(file: String) -> void:
	if not bool(save_data.get("settings", {}).get("tts", true)):
		return
	var clip := "res://blocky/voice/%s.mp3" % file
	Sound.hush()
	if ResourceLoader.exists(clip):
		if card_voice == null:
			card_voice = AudioStreamPlayer.new()
			add_child(card_voice)
		card_voice.stream = load(clip)
		card_voice.play()
		return

func _trigger_pilot_quip(force: bool = false) -> void:
	var p_idx := clampi(int(run.get("pilot", 0)), 0, CardCatalog.PILOTS.size() - 1)
	var quips: Array = CardCatalog.get_pilot_info(p_idx).get("quips", [])
	if quips.is_empty():
		return
	if not force and (randi() % 3) != 0:
		return
	pilot_quip = String(quips[randi() % quips.size()])
	pilot_quip_timer = 2.6
	pilot_react_timer = 1.4

# A rescue truck from Siren City drives by when a board is cleared
var parade_t := 99.0
func _draw_parade(ci: CanvasItem) -> void:
	var vp := get_viewport_rect().size
	preload("res://scripts/Fam.gd").parade(ci, parade_t, vp.y - 10, vp.x, 118)

## Straight onto a board from the home screen. A board already under way goes on where it stopped.
func begin(how: String) -> void:
	# From the arcade it is always for points
	if how == "score": start_run(1, preload("res://scripts/Fam.gd").kid_pilot())
	elif has_saved_run(): _run_action("continue_run", null)
	else: start_run(0, preload("res://scripts/Fam.gd").kid_pilot())

func start_run(mode: int, pilot_idx: int) -> void:
	chosen_mode = mode
	var pilot: Dictionary = CardCatalog.PILOTS[clampi(pilot_idx, 0, CardCatalog.PILOTS.size() - 1)]
	var start_card_id := CardCatalog.find_card_id(String(pilot["card"]))
	run = {
		"mode": mode, "level": 1, "seed": "ORBIT-%d" % (Time.get_ticks_msec() % 10000),
		"pilot": pilot_idx, "rate": 9, "build": [start_card_id],
		"cash": 3 if pilot_idx == 5 else 2,
		"retries": 999 if mode == 0 else 2,
		"total": 0, "moves": 0, "lines": 0, "fails": 0, "risk_frost": 0,
		"best_combo": 0, "total_blocks": 0, "card_totals": {}
	}
	_discover_card(start_card_id)
	_start_stage()
	_cheer("bb_go")
	if pilot_stage != null:
		pilot_stage.call_deferred("on_event", "selected")

## Short spoken lines, with the player's name when one is set. Big moments may cut in, small ones wait their turn.
var cheer_wait := 0
func _cheer(line: String, big := true) -> void:
	if card_voice != null and card_voice.playing:
		if not big: return
		card_voice.stop()
	if not big and (Time.get_ticks_msec() < cheer_wait or not Sound.quiet()): return
	cheer_wait = Time.get_ticks_msec() + 9000
	Sound.say([line])

func _discover_card(cid: int) -> void:
	var found: Array = save_data.get("found", [])
	if not found.has(cid):
		found.append(cid)
		save_data["found"] = found

func _start_stage() -> void:
	if app != null and view == "reward": app.close_note()   # it lies where the pieces will be
	act = {}
	shown.clear()
	if pilot_stage != null: pilot_stage.away = {}
	score_index = -1
	var res := StageGen.create_stage(run)
	g = res["start"]
	run["risk_frost"] = 0
	view = "play"
	dragging_slot = -1
	hover_valid = false
	hint_slot = -1
	hint_cells.clear()
	inspected_card_id = -1
	sticker_drawer_open = false
	drawer_page = 0
	hover_tooltip.clear()
	sticky_tooltip.clear()
	sticky_tooltip_timer = 0.0
	idle_time = 0.0
	if block_fx != null:
		block_fx.clear_all()
	_write_save()
	_mark_dirty()
	if audio != null:
		audio.set_music_scene("gameplay")
		_update_gameplay_music_hype()
	if pilot_stage != null:
		pilot_stage.set_paused(false)
		pilot_stage.set_dragging(false)
		pilot_stage.cancel_all_timers()
	if pending_legendary_celebration:
		pending_legendary_celebration = false
		if pilot_stage != null:
			pilot_stage.call_deferred("on_event", "legendary_upgrade")
	elif pilot_stage != null:
		pilot_stage.call_deferred("on_event", "board_pressure", {"nearly_full": false})

func _update_gameplay_music_hype(boost_sec: float = 0.0, min_boost: float = 0.0) -> void:
	if audio == null or g.is_empty():
		return
	var geo := BoardGeo.get_board(int(g["board"]))
	var occ_r := float(GameEngine.occupied(g).size()) / maxf(1.0, float(geo.active.size()))
	var h := 0.0
	if int(g.get("mode", 0)) == 2 or not String(g.get("boss", "")).is_empty():
		h += 0.45
	if occ_r >= 0.65:
		h += 0.25
	h += minf(3.0, float(int(g.get("combo", 0)))) * 0.22
	if int(g.get("armed", 0)) > 0:
		h += 0.30
	audio.set_hype(maxf(h, min_boost), boost_sec)

func max_stages_for_mode(mode: int) -> int:
	return 5 if mode == 3 else 10

func _check_stage_end() -> void:
	var score := int(g["score"])
	var mode := int(run["mode"])
	var max_lvl := max_stages_for_mode(mode)

	if StageGen.won(g):
		# Stars go into the wallet that every game shares. Bosses and the last board pay more.
		last_stars = 3 if (mode == 3 or int(run["level"]) >= max_lvl) else StageGen.stars(g) if mode == 0 else 2
		picked = -1
		Save.earn(last_stars)
		Save.log_day("levels")
		parade_t = 0.0
		run["total"] = int(run["total"]) + score
		run["cash"] = int(g["cash"])
		run["best_combo"] = maxi(int(run.get("best_combo", 0)), int(g.get("best_combo", 0)))
		run["total_blocks"] = int(run.get("total_blocks", 0)) + int(g.get("total_blocks_cleared", 0))
		var ch: Dictionary = g.get("card_hits", {})
		var ct: Dictionary = run.get("card_totals", {})
		for cid_k in ch.keys():
			ct[cid_k] = int(ct.get(cid_k, 0)) + int(ch[cid_k])
		run["card_totals"] = ct

		var beat_record := false
		var bests: Array = save_data.get("best", [0, 0, 0, 0])
		if mode >= 0 and mode < bests.size() and int(run["total"]) > int(bests[mode]):
			bests[mode] = int(run["total"])
			save_data["best"] = bests
			beat_record = true

		hover_tooltip.clear()
		sticky_tooltip.clear()
		if int(run["level"]) >= max_lvl:
			view = "victory"
			_cheer("bb_win")
			save_data["active_run"] = {}
			save_data["active_g"] = {}
			_trigger_pilot_quip(true)
			if audio != null:
				audio.set_music_scene("victory", true)
				audio.play_record()
		else:
			g["roll"] = int(g.get("roll", 0)) + 1
			g["options"] = CardCatalog.generate_offers(run, g)
			g["fork"] = CardCatalog.build_cosmic_fork(run, g)
			g["fork_picked"] = false
			view = "reward"
			_cheer("bb_clear")
			if audio != null:
				audio.set_hype(0.12, 0.0)
				if beat_record:
					audio.play_record()
				else:
					audio.play_level_complete()
		_write_save()
		Save.fam_tick("blocky")   # after the page has changed, so that its note finds a free place
		if pilot_stage != null:
			pilot_stage.on_event("stage_clear")
		_mark_dirty()
		return

	var out_of_moves := (mode == 1 or mode == 3) and int(g["left"]) <= 0
	var out_of_time := mode == 2 and float(g["clock"]) <= 0.0
	var no_fit := GameEngine.has_any_layer_fit(g) == null

	# In Kids Adventure a full box is not the end: the friend comes and makes room
	if no_fit and mode == 0:
		_start_help(true)
		return

	if out_of_moves or out_of_time or no_fit:
		if out_of_time:
			fail_reason = "Time's up!"
		elif out_of_moves:
			fail_reason = "Out of moves!"
		else:
			fail_reason = "No room left on the board!"
		if no_fit and not out_of_moves and not out_of_time and int(g.get("rescue", 0)) > 0:
			g["rescue"] = int(g["rescue"]) - 1
			GameEngine.deal(g)
			if GameEngine.has_any_layer_fit(g) != null:
				notify("Rescue! Fresh tray dealt.")
				_write_save()
				return
		hover_tooltip.clear()
		sticky_tooltip.clear()
		view = "fail"
		_cheer("bb_over")
		if audio != null:
			audio.set_hype(0.0, 0.0)
			audio.play_invalid()
		if pilot_stage != null:
			pilot_stage.on_event("defeat")
		_write_save()
		_mark_dirty()

func pick_reward(cid: int) -> void:
	if cid >= 0:
		var build: Array = run["build"]
		if not build.has(cid):
			build.append(cid)
			_discover_card(cid)
		var card_d := CardCatalog.get_card(cid)
		var card_rank := int(card_d.get("rank", 0))
		if card_rank >= 4:
			pending_legendary_celebration = true
		if audio != null:
			audio.play_upgrade(card_rank)
	run["cash"] = int(g["cash"])
	run["level"] = int(run["level"]) + 1
	_start_stage()

func reroll_offers() -> bool:
	if int(run["cash"]) <= 0:
		notify("No Bottle Caps left!")
		return false
	run["cash"] = int(run["cash"]) - 1
	g["cash"] = int(run["cash"])
	g["roll"] = int(g.get("roll", 0)) + 1
	g["options"] = CardCatalog.generate_offers(run, g)
	_write_save()
	_mark_dirty()
	if audio != null:
		audio.set_music_scene("gameplay")
		_update_gameplay_music_hype()
	if pilot_stage != null:
		pilot_stage.set_paused(false)
		pilot_stage.set_dragging(false)
		pilot_stage.cancel_all_timers()
	if pending_legendary_celebration:
		pending_legendary_celebration = false
		if pilot_stage != null:
			pilot_stage.call_deferred("on_event", "legendary_upgrade")
	elif pilot_stage != null:
		pilot_stage.call_deferred("on_event", "board_pressure", {"nearly_full": false})
	return true

func pick_fork(is_risk: bool) -> void:
	var fk: Variant = g.get("fork", null)
	if fk == null or typeof(fk) != TYPE_DICTIONARY or bool(g.get("fork_picked", false)):
		return
	g["fork_picked"] = true
	if is_risk:
		var r_card := int(fk["risk"]["card"])
		if not (run["build"] as Array).has(r_card):
			(run["build"] as Array).append(r_card)
			_discover_card(r_card)
		run["risk_frost"] = int(fk["risk"]["frost"])
		notify("Shortcut taken! Free sticker added.")
		if audio != null:
			audio.play_upgrade(2)
	else:
		run["cash"] = int(run["cash"]) + int(fk["safe"]["cash"])
		g["cash"] = int(run["cash"])
		notify("+%d Bottle Caps!" % int(fk["safe"]["cash"]))
		if audio != null:
			audio.play_multiplier()
	_write_save()
	_mark_dirty()
	if audio != null:
		audio.set_music_scene("gameplay")
		_update_gameplay_music_hype()
	if pilot_stage != null:
		pilot_stage.set_paused(false)
		pilot_stage.set_dragging(false)
		pilot_stage.cancel_all_timers()
	if pending_legendary_celebration:
		pending_legendary_celebration = false
		if pilot_stage != null:
			pilot_stage.call_deferred("on_event", "legendary_upgrade")
	elif pilot_stage != null:
		pilot_stage.call_deferred("on_event", "board_pressure", {"nearly_full": false})

static func _fmt_num(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		if c > 0 and c % 3 == 0:
			out = "," + out
		out = s[i] + out
		c += 1
	return ("-" + out) if n < 0 else out

# === TOOLTIP INSPECTION (MOUSE HOVER & THUMB TOUCH) ===

func _add_tooltip_zone(rect: Rect2, title: String, desc: String, sticker_id: int = -1) -> void:
	tooltip_zones.append({"rect": rect, "title": title, "desc": desc, "sticker_id": sticker_id})

func _screen_to_board_cell(pos: Vector2, plane_y: float) -> Vector2i:
	if g.is_empty():
		return Vector2i(-1, -1)
	var geo := BoardGeo.get_board(int(g["board"]))
	if paper != null and paper.visible:
		var gf := paper.screen_to_grid_f(pos, geo.size, plane_y)
		var gx := int(floor(gf.x))
		var gy := int(floor(gf.y))
		if gx >= 0 and gy >= 0 and gx < geo.size and gy < geo.size:
			return Vector2i(gx, gy)
		return Vector2i(-1, -1)
	var gx2 := int(floor((pos.x - board_origin.x) / maxf(1.0, board_cell)))
	var gy2 := int(floor((pos.y - board_origin.y) / maxf(1.0, board_cell)))
	if gx2 >= 0 and gy2 >= 0 and gx2 < geo.size and gy2 < geo.size:
		return Vector2i(gx2, gy2)
	return Vector2i(-1, -1)

func _inspect_board_tooltip(pos: Vector2) -> Dictionary:
	if view != "play" or g.is_empty() or not board_inner_rect.grow(10.0).has_point(pos):
		return {}
	var geo := BoardGeo.get_board(int(g["board"]))
	var b: Array = g["b"]
	var armor: Dictionary = g["armor"]

	# 1. First check cube top face (plane_y = CUBE_H) so hovering/thumbing a 3D special cube hits dead-on!
	var c_top := _screen_to_board_cell(pos, BoardPaper.CUBE_H)
	if c_top.x >= 0:
		var idx := c_top.x + geo.size * c_top.y
		if geo.mask[idx] == 1 and b[idx] != null:
			var tile: Dictionary = b[idx]
			var sp := int(tile.get("s", -1))
			var is_frozen := armor.has(idx)
			var c2 := int(tile.get("c2", -1))
			var hm := int(tile.get("h", 0))
			var anchor := paper.project_cell_top_center(c_top.x, c_top.y, geo.size) if (paper != null and paper.visible) else (board_origin + Vector2((float(c_top.x) + 0.5) * board_cell, (float(c_top.y) + 0.5) * board_cell))
			if sp >= 0 and sp < CardCatalog.SPECIAL_NAMES.size():
				var extra := " (Frozen: clear twice!)" if is_frozen else ""
				return {
					"anchor": anchor,
					"title": String(CardCatalog.SPECIAL_NAMES[sp]) + " Block",
					"desc": String(CardCatalog.SPECIAL_EFFECTS[sp]) + extra,
					"sticker_id": sp
				}
			if is_frozen:
				return {
					"anchor": anchor,
					"title": "Frozen Block",
					"desc": "It is frozen. The first line cracks the ice, and the next one clears it.",
					"sticker_id": 7
				}
			if bool(tile.get("burn", false)):
				return {
					"anchor": anchor,
					"title": "Burning Block",
					"desc": "It is hot! Clear it now for +20 points, before the fire goes out.",
					"sticker_id": 8
				}
			if c2 >= 0 and c2 != int(tile["c"]):
				return {
					"anchor": anchor,
					"title": "Two-Color Block",
					"desc": "Made of two triangles. It counts as both colors.",
					"sticker_id": 11
				}
			if hm != 0:
				return {
					"anchor": anchor,
					"title": "Triangle",
					"desc": "Put a triangle that fits on this square, and it is whole again.",
					"sticker_id": 21
				}

	# 2. Next check exact 3D floor square (plane_y = 0.0) for special floor tiles!
	var c_fl := _screen_to_board_cell(pos, 0.0)
	if c_fl.x >= 0:
		var idx2 := c_fl.x + geo.size * c_fl.y
		if geo.mask[idx2] == 1:
			var f_anchor := paper.project_floor_rect(c_fl.x, c_fl.y, geo.size).get_center() if (paper != null and paper.visible) else (board_origin + Vector2((float(c_fl.x) + 0.5) * board_cell, (float(c_fl.y) + 0.5) * board_cell))
			if g["star_tiles"].has(idx2):
				return {
					"anchor": f_anchor,
					"title": "Gold Star Tile",
					"desc": "Fill a line across this star for extra points: +120, and the move x1.5!",
					"sticker_id": 33
				}
			if g["conduit_tiles"].has(idx2):
				return {
					"anchor": f_anchor,
					"title": "Spark Conduit Tile",
					"desc": "Clear a block on this square, and lightning clears everything above and below it.",
					"sticker_id": 3
				}
			if g["vault_tiles"].has(idx2):
				return {
					"anchor": f_anchor,
					"title": "Bottle-Cap Vault",
					"desc": "Fill a line across this square for +200 points and a bottle cap.",
					"sticker_id": 5
				}
	return {}

func _lookup_tooltip_at(pos: Vector2) -> Dictionary:
	if view != "play" or sticker_drawer_open or inspected_card_id >= 0:
		return {}
	# Check board specials first
	var bt := _inspect_board_tooltip(pos)
	if not bt.is_empty():
		return bt
	# Check special UI zones & special coaster pieces (topmost first)
	for i in range(tooltip_zones.size() - 1, -1, -1):
		var z: Dictionary = tooltip_zones[i]
		var r: Rect2 = z["rect"]
		if r.has_point(pos):
			return {
				"anchor": Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.28),
				"title": String(z["title"]),
				"desc": String(z["desc"]),
				"sticker_id": int(z["sticker_id"])
			}
	return {}

## A special block that is touched says what it does.
func _say_tip(tip: Dictionary) -> void:
	var sp := CardCatalog.SPECIAL_NAMES.find(String(tip["title"]).trim_suffix(" Block"))
	if sp >= 0 and String(tip["title"]).ends_with(" Block"): _speak_clip("card_b%d" % sp)

# === INPUT HANDLING ===

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.canceled:
				dragging_slot = -1
				hover_valid = false
				hover_clear_cells.clear()
				if pilot_stage != null:
					pilot_stage.on_event("piece_released")
				_mark_dirty()
				return
			if mb.pressed:
				touch_drag = mb.device == InputEvent.DEVICE_ID_EMULATION or OS.has_feature("mobile")
				_on_pointer_down(mb.position)
			else:
				_on_pointer_up(mb.position)
	elif event is InputEventMouseMotion:
		var mp := (event as InputEventMouseMotion).position
		if dragging_slot >= 0:
			_on_pointer_move(mp)
		elif thumb_scrubbing_board:
			var tip := _inspect_board_tooltip(mp)
			if not tip.is_empty():
				sticky_tooltip = tip
				sticky_tooltip_timer = 3.0
				_mark_dirty()
		elif view == "play" and not sticker_drawer_open and inspected_card_id < 0 and score_index < 0:
			var tip := _lookup_tooltip_at(mp)
			if tip.get("title", "") != hover_tooltip.get("title", "") or (not tip.is_empty() and (tip["anchor"] as Vector2).distance_to(hover_tooltip.get("anchor", Vector2.ZERO)) > 16.0):
				hover_tooltip = tip
				_mark_dirty()

func _on_pointer_down(pos: Vector2) -> void:
	if not act.is_empty(): return   # somebody is helping
	idle_time = 0.0
	thumb_scrubbing_board = false

	# 1. Top overlay hit targets first (modals, pause, fail, inspect, sticker pocket)
	for i in range(overlay_hit_rects.size() - 1, -1, -1):
		var oh: Dictionary = overlay_hit_rects[i]
		if (oh["rect"] as Rect2).has_point(pos):
			_run_action(String(oh["action"]), oh.get("arg", null))
			return

	if score_index >= 0 or view in ["pause", "fail"]:
		return
	if inspected_card_id >= 0:
		inspected_card_id = -1
		_mark_dirty()
		return

	if sticker_drawer_open:
		sticker_drawer_open = false
		_mark_dirty()
		return

	# 2. Tray coasters (drag to place or tap to rotate!)
	if view == "play":
		for k in range(tray_rects.size()):
			if tray_rects[k].has_point(pos) and k < g["tray"].size() and g["tray"][k] != null:
				dragging_slot = k
				drag_start_pos = pos
				drag_pos = pos
				drag_moved = false
				drag_hold_time = 0.0
				sticky_tooltip.clear()
				sticky_tooltip_timer = 0.0
				hover_tooltip.clear()
				hover_valid = false
				hover_clear_cells.clear()
				hint_cells.clear()
				hint_slot = -1
				if block_fx != null and block_fx.is_active():
					block_fx.accelerate_pending(3.0, 0.20)
				if audio != null:
					audio.play_pickup()
				if pilot_stage != null:
					pilot_stage.on_event("piece_picked", {"pos": pos})
				_mark_dirty()
				return

	# 3. Buttons & interactive targets
	for i in range(hit_rects.size() - 1, -1, -1):
		var h: Dictionary = hit_rects[i]
		if (h["rect"] as Rect2).has_point(pos):
			_run_action(String(h["action"]), h.get("arg", null))
			return

	# 4. Thumb tap or scrub over any special block/tile on the board shows its craft tooltip!
	if view == "play":
		var tip := _lookup_tooltip_at(pos)
		if not tip.is_empty():
			sticky_tooltip = tip
			sticky_tooltip_timer = 4.2
			_say_tip(tip)
			thumb_scrubbing_board = true
			_mark_dirty()
		elif not sticky_tooltip.is_empty():
			sticky_tooltip.clear()
			sticky_tooltip_timer = 0.0
			_mark_dirty()

func _on_pointer_move(pos: Vector2) -> void:
	drag_pos = pos
	# Forgiving 18px tap-vs-drag threshold for kids' thumbs!
	if pos.distance_to(drag_start_pos) > 18.0:
		if not drag_moved and block_fx != null and block_fx.is_active():
			block_fx.accelerate_pending(4.5, 0.14)
		drag_moved = true
		hover_tooltip.clear()
	_update_hover(pos)
	if pilot_stage != null:
		pilot_stage.on_event("piece_drag", {"pos": _drag_center(pos, g["tray"][dragging_slot])})
	_mark_dirty()

func _on_pointer_up(pos: Vector2) -> void:
	thumb_scrubbing_board = false
	if dragging_slot < 0 or view != "play":
		dragging_slot = -1
		return
	var k := dragging_slot
	var release_center := _drag_center(pos, g["tray"][k])
	# Ignore lift-off jitter. A fast release can arrive without a final motion event.
	if pos.distance_to(drag_start_pos) > 18.0:
		drag_moved = true
	if drag_moved and (not hover_valid or pos.distance_to(drag_pos) > 0.48 * board_cell):
		_update_hover(pos)
	var was_long_hold := drag_hold_time >= 0.42 and not drag_moved
	dragging_slot = -1
	drag_hold_time = 0.0

	# If kid held down on a coaster piece to read its special tooltip, keep tooltip visible without rotating!
	if was_long_hold and not hover_tooltip.is_empty():
		sticky_tooltip = hover_tooltip.duplicate(true)
		sticky_tooltip_timer = 2.8
		hover_valid = false
		hover_clear_cells.clear()
		_mark_dirty()
		return

	# Forgiving tap-to-rotate: quick tap OR slight wiggle that stayed down in the coaster area!
	var stayed_in_tray := pos.y >= tray_y_pos - 16.0 and pos.distance_to(drag_start_pos) < 42.0
	if not drag_moved or stayed_in_tray:
		if k < g["tray"].size() and g["tray"][k] != null:
			g["tray"][k] = Pieces.rotate_piece(g["tray"][k])
			laid[k] = g["tray"][k]
			if not _calm(): spin[k] = 1.0
			_write_save()
			if audio != null and bool(save_data.get("settings", {}).get("sfx", true)):
				audio.play_tap()
		if pilot_stage != null:
			pilot_stage.on_event("piece_released")
	elif hover_valid and hover_grid.x >= 0:
		var piece_cells: Array = g["tray"][k].duplicate(true)
		var prev_clear_cells: Array = []
		var geo := BoardGeo.get_board(int(g["board"]))
		for idx_k in hover_clear_cells.keys():
			prev_clear_cells.append(Vector2i(geo.gx(int(idx_k)), geo.gy(int(idx_k))))
		var armed_before := int(g.get("armed", 0))
		var fused_triangle := false
		for a in piece_cells:
			if int(a.get("h", 0)) != 0:
				var fidx := (hover_grid.x + int(a["x"])) + geo.size * (hover_grid.y + int(a["y"]))
				if fidx >= 0 and fidx < (g["b"] as Array).size() and g["b"][fidx] != null:
					fused_triangle = true
					break
		var ok := GameEngine.apply_move(g, k, hover_grid.x, hover_grid.y)
		if ok:
			if block_fx != null:
				block_fx.finish_before_next_move()
			if armed_before == 1:
				notify("BOOM! Cardboard Rocket blasted the row!")
				if audio != null:
					audio.play_special_boom()
			elif armed_before == 2:
				notify("ZAP! Toy UFO beamed up the fullest column!")
				if audio != null:
					audio.play_special_zap()
			hint_slot = -1
			hint_cells.clear()
			snap_cells.clear()
			for a in piece_cells:
				snap_cells.append(Vector2i(hover_grid.x + int(a["x"]), hover_grid.y + int(a["y"])))
			snap_anim_timer = 0.22
			var multi_n := int(g.get("multi", 0))
			var combo_n := int(g.get("combo", 0))
			var tally_d: Dictionary = g.get("tally", {})
			var specials_fired := not tally_d.is_empty()
			_flush_block_fx(geo)
			if multi_n > 0:
				_spawn_clear_bursts(prev_clear_cells if not prev_clear_cells.is_empty() else snap_cells)
			active_popups = (g.get("card_popups", []) as Array).duplicate()
			shown.clear()
			for q in active_popups.slice(0, 4): shown.append({id = int(q["id"]), label = String(q["label"]), t = 0.0})
			if help_ready() and int(g.get("multi", 0)) > 0: _cheer("bb_ready")
			if audio != null:
				if multi_n > 0:
					audio.play_clear(multi_n, combo_n)
					if specials_fired:
						audio.play_special_for_id(int(tally_d.keys()[0]))
					elif not active_popups.is_empty():
						audio.play_multiplier()
				elif fused_triangle:
					audio.play_wood_drop()
					audio.play_color_match()
				else:
					audio.play_wood_drop()
				if multi_n >= 2 or combo_n >= 3:
					_update_gameplay_music_hype(6.0, 1.0)
				elif multi_n == 1 or specials_fired:
					_update_gameplay_music_hype(4.0, 0.65)
				else:
					_update_gameplay_music_hype(0.0, 0.0)
			if multi_n >= 2 or combo_n >= 3:
				_trigger_pilot_quip(false)
				_cheer("bb_three" if multi_n >= 3 else "bb_two" if multi_n == 2 else "bb_combo", false)
			# Event-driven animated character reaction!
			if pilot_stage != null:
				var ev_data := {"combo": combo_n, "multi": multi_n}
				if multi_n >= 4:
					pilot_stage.on_event("quad_line", ev_data)
				elif multi_n == 3:
					pilot_stage.on_event("triple_line", ev_data)
				elif multi_n == 2:
					pilot_stage.on_event("double_line", ev_data)
				elif multi_n == 1:
					pilot_stage.on_event("single_line", ev_data)
				elif armed_before > 0 or specials_fired:
					pilot_stage.on_event("special_activated", ev_data)
				else:
					pilot_stage.on_event("piece_placed", ev_data)
				var occ_r := float(GameEngine.occupied(g).size()) / maxf(1.0, float(geo.active.size()))
				var m_cur := int(g.get("mode", 0))
				var low_moves := (m_cur == 1 or m_cur == 3) and int(g.get("left", 99)) <= 3
				var low_clock := m_cur == 2 and float(g.get("clock", 99.0)) <= 12.0
				pilot_stage.on_event("board_pressure", {"nearly_full": occ_r >= 0.72 or low_moves or low_clock})
			_check_stage_end()
			if view == "play":
				save_wait = 1.5
	else:
		# Invalid placement onto board -> brief confused expression + invalid SFX!
		var dropped_on_board := board_rect.has_point(release_center)
		if dropped_on_board and audio != null:
			audio.play_invalid()
		if pilot_stage != null:
			if dropped_on_board:
				pilot_stage.on_event("invalid_placement")
			else:
				pilot_stage.on_event("piece_released")
		if not hand.is_empty(): hand.home = true
	hover_valid = false
	hover_clear_cells.clear()
	_mark_dirty()

# Keep the bottom edge above a fingertip, even for a tall shape.
# A hardware mouse points directly at the center.
func _drag_center(pos: Vector2, piece: Array) -> Vector2:
	if not touch_drag:
		return pos
	return pos - Vector2(0, 0.5 * Pieces.piece_height(piece) * board_cell + 40.0)

func _draw_landing(ci: Control, geo: BoardGeo, on_paper: bool) -> void:
	var p: Array = g["tray"][dragging_slot]
	var center := _drag_center(drag_pos, p)
	var span := Vector2(Pieces.piece_width(p), Pieces.piece_height(p)) * board_cell
	var free_origin := center - span * 0.5
	var near := board_inner_rect.intersects(Rect2(free_origin, span))
	var ink := Color("#102236")
	var outlines: Array = []
	var crosses: Array = []
	if near:
		ci.draw_rect(board_inner_rect, Color(0.03, 0.07, 0.12, 0.17))
		for index in hover_clear_cells:
			var x := geo.gx(index)
			var y := geo.gy(index)
			var r := paper.project_floor_rect(x, y, geo.size) if on_paper else Rect2(board_origin + Vector2(x,y)*board_cell, Vector2.ONE*board_cell)
			ci.draw_rect(r.grow(-1.5), Color("#ffdb58"), false, 2.5)
	for a in p:
		var offset := Vector2i(int(a.x), int(a.y))
		var cell := hover_grid + offset
		var r := Rect2(free_origin + Vector2(offset)*board_cell, Vector2.ONE*board_cell)
		if near:
			r = paper.project_floor_rect(cell.x, cell.y, geo.size) if on_paper else Rect2(board_origin + Vector2(cell)*board_cell, Vector2.ONE*board_cell)
		var half := int(a.get("h", 0))
		var blocked := near and not hover_valid and not GameEngine.is_valid(g, [a], hover_grid.x, hover_grid.y)
		var rim := Color("#88ffda") if hover_valid else Color("#ff7762")
		if not near: continue
		var box := r.grow(-1.6)
		var pts := CraftDraw._triangle_pts(box, half) if half != 0 else PackedVector2Array([box.position, Vector2(box.end.x,box.position.y), box.end, Vector2(box.position.x,box.end.y)])
		pts.append(pts[0])
		outlines.append([pts, rim])
		if blocked: crosses.append([r.get_center() if half == 0 else (pts[0]+pts[1]+pts[2])/3.0, half])
	# The place it would go lies on the board, the piece itself hangs just above it
	for o in outlines:
		if hover_valid: ci.draw_colored_polygon((o[0] as PackedVector2Array).slice(0, -1), Color(0.05, 0.04, 0.06, 0.28))
		ci.draw_polyline(o[0], ink, 6.0, true)
		ci.draw_polyline(o[0], o[1], 3.4, true)
	if not hand.is_empty(): _draw_piece(ci, p, hand.at - Vector2(0, 5.0 if hover_valid else 9.0), hand.size, hand.lean, 1.04, 7.0 if hover_valid else 14.0)
	for c in crosses:
		for sign_y in [-1.0,1.0]:
			var d := Vector2(1,sign_y) * board_cell * (0.20 if c[1] == 0 else 0.11)
			ci.draw_line(c[0]-d,c[0]+d,ink,6,true)
			ci.draw_line(c[0]-d,c[0]+d,Color.WHITE,3.2,true)
	if near and dragging_slot < tray_rects.size():
		var tray_center := tray_rects[dragging_slot].get_center()
		var label := "Release" if hover_valid else "No fit"
		var w := CraftFonts.button.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		ci.draw_string(CraftFonts.button,tray_center+Vector2(-w*0.5,5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)

func _update_hover(pos: Vector2) -> void:
	var hover_valid_before := hover_valid
	hover_valid = false
	hover_clear_cells.clear()
	if dragging_slot < 0 or g.is_empty():
		return
	var p: Variant = g["tray"][dragging_slot]
	if p == null:
		return
	var geo := BoardGeo.get_board(int(g["board"]))
	var lifted := _drag_center(pos, p)
	var pw := Pieces.piece_width(p)
	var ph := Pieces.piece_height(p)

	# Exact 3D ray-plane intersection onto the board floor (0.0000 drift!), with 2D headless fallback
	var gf: Vector2
	if paper != null and paper.visible:
		gf = paper.screen_to_grid_f(lifted, geo.size, 0.0)
	else:
		gf = Vector2((lifted.x - board_origin.x) / maxf(1.0, board_cell), (lifted.y - board_origin.y) / maxf(1.0, board_cell))

	var fx := gf.x - float(pw) * 0.5
	var fy := gf.y - float(ph) * 0.5
	# Hold a valid cell through small movements around a boundary.
	if hover_valid_before and absf(fx-hover_grid.x) <= 0.59 and absf(fy-hover_grid.y) <= 0.59 and GameEngine.is_valid(g,p,hover_grid.x,hover_grid.y):
		fx = hover_grid.x
		fy = hover_grid.y
	var gx := int(round(fx))
	var gy := int(round(fy))

	if GameEngine.is_valid(g, p, gx, gy):
		hover_grid = Vector2i(gx, gy)
		hover_valid = true
	else:
		# Kid-friendly magnetic snap: check immediate neighbors within 0.72 cells if almost lined up!
		var best_d := 0.72
		var best_g := Vector2i(-1, -1)
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if int(dx) == 0 and int(dy) == 0:
					continue
				var cx: int = gx + int(dx)
				var cy: int = gy + int(dy)
				var dist := Vector2(float(cx) - fx, float(cy) - fy).length()
				if dist < best_d and GameEngine.is_valid(g, p, cx, cy):
					best_d = dist
					best_g = Vector2i(cx, cy)
		if best_g.x >= 0:
			hover_grid = best_g
			hover_valid = true
		else:
			hover_grid = Vector2i(gx, gy)

	if hover_valid:
		var b: Array = g["b"]
		var placed := {}
		for a in p:
			var pidx := (hover_grid.x + int(a["x"])) + geo.size * (hover_grid.y + int(a["y"]))
			var ah := int(a.get("h", 0))
			if ah == 0:
				placed[pidx] = true
			elif b[pidx] != null and int(b[pidx].get("h", 0)) > 0 and absi(int(b[pidx]["h"]) - ah) == 2:
				# Fusing two complementary half-triangles creates a full block!
				placed[pidx] = true
		for ln in geo.lines:
			if ln.size() < 4:
				continue
			var full := true
			for idx in ln:
				var is_solid := placed.has(idx) or (b[idx] != null and int(b[idx].get("h", 0)) == 0)
				if not is_solid:
					full = false
					break
			if full:
				for idx in ln:
					hover_clear_cells[idx] = true

## What it says on each thing that can be tapped, for the voice.
func words_on(act: String, arg: Variant) -> String:
	var st: Dictionary = save_data.get("settings", {})
	var onoff := func(k: String, first := true): return " On" if bool(st.get(k, first)) else " Off"
	match act:
		"pick_mode": return ["Kids Adventure", "Score Attack", "Cosmic Rush", "Boss Rush"][int(arg)]
		"start_pilot": return String(CardCatalog.get_pilot_info(int(arg)).get("name", "")).get_slice(" ", 0)
		"toggle_music": return "Music" + onoff.call("music")
		"toggle_sfx": return "Sound Effects" + onoff.call("sfx")
		"toggle_beacon": return "Rescue Beacon" + onoff.call("beacon_sfx")
		"toggle_tts": return "Read Stickers Aloud" + onoff.call("tts")
		"toggle_motion": return "Reduced Motion" + onoff.call("reduced_motion", false)
		"next_call": return preload("res://scripts/Settings.gd").talk_words()
		"fork_safe", "fork_risk":
			var fk: Variant = run.get("fork", {})
			return String(fk.get(act.trim_prefix("fork_"), {}).get("title", "")) if fk is Dictionary else ""
		"look_reward", "pick_reward": return ""
		"manip": return "Rotate Board" if String(g.get("manip", "")) == "rotate" else "Drop Gravity"
	return {leave = "All games", settings = "Settings", settings_done = "Done", continue_run = "Continue", vault = "Sticker Book", home = "Home", pause = "Pause", resume = "Resume", vault_prev = "Back", vault_next = "Next",
		reroll = "Reroll", retry_stage = "Try again", play_again = "Play again", hint = "Hint", arm_rocket = "Rocket", arm_ufo = "U F O", mirror_tray = "Flip", wild_spark = "Spark",
		crew_help = "Help me", score_history = "Score details", score_close = "Close", fresh = "Swap Tray"}.get(act, "")

func read_list() -> Array:
	var out: Array = []
	for h in (hit_rects if overlay_hit_rects.is_empty() else overlay_hit_rects):
		var w := words_on(h.action, h.arg)
		if w != "": out.append([h.rect, w, null])
	return out

func _run_action(act: String, arg: Variant) -> void:
	if act == "read_screen":
		if app != null: app.reader.start()
		return
	# After a switch is flipped, its name says how it is now
	(func():
		if is_inside_tree(): Reader.later(words_on(act, arg))).call_deferred()
	if audio != null and bool(save_data.get("settings", {}).get("sfx", true)):
		audio.play_tap()
	match act:
		"leave":
			_write_save()
			if app != null:
				app.open("menu")
				return
		"score_history":
			score_index = _history().size()-1
			score_page = 0
			hover_tooltip.clear()
			sticky_tooltip.clear()
		"score_turn":
			score_index = int(arg)
			score_page = 0
		"score_page":
			score_page = int(arg)
		"score_close":
			score_index = -1
		"pick_mode":
			chosen_mode = int(arg)
			view = "pilot"
		"start_pilot":
			start_run(chosen_mode, int(arg))
		"continue_run":
			var back := resume_saved_run()
			if back: _check_stage_end()   # it may have stopped while somebody was helping
			if back and audio != null:
				audio.set_paused_duck(false)
				audio.set_music_scene("gameplay")
				_update_gameplay_music_hype()
		"home":
			sticker_drawer_open = false
			hover_tooltip.clear()
			sticky_tooltip.clear()
			if audio != null:
				audio.set_paused_duck(false)
				audio.set_music_scene("menu")
			if pilot_stage != null:
				pilot_stage.set_paused(false)
				pilot_stage.set_dragging(false)
			view = "home"
		"pause":
			sticker_drawer_open = false
			hover_tooltip.clear()
			sticky_tooltip.clear()
			if audio != null:
				audio.set_paused_duck(true)
			if pilot_stage != null:
				pilot_stage.set_paused(true)
			view = "pause"
			_write_save()
		"resume":
			if audio != null:
				audio.set_paused_duck(false)
			if pilot_stage != null:
				pilot_stage.set_paused(false)
			view = "play"
		"settings":
			sticker_drawer_open = false
			hover_tooltip.clear()
			sticky_tooltip.clear()
			settings_return_view = view if view in ["play", "pause"] else "home"
			view = "settings"
		"settings_done":
			if audio != null:
				audio.set_paused_duck(settings_return_view == "pause")
			if pilot_stage != null:
				pilot_stage.set_paused(settings_return_view == "pause")
			view = settings_return_view if (settings_return_view == "home" or not g.is_empty()) else "home"
		"toggle_drawer":
			sticker_drawer_open = not sticker_drawer_open
			drawer_page = 0
			hover_tooltip.clear()
			sticky_tooltip.clear()
		"close_drawer":
			sticker_drawer_open = false
		"drawer_prev":
			drawer_page = maxi(0, drawer_page - 1)
		"drawer_next":
			var b_sz := (g.get("build", []) as Array).size()
			drawer_page = mini(maxi(0, (b_sz - 1) / 10), drawer_page + 1)
		"toggle_sfx":
			var st: Dictionary = save_data.get("settings", {})
			st["sfx"] = not bool(st.get("sfx", true))
			save_data["settings"] = st
			if audio != null:
				audio.set_sfx_enabled(bool(st["sfx"]))
			_write_save()
		"toggle_music":
			var st: Dictionary = save_data.get("settings", {})
			st["music"] = Save.toggle("music")
			save_data["settings"] = st
			if audio != null:
				audio.set_music_enabled(bool(st["music"]))
			_write_save()
		"toggle_beacon":
			var st: Dictionary = save_data.get("settings", {})
			st["beacon_sfx"] = not bool(st.get("beacon_sfx", true))
			save_data["settings"] = st
			if audio != null:
				audio.set_beacon_sfx_enabled(bool(st["beacon_sfx"]))
			_write_save()
		"cycle_buddy":
			if pilot_stage != null:
				pilot_stage.cycle_buddy()
		"toggle_tts":
			var st: Dictionary = save_data.get("settings", {})
			st["tts"] = Save.toggle("voice")
			save_data["settings"] = st
			_write_save()
		"next_call":
			Save.next_call()
			Sound.greet()
		"toggle_motion":
			var st: Dictionary = save_data.get("settings", {})
			st["reduced_motion"] = not bool(st.get("reduced_motion", false))
			save_data["settings"] = st
			if pilot_stage != null:
				pilot_stage.set_reduced_motion(bool(st["reduced_motion"]))
			_write_save()
		"vault":
			vault_page = 0
			view = "vault"
		"vault_prev":
			vault_page = maxi(0, vault_page - 1)
		"vault_next":
			vault_page = mini(int((_book_ids().size() - 1) / 5), vault_page + 1)
		"look_reward":
			# The first tap reads it out, the second one takes it
			if picked == int(arg): pick_reward(int(arg))
			else:
				picked = int(arg)
				_speak("", picked)
		"crew_help":
			if help_ready(): _start_help(false)
			else: sticker_drawer_open = true
		"pick_reward":
			pick_reward(int(arg))
		"reroll":
			reroll_offers()
		"fork_safe":
			pick_fork(false)
		"fork_risk":
			pick_fork(true)
		"speak_card":
			var c := CardCatalog.get_card(int(arg))
			_speak("%s. %s" % [String(c["name"]), String(c["desc"])], int(arg))
		"inspect_card":
			inspected_card_id = int(arg)
		"scroll_stickers_l":
			sticker_scroll_x = maxf(0.0, sticker_scroll_x - 120.0)
		"scroll_stickers_r":
			sticker_scroll_x += 120.0
		"retry_stage":
			var mode := int(run.get("mode", 0))
			if mode == 0 or int(run.get("retries", 0)) > 0:
				if mode != 0:
					run["retries"] = int(run["retries"]) - 1
				_start_stage()
			else:
				notify("No retries left!")
		"play_again":
			start_run(int(run.get("mode", chosen_mode)), int(run.get("pilot", 0)))
		"switch_layer":
			if GameEngine.switch_layer(g, int(arg)):
				if block_fx != null:
					block_fx.clear_transient()
		"manip":
			if GameEngine.apply_board_manip(g):
				if block_fx != null:
					block_fx.finish_before_next_move()
				_flush_block_fx(BoardGeo.get_board(int(g["board"])))
				if audio != null:
					audio.play_special_magic()
				_check_stage_end()
		"fresh":
			if int(g.get("fresh", 0)) > 0:
				g["fresh"] = int(g["fresh"]) - 1
				GameEngine.deal(g)
				notify("Fresh tray dealt!")
				if audio != null:
					audio.play_special_magic()
			else:
				notify("No swaps left on this board!")
				if audio != null:
					audio.play_invalid()
		"arm_rocket":
			if int(g.get("charge", 0)) >= 3:
				if int(g.get("armed", 0)) == 1:
					g["armed"] = 0
					notify("Rocket disarmed.")
				else:
					g["armed"] = 1
					notify("Rocket ARMED! Drop a piece to blast its row.")
				_update_gameplay_music_hype(4.0, 0.75 if int(g["armed"]) == 1 else 0.0)
			else:
				notify("Clear %d more lines to charge Rocket!" % (3 - int(g.get("charge", 0))))
				if audio != null:
					audio.play_invalid()
		"arm_ufo":
			if int(g.get("charge", 0)) >= 3:
				if int(g.get("armed", 0)) == 2:
					g["armed"] = 0
					notify("UFO disarmed.")
				else:
					g["armed"] = 2
					notify("UFO ARMED! Drop a piece to beam a column.")
				_update_gameplay_music_hype(4.0, 0.75 if int(g["armed"]) == 2 else 0.0)
			else:
				notify("Clear %d more lines to charge UFO!" % (3 - int(g.get("charge", 0))))
				if audio != null:
					audio.play_invalid()
		"wild_spark":
			var n := GameEngine.use_wild_spark(g)
			if n > 0:
				if block_fx != null:
					block_fx.finish_before_next_move()
				_flush_block_fx(BoardGeo.get_board(int(g["board"])))
				notify("Wild Spark turned %d blocks special!" % n)
				if audio != null:
					audio.play_special_magic()
		"mirror_tray":
			for k in range(3):
				if k < g["tray"].size() and g["tray"][k] != null:
					if GameEngine.use_mirror_tray(g, k):
						notify("Piece flipped!")
						if audio != null:
							audio.play_special_magic()
						break
		"hint":
			var m: Variant = GameEngine.best_move(g)
			if m != null:
				hint_slot = int(m[0])
				hint_cells.clear()
				var p: Array = g["tray"][hint_slot]
				var geo := BoardGeo.get_board(int(g["board"]))
				for a in p:
					hint_cells[(int(m[1]) + int(a["x"])) + geo.size * (int(m[2]) + int(a["y"]))] = true
				notify("Try placing the glowing piece!")
			elif int(g["layers"]) > 1:
				var lf: Variant = GameEngine.has_any_layer_fit(g)
				if lf != null:
					GameEngine.switch_layer(g, int(lf["layer"]))
					if block_fx != null:
						block_fx.clear_transient()
					notify("Try Layer %d!" % (int(lf["layer"]) + 1))
	if view == "play" and act in ["switch_layer", "manip", "fresh", "arm_rocket", "arm_ufo", "wild_spark", "mirror_tray", "hint"]:
		_write_save()
	_mark_dirty()

## One step back. From the front page that means the home screen with all three games.
func go_back() -> void:
	if inspected_card_id >= 0:
		inspected_card_id = -1
		_mark_dirty()
	elif score_index >= 0: _run_action("score_close", null)
	elif sticker_drawer_open: _run_action("close_drawer", null)
	else:
		match view:
			"home": _run_action("leave", null)
			"play": _run_action("pause", null)
			"pause": _run_action("resume", null)
			"settings": _run_action("settings_done", null)
			"reward":
				_write_save()
				_run_action("home", null)
			_: _run_action("home", null)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Screens can not change while the phone is still sending the swipe, so wait a moment
		if is_inside_tree(): go_back.call_deferred()
		return
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and save_wait > 0.0: _write_save()
	if what == NOTIFICATION_APPLICATION_PAUSED and view == "play" and not g.is_empty():
		dragging_slot = -1
		hover_valid = false
		hover_clear_cells.clear()
		if pilot_stage != null:
			pilot_stage.set_dragging(false)
		score_index = -1
		_run_action("pause", null)

# === RENDERING ===

func _add_hit(rect: Rect2, action: String, arg: Variant = null) -> void:
	hit_rects.append({"rect": rect, "action": action, "arg": arg})

func _add_overlay_hit(rect: Rect2, action: String, arg: Variant = null) -> void:
	overlay_hit_rects.append({"rect": rect, "action": action, "arg": arg})

func _draw() -> void:
	CraftFonts.ensure_loaded()
	CraftTextures.ensure_loaded()
	hit_rects.clear()
	tooltip_zones.clear()
	var vp := get_viewport_rect().size
	if vp.x < 10 or vp.y < 10:
		return

	var is_board_visible := (view == "play" or view == "pause" or view == "fail") and not g.is_empty()
	if paper != null:
		paper.visible = is_board_visible and DisplayServer.get_name() != "headless"
	if pilot_stage != null and not is_board_visible and view != "pilot" and view != "victory":
		pilot_stage.hide_all()
	if board_overlay != null:
		board_overlay.visible = true
		board_overlay.queue_redraw()

	var show_sky := (view == "home" or is_board_visible or view == "reward" or view == "victory")
	var show_planets := (view == "home" or is_board_visible)
	CraftDraw.draw_cosmos_backdrop(self, vp, show_sky, anim_time, is_board_visible, show_planets)

	match view:
		"home": _draw_home(vp)
		"pilot": _draw_pilot_select(vp)
		"play", "pause", "fail": _draw_gameplay(vp)
		"reward": _draw_reward(vp)
		"settings": _draw_settings(vp)
		"victory": _draw_victory_certificate(vp)
		"vault": _draw_sticker_book(vp)

func _draw_home(vp: Vector2) -> void:
	var set_r := Rect2(vp.x - 66.0, 18.0, 48.0, 50.0)
	CraftDraw.draw_icon_button(self, set_r, CraftTextures.art_btn_settings)
	_add_hit(set_r, "settings")
	if app != null:
		var read_r := Rect2(144.0, 16.0, 56.0, 54.0)
		CraftDraw.draw_cardboard_panel(self, read_r, 5.0, Color("2f6f8f"))
		Reader.glyph(self, read_r.get_center() + Vector2(0, 2), 60.0)
		_add_hit(read_r, "read_screen")
		var home_r := Rect2(16.0, 18.0, 118.0, 50.0)
		CraftDraw.draw_cardboard_panel(self, home_r, 5.0)
		draw_string(CraftFonts.button, Vector2(home_r.position.x + 16.0, home_r.position.y + 32.0), "All games", HORIZONTAL_ALIGNMENT_LEFT, 90.0, 18, CraftDraw.COL_INK)
		_add_hit(home_r, "leave")

	var logo_w := minf(404.0, vp.x - 48.0)
	var logo_h := logo_w * 0.458
	var logo_r := Rect2((vp.x - logo_w) * 0.5, vp.y * 0.145, logo_w, logo_h)
	CraftDraw.draw_logo_craft(self, logo_r)

	var bw := minf(436.0, vp.x - 48.0)
	var bx := (vp.x - bw) * 0.5
	var y := logo_r.end.y + 30.0

	if has_saved_run():
		var cr := Rect2(bx, y, bw, 58.0)
		CraftDraw.draw_wood_button(self, cr, 1, "Continue Run", "Board %d • Score %s" % [int(save_data["active_run"].get("level", 1)), _fmt_num(int(save_data["active_g"].get("score", 0)))])
		CraftDraw.draw_paperclip(self, Vector2(cr.position.x + 26.0, cr.position.y - 4.0), true, -0.08, 36.0)
		_add_hit(cr, "continue_run")
		y += 70.0

	# A tall phone has room to spare: bigger buttons first, and the crew stands on the rest
	var u := clampf((vp.y - y - 150.0) / 330.0, 1.0, 1.42)
	var r0 := Rect2(bx, y, bw, 66.0 * u)
	CraftDraw.draw_wood_button(self, r0, 2, "Kids Adventure", "Take your time")
	CraftDraw.draw_thumbtack(self, Vector2(r0.position.x + 20.0, r0.position.y + 16.0), "red", 22.0)
	_add_hit(r0, "pick_mode", 0)

	var r1 := Rect2(bx, y + 80.0 * u, bw, 66.0 * u)
	CraftDraw.draw_wood_button(self, r1, 1, "Score Attack", "Beat 10 boards")
	CraftDraw.draw_thumbtack(self, Vector2(r1.end.x - 20.0, r1.position.y + 16.0), "blue", 22.0)
	_add_hit(r1, "pick_mode", 1)

	var half_w := (bw - 14.0) * 0.5
	var r2 := Rect2(bx, y + 160.0 * u, half_w, 82.0 * u)
	CraftDraw.draw_wood_button(self, r2, 3, "Cosmic Rush", "Race the clock")
	CraftDraw.draw_masking_tape(self, Vector2(r2.position.x + 22.0, r2.position.y + 6.0), Vector2(40.0, 14.0), -0.42)
	_add_hit(r2, "pick_mode", 2)

	var r3 := Rect2(bx + half_w + 14.0, y + 160.0 * u, half_w, 82.0 * u)
	CraftDraw.draw_wood_button(self, r3, 0, "Boss Rush", "Beat all 5 bosses")
	CraftDraw.draw_masking_tape(self, Vector2(r3.end.x - 22.0, r3.position.y + 6.0), Vector2(40.0, 14.0), 0.44)
	_add_hit(r3, "pick_mode", 3)

	var dock_y := y + 260.0 * u
	var dw := (bw - 12.0) * 0.5
	var dv := Rect2(bx, dock_y, dw, 54.0)
	CraftDraw.draw_cardboard_panel(self, dv, 6.0)
	CraftDraw.draw_paperclip(self, Vector2(dv.position.x + 18.0, dv.position.y - 4.0), false, -0.06, 34.0)
	var sb_txt := "Sticker Book (%d/%d)" % [(save_data.get("found", []) as Array).size(), _book_ids().size()]
	var sb_fs := 20
	while sb_fs > 14 and CraftFonts.craft_brush.get_string_size(sb_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sb_fs).x > dw - 24.0:
		sb_fs -= 1
	var sb_w := CraftFonts.craft_brush.get_string_size(sb_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sb_fs).x
	CraftDraw.draw_marker_ink(self, CraftFonts.craft_brush, Vector2(dv.position.x + (dw - sb_w) * 0.5 + 4.0, dv.position.y + 33.0), sb_txt, sb_fs, false, 1.0)
	_add_hit(dv, "vault")

	var db := Rect2(bx + dw + 12.0, dock_y, dw, 54.0)
	CraftDraw.draw_cardboard_panel(self, db, 6.0)
	CraftDraw.draw_brass_brad(self, Vector2(db.end.x - 14.0, db.position.y + 14.0), 16.0)
	var bests: Array = save_data.get("best", [0, 0, 0, 0])
	var best_all := 0
	for bv in bests:
		best_all = maxi(best_all, int(bv))
	var bt_txt := "Best Score: %s" % _fmt_num(best_all)
	var bt_fs := 20
	while bt_fs > 14 and CraftFonts.craft_brush.get_string_size(bt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, bt_fs).x > dw - 24.0:
		bt_fs -= 1
	var bt_w := CraftFonts.craft_brush.get_string_size(bt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, bt_fs).x
	CraftDraw.draw_marker_ink(self, CraftFonts.craft_brush, Vector2(db.position.x + (dw - bt_w) * 0.5 - 4.0, db.position.y + 33.0), bt_txt, bt_fs, false, 1.0)

	if CraftTextures.art_pilots.size() >= 2:
		var from := dock_y + 60.0
		var tall := clampf(vp.y - from - 34.0, 84.0, 230.0)
		var names := ["Liam", "Ezra"]
		for i in 2:
			var tex: Texture2D = CraftTextures.art_pilots[i]
			if tex == null: continue
			var foot := Vector2(bx + bw * (0.26 if i == 0 else 0.74), minf(vp.y - 34.0, from + tall + (vp.y - from - tall) * 0.4))
			var hop := 0.0 if _calm() or tall < 120.0 else absf(sin(anim_time * 1.7 + i * 1.3)) * 5.0
			if tall >= 120.0: CraftDraw.draw_cardboard_podium(self, Rect2(foot.x - 74.0, foot.y - 12.0, 148.0, 28.0), names[i], true)
			# The lion shares his picture with his dog, so it is drawn a little larger
			var high := tall * (1.2 if i == 0 else 1.0)
			var w := high * tex.get_width() / tex.get_height()
			draw_texture_rect(tex, Rect2(foot.x - w * 0.5, foot.y - high - hop + 2.0 + high * 0.02, w, high), false)

func _draw_pilot_select(vp: Vector2) -> void:
	var hdr := Rect2((vp.x - 320.0) * 0.5, 22.0, 320.0, 62.0)
	CraftDraw.draw_torn_kraft_strip(self, hdr, true, "WHO'S FLYING?", 26, true, true)
	CraftDraw.draw_binder_clip(self, Vector2(vp.x * 0.5, 18.0), 38.0)

	var sub: String = str(CardCatalog.MODES[chosen_mode])
	var sw := CraftFonts.hand.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(CraftFonts.hand, Vector2((vp.x - sw) * 0.5, 102.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f2d558"))

	var bw := minf(472.0, vp.x - 34.0)
	var bx := (vp.x - bw) * 0.5
	var avail_list_h := vp.y - 196.0
	var card_step := clampf(avail_list_h / 6.0, 114.0, 172.0)
	var card_h := card_step - 12.0
	var rig_sc := clampf(card_h / 1480.0, 0.072, 0.1)
	var u := clampf(card_h / 118.0, 1.0, 1.34)
	var y := 112.0
	var pin_styles := ["pushpin_red", "paperclip_silver", "pushpin_yellow", "washi", "paperclip_brass", "pushpin_blue"]
	var select_anchors := {}
	var order: Array[int] = []
	for idx in range(CardCatalog.PILOTS.size()):
		order.append(idx)
	order.sort_custom(func(a: int, b: int) -> bool:
		var na := String(CardCatalog.get_pilot_info(a)["name"]).to_lower()
		var nb := String(CardCatalog.get_pilot_info(b)["name"]).to_lower()
		return na < nb
	)
	for slot_ord in range(order.size()):
		var i: int = order[slot_ord]
		var p: Dictionary = CardCatalog.get_pilot_info(i)
		var r := Rect2(bx, y, bw, card_h)
		CraftDraw.draw_soft_shadow(self, r, Vector2(4, 8), 6.0, 0.38)
		draw_rect(r, CraftDraw.COL_PAPER, true)
		draw_rect(r, Color("#c8a67c"), false, 2.0)
		CraftDraw.draw_peeling_corner(self, r, 10.0)

		match pin_styles[slot_ord % pin_styles.size()]:
			"pushpin_red": CraftDraw.draw_thumbtack(self, Vector2(r.position.x + 18.0, r.position.y + 12.0), "red", 24.0)
			"pushpin_yellow": CraftDraw.draw_thumbtack(self, Vector2(r.end.x - 18.0, r.position.y + 12.0), "yellow", 24.0)
			"pushpin_blue": CraftDraw.draw_thumbtack(self, Vector2(r.position.x + 18.0, r.position.y + 12.0), "blue", 24.0)
			"paperclip_silver": CraftDraw.draw_paperclip(self, Vector2(r.position.x + 26.0, r.position.y - 4.0), false, -0.08, 36.0)
			"paperclip_brass": CraftDraw.draw_paperclip(self, Vector2(r.end.x - 28.0, r.position.y - 4.0), true, 0.10, 36.0)
			"washi": CraftDraw.draw_washi_tape(self, Vector2(r.position.x + 56.0, r.position.y + 4.0), 58.0, -0.14)

		if pilot_stage != null and pilot_stage.has_rig(i) and DisplayServer.get_name() != "headless":
			# Small cardboard shelf inside the card for live stop-motion Pilot rig!
			var mini_pod := Rect2(r.position.x + 14.0, r.end.y - 24.0, 88.0, 15.0)
			CraftDraw.draw_cardboard_podium(self, mini_pod, "", false)
			select_anchors[i] = Vector2(mini_pod.get_center().x, mini_pod.position.y + 5.0)
		else:
			var ptex := _pilot_portrait(i)
			if ptex != null:
				draw_texture_rect(ptex, Rect2(r.position.x + 14.0, r.position.y + 12.0, 84.0, card_h - 24.0), false)

		var tx := r.position.x + 112.0
		draw_string(CraftFonts.heading, Vector2(tx, r.position.y + 30.0 * u), String(p["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * u), CraftDraw.COL_INK)
		draw_string(CraftFonts.hand, Vector2(tx, r.position.y + 51.0 * u), "%s • Starts with %s" % [String(p["role"]), String(p["card"])], HORIZONTAL_ALIGNMENT_LEFT, bw - 122.0, int(13 * minf(u, 1.16)), Color("#7d6247"))
		draw_multiline_string(CraftFonts.body, Vector2(tx, r.position.y + 72.0 * u), String(p["perk"]), HORIZONTAL_ALIGNMENT_LEFT, bw - 126.0, int(12.6 * u), 3, Color("#3f2e1f"))
		_add_hit(r, "start_pilot", i)

		y += card_step

	if pilot_stage != null:
		pilot_stage.sync_pilot_select(select_anchors, rig_sc)

	var back_r := Rect2(bx, vp.y - 72.0, 138.0, 48.0)
	CraftDraw.draw_cardboard_panel(self, back_r, 5.0)
	CraftDraw.draw_brass_brad(self, Vector2(back_r.position.x + 14.0, back_r.position.y + 14.0), 14.0)
	draw_string(CraftFonts.button, Vector2(back_r.position.x + 42.0, back_r.position.y + 30.0), "Back", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CraftDraw.COL_INK)
	_add_hit(back_r, "home")

func _draw_gameplay(vp: Vector2) -> void:
	if g.is_empty():
		return
	var geo := BoardGeo.get_board(int(g["board"]))
	var mode := int(g["mode"])

	# === 0% - 29%: Paper Craft Sky + Compact Logo + Animated Character Podiums Flanking Score & Level ===
	var safe_top := _safe_top_inset(vp)
	var pause_r := Rect2(vp.x - 66.0, safe_top + 14.0, 50.0, 52.0)
	CraftDraw.draw_icon_button(self, pause_r, CraftTextures.art_btn_pause)
	_add_hit(pause_r, "pause")

	var logo_w := minf(212.0, vp.x * 0.40)
	var logo_h := logo_w * 0.458
	var logo_r := Rect2((vp.x - logo_w) * 0.5, safe_top + 66.0, logo_w, logo_h)
	if _history().is_empty() or mode == 0:
		CraftDraw.draw_logo_craft(self, logo_r)
	else:
		var move_w := minf(310.0,vp.x-154)
		_draw_last_move(Rect2((vp.x-move_w)*0.5,safe_top+57,move_w,80))

	if mode == 2:
		var kc := Vector2(44.0, safe_top + 44.0)
		CraftDraw.draw_kitchen_timer(self, kc, 22.0, float(g["clock"]), float(g["ice"]) > 0.0)
		_add_tooltip_zone(Rect2(kc - Vector2(26, 26), Vector2(52, 52)), "Kitchen Timer", "Reach the goal before time runs out! Clearing Ice blocks pauses the clock.", 26)

	# Single prominent cardboard podium on the left for YOUR selected pilot (no random second pilot!)
	var podium_y := clampf(safe_top + vp.y * 0.270, logo_r.end.y + 132.0, vp.y * 0.305)
	var p_idx := clampi(int(g.get("pilot", 0)), 0, CardCatalog.PILOTS.size() - 1)
	var pilot_d: Dictionary = CardCatalog.get_pilot_info(p_idx)
	var prim_short := String(pilot_d["name"]).split(" ")[0]

	var pod_l := Rect2(16.0, podium_y, 140.0, 26.0)
	podium = pod_l
	var ready_now := help_ready()
	if ready_now:   # he can help: his place lights up
		var beat := 0.5 + 0.5 * sin(anim_time * 5.0)
		draw_circle(pod_l.position + Vector2(70, -46), 66.0 + 5.0 * beat, Color(0.98, 0.84, 0.32, 0.30 + 0.2 * beat))
		draw_arc(pod_l.position + Vector2(70, -46), 68.0 + 5.0 * beat, 0, TAU, 40, Color("#f2b632"), 4.0, true)
	var left_anchor := Vector2(pod_l.get_center().x, pod_l.position.y + 7.0)
	if pilot_stage != null:
		pilot_stage.sync_gameplay_pilot(p_idx, left_anchor, 0.118)

	CraftDraw.draw_cardboard_podium(self, pod_l, prim_short, true)

	# Seamless fallback portrait only if headless or unrigged
	if (pilot_stage == null or not pilot_stage.has_rig(p_idx)) and p_idx < CraftTextures.art_pilots.size() and CraftTextures.art_pilots[p_idx] != null:
		var bob_u := -4.0 * absf(sin(pilot_react_timer * 10.0)) if pilot_react_timer > 0.0 else (-1.8 * sin(anim_time * 2.4))
		draw_circle(left_anchor + Vector2(0, 1.0), 28.0, Color(0.14, 0.09, 0.05, 0.28))
		draw_texture_rect(CraftTextures.art_pilots[p_idx], Rect2(left_anchor.x - 42.0, left_anchor.y - 92.0 + bob_u, 84.0, 92.0), false)

	var pod_l_hit := Rect2(pod_l.position.x, pod_l.position.y - 112.0, pod_l.size.x, 138.0)
	_add_hit(pod_l_hit, "crew_help" if ready_now else "toggle_drawer")
	_add_tooltip_zone(pod_l_hit, String(pilot_d["name"]), "%s (Tap to open Sticker Pocket!)" % String(pilot_d["perk"]), -1)

	# Clean, spacious Torn Kraft Cardboard SCORE & LEVEL Strips cleanly beside your Pilot!
	var hud_x := pod_l.end.x + 14.0
	var hud_w := maxf(220.0, vp.x - hud_x - 20.0)
	var prog := clampf(float(int(g["score"])) / maxf(1.0, float(int(g["target"]))), 0.0, 1.0)
	var need_lines := maxi(0,int(g.get("line_goal",0))-int(g.lines))
	var score_r := Rect2(hud_x, podium_y - 110.0, hud_w, 42.0)
	var score_txt := "SCORE: %s" % _fmt_num(int(g["score"]))
	if mode == 0: _draw_kids_goal(score_r)
	else: CraftDraw.draw_torn_kraft_strip(self, score_r, true, score_txt, 21, true, true, prog)
	_add_tooltip_zone(score_r, "Board Goal: %s" % _fmt_num(int(g["target"])), "Earn %s points and fill the line goal on Level %d. Each row or column counts." % [_fmt_num(int(g["target"])), int(g["level"])], 2)

	if not _history().is_empty():
		_add_hit(score_r,"score_history")
	var tgt_txt := "Goal %s" % _fmt_num(int(g["target"]))
	if int(g.get("line_goal",0)) > 0:
		tgt_txt += "    •    Lines %d/%d" % [int(g.lines),int(g.line_goal)]
	if prog >= 1 and need_lines > 0:
		tgt_txt = "Points done! Clear %d more line%s" % [need_lines,"" if need_lines==1 else "s"]
	elif need_lines == 0:
		tgt_txt = "Goal %s   •   %s to go" % [_fmt_num(int(g.target)),_fmt_num(maxi(0,int(g.target)-int(g.score)))]
	var tw_tgt := CraftFonts.hand.get_string_size(tgt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var tgt_x := score_r.position.x + (hud_w - tw_tgt) * 0.5
	var tgt_y := score_r.end.y + 14.0
	if mode != 0: draw_rect(Rect2(tgt_x - 7.0, tgt_y - 13.5, tw_tgt + 14.0, 18.0), Color(0.98, 0.96, 0.90, 0.88), true)
	if mode != 0: draw_string(CraftFonts.hand, Vector2(tgt_x, tgt_y), tgt_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CraftDraw.COL_INK)

	var lvl_w := minf(hud_w - 28.0, 224.0)
	var lvl_r := Rect2(hud_x + (hud_w - lvl_w) * 0.5 + 8.0, podium_y - (30.0 if mode == 0 else 42.0), lvl_w, 40.0)
	var lvl_txt := "LEVEL %d" % int(g["level"])
	CraftDraw.draw_torn_kraft_strip(self, lvl_r, false, lvl_txt, 20, false, true, -1.0)
	CraftDraw.draw_foil_star(self, Vector2(lvl_r.position.x - 6.0, lvl_r.position.y + 20.0), 20.0, -0.06)
	_add_tooltip_zone(lvl_r, "Level %d of %d" % [int(g["level"]), max_stages_for_mode(mode)], "Board shape: %s. Clear lines and chain combos for big points!" % geo.name, 33)

	var moves_lbl := "" if mode == 0 else ("%d moves left" % int(g["left"]))
	if mode == 2:
		moves_lbl = "Rush mode"
	var ml_w := CraftFonts.hand.get_string_size(moves_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_string(CraftFonts.hand, Vector2(hud_x + (hud_w - ml_w) * 0.5, lvl_r.end.y + 15.0), moves_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f2d558", 0.96))

	# Optional compact ribbon ONLY when Boss / 3-Layer Deck / Rotate-Gravity is active
	var top_board_y := podium_y + 38.0
	var boss_name := String(g.get("boss", ""))
	if not boss_name.is_empty():
		var br := Rect2(26.0, top_board_y - 2.0, vp.x - 52.0, 42.0)
		CraftDraw.draw_torn_note_scrap(self, br, "pushpin_red")
		CraftStickers.draw_boss_puppet(self, Vector2(br.position.x + 36.0, br.position.y + 21.0), 16.0, boss_name)
		draw_string(CraftFonts.button, Vector2(br.position.x + 62.0, br.position.y + 18.0), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#a33e39"))
		draw_string(CraftFonts.body, Vector2(br.position.x + 62.0, br.position.y + 35.0), String(g.get("rule", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, _fit(CraftFonts.body, String(g.get("rule", "")), br.size.x - 74.0, 15), CraftDraw.COL_INK)
		_add_tooltip_zone(br, "Boss: " + boss_name, String(g.get("rule", "")), 16)
		top_board_y += 45.0

	if int(g["layers"]) > 1:
		var l_gap := 8.0
		var tw := (vp.x - 68.0 - l_gap * 2.0) / 3.0
		for li in range(int(g["layers"])):
			var lr := Rect2(34.0 + float(li) * (tw + l_gap), top_board_y - 2.0, tw, 28.0)
			var is_cur := li == int(g["layer"])
			CraftDraw.draw_cardboard_panel(self, lr, 4.0, Color("#fff7e2") if is_cur else Color(0.84, 0.79, 0.72))
			if is_cur:
				CraftDraw.draw_brass_brad(self, Vector2(lr.end.x - 10.0, lr.position.y + 10.0), 12.0)
			draw_string(CraftFonts.button, Vector2(lr.position.x + 14.0, lr.position.y + 19.0), "Layer %d" % (li + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CraftDraw.COL_INK)
			_add_hit(lr, "switch_layer", li)
			_add_tooltip_zone(lr, "3-Layer Cardboard Deck", "Switch between 3 stacked boards! Pieces from your tray can be placed on any layer.", 11)
		top_board_y += 33.0
	elif not String(g["manip"]).is_empty():
		var mr := Rect2((vp.x - 210.0) * 0.5, top_board_y - 2.0, 210.0, 28.0)
		var is_rot := String(g["manip"]) == "rotate"
		var mlbl := ("Rotate Board (%d)" if is_rot else "Drop Gravity (%d)") % int(g["manip_uses"])
		CraftDraw.draw_cardboard_panel(self, mr, 4.0, Color("#fff4d6") if int(g["manip_uses"]) > 0 else Color(0.75, 0.72, 0.68))
		CraftDraw.draw_brass_brad(self, Vector2(mr.position.x + 12.0, mr.position.y + 14.0), 13.0)
		var mw := CraftFonts.button.get_string_size(mlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(CraftFonts.button, Vector2(mr.position.x + (mr.size.x - mw) * 0.5 + 6.0, mr.position.y + 19.0), mlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CraftDraw.COL_INK)
		_add_hit(mr, "manip")
		_add_tooltip_zone(mr, "Rotate Board" if is_rot else "Drop Gravity", "Spins every block on the board 90 degrees to open fresh fits!" if is_rot else "Slides every block straight down to the bottom of the box!", 30)
		top_board_y += 33.0

	# === 32.5% - 75.5%: Pale Corrugated Cardboard Box Board + the blocks inside ===
	tray_y_pos = vp.y * 0.778
	var avail_h := tray_y_pos - top_board_y - 24.0
	var board_px := minf(vp.x - 36.0, minf(478.0, maxf(300.0, avail_h)))
	var shake_off := block_fx.get_shake_offset(anim_time) if block_fx != null else Vector2.ZERO
	board_rect = Rect2((vp.x - board_px) * 0.5 + shake_off.x, top_board_y + shake_off.y, board_px, board_px)
	var pad := board_px * 0.106
	board_inner_rect = Rect2(board_rect.position + Vector2(pad, pad), Vector2(board_px - pad * 2.0, board_px - pad * 2.0))
	board_cell = board_inner_rect.size.x / float(geo.size)
	board_origin = board_inner_rect.position

	CraftDraw.draw_board_box_tray(self, board_rect)

	if paper != null and paper.visible:
		var pop_d := block_fx.pop_cells if block_fx != null else {}
		paper.sync_board(g, board_inner_rect, snap_anim_timer, snap_cells, anim_time, pop_d)

	var fb_y := board_rect.end.y + 19.0
	var combo_v := int(g.get("combo", 0))
	if combo_v >= 1:
		draw_string(CraftFonts.heading, Vector2(board_rect.position.x + 8.0, fb_y), "Combo %d" % combo_v, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f2d558"))
	# === 78% - 90%: Three Rounded Corrugated Cardboard Coasters ===
	var max_w := minf(478.0, vp.x - 36.0)
	var left_x := (vp.x - max_w) * 0.5
	var c_gap := 16.0
	var coaster_w := (max_w - c_gap * 2.0) / 3.0
	var coaster_h := minf(136.0, coaster_w * 0.94)
	tray_rects.clear()
	var tray: Array = g.get("tray", [])
	for k in range(3):
		var cr := Rect2(left_x + float(k) * (coaster_w + c_gap), tray_y_pos, coaster_w, coaster_h)
		tray_rects.append(cr)
		CraftDraw.draw_coaster(self, cr, hint_slot == k)
		if hint_slot == k:
			var pulse := 0.55 + 0.45 * sin(anim_time * 5.5)
			draw_rect(cr.grow(2.5), Color(0.95, 0.84, 0.34, pulse), false, 3.0)
		if k < tray.size() and tray[k] != null and (dragging_slot != k or not drag_moved) and (hand.is_empty() or hand.slot != k):
			var p: Array = tray[k]
			var pw := Pieces.piece_width(p)
			var ph := Pieces.piece_height(p)
			var ps := tray_size(p, cr)
			var px := cr.position.x + (coaster_w - float(pw) * ps) * 0.5
			var py := cr.position.y + (coaster_h - 12.0 - float(ph) * ps) * 0.5
			# Turning swings it around, and a new one drops in with a little bounce
			var f: float = clampf(land[k], 0.0, 1.0)
			var grown := 1.0 + 2.7 * pow(f - 1.0, 3.0) + 1.7 * pow(f - 1.0, 2.0)
			if grown > 0.02: _draw_piece(self, p, tray_middle(cr) - Vector2(0, (1.0 - f) * 26.0), ps, -PI * 0.5 * spin[k] * spin[k], grown)
			var sorted_cells := p
			# Fallback tooltip for the whole coaster if piece carries any special block
			for a in sorted_cells:
				var fsp := int(a.get("s", -1))
				if fsp >= 0 and fsp < CardCatalog.SPECIAL_NAMES.size():
					_add_tooltip_zone(cr, String(CardCatalog.SPECIAL_NAMES[fsp]) + " Block", String(CardCatalog.SPECIAL_EFFECTS[fsp]) + " (Tap to rotate, drag to place!)", fsp)
					break
			for a in sorted_cells:
				var pr := Rect2(Vector2(px + float(int(a["x"])) * ps, py + float(int(a["y"])) * ps), Vector2(ps, ps))
				var sp_id := int(a.get("s", -1))
				var hm_id := int(a.get("h", 0))
				# Specific per-block tooltip overrides whole-coaster fallback when hovering a distinct sticker
				if sp_id >= 0 and sp_id < CardCatalog.SPECIAL_NAMES.size():
					_add_tooltip_zone(pr.grow(6.0), String(CardCatalog.SPECIAL_NAMES[sp_id]) + " Block", String(CardCatalog.SPECIAL_EFFECTS[sp_id]) + " (Tap to rotate, drag to place!)", sp_id)
				elif hm_id != 0:
					_add_tooltip_zone(pr.grow(6.0), "Half-Triangle Piece", "Put it together with a triangle on the board. Tap to turn it.", 21)

	# === 91% - 98%: Bottom Corner Gear & Replay + Compact Corrugated Craft Tokens ===
	var bot_h := 56.0
	var bot_y := vp.y - bot_h - 20.0

	var set_r := Rect2(20.0, bot_y, 56.0, bot_h)
	CraftDraw.draw_icon_button(self, set_r, CraftTextures.art_btn_settings)
	_add_hit(set_r, "settings")
	_add_tooltip_zone(set_r, "Workbench Settings", "Toggle wood block sounds, voice reading (TTS), or reduced motion.", -1)

	var fresh_n := int(g.get("fresh", 0))
	var rep_r := Rect2(vp.x - 76.0, bot_y, 56.0, bot_h)
	CraftDraw.draw_icon_button(self, rep_r, CraftTextures.art_btn_replay, 1.0 if fresh_n > 0 else 0.52)
	if fresh_n > 0:
		var badge_c := Vector2(rep_r.end.x - 7.0, rep_r.position.y + 8.0)
		draw_circle(badge_c, 9.5, Color("#e0625b"))
		draw_arc(badge_c, 9.5, 0.0, TAU, 16, CraftDraw.COL_PAPER, 1.4)
		var fn_s := "%d" % fresh_n
		var fn_w := CraftFonts.button.get_string_size(fn_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(CraftFonts.button, Vector2(badge_c.x - fn_w * 0.5, badge_c.y + 4.0), fn_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CraftDraw.COL_PAPER)
	_add_hit(rep_r, "fresh")
	_add_tooltip_zone(rep_r, "Swap Tray (%d left)" % fresh_n, "Deals 3 brand-new wooden pieces onto your coasters.", 30)

	var has_spark := int(g.get("wild_sparks", 0)) > 0
	var has_mirror := bool(g.get("can_mirror", false))
	var token_count := 4 + (1 if has_spark else 0) + (1 if has_mirror else 0)
	var tok_gap := 8.0
	var mid_avail := vp.x - 184.0
	var tok_w := minf(66.0, (mid_avail - tok_gap * float(token_count - 1)) / float(token_count))
	var row_w := tok_w * float(token_count) + tok_gap * float(token_count - 1)
	var tx := (vp.x - row_w) * 0.5

	# Token 1: Pilot & Active Stickers Scrapbook Pocket
	var pilot_r := Rect2(tx, bot_y, tok_w, bot_h)
	CraftDraw.draw_cardboard_token(self, pilot_r, "", -1, true, -1, 3, false)
	var p_tok_tex := _pilot_portrait(p_idx)
	if p_tok_tex != null:
		var bob_p := -3.0 * sin(pilot_react_timer * 12.0) if pilot_react_timer > 0.0 else 0.0
		draw_texture_rect(p_tok_tex, Rect2(pilot_r.position + Vector2((tok_w - 38.0) * 0.5, 4.0 + bob_p), Vector2(38.0, 40.0)), false)
	CraftDraw.draw_paperclip(self, Vector2(pilot_r.position.x + 12.0, pilot_r.position.y - 6.0), false, -0.10, 26.0)
	var b_cnt := (g.get("build", []) as Array).size()
	var bc := Vector2(pilot_r.end.x - 8.0, pilot_r.end.y - 12.0)
	draw_circle(bc, 9.0, Color("#66a8d1"))
	draw_arc(bc, 9.0, 0.0, TAU, 16, CraftDraw.COL_PAPER, 1.3)
	var bcs := "%d" % b_cnt
	var bcw := CraftFonts.button.get_string_size(bcs, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(CraftFonts.button, Vector2(bc.x - bcw * 0.5, bc.y + 3.5), bcs, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CraftDraw.COL_PAPER)
	_add_hit(pilot_r, "toggle_drawer")
	_add_tooltip_zone(pilot_r, "%s (%d Stickers)" % [String(pilot_d["name"]), b_cnt], "%s Tap to open your Sticker Pocket & Bottle Caps!" % String(pilot_d["perk"]), -1)
	tx += tok_w + tok_gap

	# Token 2: Hint
	var hint_r := Rect2(tx, bot_y, tok_w, bot_h)
	CraftDraw.draw_cardboard_token(self, hint_r, "Hint", 2, true, -1, 3, true)
	_add_hit(hint_r, "hint")
	_add_tooltip_zone(hint_r, "Board Hint", "Highlights a smart move right on the board (unlimited uses!).", 2)
	tx += tok_w + tok_gap

	# Token 3: Rocket (with pulsing ARMED glow when armed!)
	var chg := mini(3, int(g.get("charge", 0)))
	var armed := int(g.get("armed", 0))
	var rock_r := Rect2(tx, bot_y, tok_w, bot_h)
	CraftDraw.draw_cardboard_token(self, rock_r, "ARMED" if armed == 1 else "Rocket", 34, chg >= 3, chg, 3, false)
	if armed == 1:
		var glow := 0.60 + 0.40 * sin(anim_time * 7.0)
		draw_rect(rock_r.grow(2.5), Color(0.96, 0.42, 0.36, glow), false, 3.0)
	_add_hit(rock_r, "arm_rocket")
	_add_tooltip_zone(rock_r, "Cardboard Rocket (%d/3)" % chg, "Fill all 3 lights by clearing lines, then tap & drop a piece to blast its entire row!", 34)
	tx += tok_w + tok_gap

	# Token 4: UFO (with pulsing ARMED glow when armed!)
	var ufo_r := Rect2(tx, bot_y, tok_w, bot_h)
	CraftDraw.draw_cardboard_token(self, ufo_r, "ARMED" if armed == 2 else "UFO", 35, chg >= 3, chg, 3, false)
	if armed == 2:
		var glow := 0.60 + 0.40 * sin(anim_time * 7.0)
		draw_rect(ufo_r.grow(2.5), Color(0.42, 0.72, 0.96, glow), false, 3.0)
	_add_hit(ufo_r, "arm_ufo")
	_add_tooltip_zone(ufo_r, "Toy UFO (%d/3)" % chg, "Fill all 3 lights by clearing lines, then tap & drop a piece to beam up the fullest column!", 35)
	tx += tok_w + tok_gap

	if has_spark:
		var sp_r := Rect2(tx, bot_y, tok_w, bot_h)
		CraftDraw.draw_cardboard_token(self, sp_r, "Spark", 36, true, -1, 3, true)
		_add_hit(sp_r, "wild_spark")
		_add_tooltip_zone(sp_r, "Wild Spark (%d left)" % int(g["wild_sparks"]), "Tap to turn plain blocks on the board into Special Blocks!", 36)
		tx += tok_w + tok_gap

	if has_mirror:
		var can_fl := not bool(g.get("mirror_used", false))
		var fl_r := Rect2(tx, bot_y, tok_w, bot_h)
		CraftDraw.draw_cardboard_token(self, fl_r, "Flip", 30, can_fl, -1, 3, true)
		_add_hit(fl_r, "mirror_tray")
		_add_tooltip_zone(fl_r, "Mirror Flip", "Flips your next tray piece horizontally (usable once per tray).", 30)

## Top overlay layer rendered ABOVE the board!
func _draw_board_overlay() -> void:
	if board_overlay == null:
		return
	overlay_hit_rects.clear()
	var ci := board_overlay
	var vp := get_viewport_rect().size
	var is_board_visible := (view == "play" or view == "pause" or view == "fail") and not g.is_empty()
	if parade_t < 4.0 and view in ["reward", "victory", "play"]: _draw_parade(ci)

	if is_board_visible:
		var geo := BoardGeo.get_board(int(g["board"]))
		var on_paper := paper != null and paper.visible
		var occ_ratio := float(GameEngine.occupied(g).size()) / maxf(1.0, float(geo.active.size()))
		var last_m := String(g.get("last_manip", ""))
		var b: Array = g["b"]
		var armor: Dictionary = g["armor"]

		if not on_paper:
			ci.draw_rect(board_inner_rect, Color(0.28, 0.19, 0.11, 0.42), false, 1.5)
			for i in geo.active:
				var gx := geo.gx(i)
				var gy := geo.gy(i)
				var cr := Rect2(board_origin + Vector2(float(gx) * board_cell, float(gy) * board_cell), Vector2(board_cell, board_cell))
				ci.draw_rect(cr, Color(0.26, 0.17, 0.10, 0.28), false, 1.0)

		# 1. Exact 3D-projected special floor tiles (Star, Conduit, Vault), Hint cells, & Armed blast preview!
		var armed := int(g.get("armed", 0))
		var rocket_preview_row := -1
		var ufo_preview_col := -1
		if dragging_slot >= 0 and hover_valid and armed == 1:
			rocket_preview_row = hover_grid.y
		elif dragging_slot >= 0 and hover_valid and armed == 2:
			# Fullest column preview for UFO
			var best_c := -1
			var best_cnt := -1
			for cx in range(geo.size):
				var cnt := 0
				for cy in range(geo.size):
					var id_c := cx + geo.size * cy
					if geo.mask[id_c] == 1 and b[id_c] != null:
						cnt += 1
				if cnt > best_cnt:
					best_cnt = cnt
					best_c = cx
			ufo_preview_col = best_c

		var hint_pulse := 0.55 + 0.45 * sin(anim_time * 5.5)
		for i in geo.active:
			var gx := geo.gx(i)
			var gy := geo.gy(i)
			var fr := paper.project_floor_rect(gx, gy, geo.size) if on_paper else Rect2(board_origin + Vector2(float(gx) * board_cell, float(gy) * board_cell), Vector2(board_cell, board_cell))
			if b[i] == null:
				if g["star_tiles"].has(i):
					ci.draw_rect(fr.grow(-2.5), Color(0.97, 0.92, 0.78, 0.46), true)
					CraftDraw.draw_foil_star(ci, fr.get_center(), fr.size.x * 0.28)
				elif g["conduit_tiles"].has(i):
					ci.draw_rect(fr.grow(-2.5), Color(0.75, 0.90, 0.98, 0.44), true)
				elif g["vault_tiles"].has(i):
					ci.draw_rect(fr.grow(-2.5), Color(0.96, 0.86, 0.68, 0.46), true)
					CraftDraw.draw_bottle_cap(ci, fr.get_center(), fr.size.x * 0.24)
			if hint_cells.has(i):
				ci.draw_rect(fr.grow(-1.5), Color(0.95, 0.84, 0.34, 0.38 * hint_pulse), true)
				ci.draw_rect(fr.grow(-1.5), Color(0.98, 0.88, 0.36, hint_pulse), false, 2.8)
			if hover_clear_cells.has(i):
				ci.draw_rect(fr.grow(-1.0), Color(1.0, 0.95, 0.62, 0.26), true)
			if gy == rocket_preview_row:
				ci.draw_rect(fr, Color(0.94, 0.38, 0.32, 0.28), true)
			if gx == ufo_preview_col:
				ci.draw_rect(fr, Color(0.42, 0.74, 0.96, 0.28), true)

		# 1b. Persistent tactical floor markers (Warp Pads, Spark Conduit icon, Paper-Ball crosshair!)
		var floor_rect_fn := func(gx: int, gy: int) -> Rect2:
			return paper.project_floor_rect(gx, gy, geo.size) if on_paper else Rect2(board_origin + Vector2(float(gx) * board_cell, float(gy) * board_cell), Vector2(board_cell, board_cell))
		var top_rect_fn := func(gx: int, gy: int) -> Rect2:
			return paper.project_top_rect(gx, gy, geo.size) if on_paper else Rect2(board_origin + Vector2(float(gx) * board_cell, float(gy) * board_cell), Vector2(board_cell, board_cell))
		if block_fx != null:
			block_fx.draw_floor_markers(ci, g, geo, floor_rect_fn, anim_time)

		# 2. Placed blocks (2.5D headless fallback) + Die-Cut Stickers projected onto exact 3D cube tops!
		for gy in range(geo.size):
			for gx in range(geo.size):
				var i := gx + geo.size * gy
				if geo.mask[i] == 0 or b[i] == null:
					continue
				var tile: Dictionary = b[i]
				var cr := Rect2(board_origin + Vector2(float(gx) * board_cell, float(gy) * board_cell), Vector2(board_cell, board_cell))
				var mood := "none"
				if hover_clear_cells.has(i):
					mood = "excited"
				elif i % 6 == 0:
					if last_m == "rotate" and int(g["moves"]) > 0:
						mood = "dizzy"
					elif last_m == "gravity" and int(g["moves"]) > 0:
						mood = "surprised"
					elif occ_ratio >= 0.72:
						mood = "nervous"
					elif idle_time >= 10.0:
						mood = "sleeping"

				if not on_paper:
					var draw_r := cr
					if snap_anim_timer > 0.0 and snap_cells.has(Vector2i(gx, gy)):
						var sq := sin(clampf(snap_anim_timer / 0.22, 0.0, 1.0) * PI) * 2.5
						draw_r = Rect2(cr.position + Vector2(-sq * 0.5, sq), cr.size + Vector2(sq, -sq))
					CraftDraw.draw_wood_cube(ci, draw_r, int(tile["c"]), int(tile.get("h", 0)), int(tile.get("s", -1)), mood, i * 13 + int(g["board"]), int(tile.get("c2", -1)), 1.0, true)
				else:
					var top_r := paper.project_top_rect(gx, gy, geo.size)
					var top_c := top_r.get_center()
					var sp_id := int(tile.get("s", -1))
					var hm := int(tile.get("h", 0))
					if sp_id >= 0 and sp_id < CardCatalog.SPECIAL_NAMES.size():
						var tilt := float(((i * 13 + int(g["board"])) % 7) - 3) * 0.032
						CraftStickers.draw_special_sticker(ci, top_c, top_r.size.x * (0.39 if hm == 0 else 0.26), sp_id, tilt, 1.0)
					elif hm == 0 and mood != "none":
						CraftDraw._draw_living_face(ci, top_c, top_r.size.x, mood, 1.0)

		# 3. Persistent per-block physical states (3D-aligned ice frost & icicles, live flames, lightning sparks, bomb fuse, black hole, lunar shadow!)
		if block_fx != null:
			var red_mot := bool(save_data.get("settings", {}).get("reduced_motion", false))
			block_fx.draw_block_states(ci, g, geo, top_rect_fn, anim_time, red_mot)

		# 4. Active dynamic per-block action VFX (flying Rockets, UFO tractor beams, breaking wood chunks, ice shards, lasers, vortices, stamps!)
		if block_fx != null:
			block_fx.draw_active_effects(ci, anim_time)

		for pt in clear_bursts:
			var t_a := clampf(float(pt["life"]) / maxf(0.01, float(pt["max_life"])), 0.0, 1.0)
			var c_pt := Color(pt["col"] as Color, t_a)
			ci.draw_circle(pt["pos"] as Vector2, float(pt["size"]) * (0.6 + 0.4 * t_a), c_pt)

		if view == "play" and drag_moved and dragging_slot >= 0 and g["tray"][dragging_slot] != null:
			_draw_landing(ci, geo, on_paper)
		elif view == "play" and not hand.is_empty() and hand.home and hand.slot < g["tray"].size() and g["tray"][hand.slot] != null:
			_draw_piece(ci, g["tray"][hand.slot], hand.at, hand.size, hand.lean, 1.0, 10.0)

		# 6. Active Mouse-Hover or Thumb-Tap Craft Tooltip!
		if view == "play" and not sticker_drawer_open and inspected_card_id < 0 and score_index < 0:
			var active_tip := sticky_tooltip if not sticky_tooltip.is_empty() else hover_tooltip
			if not active_tip.is_empty() and (dragging_slot < 0 or not drag_moved):
				CraftDraw.draw_craft_tooltip(
					ci, vp,
					active_tip["anchor"] as Vector2,
					String(active_tip["title"]),
					String(active_tip["desc"]),
					int(active_tip.get("sticker_id", -1)),
					58.0 if not sticky_tooltip.is_empty() else 36.0
				)

		if view == "play": _draw_shown(ci)

		# 7. Pilot Quip Speech Note when triggered during gameplay
		if view == "play" and pilot_quip_timer > 0.0 and not pilot_quip.is_empty():
			var qw := CraftFonts.hand.get_string_size(pilot_quip, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 28.0
			var qr := Rect2(24.0, vp.y - 122.0, minf(vp.x - 48.0, qw), 34.0)
			CraftDraw.draw_torn_note_scrap(ci, qr, "tape")
			ci.draw_string(CraftFonts.hand, Vector2(qr.position.x + 14.0, qr.position.y + 23.0), pilot_quip, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CraftDraw.COL_INK)

		# 8. Collapsible Pilot & Active Stickers Scrapbook Pocket Drawer
		if view == "play" and sticker_drawer_open:
			_draw_pilot_pocket_drawer(ci, vp)

	# 9. Modals above 3D board
	if view == "pause":
		_draw_pause_notebook(ci, vp)
	elif view == "fail":
		_draw_fail_overlay(ci, vp)

	if inspected_card_id >= 0:
		_draw_inspect_modal(ci, vp, inspected_card_id)

	# 10. Toast Notification pinned with a yellow pushpin!
	if toast_timer > 0.0 and not toast_msg.is_empty():
		var tw := minf(vp.x - 44.0, maxf(190.0, CraftFonts.button.get_string_size(toast_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 44.0))
		var tr := Rect2((vp.x - tw) * 0.5, vp.y - 122.0, tw, 38.0)
		CraftDraw.draw_torn_note_scrap(ci, tr, "pushpin_yellow")
		var mw := CraftFonts.button.get_string_size(toast_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		ci.draw_string(CraftFonts.button, Vector2(tr.position.x + (tr.size.x - mw) * 0.5, tr.position.y + 25.0), toast_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CraftDraw.COL_INK)

	if score_index >= 0:
		_draw_history(ci,vp)

func _number(value: float) -> String:
	if is_equal_approx(value,roundf(value)):
		return _fmt_num(roundi(value))
	return str(snappedf(value,0.0001))

func _centered(ci: CanvasItem, at: Vector2, label: String, width: float, size_px: int, color: Color) -> void:
	var font := CraftFonts.button
	while size_px > 11 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x > width:
		size_px -= 1
	ci.draw_string(font,at-Vector2(width*0.5,0),label,HORIZONTAL_ALIGNMENT_CENTER,width,size_px,color)

func _history() -> Array:
	return g.get("history",[])

func _draw_last_move(r: Rect2) -> void:
	var move: Dictionary = _history().back()
	CraftDraw.draw_torn_note_scrap(self,r,"tape")
	var center := Vector2(r.get_center().x,r.position.y)
	var desc := "Placement"
	if int(move.lines) > 0:
		desc = "%d line%s  ·  Combo %d" % [int(move.lines),"" if int(move.lines)==1 else "s",int(move.combo)]
	elif int(move.combo) > 0:
		desc = "Combo %d saved" % int(move.combo)
	elif not move.boosts.is_empty():
		desc = str(move.boosts.keys()[0])
	_centered(self,center+Vector2(0,27),"%s     +%s" % [desc,_fmt_num(int(move.points))],r.size.x-24,19,Color("#154638"))
	var expr := "%s base  ×  %s" % [_number(move.base),_number(move.mult)]
	if int(move.scale)>1:
		expr += "  ×  %d level" % int(move.scale)
	_centered(self,center+Vector2(0,50),expr,r.size.x-24,16,CraftDraw.COL_INK)
	_centered(self,center+Vector2(0,70),"Tap for the breakdown",r.size.x-24,13,Color("#78512d"))
	_add_hit(r,"score_history")

func _score_rows(move: Dictionary) -> Array:
	var rows := []
	for key in move.items:
		rows.append([str(key),_number(float(move.items[key]))])
	rows.append(["Base points",_number(move.base)])
	for key in move.boosts:
		rows.append([str(key),"×"+_number(move.boosts[key])])
	rows.append(["After multipliers • rounded",_fmt_num(maxi(1,roundi(float(move.base)*float(move.mult))))])
	if int(move.scale)>1:
		rows.append(["Level bonus","×%d" % int(move.scale)])
	rows.append(["Move total","+"+_fmt_num(int(move.points))])
	rows.append(["Board score",_fmt_num(int(move.total))])
	if not move.stickers.is_empty():
		rows.append(["Sticker effects • already included",""])
		for detail in move.stickers:
			rows.append([detail,""])
	return rows

func _draw_history(ci: CanvasItem, vp: Vector2) -> void:
	var history := _history()
	if history.is_empty():
		return
	score_index = clampi(score_index,0,history.size()-1)
	var move: Dictionary = history[score_index]
	var rows := _score_rows(move)
	var pages := ceili(rows.size()/12.0)
	score_page = clampi(score_page,0,pages-1)
	overlay_hit_rects.clear()
	var wh := Vector2(minf(vp.x-42,460),minf(680,vp.y-90))
	var card := Rect2((vp-wh)*0.5,wh)
	var cx := card.get_center().x
	var y := card.position.y
	ci.draw_rect(Rect2(Vector2.ZERO,vp),Color(0.02,0.05,0.09,0.81))
	CraftDraw.draw_soft_shadow(ci,card,Vector2(4,8),8,0.6)
	ci.draw_rect(card,CraftDraw.COL_PAPER)
	CraftDraw.draw_masking_tape(ci,Vector2(cx,y),Vector2(90,21),-0.04)
	_centered(ci,Vector2(cx,y+46),"Move %d     +%s" % [int(move.turn),_fmt_num(int(move.points))],wh.x-32,25,Color("#164b3f"))
	var sub := "Lines %d  ·  Combo %d  ·  ×%s total multiplier" % [int(move.lines),int(move.combo),_number(move.mult)]
	_centered(ci,Vector2(cx,y+76),sub,wh.x-32,16,CraftDraw.COL_INK)
	for i in range(score_page*12,mini(rows.size(),score_page*12+12)):
		var dy := y+118+(i%12)*34
		var row: Array = rows[i]
		var amount := str(row[1])
		var ink := Color("#14644f") if row[0] in ["Move total","Base points"] else CraftDraw.COL_INK
		ci.draw_line(Vector2(card.position.x+22,dy+7),Vector2(card.end.x-22,dy+7),Color(0.3,0.2,0.1,0.18))
		var amount_w := CraftFonts.button.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		ci.draw_string(CraftFonts.button,Vector2(card.position.x+24,dy),str(row[0]),HORIZONTAL_ALIGNMENT_LEFT,wh.x-60-amount_w,16,ink)
		ci.draw_string(CraftFonts.button,Vector2(card.end.x-24-amount_w,dy),amount,HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
	if pages>1:
		var more := Rect2(cx-110,card.end.y-140,220,44)
		CraftDraw.draw_wood_button(ci,more,1,"Details %d/%d  >" % [score_page+1,pages],"")
		_add_overlay_hit(more,"score_page",(score_page+1)%pages)
	for j in range(3):
		var w := (wh.x-64)/3
		var button := Rect2(card.position.x+22+j*(w+10),card.end.y-76,w,48)
		var dest := score_index+j-1
		var enabled := dest>=0 and dest<history.size()
		CraftDraw.draw_wood_button(ci,button,2 if j==1 else 1,["Earlier","Close","Later"][j],"",enabled)
		if enabled:
			_add_overlay_hit(button,"score_close" if j==1 else "score_turn",dest)

func _draw_pilot_pocket_drawer(ci: CanvasItem, vp: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.05, 0.09, 0.58), true)
	var dw := minf(456.0, vp.x - 40.0)
	var dh := 366.0
	var dr := Rect2((vp.x - dw) * 0.5, vp.y - dh - 94.0, dw, dh)
	CraftDraw.draw_cardboard_panel(ci, dr, 8.0)
	CraftDraw.draw_binder_clip(ci, Vector2(dr.position.x + dw * 0.5, dr.position.y - 4.0), 40.0)
	CraftDraw.draw_washi_tape(ci, Vector2(dr.end.x - 46.0, dr.position.y + 8.0), 56.0, 0.22)

	var p_idx := clampi(int(g.get("pilot", 0)), 0, CardCatalog.PILOTS.size() - 1)
	var pilot: Dictionary = CardCatalog.get_pilot_info(p_idx)
	var p_dr_tex := _pilot_portrait(p_idx)
	if p_dr_tex != null:
		ci.draw_texture_rect(p_dr_tex, Rect2(dr.position + Vector2(16, 22), Vector2(72, 78)), false)
	ci.draw_string(CraftFonts.heading, Vector2(dr.position.x + 100.0, dr.position.y + 44.0), String(pilot["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CraftDraw.COL_INK)
	ci.draw_multiline_string(CraftFonts.body, Vector2(dr.position.x + 100.0, dr.position.y + 66.0), String(pilot["perk"]), HORIZONTAL_ALIGNMENT_LEFT, dw - 180.0, 12, 2, Color("#4a3828"))

	CraftDraw.draw_bottle_cap(ci, Vector2(dr.end.x - 54.0, dr.position.y + 42.0), 14.0, "%d" % int(g.get("cash", 0)))

	var build: Array = g.get("build", [])
	var per_p := 10
	var total_p := maxi(1, int(ceil(float(build.size()) / float(per_p))))
	drawer_page = clampi(drawer_page, 0, total_p - 1)
	var hdr_s := "Active Boost Stickers (tap any to inspect):" if total_p == 1 else ("Active Boost Stickers (Page %d/%d):" % [drawer_page + 1, total_p])
	ci.draw_string(CraftFonts.hand, Vector2(dr.position.x + 18.0, dr.position.y + 122.0), hdr_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#4a3828"))

	var cols := 5
	var cell_w := (dw - 36.0) / float(cols)
	var sy := dr.position.y + 132.0
	var start_bi := drawer_page * per_p
	for slot_i in range(mini(per_p, build.size() - start_bi)):
		var bi := start_bi + slot_i
		var col_i := slot_i % cols
		var row_i := slot_i / cols
		var cid := int(build[bi])
		var c := CardCatalog.get_card(cid)
		var chip := Rect2(dr.position.x + 18.0 + float(col_i) * cell_w + 4.0, sy + float(row_i) * 86.0, cell_w - 8.0, 76.0)
		CraftDraw.draw_soft_shadow(ci, chip, Vector2(2, 4), 4.0, 0.30)
		ci.draw_rect(chip, CraftDraw.COL_PAPER, true)
		CraftDraw.draw_peeling_corner(ci, chip, 7.0)
		if bi % 2 == 0:
			CraftDraw.draw_paperclip(ci, Vector2(chip.position.x + 14.0, chip.position.y - 3.0), false, -0.06, 22.0)
		else:
			CraftDraw.draw_thumbtack(ci, Vector2(chip.end.x - 10.0, chip.position.y + 8.0), "yellow", 14.0)
		CraftStickers.draw_special_sticker(ci, Vector2(chip.position.x + chip.size.x * 0.5, chip.position.y + 30.0), 21.0, int(c["icon"]), -0.04 if bi % 2 == 0 else 0.04)
		var cname := String(c["name"])
		if cname.length() > 9:
			cname = cname.substr(0, 8) + "."
		var nw := CraftFonts.body_bold.get_string_size(cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		ci.draw_string(CraftFonts.body_bold, Vector2(chip.position.x + (chip.size.x - nw) * 0.5, chip.end.y - 8.0), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CraftDraw.COL_INK)
		_add_overlay_hit(chip, "inspect_card", cid)

	if total_p > 1:
		var pr := Rect2(dr.position.x + 22.0, dr.end.y - 46.0, 84.0, 36.0)
		CraftDraw.draw_cardboard_panel(ci, pr, 3.0)
		ci.draw_string(CraftFonts.button, Vector2(pr.position.x + 22.0, pr.position.y + 23.0), "Prev", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CraftDraw.COL_INK)
		_add_overlay_hit(pr, "drawer_prev")
		var nr := Rect2(dr.end.x - 106.0, dr.end.y - 46.0, 84.0, 36.0)
		CraftDraw.draw_cardboard_panel(ci, nr, 3.0)
		ci.draw_string(CraftFonts.button, Vector2(nr.position.x + 24.0, nr.position.y + 23.0), "Next", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CraftDraw.COL_INK)
		_add_overlay_hit(nr, "drawer_next")

	var close_r := Rect2(dr.position.x + (dw - 130.0) * 0.5, dr.end.y - 46.0, 130.0, 36.0)
	CraftDraw.draw_wood_button(ci, close_r, 2, "Close", "")
	_add_overlay_hit(close_r, "close_drawer")

func _draw_reward(vp: Vector2) -> void:
	var hdr := Rect2((vp.x - 310.0) * 0.5, 22.0, 310.0, 50.0)
	CraftDraw.draw_torn_kraft_strip(self, hdr, true, "PICK A STICKER!", 24, true, true)

	var kids := int(run.get("mode", 1)) == 0
	var sub := "Board %d clear  •  +%d stars  •  %s points  •  Details" % [int(run.level), last_stars, _fmt_num(int(g.score))]
	var sw := CraftFonts.hand.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var sub_r := Rect2((vp.x - sw - 28.0) * 0.5, 76.0, sw + 28.0, 28.0)
	_add_hit(sub_r.grow(6),"score_history")
	CraftDraw.draw_torn_note_scrap(self, sub_r, "tape")
	draw_string(CraftFonts.hand, Vector2((vp.x - sw) * 0.5, sub_r.position.y + 19.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CraftDraw.COL_INK)

	CraftStickers.draw_spaceship(self, Vector2(vp.x * (0.5 if not kids else 0.24), 148.0), 0.72, int(run.get("level", 1)))
	if kids:   # how good it was, without numbers
		for i in 3:
			var sc := Vector2(vp.x * 0.44 + i * 62.0, 150.0 - (8.0 if i == 1 else 0.0))
			draw_circle(sc, 29.0, Color(0.05, 0.1, 0.16, 0.45))
			if i < last_stars: CraftDraw.draw_foil_star(self, sc, 28.0 + 2.0 * sin(anim_time * 3.0 + i))

	var opts: Array = g.get("options", [])
	var bw := minf(468.0, vp.x - 36.0)
	var bx := (vp.x - bw) * 0.5
	var y := 208.0
	for i in range(opts.size()):
		var cid := int(opts[i])
		var c := CardCatalog.get_card(cid)
		var cr := Rect2(bx, y, bw, 148.0)
		if kids and picked == cid: draw_rect(cr.grow(7.0 + 2.0 * sin(anim_time * 5.0)), Color("#f2b632"))
		var spk_r := CraftDraw.draw_rarity_sticker_card(self, cr, c, anim_time, true)
		_add_hit(cr, "look_reward" if kids else "pick_reward", cid)
		if kids and picked == cid:
			var take := Rect2(cr.end.x - 134.0, cr.position.y + 4.0, 82.0, 32.0)
			CraftDraw.draw_wood_button(self, take, 2, "Take", "")
		_add_hit(spk_r, "speak_card", cid)
		y += 164.0

	var rr := Rect2(bx, y + 6.0, 206.0, 48.0)
	CraftDraw.draw_cardboard_panel(self, rr, 5.0)
	CraftDraw.draw_bottle_cap(self, Vector2(rr.position.x + 26.0, rr.position.y + 24.0), 12.0, "")
	draw_string(CraftFonts.button, Vector2(rr.position.x + 48.0, rr.position.y + 30.0), "Reroll (%d caps)" % int(run.get("cash", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CraftDraw.COL_INK)
	_add_hit(rr, "reroll")

	var fk: Variant = g.get("fork", null)
	if fk != null and typeof(fk) == TYPE_DICTIONARY and not bool(g.get("fork_picked", false)):
		var fy := y + 70.0
		draw_string(CraftFonts.hand, Vector2(bx, fy), "Bonus Route Choice:", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f2e6cf"))
		var fw := (bw - 12.0) * 0.5
		var fsafe := Rect2(bx, fy + 10.0, fw, 74.0)
		CraftDraw.draw_wood_button(self, fsafe, 2, String(fk["safe"]["title"]), "+2 Bottle Caps")
		CraftDraw.draw_masking_tape(self, Vector2(fsafe.position.x + 26.0, fsafe.position.y + 4.0), Vector2(44.0, 14.0), -0.35)
		_add_hit(fsafe, "fork_safe")
		var frisk := Rect2(bx + fw + 12.0, fy + 10.0, fw, 74.0)
		CraftDraw.draw_wood_button(self, frisk, 0, String(fk["risk"]["title"]), "Rare Sticker + 4 Ice")
		CraftDraw.draw_washi_tape(self, Vector2(frisk.end.x - 34.0, frisk.position.y + 4.0), 54.0, 0.25)
		_add_hit(frisk, "fork_risk")

func _draw_pause_notebook(ci: CanvasItem, vp: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.05, 0.09, 0.62), true)
	var card := Rect2((vp.x - 364.0) * 0.5, vp.y * 0.27, 364.0, 326.0)
	CraftDraw.draw_soft_shadow(ci, card, Vector2(6, 12), 10.0, 0.48)
	ci.draw_texture_rect(CraftTextures.notebook_paper, card, true)
	ci.draw_rect(card, Color("#c8a67c"), false, 2.0)
	ci.draw_line(Vector2(card.position.x, card.position.y + 162.0), Vector2(card.end.x, card.position.y + 162.0), Color(0.2, 0.15, 0.1, 0.14), 2.0)
	CraftDraw.draw_binder_clip(ci, Vector2(card.position.x + card.size.x * 0.5, card.position.y - 4.0), 42.0)
	CraftDraw.draw_thumbtack(ci, Vector2(card.position.x + 22.0, card.position.y + 20.0), "red", 24.0)

	var tw := CraftFonts.heading.get_string_size("Paused", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	ci.draw_string(CraftFonts.heading, Vector2(card.position.x + (card.size.x - tw) * 0.5, card.position.y + 60.0), "Paused", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, CraftDraw.COL_INK)
	var b1 := Rect2(card.position.x + 36.0, card.position.y + 92.0, 292.0, 56.0)
	CraftDraw.draw_wood_button(ci, b1, 2, "Resume", "")
	_add_overlay_hit(b1, "resume")
	var b2 := Rect2(card.position.x + 36.0, card.position.y + 164.0, 292.0, 54.0)
	CraftDraw.draw_wood_button(ci, b2, 1, "Settings", "")
	_add_overlay_hit(b2, "settings")
	var b3 := Rect2(card.position.x + 36.0, card.position.y + 234.0, 292.0, 54.0)
	CraftDraw.draw_wood_button(ci, b3, 0, "Quit to Home", "")
	_add_overlay_hit(b3, "home")

func _draw_fail_overlay(ci: CanvasItem, vp: Vector2) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.05, 0.09, 0.65), true)
	var card := Rect2((vp.x - 374.0) * 0.5, vp.y * 0.29, 374.0, 286.0)
	CraftDraw.draw_cardboard_panel(ci, card, 8.0)
	CraftDraw.draw_masking_tape(ci, Vector2(card.position.x + 26.0, card.position.y + 6.0), Vector2(54.0, 16.0), -0.45)
	CraftDraw.draw_thumbtack(ci, Vector2(card.end.x - 24.0, card.position.y + 18.0), "red", 24.0)

	var tw := CraftFonts.heading.get_string_size(fail_reason, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	ci.draw_string(CraftFonts.heading, Vector2(card.position.x + (card.size.x - tw) * 0.5, card.position.y + 56.0), fail_reason, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, CraftDraw.COL_INK)
	if not _history().is_empty():
		var detail := Rect2(vp.x*0.5-112,card.position.y-70,224,44)
		CraftDraw.draw_wood_button(ci,detail,1,"Score details","")
		_add_overlay_hit(detail,"score_history")
	var rem := int(run.get("retries", 0))
	var sub := "Unlimited retries" if int(run.get("mode", 0)) == 0 else ("%d retries left" % rem)
	var sw := CraftFonts.hand.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	ci.draw_string(CraftFonts.hand, Vector2(card.position.x + (card.size.x - sw) * 0.5, card.position.y + 84.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#4a3828"))

	var can_retry := int(run.get("mode", 0)) == 0 or rem > 0
	var b1 := Rect2(card.position.x + 38.0, card.position.y + 114.0, 298.0, 58.0)
	CraftDraw.draw_wood_button(ci, b1, 2, "Try Board Again", "", can_retry)
	if can_retry:
		_add_overlay_hit(b1, "retry_stage")
	var b2 := Rect2(card.position.x + 38.0, card.position.y + 188.0, 298.0, 56.0)
	CraftDraw.draw_wood_button(ci, b2, 0, "Back Home", "")
	_add_overlay_hit(b2, "home")

func _draw_victory_certificate(vp: Vector2) -> void:
	if not _history().is_empty():
		var detail := Rect2(vp.x*0.5-112,32,224,44)
		CraftDraw.draw_wood_button(self,detail,1,"Score details","")
		_add_hit(detail,"score_history")
	var cert := Rect2(24.0, 96.0, vp.x - 48.0, vp.y - 216.0)
	CraftDraw.draw_soft_shadow(self, cert, Vector2(6, 12), 10.0, 0.46)
	draw_rect(cert, CraftDraw.COL_PAPER, true)
	draw_rect(cert.grow(-8.0), Color("#e8be42"), false, 3.0)
	CraftDraw.draw_thumbtack(self, Vector2(cert.position.x + cert.size.x * 0.5, cert.position.y + 14.0), "yellow", 28.0)
	CraftDraw.draw_washi_tape(self, Vector2(cert.position.x + 28.0, cert.position.y + 16.0), 62.0, -0.62)
	CraftDraw.draw_washi_tape(self, Vector2(cert.end.x - 28.0, cert.position.y + 16.0), 62.0, 0.62)
	CraftDraw.draw_foil_star(self, Vector2(cert.end.x - 44.0, cert.end.y - 44.0), 24.0, 0.12)

	var t := "You made it!"
	var tw := CraftFonts.heading.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	draw_string(CraftFonts.heading, Vector2(cert.position.x + (cert.size.x - tw) * 0.5, cert.position.y + 74.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, CraftDraw.COL_INK)

	var p_idx := clampi(int(run.get("pilot", 0)), 0, CardCatalog.PILOTS.size() - 1)
	var v_pilot := CardCatalog.get_pilot_info(p_idx)
	if pilot_stage != null and pilot_stage.has_rig(p_idx) and DisplayServer.get_name() != "headless":
		var v_pod := Rect2(cert.position.x + 34.0, cert.position.y + 206.0, 140.0, 22.0)
		CraftDraw.draw_cardboard_podium(self, v_pod, String(v_pilot["name"]).split(" ")[0], true)
		pilot_stage.sync_victory_pilot(p_idx, Vector2(v_pod.get_center().x, v_pod.position.y + 6.0), 0.132)
	else:
		var v_tex := _pilot_portrait(p_idx)
		if v_tex != null:
			draw_texture_rect(v_tex, Rect2(cert.position.x + 34.0, cert.position.y + 98.0, 120.0, 130.0), false)
	CraftStickers.draw_spaceship(self, Vector2(cert.end.x - 108.0, cert.position.y + 164.0), 1.0, max_stages_for_mode(int(run.get("mode", 0))))

	var sy := cert.position.y + 268.0
	var mvp_name := "None"
	var mvp_hits := -1
	var ct: Dictionary = run.get("card_totals", {})
	for cid_k in ct.keys():
		if int(ct[cid_k]) > mvp_hits:
			mvp_hits = int(ct[cid_k])
			mvp_name = String(CardCatalog.get_card(int(cid_k))["name"])

	var lines := [
		"Pilot: %s" % String(v_pilot["name"]),
		"Final Score: %s" % _fmt_num(int(run.get("total", 0))),
		"Longest combo: %d turns" % int(run.get("best_combo", 0)),
		"Blocks Cleared: %s" % _fmt_num(int(run.get("total_blocks", 0))),
		"MVP Sticker: %s" % mvp_name
	]
	for ln in lines:
		draw_string(CraftFonts.hand, Vector2(cert.position.x + 38.0, sy), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CraftDraw.COL_INK)
		sy += 36.0

	var run_build: Array = run.get("build", [])
	if not run_build.is_empty():
		var sec_y := sy + 20.0
		draw_line(Vector2(cert.position.x + 34.0, sec_y - 16.0), Vector2(cert.end.x - 34.0, sec_y - 16.0), Color("#d4c2a2"), 1.6)
		draw_string(CraftFonts.button, Vector2(cert.position.x + 38.0, sec_y + 8.0), "Mission Stickers Collected:", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#7d6247"))
		var sx0 := cert.position.x + 56.0
		var sy0 := sec_y + 52.0
		for bi in range(mini(run_build.size(), 10)):
			var c := CardCatalog.get_card(int(run_build[bi]))
			var cx := sx0 + float(bi % 5) * 86.0
			var cy := sy0 + float(bi / 5) * 76.0
			CraftStickers.draw_special_sticker(self, Vector2(cx, cy), 26.0, int(c["icon"]), -0.06 if bi % 2 == 0 else 0.06, 1.0)

	var stamp_r := Rect2(cert.position.x + 34.0, cert.end.y - 78.0, 260.0, 44.0)
	CraftDraw.draw_torn_kraft_strip(self, stamp_r, false, "CERTIFIED SPACE BUILDER", 15, true, false)

	var bw := (vp.x - 64.0) * 0.5
	var b1 := Rect2(24.0, vp.y - 94.0, bw, 62.0)
	CraftDraw.draw_wood_button(self, b1, 2, "Play Again", "")
	_add_hit(b1, "play_again")
	var b2 := Rect2(40.0 + bw, vp.y - 94.0, bw, 62.0)
	CraftDraw.draw_wood_button(self, b2, 3, "Sticker Book", "")
	_add_hit(b2, "vault")

func _book_ids() -> Array:
	var ids := CardCatalog.get_verified_ids()
	for old_id in save_data.get("found", []):
		var cid := int(old_id)
		if cid >= 0 and cid < CardCatalog.get_cards().size() and not ids.has(cid):
			ids.append(cid)
	ids.sort()
	return ids

func _draw_sticker_book(vp: Vector2) -> void:
	var hdr := Rect2((vp.x - 310.0) * 0.5, 20.0, 310.0, 50.0)
	CraftDraw.draw_torn_kraft_strip(self, hdr, true, "STICKER BOOK", 24, true, true)
	CraftDraw.draw_binder_clip(self, Vector2(vp.x * 0.5, 16.0), 36.0)

	var all := _book_ids()
	var found: Array = save_data.get("found", [])
	var per_page := 5
	var total_pages := maxi(1, int(ceil(float(all.size()) / float(per_page))))
	vault_page = clampi(vault_page, 0, total_pages - 1)
	var sub := "Page %d of %d • %d / %d collected" % [vault_page + 1, total_pages, found.size(), all.size()]
	var sw := CraftFonts.hand.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(CraftFonts.hand, Vector2((vp.x - sw) * 0.5, 88.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f2d558"))

	var bw := minf(472.0, vp.x - 36.0)
	var bx := (vp.x - bw) * 0.5
	var y := 102.0
	var start_i := vault_page * per_page
	for i in range(start_i, mini(all.size(), start_i + per_page)):
		var c := CardCatalog.get_card(int(all[i]))
		var cr := Rect2(bx, y, bw, 140.0)
		if found.has(int(c["id"])):
			var spk := CraftDraw.draw_rarity_sticker_card(self, cr, c, anim_time, true)
			_add_hit(spk, "speak_card", int(c["id"]))
		else:
			draw_rect(cr, Color(0.95, 0.91, 0.82, 0.14), true)
			draw_rect(cr, Color(0.95, 0.91, 0.82, 0.35), false, 1.8)
			draw_circle(Vector2(cr.position.x + 42.0, cr.position.y + 70.0), 22.0, Color(0.12, 0.18, 0.24, 0.55))
			draw_string(CraftFonts.button, Vector2(cr.position.x + 80.0, cr.position.y + 52.0), "Undiscovered Sticker #%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#c8d4de"))
			draw_string(CraftFonts.hand, Vector2(cr.position.x + 80.0, cr.position.y + 76.0), "Find this sticker on a run to add it to your book!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#96a8b8"))
		y += 152.0

	var nav_y := vp.y - 74.0
	var b_prev := Rect2(bx, nav_y, 112.0, 48.0)
	CraftDraw.draw_cardboard_panel(self, b_prev, 4.0)
	draw_string(CraftFonts.button, Vector2(b_prev.position.x + 28.0, b_prev.position.y + 30.0), "Prev", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CraftDraw.COL_INK)
	_add_hit(b_prev, "vault_prev")

	var b_home := Rect2(bx + (bw - 120.0) * 0.5, nav_y, 120.0, 48.0)
	CraftDraw.draw_wood_button(self, b_home, 2, "Home", "")
	_add_hit(b_home, "home")

	var b_next := Rect2(bx + bw - 112.0, nav_y, 112.0, 48.0)
	CraftDraw.draw_cardboard_panel(self, b_next, 4.0)
	draw_string(CraftFonts.button, Vector2(b_next.position.x + 30.0, b_next.position.y + 30.0), "Next", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, CraftDraw.COL_INK)
	_add_hit(b_next, "vault_next")

func _draw_settings(vp: Vector2) -> void:
	var hdr := Rect2((vp.x - 340.0) * 0.5, 28.0, 340.0, 52.0)
	CraftDraw.draw_torn_kraft_strip(self, hdr, true, "WORKBENCH SETTINGS", 22, true, true)
	CraftDraw.draw_thumbtack(self, Vector2(vp.x * 0.5, 24.0), "blue", 24.0)

	var st: Dictionary = save_data.get("settings", {})
	var bw := minf(420.0, vp.x - 48.0)
	var bx := (vp.x - bw) * 0.5

	var r1 := Rect2(bx, 118.0, bw, 66.0)
	CraftDraw.draw_wood_button(self, r1, 2 if bool(st.get("music", true)) else 0, "Space Craft Music: %s" % ("ON" if bool(st.get("music", true)) else "OFF"), "Songs for the menu and the board")
	CraftDraw.draw_thumbtack(self, Vector2(r1.position.x + 18.0, r1.position.y + 18.0), "red", 20.0)
	_add_hit(r1, "toggle_music")

	var r2 := Rect2(bx, 200.0, bw, 66.0)
	CraftDraw.draw_wood_button(self, r2, 2 if bool(st.get("sfx", true)) else 0, "Sound Effects: %s" % ("ON" if bool(st.get("sfx", true)) else "OFF"), "Block drops, combos, specials & fanfares")
	CraftDraw.draw_brass_brad(self, Vector2(r2.end.x - 18.0, r2.position.y + 18.0), 16.0)
	_add_hit(r2, "toggle_sfx")

	var r_bcn := Rect2(bx, 282.0, bw, 66.0)
	CraftDraw.draw_wood_button(self, r_bcn, 1 if bool(st.get("beacon_sfx", true)) else 0, "Ezra Rescue Beacon: %s" % ("ON" if bool(st.get("beacon_sfx", true)) else "OFF"), "Gentle emergency chirp on big plays")
	CraftDraw.draw_thumbtack(self, Vector2(r_bcn.end.x - 18.0, r_bcn.position.y + 18.0), "yellow", 20.0)
	_add_hit(r_bcn, "toggle_beacon")

	var r3 := Rect2(bx, 364.0, bw, 66.0)
	CraftDraw.draw_wood_button(self, r3, 3 if bool(st.get("tts", true)) else 0, "Read Stickers Aloud: %s" % ("ON" if bool(st.get("tts", true)) else "OFF"), "Tap the speaker icon on any sticker")
	CraftDraw.draw_brass_brad(self, Vector2(r3.position.x + 18.0, r3.position.y + 18.0), 16.0)
	_add_hit(r3, "toggle_tts")

	var r4 := Rect2(bx, 446.0, bw, 66.0)
	CraftDraw.draw_wood_button(self, r4, 1 if bool(st.get("reduced_motion", false)) else 3, "Reduced Motion: %s" % ("ON" if bool(st.get("reduced_motion", false)) else "OFF"), "Keep stars, pilots, and stickers still")
	CraftDraw.draw_masking_tape(self, Vector2(r4.position.x + 26.0, r4.position.y + 4.0), Vector2(44.0, 14.0), -0.35)
	_add_hit(r4, "toggle_motion")

	var r5 := Rect2(bx, 528.0, bw, 66.0)
	CraftDraw.draw_wood_button(self, r5, 2 if Save.call_of() != "none" else 0, preload("res://scripts/Settings.gd").talk_words(), "Whose name the voice says, in all three games")
	CraftDraw.draw_thumbtack(self, Vector2(r5.end.x - 18.0, r5.position.y + 18.0), "blue", 20.0)
	_add_hit(r5, "next_call")

	var back_r := Rect2(bx, 624.0, 160.0, 54.0)
	CraftDraw.draw_cardboard_panel(self, back_r, 5.0)
	CraftDraw.draw_paperclip(self, Vector2(back_r.end.x - 24.0, back_r.position.y - 4.0), true, 0.12, 34.0)
	draw_string(CraftFonts.button, Vector2(back_r.position.x + 48.0, back_r.position.y + 34.0), "Done", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, CraftDraw.COL_INK)
	_add_hit(back_r, "settings_done")

func _draw_inspect_modal(ci: CanvasItem, vp: Vector2, cid: int) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.03, 0.05, 0.09, 0.58), true)
	var c := CardCatalog.get_card(cid)
	var bw := minf(468.0, vp.x - 36.0)
	var r := Rect2((vp.x - bw) * 0.5, vp.y * 0.34, bw, 156.0)
	# The exact rule, for whoever wants to know
	var rule := Rect2(r.position.x + 12.0, r.end.y - 4.0, bw - 24.0, 62.0)
	CraftDraw.draw_soft_shadow(ci, rule, Vector2(3, 5), 4.0, 0.3)
	ci.draw_rect(rule, Color("#e9dcc0"))
	ci.draw_multiline_string(CraftFonts.body, rule.position + Vector2(16, 24), String(c["desc"]).trim_prefix("ACTIVE TOOL: "), HORIZONTAL_ALIGNMENT_LEFT, rule.size.x - 32.0, 13, 3, Color("#4a3828"))
	var spk := CraftDraw.draw_rarity_sticker_card(ci, r, c, anim_time, true)
	_add_overlay_hit(spk, "speak_card", cid)
