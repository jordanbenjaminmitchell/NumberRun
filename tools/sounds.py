"""Make the sound effects and the music loop. Needs NumPy."""
import numpy as np, wave
from pathlib import Path
out = Path(__file__).resolve().parents[1] / "sfx"
R = 22050
def t(s): return np.arange(int(R * s)) / R
def bell(f, s=.5, v=.5):
    x = t(s); return v * np.exp(-x * 7) * (np.sin(2*np.pi*f*x) + .35*np.sin(2*np.pi*f*4*x)*np.exp(-x*18)) * np.minimum(1, x*400)
def sweep(a, b, s, v=.4):
    x = t(s); f = np.linspace(a, b, len(x)); e = np.sin(np.pi * np.linspace(0, 1, len(x))) ** .6
    return v * e * np.sin(2*np.pi*np.cumsum(f)/R)
def put(buf, at, snd):
    i = int(at * R); n = min(len(snd), len(buf) - i)
    if n > 0: buf[i:i+n] += snd[:n]
def save(name, a):
    a = np.clip(a, -1, 1)
    with wave.open(str(out / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((a * 32000).astype("<i2").tobytes())
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
save("jump", sweep(260, 720, .28))
b = np.zeros(int(R*.6)); put(b, 0, bell(hz(76), .5)); put(b, .08, bell(hz(83), .5)); save("plus", b)
b = np.zeros(int(R*.6)); put(b, 0, bell(hz(79), .5)); put(b, .08, bell(hz(72), .5)); save("minus", b)
# A soft tap with a little paper rustle
pn = np.random.default_rng(4).normal(size=int(R*.09)) * np.exp(-t(.09)*55); save("tap", .30*pn + .35*np.exp(-t(.09)*60)*np.sin(2*np.pi*420*t(.09)))
save("bump", sweep(240, 110, .3, .5))
b = np.zeros(int(R*1.8))
for i, m in enumerate((72, 76, 79, 84, 79, 84, 88)): put(b, i*.13, bell(hz(m), .9, .4))
save("win", b)
save("thud", sweep(150, 55, .16, .6) )
save("knock", bell(330, .12, .3) + .15 * np.random.default_rng(1).normal(size=int(R*.12)) * np.exp(-t(.12)*60))
b = np.zeros(int(R*.35)); put(b, 0, bell(hz(91), .2, .3)); put(b, .06, bell(hz(98), .25, .3)); save("coin", b)

# A springy bonk, the little birds after it, and a giggle
x = t(.55); f = 210 + 150*np.exp(-x*4)*np.sin(2*np.pi*13*x) + 120*x; b = .5*np.exp(-x*6)*np.minimum(1, x*300)*np.tanh(1.4*np.sin(2*np.pi*np.cumsum(f)/R)); put(b, 0, .5*np.exp(-t(.08)*45)*np.sin(2*np.pi*140*t(.08))); save("boing", b)
b = np.zeros(int(R*1.9))
for i in range(9): q = sweep(1500 + 260*(i % 3), 2300 + 200*(i % 2), .09, .16*(1 - i/12)); put(b, .3 + i*.165, q)
save("dizzy", b)
b = np.zeros(int(R*.8))
for i in range(5): x = t(.1); f = 560 + 60*(i % 2) - 24*i + 900*np.maximum(0, .03 - x); put(b, i*.125, .3*np.sin(np.pi*x/.1)**.7*(np.sin(2*np.pi*np.cumsum(f)/R) + .4*np.sin(4*np.pi*np.cumsum(f)/R) + .2*np.sin(6*np.pi*np.cumsum(f)/R)))
save("giggle", b)

# One tune per world. Needs ffmpeg for the final .ogg files.
CH = {"maj": [(0,(0,4,7)),(5,(0,5,9)),(7,(-1,2,7)),(0,(0,4,7)),(9,(0,4,9)),(5,(0,5,9)),(7,(-1,2,7)),(0,(0,4,7))],
      "min": [(0,(0,3,7)),(8,(0,3,8)),(3,(-2,3,7)),(10,(-2,2,5)),(0,(0,3,7)),(5,(0,5,8)),(7,(-1,2,7)),(0,(0,3,7))]}
def soft(f, s, v): x = t(s); return v * np.sin(np.pi*np.minimum(1, x/s))**.7 * (np.sin(2*np.pi*f*x) + .3*np.sin(2*np.pi*f*2.003*x))
def pluck(f, s, v): x = t(s); return v * np.exp(-x*9) * (2*np.abs(2*((f*x) % 1) - 1) - 1)
def reed(f, s, v): x = t(s); return v * np.minimum(1, x*40) * np.minimum(1, (s-x)*20) * np.tanh(1.6*np.sin(2*np.pi*f*x + .15*np.sin(2*np.pi*5*x)))
WORLDS = dict(meadow=(60, .30, "maj", bell, 1), ocean=(57, .36, "maj", soft, 2), candy=(65, .25, "maj", pluck, 3), space=(57, .38, "min", soft, 4), town=(58, .33, "maj", reed, 5), snow=(62, .34, "maj", bell, 6), farm=(55, .28, "maj", pluck, 7))
import subprocess
for name, (key, beat, kind, voice, seed) in WORLDS.items():
    g = np.random.default_rng(seed); L = int(R * beat * 8 * 16); m = np.zeros(L + R)
    scale = [0,2,4,7,9] if kind == "maj" else [0,3,5,7,10]
    motif = [[(k, int(g.integers(0, 3))) for k in range(8) if g.random() < (.75 if k % 2 == 0 else .3)] for _ in range(3)]
    for bar in range(16):
        root, tri = CH[kind][bar % 8]
        for k in range(8):
            at = (bar*8+k)*beat
            if k in (0, 4): x = t(beat*1.6); put(m, at, .2*np.exp(-x*5)*np.sin(2*np.pi*hz(key-24+root+(0 if k == 0 else -5))*x)*np.minimum(1, x*150))
            if k in (2, 6):
                for n in tri: put(m, at, bell(hz(key+n), .22, .045))
            if k % 2: put(m, at, .025*g.normal(size=900)*np.exp(-np.arange(900)/180))
        for k, q in motif[[0, 1, 0, 2][bar % 4]]:
            note = key + 12 + (sorted(tri)[q] if k % 4 == 0 else scale[(q*2+bar) % 5])
            put(m, (bar*8+k)*beat, voice(hz(note + (12 if bar >= 8 and k == 0 else 0)), beat*1.7, .13 if voice is not reed else .07))
    m[:R] += m[L:]; save("tmp", m[:L])
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(out/"tmp.wav"), "-c:a", "libvorbis", "-q:a", "3", str(out/f"music_{name}.ogg")], check=True)
(out/"tmp.wav").unlink()
