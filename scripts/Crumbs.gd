class_name Crumbs
## Where the app was, so that after a crash we know what happened, and the board can be drawn an easier way. Nothing leaves the phone.
const FILE := "user://crumbs.cfg"
static var careful := false     # Blocky Blaster stopped by itself a short while ago
static var book: ConfigFile = null

static func open() -> void:
	book = ConfigFile.new()
	if book.load(FILE) != OK: book.clear()
	var at: String = book.get_value("now", "at", "")
	if at != "":
		var list: Array = book.get_value("log", "list", [])
		list.append("%s  %s  version %s, after %d seconds, memory %d MB" % [book.get_value("now", "day", "?"), at, book.get_value("now", "version", "?"), book.get_value("now", "secs", 0), book.get_value("now", "mb", 0)])
		book.set_value("log", "list", list.slice(-12))
		if at.begins_with("blocky"): book.set_value("log", "careful", true)
	careful = book.get_value("log", "careful", false)
	clear()

## Called when a screen opens, and every few seconds after that.
static func at(what: String, secs := 0) -> void:
	if book == null: return
	book.set_value("now", "at", what)
	book.set_value("now", "secs", secs)
	book.set_value("now", "mb", OS.get_static_memory_usage() / 1048576)
	book.set_value("now", "day", Time.get_datetime_string_from_system(false, true))
	book.set_value("now", "version", ProjectSettings.get_setting("application/config/version", ""))
	book.save(FILE)

## Put away on purpose, or swiped off the screen: nothing went wrong.
static func clear() -> void:
	if book == null: return
	book.set_value("now", "at", "")
	book.save(FILE)

static func stops() -> Array: return book.get_value("log", "list", []) if book else []

## What Android itself wrote down about why the app stopped. Only looked up when a grown-up asks.
static func android() -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"): return ""
	var me = Engine.get_singleton("AndroidRuntime").getActivity()
	if me == null: return "no activity"
	var boss = me.getSystemService("activity")
	if boss == null: return "no manager"
	var list = boss.getHistoricalProcessExitReasons(me.getPackageName(), 0, 5)
	if list == null: return "no list, %s" % boss
	var out := "%d entries\n" % int(list.size())
	for i in int(list.size()):
		var x = list.get(i)
		if x: out += str(x.toString()) + "\n"
	return out

## The last things that the engine complained about before it stopped.
static func complaints() -> String:
	var all: Array = Array(DirAccess.get_files_at("user://logs")).filter(func(f): return f != "godot.log")
	if all.is_empty(): return ""
	all.sort()
	var f := FileAccess.open("user://logs/" + all[-1], FileAccess.READ)
	if f == null: return ""
	f.seek(maxi(0, f.get_length() - 2500))
	return f.get_buffer(2500).get_string_from_utf8()

static func report() -> String:
	var out := "Mitchell Fam Games %s on %s, %s, %s\n" % [ProjectSettings.get_setting("application/config/version", ""), OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name()]
	out += "Stopped by itself:\n%s\n" % ("\n".join(stops()) if stops().size() else "never")
	var log := complaints()
	if log != "": out += "Before it stopped:\n" + log + "\n"
	var phone := android()
	return out + ("What Android says:\n" + phone if phone != "" else "")
