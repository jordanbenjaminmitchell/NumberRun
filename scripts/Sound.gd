extends Node
## Spoken lines play one after another. Effects and music play alongside.
var voice := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var queue: Array = []
var label := false       # a button is saying its own name, which anything else may cut off
var now := ""             # the line that is playing
var song := ""
var away := false
var fx := {}
var missing: Array = []
var cheer := AudioStreamPlayer.new()
var mic := AudioStreamPlayer.new()
var recorder := AudioEffectRecord.new()
var names := true          # off while two people share one screen
var named_at := -99999     # when a name was last said
const ALWAYS := ["hey", "fam_pick", "hello", "bb_go", "daily", "dailyall"]

func _ready() -> void:
	# Slow talking stretches time and shifts the pitch back, so it still sounds like a person
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, "Voice")
	var fix := AudioEffectPitchShift.new()
	fix.pitch_scale = 1.0 / 0.78
	fix.fft_size = AudioEffectPitchShift.FFT_SIZE_1024
	AudioServer.add_bus_effect(bus, fix)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	voice.bus = "Voice"
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus + 1, "Mic")
	AudioServer.set_bus_mute(bus + 1, true)
	AudioServer.add_bus_effect(bus + 1, recorder)
	mic.bus = "Mic"
	add_child(mic)
	add_child(cheer)
	add_child(voice)
	add_child(music)
	voice.finished.connect(_next)
	for n in ["jump", "plus", "minus", "tap", "bump", "win", "thud", "knock", "coin", "boing", "dizzy", "giggle", "chomp", "burp", "splash", "toot", "pop", "whoosh", "clap", "cluck", "sparkle", "squeak", "trade", "ding", "bong", "quack", "honk"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://sfx/%s.wav" % n)
		p.volume_db = -5
		add_child(p)
		fx[n] = p
	music.volume_db = -15
	tune("meadow")
	refresh()

## Each world has its own music.
func tune(world: String) -> void:
	if song == world: return
	song = world
	var s: AudioStreamOggVorbis = load("res://sfx/music_%s.ogg" % world)
	s.loop = true
	music.stream = s
	if Save.on("music") and not away: music.play()

func refresh() -> void:
	if Save.on("music") and not away:
		if not music.playing: music.play()
	else:
		music.stop()
	if not Save.on("voice"): hush()
	var slow := Save.on("slowvoice", false)
	voice.pitch_scale = 0.78 if slow else 1.0
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Voice"), 0, slow)

## The other two games bring their own music.
func send_away() -> void:
	away = true
	music.stop()

func come_back() -> void:
	away = false
	refresh_music()

func refresh_music() -> void:
	if Save.on("music") and not music.playing: music.play()

func hush() -> void:
	queue.clear()
	label = false
	now = ""
	voice.stop()

func say(lines: Array) -> void:
	hush()
	if not Save.on("voice"): return
	queue = lines.duplicate()
	_next()

func say_label(lines: Array) -> void:
	say(lines)
	label = true

## Say this after whatever is already being said.
func add(lines: Array) -> void:
	if label or (not voice.playing and queue.is_empty()): say(lines)
	elif Save.on("voice"): queue.append_array(lines)

func _next() -> void:
	if queue.is_empty(): return
	now = queue.pop_front()
	# A plain line that comes after a name does not get another one
	var plain := now.begins_with("=")
	now = now.trim_prefix("=")
	var clip := clip_of(now if plain else with_name(now))
	var path := "res://voice/%s.mp3" % clip
	if clip == "": _next()
	elif clip.begins_with("user://"):
		var own := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(clip))
		if own == null: _next()
		else:
			voice.stream = own
			voice.play()
	elif ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()
	else:
		missing.append(path)
		push_warning("Missing voice: " + path)
		_next()

## The same line with the player's name in it, when there is one. A name in every sentence would sound odd, so they are spaced out.
func with_name(line: String) -> String:
	var c := Save.call_of()
	if line.begins_with("name_") or c == "none" or not names: return line
	if not line in ALWAYS and Time.get_ticks_msec() - named_at < 6000: return line
	if not ResourceLoader.exists("res://voice/%s_%s.mp3" % [line, c if c != "name" else "liam"]): return line
	named_at = Time.get_ticks_msec()
	if c == "name":
		# Any other name is a recording of its own, before or after the plain line
		match str(places().get(line, "after")):
			"hi":
				if line != "hey": queue.push_front("=" + line)
				return "name_hi"
			"before":
				queue.push_front("=" + line)
				return "name_first"
		queue.push_front("name_cheer")
		return line
	return line + "_" + c

## Where a name goes in each line that has one.
var spots := {}
func places() -> Dictionary:
	if spots.is_empty(): spots = JSON.parse_string(FileAccess.get_file_as_string("res://data/name_lines.json"))
	return spots

## The recording behind a line. name_first, name_cheer and name_hi are the player's own name.
func clip_of(line: String) -> String:
	if line in ["name_first", "name_cheer", "name_hi"]:
		if FileAccess.file_exists(Save.own_name()): return Save.own_name()
		var n := Save.said_name()
		return "names/%s_%s" % [n, line.trim_prefix("name_")] if n != "" else ""
	if (line.begins_with("sm_") or line.begins_with("rd_") or line in ["ui_liam", "ui_ezra", "wd_liam", "wd_ezra"]) and Save.pals() and ResourceLoader.exists("res://voice/%s_pal.mp3" % line): return line + "_pal"
	return line

## A line that belongs to one of the other games.
func say_file(path: String) -> void:
	hush()
	if Save.on("voice") and ResourceLoader.exists(path):
		voice.stream = load(path)
		voice.play()

## Says hi with the new setting, so it is clear what changed.
func greet() -> void:
	names = true
	named_at = -99999
	say(["hey_none" if Save.call_of() == "none" else "hey"])

## Nobody is talking right now.
func quiet() -> bool:
	return not voice.playing and queue.is_empty() and not cheer.playing

func play(n: String, pitch := 1.0) -> void:
	fx[n].pitch_scale = pitch
	fx[n].play()

## Family cheers: up to three short recordings, kept on this device.
func cheer_path(i: int) -> String:
	return "user://cheer_%d.wav" % i

func has_cheer(i: int) -> bool:
	return FileAccess.file_exists(cheer_path(i))

## True when a family cheer was played in place of the usual line.
func play_cheer(i := -1) -> bool:
	var have: Array = []
	for k in 3: if has_cheer(k) and (i < 0 or i == k): have.append(k)
	if have.is_empty(): return false
	var s := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(cheer_path(have.pick_random())))
	if s == null: return false
	hush()
	cheer.stream = s
	cheer.play()
	return true

func start_recording() -> bool:
	if OS.get_name() == "Android" and not OS.get_granted_permissions().has("android.permission.RECORD_AUDIO"):
		OS.request_permission("RECORD_AUDIO")
		return false
	hush()
	music.stop()
	mic.stream = AudioStreamMicrophone.new()
	mic.play()
	recorder.set_recording_active(true)
	return true

## A grown-up says a name that the voice does not know. It stays on this device.
func stop_name(id: int) -> void:
	recorder.set_recording_active(false)
	var r := recorder.get_recording()
	mic.stop()
	mic.stream = null
	if r: trim(r).save_to_wav(Save.own_name(id))
	refresh()

## Plays a name that was recorded here.
func play_own(id: int) -> void:
	var s := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(Save.own_name(id))) if FileAccess.file_exists(Save.own_name(id)) else null
	if s == null: return
	hush()
	cheer.stream = s
	cheer.play()

## Cuts off the quiet before and after the word.
static func trim(r: AudioStreamWAV) -> AudioStreamWAV:
	if r.format != AudioStreamWAV.FORMAT_16_BITS: return r
	var step := 4 if r.stereo else 2
	var n := r.data.size() / step
	var loud := 0
	for i in range(0, n, 8): loud = maxi(loud, absi(r.data.decode_s16(i * step)))
	var from := -1
	var to := 0
	for i in range(0, n, 8): if absi(r.data.decode_s16(i * step)) > maxi(300, loud / 9):
		if from < 0: from = i
		to = i
	if from < 0: return r
	var pad := r.mix_rate / 12
	r.data = r.data.slice(maxi(0, from - pad) * step, mini(n, to + pad * 2) * step)
	return r

func stop_recording(i: int) -> void:
	recorder.set_recording_active(false)
	var r := recorder.get_recording()
	mic.stop()
	mic.stream = null
	if r: r.save_to_wav(cheer_path(i))
	refresh()
	play_cheer(i)

func erase_cheer(i: int) -> void:
	if has_cheer(i): DirAccess.remove_absolute(ProjectSettings.globalize_path(cheer_path(i)))
