"""Sound effects for the K-2 activities, and the dance floor tune. Needs NumPy and ffmpeg. Usage: python3 tools/k2sounds.py"""
import numpy as np, subprocess, wave
from pathlib import Path
out = Path(__file__).resolve().parents[1] / "sfx"; R = 22050; g = np.random.default_rng(11)
t = lambda s: np.arange(int(R * s)) / R
def save(n, a, top=.5):
    a = a / max(1e-6, np.abs(a).max()) * top
    with wave.open(str(out / f"{n}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((a * 32000).astype("<i2").tobytes())
def put(b, at, s): i = int(at * R); n = min(len(s), len(b) - i); b[i:i+n] += s[:n]
def low(x, k):   # a gentle low-pass
    o = np.zeros_like(x); v = 0.
    for i in range(len(x)): v += (x[i] - v) * k; o[i] = v
    return o
noise = lambda s: g.normal(size=int(R * s))
ph = lambda f: 2 * np.pi * np.cumsum(f) / R
# a crunchy bite
b = np.zeros(int(R * .3)); put(b, 0, low(noise(.05), .5) * np.exp(-t(.05) * 60) * 2); put(b, .02, np.sin(ph(np.linspace(240, 80, int(R * .16)))) * np.exp(-t(.16) * 18)); [put(b, .05 + i * .03, low(noise(.03), .7) * np.exp(-t(.03) * 120)) for i in range(4)]; save("chomp", b)
# a happy little burp
x = t(.42); f = 118 + 26 * np.sin(2 * np.pi * 4 * x) - 40 * x; b = np.tanh(2.4 * np.sin(ph(f))) * (.7 + .3 * np.sin(2 * np.pi * 31 * x)) * np.sin(np.pi * x / .42) ** .5; save("burp", low(b, .25), .5)
b = low(noise(.6), .35) * np.exp(-t(.6) * 7) * np.minimum(1, t(.6) * 60); put(b, .05, .5 * np.sin(ph(np.linspace(700, 260, int(R * .16)))) * np.exp(-t(.16) * 14)); put(b, .2, .4 * np.sin(ph(np.linspace(520, 900, int(R * .1)))) * np.exp(-t(.1) * 20)); save("splash", b)
x = t(1.1); e = np.minimum(1, x * 25) * np.minimum(1, (1.1 - x) * 6); save("toot", low(sum(np.tanh(1.5 * np.sin(2 * np.pi * f * x)) for f in (174, 220, 262)) * e, .3), .4)
x = t(.09); save("pop", np.sin(ph(np.linspace(380, 980, len(x)))) * np.exp(-x * 34) * np.minimum(1, x * 500), .5)
x = t(.34); n = noise(.34); save("whoosh", (low(n, .5) - low(n, .08)) * np.sin(np.pi * x / .34) ** 2, .32)
b = np.zeros(int(R * 1.5))
for i in range(70): put(b, g.uniform(0, 1.2) ** 1.2, (lambda c: (c - low(c, .2)) * np.exp(-t(.03) * 130) * g.uniform(.3, 1))(noise(.03)))
save("clap", b, .4)
b = np.zeros(int(R * .7)); [put(b, i * .11, np.sin(ph(np.linspace(430, 330, int(R * .09)))) * np.sin(np.pi * t(.09) / .09)) for i in range(3)]; put(b, .36, np.sin(ph(np.linspace(520, 700, int(R * .2)))) * np.sin(np.pi * t(.2) / .2)); save("cluck", np.tanh(2 * b), .32)
x = t(.5); save("sparkle", sum(np.sin(2 * np.pi * f * x) * np.exp(-np.maximum(0, x - i * .05) * 14) * (x > i * .05) for i, f in enumerate((1320, 1760, 2217, 2637, 3520))), .3)
x = t(.22); save("squeak", np.sin(ph(900 + 500 * np.sin(np.pi * x / .22))) * np.sin(np.pi * x / .22) ** .7, .3)
b = np.zeros(int(R * .5)); [put(b, i * .07, np.sin(2 * np.pi * f * t(.3)) * np.exp(-t(.3) * 16)) for i, f in enumerate((1568, 2093))]; save("trade", b, .4)
# the dance floor: 116 beats a minute
beat = 60 / 116; bars = 8; L = int(R * beat * 4 * bars); m = np.zeros(L + R); hz = lambda n: 440 * 2 ** ((n - 69) / 12)
ch = [(45, (57, 60, 64)), (41, (57, 60, 65)), (48, (55, 60, 64)), (43, (55, 59, 62))]
kick = np.sin(ph(np.linspace(130, 44, int(R * .16)))) * np.exp(-t(.16) * 16); hat = (lambda c: (c - low(c, .3)) * np.exp(-t(.05) * 70))(noise(.05)); snap = low(noise(.12), .6) * np.exp(-t(.12) * 30)
tune = [76, 0, 72, 74, 76, 0, 79, 76, 72, 0, 69, 72, 74, 72, 69, 0]
for bar in range(bars):
    root, tri = ch[bar % 4]
    for k in range(8):
        at = (bar * 4 + k / 2) * beat; x = t(beat * .45)
        if k % 2 == 0: put(m, at, .55 * kick)
        if k in (2, 6): put(m, at, .16 * snap)
        if k % 2: put(m, at, .07 * hat)
        put(m, at, .2 * np.tanh(2 * np.sin(2 * np.pi * hz(root + (12 if k % 2 else 0)) * x)) * np.exp(-x * 7) * np.minimum(1, x * 200))
        if k % 2: x = t(.16); [put(m, at, .05 * np.sin(2 * np.pi * hz(n) * x) * np.exp(-x * 14)) for n in tri]
        n = tune[(bar * 8 + k) % 16]
        if n and bar >= 2: x = t(.3); put(m, at, .11 * (np.sin(2 * np.pi * hz(n) * x) + .3 * np.sin(4 * np.pi * hz(n) * x)) * np.exp(-x * 8) * np.minimum(1, x * 200))
m[:R] += m[L:]; save("tmp", m[:L], .6)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(out / "tmp.wav"), "-c:a", "libvorbis", "-q:a", "3", str(out / "music_disco.ogg")], check=True); (out / "tmp.wav").unlink()
# the town: a xylophone note (C), a big clock, a duck, and a car horn
x = t(.9); save("ding", sum(a * np.sin(2 * np.pi * 523.25 * f * x) * np.exp(-x * d) for f, a, d in ((1, 1, 5), (3, .35, 11), (6.2, .12, 24))) * np.minimum(1, x * 900), .5)
x = t(1.9); save("bong", sum(a * np.sin(2 * np.pi * 196 * f * x) * np.exp(-x * d) for f, a, d in ((1, 1, 2.2), (2.02, .5, 3.4), (2.98, .35, 5), (4.1, .2, 8))) * np.minimum(1, x * 400), .5)
b = np.zeros(int(R * .5))
for i in range(2): x = t(.17); f = np.linspace(330, 250, len(x)); put(b, i * .2, low(np.tanh(4 * np.sin(ph(f)) + 2 * np.sin(ph(f * 2.02))), .45) * np.sin(np.pi * x / .17) ** .5)
save("quack", b, .34)
x = t(.5); save("honk", low(np.tanh(2 * (np.sin(2 * np.pi * 392 * x) + np.sin(2 * np.pi * 494 * x))), .35) * np.minimum(1, x * 60) * np.minimum(1, (.5 - x) * 20) * ((x < .18) | (x > .24)), .34)
