extends Node
## Sounds, music and the reading voice. They use buses of their own, so the rest of the app never notices.
const MADE := ["tap", "whoosh", "splash", "pop", "ding", "boing", "coin", "win", "thud", "sparkle", "giggle", "bong", "knock", "trade", "dizzy", "squeak", "bump"]
var host
var fx := {}
var voice := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var queue: Array = []
var song := ""
var last := {}

func _ready() -> void:
	for n in ["AA_Music", "AA_Sound", "AA_Voice"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	for n in MADE:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://alchemy/sfx/%s.wav" % n)
		p.volume_db = -6
		p.bus = "AA_Sound"
		add_child(p)
		fx[n] = p
	voice.bus = "AA_Voice"
	music.bus = "AA_Music"
	music.volume_db = -15
	add_child(voice)
	add_child(music)
	voice.finished.connect(next)

func play(n: String, pitch := 1.0) -> void:
	# Thirty foes popping at once is one sound, not thirty
	if not host.on("sound") or Time.get_ticks_msec() - last.get(n, -999) < 45: return
	last[n] = Time.get_ticks_msec()
	fx[n].pitch_scale = pitch
	fx[n].play()

func tune(n: String) -> void:
	if song == n and (music.playing or not host.on("music")): return
	song = n
	music.stop()
	if n == "" or not host.on("music"): return
	music.stream = load("res://alchemy/sfx/music_%s.ogg" % n)
	music.stream.loop = true
	music.play()

func refresh() -> void:
	var n := song
	song = ""
	tune(n)
	if not host.on("voice"): hush()

func say(lines: Array) -> void:
	hush()
	add(lines)

func add(lines: Array) -> void:
	if not host.on("voice"): return
	queue.append_array(lines)
	if not voice.playing: next()

func hush() -> void:
	queue.clear()
	voice.stop()

func next() -> void:
	if queue.is_empty(): return
	var path := "res://alchemy/voice/%s.mp3" % queue.pop_front()
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
	else:
		push_warning("No voice: " + path)
		next()

func quiet() -> bool: return not voice.playing and queue.is_empty()
