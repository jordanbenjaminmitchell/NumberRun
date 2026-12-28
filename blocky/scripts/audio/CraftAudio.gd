class_name CraftAudio
extends Node

## Studio-balanced Audio Manager for Blocky Blaster v5.6.
## Plays the real Blocky Blaster WAV music tracks & 21 SFX clips:
## - Menu / Pilot Select / Victory: promo_music.ogg (24s stereo theme, seamless loop)
## - Gameplay: phase-locked bgm_cosmic_calm.ogg <-> bgm_cosmic_hype.ogg (8s synchronized
##   dual layers with smooth buildup/drop crossfading driven by combo, bosses, Rush, & clears)
## - Full 21-clip SFX suite: pickup, place, invalid, clear_1..8, chain, color_match,
##   multiplier, special_boom, special_zap, special_magic, level_complete, upgrade_rare,
##   upgrade_legendary, record + optional independently toggleable Ezra rescue beacon chirp.
## Gracefully no-ops in headless test runs.

const SAMPLE_RATE := 22050

const MUSIC_MENU_PATH := "res://blocky/assets/audio/music/promo_music.ogg"
const MUSIC_CALM_PATH := "res://blocky/assets/audio/music/bgm_cosmic_calm.ogg"
const MUSIC_HYPE_PATH := "res://blocky/assets/audio/music/bgm_cosmic_hype.ogg"

# Loudness-calibrated base gains (promo_music RMS=-13.6dB, calm/hype RMS=-25.2dB)
const MENU_BASE_DB := -11.5
const GAME_BASE_DB := 0.5
const SILENT_DB := -60.0

var _music_menu: AudioStreamPlayer = null
var _music_calm: AudioStreamPlayer = null
var _music_hype: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0

var _sfx_bank: Dictionary = {} # key -> AudioStreamWAV
var _sfx_clears: Array[AudioStreamWAV] = []
var _wav_beacon: AudioStreamWAV = null
var _last_beacon_ms: int = 0

var sfx_enabled: bool = true
var music_enabled: bool = true
var beacon_sfx_enabled: bool = true
var muted: bool = false

var _music_scene: String = "menu" # "menu" | "gameplay" | "victory"
var _scene_game_mix: float = 0.0  # 0.0 = promo_music, 1.0 = calm/hype gameplay layers
var _hype_mix: float = 0.0        # 0.0 = calm, 1.0 = full hype drop
var _hype_target: float = 0.0
var _hype_hold: float = 0.0
var _paused_duck: bool = false
var _duck_db: float = 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return

	# Pool of 8 SFX players so overlapping clears, chains, specials, & taps never clip out
	for _i in range(8):
		var sp := AudioStreamPlayer.new()
		sp.volume_db = 0.0
		add_child(sp)
		_sfx_players.append(sp)

	_load_sfx_bank()
	_wav_beacon = _build_ezra_beacon_wav()

	# Setup looping music players (promo theme + phase-locked calm/hype gameplay layers)
	_music_menu = AudioStreamPlayer.new()
	_music_menu.stream = _load_loop_wav(MUSIC_MENU_PATH)
	_music_menu.volume_db = MENU_BASE_DB
	add_child(_music_menu)

	_music_calm = AudioStreamPlayer.new()
	# The simple way to play keeps one song going
	if Crumbs.simple == 0: _music_calm.stream = _load_loop_wav(MUSIC_CALM_PATH)
	_music_calm.volume_db = SILENT_DB
	add_child(_music_calm)

	_music_hype = AudioStreamPlayer.new()
	if Crumbs.simple == 0: _music_hype.stream = _load_loop_wav(MUSIC_HYPE_PATH)
	_music_hype.volume_db = SILENT_DB
	add_child(_music_hype)

	if music_enabled and not muted:
		_start_music_players()

func _load_wav(path: String) -> AudioStreamWAV:
	if not ResourceLoader.exists(path):
		return null
	var res := ResourceLoader.load(path)
	if res is AudioStreamWAV:
		return res as AudioStreamWAV
	return null

func _load_loop_wav(path: String) -> AudioStream:
	if path.ends_with(".ogg"):
		var song: AudioStreamOggVorbis = load(path)
		song.loop = true
		return song
	var src := _load_wav(path)
	if src == null:
		return null
	var wav := src.duplicate() as AudioStreamWAV
	var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
	var channels := 2 if wav.stereo else 1
	var frame_count := int(wav.data.size() / maxi(1, bytes_per_sample * channels))
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frame_count
	return wav

func _load_sfx_bank() -> void:
	var keys := [
		"pickup", "place", "invalid", "chain", "color_match", "multiplier",
		"special_boom", "special_zap", "special_magic",
		"level_complete", "upgrade_rare", "upgrade_legendary", "record"
	]
	for k in keys:
		var w := _load_wav("res://blocky/assets/audio/sfx/sfx_%s.wav" % k)
		if w != null:
			_sfx_bank[k] = w

	_sfx_clears.clear()
	for i in range(1, 9):
		var wc := _load_wav("res://blocky/assets/audio/sfx/sfx_clear_%d.wav" % i)
		if wc != null:
			_sfx_clears.append(wc)

func _start_music_players() -> void:
	if _music_menu != null and _music_menu.stream != null and not _music_menu.playing:
		_music_menu.play(0.0)
	# Always start Calm & Hype together on exact beat 0.0 so they stay 100% phase-locked!
	if _music_calm != null and _music_calm.stream != null and not _music_calm.playing:
		_music_calm.play(0.0)
	if _music_hype != null and _music_hype.stream != null and not _music_hype.playing:
		_music_hype.play(0.0)
	_apply_music_volumes()

## Which song is on, and how far along, for the problem report.
func where() -> String:
	if _music_menu == null or not _music_menu.playing: return "no music"
	return "music %s %.1f" % [_music_scene, _music_calm.get_playback_position() if _music_calm.playing else _music_menu.get_playback_position()]

func _stop_music_players() -> void:
	if _music_menu != null:
		_music_menu.stop()
	if _music_calm != null:
		_music_calm.stop()
	if _music_hype != null:
		_music_hype.stop()

func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or _music_menu == null:
		return
	if not music_enabled or muted:
		return

	if _hype_hold > 0.0:
		_hype_hold = maxf(0.0, _hype_hold - delta)
	elif _hype_target > 0.0 and _music_scene == "gameplay":
		# Gently settle peak drop energy back toward baseline tension if idle
		_hype_target = maxf(0.0, _hype_target - delta * 0.06)

	var target_game := 1.0 if _music_scene == "gameplay" and Crumbs.simple == 0 else 0.0
	_scene_game_mix = move_toward(_scene_game_mix, target_game, delta * 1.8)
	_hype_mix = move_toward(_hype_mix, clampf(_hype_target, 0.0, 1.0), delta * 2.2)

	var target_duck := -7.0 if _paused_duck else 0.0
	_duck_db = move_toward(_duck_db, target_duck, delta * 18.0)

	_apply_music_volumes()

func _apply_music_volumes() -> void:
	var menu_gain := 1.0 - _scene_game_mix
	var game_gain := _scene_game_mix

	# Smooth equal-power crossfade between calm and hype layers
	var hype_g := sin(_hype_mix * PI * 0.5)
	var calm_g := cos(_hype_mix * PI * 0.5)

	if _music_menu != null:
		_music_menu.volume_db = (MENU_BASE_DB + linear_to_db(menu_gain) + _duck_db) if menu_gain > 0.004 else SILENT_DB
	if _music_calm != null:
		var cg := game_gain * calm_g
		_music_calm.volume_db = (GAME_BASE_DB + linear_to_db(cg) + _duck_db) if cg > 0.004 else SILENT_DB
	if _music_hype != null:
		var hg := game_gain * hype_g
		_music_hype.volume_db = (GAME_BASE_DB + linear_to_db(hg) + _duck_db) if hg > 0.004 else SILENT_DB

func set_music_scene(scene_kind: String, restart_victory: bool = false) -> void:
	if _music_scene == scene_kind and not restart_victory:
		return
	var prev := _music_scene
	_music_scene = scene_kind
	if DisplayServer.get_name() == "headless":
		return
	if scene_kind == "gameplay" and prev != "gameplay":
		# Re-sync Calm & Hype cleanly to bar 1 beat 1 when entering gameplay!
		if music_enabled and not muted:
			if _music_calm != null and _music_calm.stream != null:
				_music_calm.play(0.0)
			if _music_hype != null and _music_hype.stream != null:
				_music_hype.play(0.0)
	elif scene_kind == "victory" and restart_victory:
		if music_enabled and not muted and _music_menu != null and _music_menu.stream != null:
			_music_menu.play(0.0)
	_apply_music_volumes()

## Updates dynamic Calm <-> Hype energy (0.0 = cosmic calm, 1.0 = full hype drop!).
func set_hype(level: float, hold_sec: float = 0.0) -> void:
	_hype_target = clampf(level, 0.0, 1.0)
	if hold_sec > _hype_hold:
		_hype_hold = hold_sec

func boost_hype(min_level: float, hold_sec: float = 4.0) -> void:
	_hype_target = maxf(_hype_target, clampf(min_level, 0.0, 1.0))
	_hype_hold = maxf(_hype_hold, hold_sec)

func set_music_enabled(en: bool) -> void:
	music_enabled = en
	if _music_menu == null:
		return
	if music_enabled and not muted:
		_start_music_players()
	else:
		_stop_music_players()

func set_sfx_enabled(en: bool) -> void:
	sfx_enabled = en

func set_beacon_sfx_enabled(en: bool) -> void:
	beacon_sfx_enabled = en

func set_paused_duck(paused: bool) -> void:
	_paused_duck = paused
	if DisplayServer.get_name() != "headless":
		_apply_music_volumes()

func _play_wav(wav: AudioStreamWAV, vol_db: float = 4.0, pitch: float = 1.0) -> void:
	if muted or not sfx_enabled or wav == null or _sfx_players.is_empty():
		return
	var p := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = wav
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

# === PUBLIC SFX TRIGGERS (ALL 21 REAL WAV CLIPS + EZRA BEACON) ===

func play_pickup() -> void:
	_play_wav(_sfx_bank.get("pickup", null) as AudioStreamWAV, 4.0, 0.96 + randf() * 0.08)

func play_tap() -> void:
	_play_wav(_sfx_bank.get("pickup", null) as AudioStreamWAV, 1.5, 1.12 + randf() * 0.06)

func play_place() -> void:
	play_wood_drop()

func play_wood_drop() -> void:
	_play_wav(_sfx_bank.get("place", null) as AudioStreamWAV, 4.5, 0.96 + randf() * 0.08)

func play_invalid() -> void:
	_play_wav(_sfx_bank.get("invalid", null) as AudioStreamWAV, 6.0, 1.0)

func play_clear(multi: int = 1, combo: int = 1) -> void:
	if _sfx_clears.is_empty():
		return
	var tier := clampi(maxi(multi, 1) + maxi(combo - 1, 0) - 1, 0, _sfx_clears.size() - 1)
	_play_wav(_sfx_clears[tier], 5.0, 1.0)
	if multi >= 2 or combo >= 2:
		play_chain()

func play_chain() -> void:
	_play_wav(_sfx_bank.get("chain", null) as AudioStreamWAV, 5.5, 1.0)

func play_color_match() -> void:
	_play_wav(_sfx_bank.get("color_match", null) as AudioStreamWAV, 3.5, 1.0)

func play_multiplier() -> void:
	_play_wav(_sfx_bank.get("multiplier", null) as AudioStreamWAV, 5.5, 1.0)

func play_rocket() -> void:
	play_special_boom()

func play_special_boom() -> void:
	_play_wav(_sfx_bank.get("special_boom", null) as AudioStreamWAV, 1.5, 0.97 + randf() * 0.06)

func play_special_zap() -> void:
	_play_wav(_sfx_bank.get("special_zap", null) as AudioStreamWAV, 3.5, 0.97 + randf() * 0.06)

func play_special_magic() -> void:
	_play_wav(_sfx_bank.get("special_magic", null) as AudioStreamWAV, 5.5, 0.97 + randf() * 0.06)

func play_special_for_id(sp_id: int) -> void:
	# Maps all 33 Special Blocks cleanly to boom / zap / multiplier / magic!
	match sp_id:
		0, 8, 9, 15, 16, 24, 29, 32: # Bomb, Fire, Black Hole, Rocket, Meteor, Supernova, Comet, Saucer
			play_special_boom()
		3, 12, 18, 19, 20, 22: # Lightning, Laser, Vortex, UFO, Portal, Magnet
			play_special_zap()
		1, 5, 6, 10, 17, 23, 25: # Moon, Gold, Diamond, Multiplier, Treasure, Crown, Lucky
			play_multiplier()
		_: # Star, Rainbow, Ice, Clone, Jelly, Echo, Prism, Time, Paint, Galaxy, Swap, Shield
			play_special_magic()

func play_level_complete() -> void:
	_play_wav(_sfx_bank.get("level_complete", null) as AudioStreamWAV, 5.5, 1.0)

func play_upgrade(rank: int = 2) -> void:
	if rank >= 4:
		_play_wav(_sfx_bank.get("upgrade_legendary", null) as AudioStreamWAV, 5.5, 1.0)
	else:
		_play_wav(_sfx_bank.get("upgrade_rare", null) as AudioStreamWAV, 5.0, 1.0)

func play_record() -> void:
	_play_wav(_sfx_bank.get("record", null) as AudioStreamWAV, 5.5, 1.0)

func play_ezra_beacon() -> void:
	if muted or not beacon_sfx_enabled or _wav_beacon == null or _sfx_players.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_beacon_ms < 850:
		return
	_last_beacon_ms = now_ms
	var p := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = _wav_beacon
	p.volume_db = 2.8
	p.pitch_scale = 1.0
	p.play()

## Noticeable, cheerful handmade toy rescue siren ("wee-woo! wee-woo!") for Ezra (toggleable in Settings!).
static func _build_ezra_beacon_wav() -> AudioStreamWAV:
	var dur := 0.88
	var n := int(dur * float(SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		# Two unmistakable rescue "wee-woo!" cycles sweeping cleanly 620 Hz -> 1040 Hz -> 620 Hz
		var cycle := fmod(t, 0.44) / 0.44
		var sweep := 0.5 - 0.5 * cos(cycle * TAU)
		var freq := lerpf(620.0, 1040.0, sweep)
		phase += TAU * freq / float(SAMPLE_RATE)
		# Warm toy-siren timbre (fundamental + bright 2nd & soft 3rd harmonic)
		var tone := sin(phase) * 0.68 + sin(phase * 2.0) * 0.22 + sin(phase * 3.0) * 0.10
		# Smooth attack/release envelope + slight breath between the two wee-woos
		var env := 1.0
		if t < 0.025:
			env = t / 0.025
		elif t > dur - 0.06:
			env = maxf(0.0, (dur - t) / 0.06)
		var pulse_gap := 1.0 - 0.35 * exp(-pow((t - 0.44) / 0.03, 2.0))
		var sample := clampf(tone * env * pulse_gap * 0.80, -0.96, 0.96)
		var s := clampi(int(round(sample * 32767.0)), -32768, 32767)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
