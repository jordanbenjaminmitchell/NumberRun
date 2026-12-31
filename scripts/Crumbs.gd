class_name Crumbs
## Where the app was, so that after a crash we know what happened, and Blocky Blaster can be drawn an easier way.
## Nothing leaves the phone. A grown-up can copy the report from the Players page.
const FILE := "user://crumbs.cfg"
## How simply Blocky Blaster is drawn. 0: everything. 1: it stopped here before, so half the frames and one song.
## 2: it stopped again, so the pilots stand still and the board is only drawn when something moves.
static var simple := 0
static var book: ConfigFile = null

static func open() -> void:
	book = ConfigFile.new()
	if book.load(FILE) != OK: book.clear()
	var at: String = book.get_value("now", "at", "")
	if at != "":
		var list: Array = book.get_value("log", "list", [])
		var more: String = book.get_value("now", "more", "")
		list.append("%s  %s  version %s, after %d seconds%s" % [book.get_value("now", "day", "?"), at, book.get_value("now", "version", "?"), book.get_value("now", "secs", 0), ", simple %d, %s" % [book.get_value("now", "simple", 0), more] if more != "" else ""])
		book.set_value("log", "list", list.slice(-12))
		if at.begins_with("blocky"): book.set_value("log", "simple", mini(2, book.get_value("log", "simple", 1 if book.get_value("log", "careful", false) else 0) + 1))
	simple = book.get_value("log", "simple", 1 if book.get_value("log", "careful", false) else 0)
	clear()

## Called when a screen opens, and every second or so after that.
static func at(what: String, secs := 0, more := "") -> void:
	if book == null: return
	book.set_value("now", "at", what)
	book.set_value("now", "secs", secs)
	book.set_value("now", "more", more)
	book.set_value("now", "simple", simple)
	book.set_value("now", "day", Time.get_datetime_string_from_system(false, true))
	book.set_value("now", "version", ProjectSettings.get_setting("application/config/version", ""))
	book.save(FILE)

## Put away on purpose, or swiped off the screen: nothing went wrong.
static func clear() -> void:
	if book == null: return
	book.set_value("now", "at", "")
	book.save(FILE)

static func stops() -> Array: return book.get_value("log", "list", []) if book else []

const REASONS := ["unknown", "closed itself", "a signal", "low memory", "a Java crash", "a native crash", "did not answer", "could not start", "permission change", "used too much", "the user closed it", "the user stopped it", "something it needs died", "other", "frozen", "package change", "package update"]
## What Android itself wrote down about why the app stopped. Every step adds what it found, so one that fails loses nothing else.
static var found: Array = []
static func android() -> String:
	found = []
	if OS.get_name() != "Android": return ""
	if Engine.has_singleton("AndroidRuntime"): exits()
	logcat()
	return "\n".join(found)

static func exits() -> void:
	var me = Engine.get_singleton("AndroidRuntime").getActivity()
	if me == null: return
	var list = me.getSystemService("activity").getHistoricalProcessExitReasons(me.getPackageName(), 0, 5)
	# Asking the list for number i would ask Godot's own object instead, so it is walked from one to the next
	var walk = list.iterator()
	var n := 0
	while walk.hasNext() and n < 5:
		n += 1
		one_exit(walk.next(), n)

static func one_exit(x, n: int) -> void:
	if x == null: return
	var why: int = x.getReason()
	found.append("%d. %s, status %d, %s" % [n, REASONS[why] if why >= 0 and why < REASONS.size() else str(why), x.getStatus(), Time.get_datetime_string_from_unix_time(int(x.getTimestamp()) / 1000, true)])
	found.append("   %s" % x.getDescription())
	found.append("   memory %d MB" % (int(x.getRss()) / 1024))
	if why in [5, 6] and n <= 2: trace(x.getTraceInputStream())

## The phone's own record of a crash. It is not plain text, so only the readable words that matter are kept.
static func trace(from) -> void:
	if from == null: return
	var bytes: PackedByteArray = from.readAllBytes()
	found.append("\n".join(readable(bytes)))

static func readable(bytes: PackedByteArray) -> Array:
	var out: Array = []
	var word := ""
	for b in bytes.slice(0, 400000):
		if b >= 32 and b < 127:
			word += char(b)
			continue
		if word.length() > 5 and telling(word) and not word in out: out.append(word)
		word = ""
		if out.size() >= 60: break
	return out
static func telling(s: String) -> bool:
	for k in ["SIG", "bort", ".so", "fault", "Thread", "thread", "JNI", "xception", "Render", "vk", "_Z", "libc", "audio", "at org", "at android"]: if k in s: return true
	return false

## The last lines that this app itself wrote before it stopped. An app only gets to see its own.
static func logcat() -> void:
	var out: Array = []
	OS.execute("logcat", ["-d", "-b", "crash", "-t", "120"], out, true)
	var lines: Array = "".join(out).split("\n")
	var keep := lines.filter(func(l): return telling(l) or "FATAL" in l or "Caused" in l or "#0" in l or "#1" in l)
	if keep.size(): found.append("Log:\n" + "\n".join(keep.slice(-60)))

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
	var out := "Mitchellaneous Games %s on %s, %s, %s, simple %d\n" % [ProjectSettings.get_setting("application/config/version", ""), OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), simple]
	out += "Stopped by itself:\n%s\n" % ("\n".join(stops()) if stops().size() else "never")
	var phone := android()
	if phone != "": out += "What Android says:\n" + phone + "\n"
	var log := complaints()
	return out + ("Before it stopped:\n" + log if log != "" else "")
