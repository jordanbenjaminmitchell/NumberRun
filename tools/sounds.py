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
save("tap", bell(hz(84), .15, .35))
save("bump", sweep(240, 110, .3, .5))
b = np.zeros(int(R*1.8))
for i, m in enumerate((72, 76, 79, 84, 79, 84, 88)): put(b, i*.13, bell(hz(m), .9, .4))
save("win", b)
beat = .3; bars = 16; L = int(R * beat * 8 * bars); m = np.zeros(L + R)
ch = [(48,(60,64,67)),(53,(60,65,69)),(55,(59,62,67)),(48,(60,64,67)),(57,(60,64,69)),(53,(60,65,69)),(55,(59,62,67)),(48,(60,64,67))]
tune = [[72,0,76,0,79,0,76,0],[77,0,81,0,77,0,72,0],[74,0,79,0,74,71,74,0],[72,0,0,0,76,0,79,0],[81,0,76,0,72,0,76,0],[77,0,81,0,84,0,81,0],[79,0,77,0,74,0,71,0],[72,0,79,0,72,0,0,0]]
for bar in range(bars):
    root, tri = ch[bar % 8]
    for k in range(8):
        at = (bar*8+k)*beat
        if k in (0, 4): x = t(.4); put(m, at, .22*np.exp(-x*6)*np.sin(2*np.pi*hz(root if k == 0 else root-5)*x)*np.minimum(1, x*200))
        if k in (2, 6):
            for n in tri: put(m, at, bell(hz(n), .2, .05))
        n = tune[bar % 8][k]
        if n: put(m, at, bell(hz(n + (12 if bar >= 8 and k == 4 else 0)), .5, .16))
m[:R] += m[L:L+R]
save("music", m[:L])
