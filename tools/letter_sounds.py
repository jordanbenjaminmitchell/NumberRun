"""The sounds that letters make, cut out of real words: voice/sd_<letters>.mp3.
A letter said alone comes out wrong from any voice, so each sound is taken from a word that holds it.
Usage: python3 tools/letter_sounds.py <kokoro folder> [names]"""
import subprocess, sys, tempfile, wave
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).parent)); import voices as V
# sound: word, from, to (seconds after the word begins), and how long it should last. 0 keeps it short.
CUT = dict(s=("jˈɛs", .39, .60, .5), f=("pˈʌf", .35, .53, .4), sh=("wˈɪʃ", .34, .56, .5), th=("mˈæθ", .45, .60, .42), ng=("kˈɪŋ", .29, .49, .45), m=("hˈɪm", .28, .41, .5), n=("fˈʌn", .36, .51, .5), r=("hˈɜɹ", .09, .43, .5),
  l=("lˈʌk", .045, .125, .36), v=("vˈɛɹi", .035, .115, .36), z=("zˈɪp", .045, .155, .42), x=("sˈɪks", .34, .66, 0),
  b=("bˈʌt", 0, .17, 0), d=("dˈʌst", 0, .16, 0), g=("ɡˈʌst", 0, .17, 0), p=("pˈʌp", 0, .16, 0), t=("tˈʌb", 0, .2, 0), c=("kˈʌp", 0, .2, 0), j=("ʤˈʌɡ", 0, .17, 0), ch=("ʧˈʌɡ", 0, .19, 0), w=("wˈʌn", 0, .19, 0), y=("jˈʌm", 0, .18, 0), h=("hˈʌt", 0, .17, 0), qu=("kwˈɪk", 0, .25, 0),
  a=("hˈæd", .07, .40, .4), e=("bˈɛd", .05, .32, .4), i=("ɪt", .02, .2, .36), o=("ˈɑd", .06, .33, .4), u=("bˈʌd", .06, .31, .4))
# These are whole sounds that the voice says well by itself
LONG = dict(ee="ˈi", ai="ˈA", igh="ˈI", oa="ˈO", oo="ˈu", ow="ˈW", ar="ˈɑɹ", er="ˈɜɹ")
LONG["or"] = "ˈɔɹ"
def stretch(a, sr, r):
    with tempfile.TemporaryDirectory() as d:
        for i, x in enumerate((a,)):
            with wave.open(d + "/a.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x / np.abs(x).max() * 30000).astype("<i2").tobytes())
        f = []
        while r < .5: f.append("atempo=.5"); r *= 2
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", d + "/a.wav", "-af", ",".join(f + [f"atempo={r:.4f}"]), d + "/b.wav"], check=True)
        with wave.open(d + "/b.wav") as w: return np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768
def cut(v, k):
    p, x, y, want = CUT[k]; a, sr = V.lone(v, p, .7); first = np.flatnonzero(np.abs(a) / np.abs(a).max() * .85 > .012)[0]
    s = a[first + int(x * sr):first + int(y * sr)].copy()
    if want:
        s = stretch(s, sr, len(s) / sr / want); w = int(.03 * sr); e = np.sqrt(np.convolve(s ** 2, np.ones(w) / w, "same")) + 1e-3; s = s * np.minimum(4, np.median(e) / e) ** .7
    up, down = int((.04 if want else .008) * sr), min(int((.09 if want else .06) * sr), len(s) // 2)
    s[:up] *= np.linspace(0, 1, up); s[-down:] *= np.linspace(1, 0, down); return s / np.abs(s).max() * .5, sr
if __name__ == "__main__":
    g, v = V.load(sys.argv[1]); only = sys.argv[2:]
    CUT["k"] = CUT["c"]; CUT["q"] = CUT["qu"]
    for k in list(CUT) + list(LONG):
        if only and k not in only: continue
        s, sr = cut(v, k) if k in CUT else V.lone(v, LONG[k], .75)
        V.save("sd_" + k, np.concatenate([s, np.zeros(int(.08 * sr))]), sr); print(k, round(len(s) / sr, 2), flush=True)
