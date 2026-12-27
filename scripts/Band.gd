class_name Band
extends Node
## Plays the instruments of the Music Room: any note on any of them, many at once, and each one starts right away.
## tools/instruments.py makes the sounds. A note that has no recording of its own borrows the nearest one.
const TUNED := {piano = [60, 63, 66, 69, 72, 75, 78], organ = [60, 63, 66, 69, 72, 75], box = [60, 64, 68, 72, 76], harp = [59, 62, 65, 69, 72, 76], violin = [60, 64, 67, 69, 72, 76], clarinet = [58, 62, 65, 70, 74, 77], sax = [60, 63, 66, 69, 72, 75], robot = [60, 66, 72, 78], dogs = [60, 64, 67, 71, 75], bells = [67, 72, 79, 84, 91], guitar = [40, 45, 50, 55, 59, 64, 67, 71, 74], flute = [60, 64, 69, 72, 76], trumpet = [53, 63, 67, 74, 77], cats = [60, 64, 67, 71, 75]}
const DRUMS := ["kick", "snare", "hat", "clap", "cow", "tom", "low", "crash"]
const HIGHER := {bells = 12}                  # little bars sound an octave above the keys
const LOUD := {organ = -11.0, box = -7.0, harp = -6.0, violin = -10.0, clarinet = -9.0, sax = -10.0, robot = -14.0, dogs = -7.0, piano = -5.0, bells = -8.0, guitar = -5.0, flute = -9.0, trumpet = -11.0, cats = -8.0}
## How long a note goes on after the finger is gone, in seconds.
const TAIL := {organ = 0.12, box = 9.0, harp = 1.4, violin = 0.18, clarinet = 0.1, sax = 0.12, robot = 0.08, dogs = 9.0, piano = 0.35, bells = 9.0, guitar = 1.2, flute = 0.12, trumpet = 0.1, cats = 9.0}
const SHORTEST := 0.22                        # a quick tap is still a real note
const VOICES := 18
var pool: Array = []         # {p: player, id, age, off: seconds since it was let go or -1, tail}
var clips := {}
var next_id := 1
var played := 0

func _ready() -> void:
	if AudioServer.get_bus_index("Band") < 0:
		var bus := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus, "Band")
		# Ten fingers and a drum together must not crackle
		var guard := AudioEffectHardLimiter.new()
		guard.ceiling_db = -1.0
		AudioServer.add_bus_effect(bus, guard)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Band"
		add_child(p)
		pool.append({p = p, id = 0, age = 0.0, off = -1.0, tail = 1.0, db = 0.0})
	for d in DRUMS: clip("d_" + d)

func clip(n: String) -> AudioStream:
	if not clips.has(n): clips[n] = load("res://tunes/%s.wav" % n)
	return clips[n]

## Reads the recordings of an instrument before the first key, so that the first key is not late.
func ready_for(tool: String) -> void: if TUNED.has(tool): for m in TUNED[tool]: clip("%s_%d" % [tool, m])

static func nearest(tool: String, m: int) -> int:
	var best: int = TUNED[tool][0]
	for s in TUNED[tool]: if absi(s - m) < absi(best - m): best = s
	return best

## Starts a note, and gives back a number to let it go with.
func note(tool: String, m: int, quieter := 0.0) -> int:
	m += HIGHER.get(tool, 0)
	var s := nearest(tool, m)
	return start(clip("%s_%d" % [tool, s]), pow(2.0, (m - s) / 12.0), LOUD[tool] + quieter, TAIL[tool])

func hit(d: String, quieter := 0.0) -> void: start(clip("d_" + d), 1.0, -4.0 + quieter, 9.0)

func start(s: AudioStream, pitch: float, db: float, tail: float) -> int:
	# A free voice, or the one that is already fading, or the oldest one
	var v: Dictionary = pool[0]
	var worst := -1.0
	for q in pool:
		var score: float = 1e6 if not q.p.playing else (1000.0 + q.age if q.off >= 0 else q.age)
		if score > worst:
			worst = score
			v = q
	v.id = next_id
	next_id += 1
	v.age = 0.0
	v.off = -1.0
	v.tail = tail
	v.db = db
	v.p.stream = s
	v.p.pitch_scale = pitch
	v.p.volume_db = db
	v.p.play()
	played += 1
	return v.id

func let_go(id: int) -> void: for v in pool: if v.id == id and v.off < 0: v.off = 0.0

func silence() -> void:
	for v in pool:
		v.p.stop()
		v.id = 0

func busy() -> int: return pool.filter(func(v): return v.p.playing).size()

func _process(d: float) -> void:
	for v in pool:
		if v.id == 0: continue
		v.age += d
		if not v.p.playing:
			v.id = 0
			continue
		if v.off < 0 or v.age < SHORTEST or v.tail > 5: continue
		v.off += d
		v.p.volume_db = v.db + linear_to_db(maxf(0.0001, 1.0 - v.off / v.tail))
		if v.off >= v.tail:
			v.p.stop()
			v.id = 0
