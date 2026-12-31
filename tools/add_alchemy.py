"""Puts Alchemist Apprentice into the app, as the folder alchemy. Run it again for every new version: the folder is made fresh,
so whatever was changed in alchemy/ since 2.20.1 has to be put back by hand.
Usage: python3 tools/add_alchemy.py PATH_TO_THE_GODOT_PROJECT [picture.png for the cabinet]
It moves the paths, sends the saves to the player's own folder, turns quitting into going back to the arcade, and tells what still has to be looked at."""
import configparser, json, re, shutil, subprocess, sys
from pathlib import Path
R = Path(__file__).resolve().parents[1]; src = Path(sys.argv[1]).resolve(); out = R / "alchemy"; warn = []
if not (src / "project.godot").exists(): sys.exit("no project.godot in " + str(src))
SKIP = {"test", "tools", "user-data", "docs", "builds", "build", "export", "addons", "android", ".godot", ".git"}
shutil.rmtree(out, ignore_errors=True); out.mkdir(); (out / ".gdignore").unlink(missing_ok=True); tops = []
for p in sorted(src.iterdir()):
    if p.name in SKIP or p.name.startswith("."): continue
    if p.is_dir():
        # Notes and evidence stay out of the app, licenses come along
        shutil.copytree(p, out / p.name, ignore=shutil.ignore_patterns("*.import", "*.uid", "*.cmd", "*.py", ".*")); tops.append(p.name)
    elif p.suffix in (".tscn", ".gd", ".tres", ".gdshader", ".json", ".png", ".svg") or re.search("credit|licen", p.name, re.I): shutil.copy(p, out / p.name); tops.append(p.name)
# The crew as they look in the app today: the pictures, the middle of the body, where the hat sits and how wide the head is
art = (R / "scripts/Art.gd").read_text(encoding="utf8"); crew = json.loads(re.search(r"const CREW := (\[\[.*?\]\])", art)[1]); paper = out / "scripts/paper.gd"
if paper.exists():
    s = paper.read_text(encoding="utf8")
    for i, c in zip((1, 2, 3, 4, 5, 6, 8), crew): shutil.copy(R / f"art/av_{i}.png", out / f"art/av_{i}.png"); s = re.sub(r'%d: \["%s"[^\]]*\]' % (i, c[0]), f'{i}: ["{c[0]}", {c[1]}, {c[3]}, {c[4]}]', s)
    paper.write_text(s, encoding="utf8")
for f in [*out.rglob("*.gd"), *out.glob("*.md")]:
    s = f.read_text(encoding="utf8"); t = s.replace("A Mitchell Fam Game", "By Mitchellaneous Games").replace("is a Mitchell Fam Game by Jordan Mitchell", "is by Jordan Mitchell and Mitchellaneous Games").replace("Mitchell Fam Games", "Mitchellaneous Games")
    if t != s: f.write_text(t, encoding="utf8")
for f in out.glob("art/icon*.png"): f.unlink()
proj = (src / "project.godot").read_text(encoding="utf8"); get = lambda k, d: (re.search(r'^%s="?([^"\n]*)"?$' % re.escape(k), proj, re.M) or [0, d])[1]
main = get("run/main_scene", "res://main.tscn")
if main.startswith("uid://"): main = "res://main.tscn"; warn.append("the main scene is a uid, main.tscn is taken")
names = "|".join(re.escape(t) for t in sorted(tops, key=len, reverse=True)); moved = 0
HOME = '(str(Engine.get_meta("alchemy_home", "user://")) + "'
for f in out.rglob("*"):
    if f.suffix not in (".gd", ".tscn", ".tres", ".gdshader", ".json"): continue
    s = t = f.read_text(encoding="utf8"); t = re.sub(r"res://(%s)\b" % names, r"res://alchemy/\1", t)
    if f.suffix in (".tscn", ".tres"): t = re.sub(r' uid="uid://[^"]*"', "", t)
    if f.suffix == ".gd":
        for n, line in enumerate(t.split("\n"), 1):
            if re.search(r'^\s*const .*"(res://user-data/|user://)', line): warn.append(f"{f.relative_to(R)}:{n}: a save path in a const, make it a var")
        t = re.sub(r'(?m)^(?!\s*const )(.*)$', lambda m: re.sub(r'"(?:res://user-data/|user://)([^"]*)"', lambda q: HOME + q[1] + '")', m[1]), t)
        t = t.replace("get_tree().quit()", 'get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, "app", "open", "menu")')
        t = t.replace("\u2014", "-").replace("\u2013", "-")
        for bad in ("window_set_", "content_scale", "max_fps", "InputMap.", "add_bus(", "/root/", "Engine.time_scale", "default_clear_color", "screen_set_orientation", "get_tree().paused"):
            if bad in t: warn.append(f"{f.relative_to(R)}: touches the whole app ({bad})")
        mine = re.search(r"^class_name (\w+)", t, re.M)
        if mine:
            for g in R.rglob("*.gd"):
                if out not in g.parents and ".godot" not in g.parts and re.search(r"^class_name %s\b" % mine[1], g.read_text(encoding="utf8", errors="ignore"), re.M): warn.append(f"class_name {mine[1]} is also in {g.relative_to(R)}")
    if t != s: f.write_text(t, encoding="utf8"); moved += 1
if "[autoload]" in proj: warn.append("it has autoloads: " + ", ".join(re.findall(r"^(\w+)=", proj.split("[autoload]")[1].split("\n[")[0], re.M)))
if "[input]" in proj: warn.append("it has input actions: " + ", ".join(re.findall(r"^(\w+)=\{", proj.split("[input]")[1].split("\n[")[0], re.M)))
guest = dict(scene=main.replace("res://", "res://alchemy/"), width=int(get("window/size/viewport_width", 1280)), height=int(get("window/size/viewport_height", 720)), aspect=get("window/stretch/aspect", "keep"), upright=get("window/handheld/orientation", "4") in ("1", "3", "5"), version=get("config/version", ""))
(out / "guest.json").write_text(json.dumps(guest, indent=1) + "\n"); code = "\n".join(f.read_text(encoding="utf8") for f in out.rglob("*.gd"))
if "func step_back" not in code: warn.append("no step_back() -> bool in the main script: the back button pauses, and leaves when paused")
if "ScreenTouch" not in code: warn.append("nothing about touch in it: every action needs to work with one finger")
if len(sys.argv) > 2:
    from PIL import Image
    im = Image.open(sys.argv[2]).convert("RGB"); w, h = im.size; k = min(w / 600, h / 270); im.crop((round(w / 2 - 300 * k), round(h / 2 - 135 * k), round(w / 2 + 300 * k), round(h / 2 + 135 * k))).resize((600, 270), Image.LANCZOS).save(R / "art/ar_alchemy.jpg", quality=88)
subprocess.run(["godot", "--headless", "--import"], cwd=R, capture_output=True)
for f in sorted(out.rglob("*.gd")):
    e = [l for l in subprocess.run(["godot", "--headless", "--check-only", "--script", "res://" + str(f.relative_to(R))], cwd=R, capture_output=True, text=True).stderr.split("\n") if "Parse Error" in l]
    if e: warn.append(f"{f.relative_to(R)} does not load: {e[0].strip()}")
print(json.dumps(guest)); print(moved, "files moved over"); print("\n".join("LOOK  " + w for w in warn) or "nothing to look at")
