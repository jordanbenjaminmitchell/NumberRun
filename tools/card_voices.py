"""Reads out the Blocky Blaster stickers. Usage: python3 tools/card_voices.py folder/with/kokoro"""
import json, re, sys
from pathlib import Path
import voices
root = Path(__file__).resolve().parents[1] / "blocky"; voices.out = root / "voice"; voices.out.mkdir(exist_ok=True); g, v = voices.load(sys.argv[1])
N = {"1": "one", "2": "two", "3": "three", "4": "four", "5": "five", "6": "six", "10": "ten"}
def aloud(t):
    """Game shorthand, the way a person would say it."""
    t = t.replace("\u2728 ", "").replace("ACTIVE TOOL: ", "").replace("becomes a Ice", "becomes an Ice")
    t = re.sub(r"\b(\d)x(\d)\b", lambda m: N[m[1]] + " by " + N[m[2]], t)
    t = re.sub(r"\(x(\d+)\)", lambda m: ", times " + N[m[1]], t); t = re.sub(r"by x([\d.]+)", lambda m: "by " + N.get(m[1], m[1]), t); t = re.sub(r"for x(\d) score", lambda m: "for " + N[m[1]] + " times the score", t); t = re.sub(r"x10\b", "times ten", t)
    t = re.sub(r"(\d+)\+", r"\1 or more", t); t = re.sub(r"\+(\d+)", r"\1", t); t = re.sub(r"\(([^)]*)\)", r", \1,", t); t = t.replace("1st", "first").replace("3rd", "third").replace("4th", "fourth").replace("6th", "sixth").replace("%", " percent")
    return re.sub(r" ,|,,", ",", t).replace(",.", ".").replace(", .", ".")
for k, text in json.loads((root / "data/spoken.json").read_text()).items():
    if sys.argv[2:] and k not in sys.argv[2:]: continue
    voices.L["card_" + k] = aloud(text); voices.make(g, v, "card_" + k)
print("DONE")
