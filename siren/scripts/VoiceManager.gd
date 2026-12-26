extends Node
var player=AudioStreamPlayer.new()
var beep=AudioStreamPlayer.new()
var serial=0
var muted=false
var lead=""          # the player's own name, said before a line that calls them Captain
var led_at=-99999
func toggle_mute():
	muted=not Save.toggle("voice")
	stop()
func _ready():
	muted=not Save.on("voice")
	AudioServer.add_bus()
	var idx=AudioServer.bus_count-1
	AudioServer.set_bus_name(idx,"SirenVoice")
	# Warm, natural broadcast presence (replaces old thin walkie-talkie EQ!)
	var eq=AudioEffectEQ6.new()
	eq.set_band_gain_db(0,-1.5)
	eq.set_band_gain_db(1,0.5)
	eq.set_band_gain_db(3,0.8)
	eq.set_band_gain_db(5,0.6)
	AudioServer.add_bus_effect(idx,eq)
	add_child(player)
	add_child(beep)
	player.bus="SirenVoice"
	player.finished.connect(func(): MusicManager.set_duck("voice", false))
	var chirp=AudioStreamWAV.new()
	chirp.mix_rate=22050
	chirp.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	for j in 2:
		for i in 1874:
			var wave=sin(TAU*i*(980 if j==0 else 1320)/22050.0)
			bytes.append_array(PackedInt32Array([int(5100*wave*minf(1,min(i,1873-i)/85.0))]).to_byte_array().slice(0,2))
	chirp.data=bytes
	beep.stream=chirp
func busy()->bool:
	return player.playing or beep.playing
func stop():
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):DisplayServer.tts_stop()
	serial+=1
	player.stop()
	beep.stop()
	MusicManager.set_duck("voice", false)
func named(template:String, fallback:String=""):
	var name_key=GameManager.spoken_name()
	lead="name_hi" if template.begins_with("Welcome") else "name_first"
	speak(template.replace("{kid}",name_key),fallback.replace("{kid}",name_key))
func speak(words:String, fallback:String=""):
	var own=lead
	lead=""
	stop()
	if Sound.label:Sound.hush()
	if muted:return
	var path="res://siren/voice/"+words.md5_text()+".mp3"
	if not ResourceLoader.exists(path):
		if fallback!="":
			if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
				var voices=DisplayServer.tts_get_voices_for_language("en")
				if not voices.is_empty():
					DisplayServer.tts_speak(words,voices[0])
					return
			speak(fallback)
			return
		push_warning("Missing voice: "+words)
		return
	var current=serial
	MusicManager.set_duck("voice",true)
	if words.begins_with("Calling ") or words.begins_with("Roll out"):
		beep.play()
		await get_tree().create_timer(0.19).timeout
		if serial!=current:return
	if own!="" and Save.call_of()=="name" and Time.get_ticks_msec()-led_at>6000:
		led_at=Time.get_ticks_msec()
		var clip=Sound.clip_of(own)
		if clip!="":
			player.stream=AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(clip)) if clip.begins_with("user://") else load("res://voice/%s.mp3"%clip)
			if player.stream:
				player.play()
				await player.finished
				if serial!=current:return
				MusicManager.set_duck("voice",true)
	player.stream=load(path)
	player.play()
