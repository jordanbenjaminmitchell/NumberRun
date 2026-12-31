"""Makes every spoken line in Siren City with the same voice as ABC 123 Journey.
Usage: python3 siren/tools/voices.py folder/with/kokoro [--missing]   (see tools/voices.py for what it needs)"""
from pathlib import Path
import csv, hashlib, json, os, sys

KOKORO = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else ""
os.chdir(Path(__file__).resolve().parents[1])
sys.path.insert(0, str(Path("../tools").resolve()))

entries = {}
def add(role: str, text: str) -> None:
    entries[hashlib.md5(text.encode()).hexdigest() + ".mp3"] = (role, text)

# 1. Interactive rescue action prompts
for task in [
    "Pull the ladder up to the top!",
    "Sweep the water over every splash target.",
    "Copy the pictures from left to right.",
    "Guide the parade along the winding road.",
    "Drag each supply to its matching picture.",
    "Drag the bandages onto the sore spots.",
    "Pull the hook to the car and tow it back.",
    "Push the rocks into the yellow bin.",
    "Scoop down, then lift the bucket up.",
    "Slide up to tip the load, then slide down.",
    "Drag the spotlight to find the hidden stars.",
    "Lift the hook up, across and down.",
    "Lower the basket and pull it back up.",
    "Tap the floating bubbles to pop them!",
    "Rub back and forth to make it sparkle!",
    "Tap the big glowing button to power up!",
    "Tap the glowing circles in order: 1, 2, 3, 4!",
    "Tap the falling treats to catch them!",
    "Spin the big wheel around and around!",
    "Tap the green light to wave everyone across!",
    "Tap two matching pictures!",
]:
    add("action_prompt", task.lower())

# 2. System, Pass-the-Phone, Boat Mode & Scenario lines for Ezra, Liam, Captain
scenarios = json.load(open("data/scenarios.json", encoding="utf-8"))["scenarios"]
name_map = {
    "helicopter": "Airlift",
    "fire_helicopter": "Fire Chopper",
    "police_helicopter": "Police Chopper",
    "medevac_helicopter": "Med Chopper",
    "sar_helicopter": "Rescue Chopper",
    "skycrane_helicopter": "Skycrane",
}
for kid in ["Ezra", "Liam", "Captain"]:
    for line in [
        f"Roll out, {kid}! Your rescue team is right behind you!",
        f"Patient on board, {kid}! Follow the cross to the hospital.",
        f"You made it, {kid}! The doctors will take care of them.",
        f"Nice driving, {kid}! You made it to the jail.",
        f"Free drive! {kid}, pick any vehicle and explore the town!",
        f"Roll out, {kid}! Follow the arrow to the yellow circle!",
        f"Have fun, {kid}! Touch the grass or road to drive.",
        f"Great work, {kid}!",
        f"Choose a vehicle to paint, {kid}!",
        f"Nice pickup, {kid}! Follow the bars to the jail.",
        f"Welcome, {kid}!",
        f"Pass the phone to {kid}!",
        f"Ahoy, {kid}! Pick a rescue boat and sail Siren Bay!",
        f"Set sail, {kid}! Touch the water to steer your boat!",
    ]:
        add("system", line)
    for s in scenarios:
        t = s["vehicle_type"]
        vname = name_map.get(t, t.replace("_", " ").title())
        add("dispatch", f"Calling {kid}! " + s["dispatch_script"])
        add("wrong_vehicle", s["wrong_vehicle_hint"] + " Try the " + vname + "!")
        add("celebration", f"You did it, {kid}! " + s["celebration_line"].replace("{kid}", kid))
        prompt = s["action_prompt"].replace("TAP ", "HOLD ")
        add("action_prompt", prompt.lower())
        # The other stories of the same rescue
        for o in s.get("others", []):
            add("dispatch", f"Calling {kid}! " + o["dispatch_script"])
            add("wrong_vehicle", o.get("wrong_vehicle_hint", s["wrong_vehicle_hint"]) + " Try the " + vname + "!")
            add("celebration", f"You did it, {kid}! " + o["celebration_line"].replace("{kid}", kid))

# 3. Mini-game, town job and sticker lines
for world in json.load(open("data/minigames.json", encoding="utf-8")).values():
    for game in world.values():
        add("minigame", game["say"])

with open("tools/family_voice_checklist.csv", "w", encoding="utf-8", newline="") as f:
    w = csv.writer(f, lineterminator="\n")
    w.writerow(["file", "role", "text"])
    for k, (r, t) in entries.items():
        w.writerow([k, r, t])


if __name__ == "__main__":
    import voices
    voices.out = Path("voice")
    g, v = voices.load(KOKORO)
    for i, (name, (_role, text)) in enumerate(entries.items()):
        key = name[:-4]
        if "--missing" in sys.argv and (voices.out / name).exists() and (voices.out / name).stat().st_mtime > Path("tools/voices.py").stat().st_mtime:
            continue
        voices.L[key] = text.replace("&", " and ")
        voices.make(g, v, key)
        if i % 100 == 0:
            print(i, "of", len(entries), flush=True)
    for p in Path("voice").glob("*.mp3*"):
        if p.name.replace(".import", "") not in entries:
            p.unlink()
    print("DONE", len(entries))
