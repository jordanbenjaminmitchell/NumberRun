"""Records what Alchemist Apprentice says, from alchemy/data/words.json. Needs the same things as tools/voices.py.
Usage: python3 tools/alchemy_voices.py folder/with/the/voice key [key ...]      (keys such as u_night, f_minion, a_anchor_deep_well)"""
import json, sys
from pathlib import Path
import voices
A = Path(__file__).resolve().parents[1] / "alchemy"; W = json.loads((A / "data/words.json").read_text()); C = json.loads((A / "data/catalog.json").read_text())
L = {f"u_{k}": t for k, t in W["ui"].items()} | {f"f_{k}": f"{n}. {t}" for k, (n, t) in W["foes"].items()}
L |= {f"p_{k}": f"{C['potions'][k]['label']}. {a} Good for {b}." for k, (a, b) in W["potions"].items()} | {f"m_{k}": f"{C['spells'][k]['label']}. {v[0]}" for k, v in W["magic"].items()}
for g, q in (("pages", "g_"), ("shop", "s_"), ("mods", "t_"), ("anchors", "a_")): L |= {q + k: f"{n}. {t}" for k, (n, t) in W[g].items()}
for g, q in (("tech", "k_"), ("deals", "d_")): L |= {q + k: v[0] for k, v in W[g].items()}
if __name__ == "__main__":
    voices.L.update(L); voices.out = A / "voice"; g, v = voices.load(sys.argv[1])
    for k in sys.argv[2:]: voices.make(g, v, k); print(k, L[k])
