"""The sounds of the car wash: water, sponge, rollers and the big dryer. Each one is a loop without a seam."""
import numpy as np, wave, pathlib
R = 22050; out = pathlib.Path(__file__).parents[1] / "siren/audio/sfx"; rng = np.random.default_rng(7)
def band(n, lo, hi, tilt=0.0):
    """Noise between two pitches. It is made from whole waves, so the end fits the start."""
    f = np.fft.rfftfreq(n, 1 / R); a = np.exp(-((np.log(np.maximum(f, 1)) - np.log((lo * hi) ** .5)) / (np.log(hi / lo) / 2)) ** 4) * np.maximum(f, 1) ** tilt
    x = np.fft.irfft(a * np.exp(2j * np.pi * rng.random(len(f))), n); return x / np.abs(x).max()
def put(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(str(out / name), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def around(x, at, y):
    for i in range(0, len(y)): x[(at + i) % len(x)] += y[i]
t = np.arange(2 * R) / R; T = 2 * np.pi * t
# Water from a hose: a soft hiss with little drops in it
x = band(len(t), 900, 6500, -.35) * (1 + .12 * np.sin(T * 5) + .08 * np.sin(T * 8.5))
for _ in range(46):
    m = int(.03 * R); q = np.arange(m) / R; f = rng.uniform(700, 1900); around(x, rng.integers(len(t)), .3 * np.sin(2 * np.pi * (f * q + f * 9 * q * q)) * np.exp(-q * 130))
put("wash_spray.wav", x, .5)
# A wet sponge: back and forth, with bubbles
x = band(len(t), 350, 2400, -.3) * np.abs(np.sin(T * 1.5)) ** 1.6 * .8
for k in range(12):
    m = int(.07 * R); q = np.arange(m) / R; f = rng.uniform(420, 900); around(x, int((k + .5) / 12 * len(t)), .35 * np.sin(2 * np.pi * (f * q + f * 5 * q * q)) * np.sin(np.pi * q / q[-1]) ** 2)
put("wash_scrub.wav", x, .5)
# Big soft brushes going round: flap flap flap
x = band(len(t), 110, 900, -.4) * (.25 + np.maximum(0, np.sin(T * 5)) ** 3) + .22 * np.sin(T * 74) * (1 + .3 * np.sin(T * 5)) + .1 * np.sin(T * 148)
put("wash_rollers.wav", x, .55)
# The dryer: wind with a low hum
x = band(len(t), 180, 1500, -.6) * (1 + .18 * np.sin(T * 1.5)) + .16 * np.sin(T * 118 + .8 * np.sin(T * .5)) + .08 * np.sin(T * 236)
put("wash_dryer.wav", x, .5)
