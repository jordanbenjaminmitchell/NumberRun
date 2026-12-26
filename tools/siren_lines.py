"""Reads out town missions that have no recording yet, with each name. Usage: python3 tools/siren_lines.py folder/with/kokoro"""
import hashlib, json, sys
from pathlib import Path
import voices
root = Path(__file__).resolve().parents[1] / "siren"; voices.out = root / "voice"
S = json.loads((root / "data/scenarios.json").read_text())["scenarios"]; lines = []
for s in S:
    for v in [s] + s.get("others", []):
        for n in ("Liam", "Ezra", "Captain"): lines += [f"Calling {n}! {v['dispatch_script']}", f"You did it, {n}! {v['celebration_line']}"]
        if s.get("others") and v is not s: lines += [v["wrong_vehicle_hint"] + " Try the Fire Truck!"]
g = None
for t in dict.fromkeys(lines):
    if "{kid}" in t: continue
    k = hashlib.md5(t.encode()).hexdigest()
    if (voices.out / f"{k}.mp3").exists(): continue
    if not g: g, v = voices.load(sys.argv[1])
    voices.L[k] = t; voices.make(g, v, k); print(k, t)
