extends Node
## Spoken lines play one after another. Effects and music play alongside.
var voice := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var queue: Array = []
var fx := {}
var missing: Array = []

func _ready() -> void:
	add_child(voice)
	add_child(music)
	voice.finished.connect(_next)
	for n in ["jump", "plus", "minus", "tap", "bump", "win"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sfx/%s.wav" % n)
		p.volume_db = -5
		add_child(p)
		fx[n] = p
	music.stream = load("res://sfx/music.wav")
	music.volume_db = -17
	music.finished.connect(func(): if Save.on("music"): music.play())
	refresh()

func refresh() -> void:
	if Save.on("music"):
		if not music.playing: music.play()
	else:
		music.stop()
	if not Save.on("voice"): hush()

func hush() -> void:
	queue.clear()
	voice.stop()

func say(lines: Array) -> void:
	hush()
	if not Save.on("voice"): return
	queue = lines.duplicate()
	_next()

func _next() -> void:
	if queue.is_empty(): return
	var path := "res://voice/%s.mp3" % queue.pop_front()
	if ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
	else:
		missing.append(path)
		push_warning("Missing voice: " + path)
		_next()

func play(n: String) -> void:
	fx[n].play()
