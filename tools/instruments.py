"""The sounds of the Music Room.
Organ, harp, violin, clarinet, saxophone, piano, xylophone, guitar, flute and trumpet are recordings from tonejs-instruments (CC BY 3.0, see CREDITS.md): cut, tuned, made equally loud and saved small.
The drums, the music box, the robot and the singing cats and dogs are made here.
Usage: python3 tools/instruments.py FOLDER_WITH_THE_UNPACKED_NPM_PACKAGES -> tunes/*.wav"""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
OUT = Path(__file__).resolve().parents[1] / "tunes"; R = 32000; rng = np.random.default_rng(5)
NAMES = dict(C=0, Cs=1, D=2, Ds=3, E=4, F=5, Fs=6, G=7, Gs=8, A=9, As=10, B=11)
def midi(n): return NAMES[n[:-1]] + 12 * (int(n[-1]) + 1)
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def load(p): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype("f8")
def save(n, a):
    a = np.clip(a, -1, 1)
    with wave.open(str(OUT / f"{n}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((a * 32000).astype("<i2").tobytes())
def pitch(a, near):
    """The real pitch in cents away from the note it should be, by comparing the partials with the ones expected."""
    seg = a[int(.08 * R):int(.08 * R) + 16384]; seg = np.pad(seg, (0, 16384 - len(seg))) * np.hanning(16384); s = np.abs(np.fft.rfft(seg, 1 << 18)); f = np.fft.rfftfreq(1 << 18, 1 / R)
    cents = np.arange(-90, 91, 1); score = [sum(np.interp(k * near * 2 ** (c / 1200), f, s) / k ** .5 for k in (1, 2, 3)) for c in cents]; return int(cents[int(np.argmax(score))])
def even(a, secs, fade):
    """Starts right at the first sound, so that a key answers at once."""
    loud = np.abs(a) > np.abs(a).max() * .06; i = max(0, int(loud.argmax()) - int(.003 * R)); a = a[i:i + int(secs * R)].copy()
    a[:64] *= np.linspace(0, 1, 64); n = min(len(a), int(fade * R)); a[-n:] *= np.linspace(1, 0, n) ** 1.5
    e = np.sqrt(np.mean(a[:int(.45 * R)] ** 2)); a *= .17 / e; top = np.abs(a).max(); return a * min(1, .93 / top)
SETS = dict(piano=("piano", ["C4", "Ds4", "Fs4", "A4", "C5", "Ds5", "Fs5"], 2.6, .9), bells=("xylophone", ["G4", "C5", "G5", "C6", "G6"], 1.2, .4),
    guitar=("guitar-acoustic", ["E2", "A2", "D3", "G3", "B3", "E4", "G4", "B4", "D5"], 2.6, .9), flute=("flute", ["C4", "E4", "A4", "C5", "E5"], 2.6, .25), trumpet=("trumpet", ["F3", "Ds4", "G4", "D5", "F5"], 2.4, .25),
    organ=("organ", ["C4", "Ds4", "Fs4", "A4", "C5", "Ds5"], 2.6, .25), harp=("harp", ["B3", "D4", "F4", "A4", "C5", "E5"], 2.6, .9), violin=("violin", ["C4", "E4", "G4", "A4", "C5", "E5"], 2.6, .25),
    clarinet=("clarinet", ["As3", "D4", "F4", "As4", "D5", "F5"], 2.4, .25), sax=("saxophone", ["C4", "Ds4", "Fs4", "A4", "C5", "Ds5"], 2.4, .25))
def recordings(src):
    for n, (pack, notes, secs, fade) in SETS.items():
        for k in notes:
            a = load(src / f"tonejs-instrument-{pack}" / "package" / f"{k}.mp3"); a = a[int((np.abs(a) > np.abs(a).max() * .06).argmax()):]; c = pitch(a, hz(midi(k)))
            if abs(c) >= 3: x = np.arange(0, len(a) - 1, 2 ** (-c / 1200)); a = np.interp(x, np.arange(len(a)), a)
            a = even(a, secs, fade); save(f"{n}_{midi(k)}", a); print(f"{n} {k}: {c:+d} cents, now {pitch(a, hz(midi(k))):+d}, {len(a) / R:.1f} s")
def band(x, lo, hi):
    s = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / R); s *= np.clip((f - lo * .8) / (lo * .2 + 1), 0, 1) * np.clip((hi * 1.2 - f) / (hi * .2), 0, 1); return np.fft.irfft(s, len(x))
def t(s): return np.arange(int(s * R)) / R
def noise(s): return rng.normal(0, 1, int(s * R))
def drums():
    x = t(.5); f = 52 + 130 * np.exp(-x * 38); kick = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x * 8.5) + .25 * band(noise(.5), 1500, 5000) * np.exp(-x * 170); save("d_kick", np.tanh(kick * 1.6) * .85)
    x = t(.34); save("d_snare", np.tanh(.62 * (np.sin(2 * np.pi * 188 * x) + .5 * np.sin(2 * np.pi * 331 * x)) * np.exp(-x * 24) + .5 * band(noise(.34), 1800, 9000) * np.exp(-x * 15)) * .85)
    x = t(.12); save("d_hat", band(noise(.12), 7000, 14000) * np.exp(-x * 48) * .75)
    x = t(1.6); ring = sum(np.sin(2 * np.pi * g * x + p) for g, p in zip((2310, 3177, 4021, 4888, 5903, 6777, 8123, 9550), rng.uniform(0, 6, 8))) / 8; save("d_crash", (band(noise(1.6), 3500, 14000) * .5 * np.exp(-x * 3.4) + ring * .35 * np.exp(-x * 4.5)) * .8)
    for n, g in (("tom", 165), ("low", 98)): x = t(.55); f = g * (1 + .5 * np.exp(-x * 26)); save("d_" + n, np.tanh(1.3 * (np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x * 7) + .16 * band(noise(.55), 600, 3000) * np.exp(-x * 60))) * .85)
    x = t(.3); c = np.zeros_like(x)
    for at in (0, .011, .022, .034): i = int(at * R); c[i:] += np.exp(-(x[i:] - at) * (95 if at < .03 else 20))
    save("d_clap", band(noise(.3), 900, 4200) * c * .62)
    x = t(.4); save("d_cow", np.tanh(1.6 * band(np.sign(np.sin(2 * np.pi * 562 * x)) + np.sign(np.sin(2 * np.pi * 845 * x)), 500, 5200) * .4) * np.exp(-x * 11) * .7)
def cats():
    """Mee-ow on a note: the mouth opens and closes again, and the note is reached a little from below."""
    for m in (60, 64, 67, 71, 75):
        x = t(.95); u = x / x[-1]; f = hz(m) * 2 ** ((-1.6 * np.exp(-x * 26) + .16 * np.sin(2 * np.pi * 5.6 * x) * np.clip((x - .25) * 5, 0, 1) - .5 * np.clip((u - .86) / .14, 0, 1) ** 2) / 12); ph = 2 * np.pi * np.cumsum(f) / R
        mouth = np.sin(np.pi * np.clip(u * 1.12, 0, 1)) ** .8; F = [(420 + 620 * mouth, 150), (1900 - 500 * u + 200 * mouth, 260), (3100 - 300 * u, 420)]; a = np.zeros_like(x)
        for k in range(1, 24):
            g = k * f; amp = sum(w / (1 + ((g - c) / b) ** 2) for (c, b), w in zip(F, (1, .62, .3))) + (.35 if k == 1 else 0); a += np.where(g < 11000, amp / k ** .35, 0) * np.sin(k * ph)
        env = np.clip(x / .05, 0, 1) * np.clip((1 - u) / .28, 0, 1); a = a * env + band(noise(.95), 1500, 6000) * .035 * env; save(f"cats_{m}", even(a, .95, .06))
def box():
    """Thin metal teeth: a clear tone, a high ping, and a little click."""
    for m in (60, 64, 68, 72, 76):
        x = t(1.7); f = hz(m + 12); a = np.sin(2 * np.pi * f * x) * np.exp(-x * 2.9) + .34 * np.sin(2 * np.pi * f * 2.003 * x) * np.exp(-x * 5) + .2 * np.sin(2 * np.pi * f * 5.42 * x) * np.exp(-x * 13) + .1 * band(noise(1.7), 3000, 9000) * np.exp(-x * 160); save(f"box_{m}", even(a, 1.7, .4))
def robot():
    for m in (60, 66, 72, 78):
        x = t(2.2); f = hz(m) * (1 + .004 * np.sin(2 * np.pi * 7 * x)); ph = 2 * np.pi * np.cumsum(f) / R; a = sum(np.sin(k * ph) / k * (k * hz(m) < 9000) for k in range(1, 24, 2)); a *= .8 + .2 * np.sign(np.sin(2 * np.pi * 14 * x)); a = band(a, 90, 5200); save(f"robot_{m}", even(a, 2.2, .2))
def dogs():
    """Woof: the pitch jumps up and falls onto the note, and the mouth snaps open and shut."""
    for m in (60, 64, 67, 71, 75):
        x = t(.42); u = x / x[-1]; f = hz(m) * 2 ** ((4.5 * np.exp(-x * 42) - 2.2 * np.clip((u - .7) / .3, 0, 1) ** 1.5) / 12); ph = 2 * np.pi * np.cumsum(f) / R; mouth = np.sin(np.pi * np.clip(u * 1.25, 0, 1)) ** .6; F = [(330 + 520 * mouth, 170), (900 + 420 * mouth, 240), (2500, 420)]; a = np.zeros_like(x)
        for k in range(1, 26): g = k * f; a += np.where(g < 10000, (sum(w / (1 + ((g - c) / b) ** 2) for (c, b), w in zip(F, (1, .7, .22))) + (.4 if k == 1 else 0)) / k ** .4, 0) * np.sin(k * ph)
        env = np.clip(x / .012, 0, 1) * np.clip((1 - u) / .45, 0, 1); save(f"dogs_{m}", even(a * env + band(noise(.42), 500, 3500) * .1 * env * np.exp(-x * 9), .42, .05))
if __name__ == "__main__":
    OUT.mkdir(exist_ok=True); recordings(Path(sys.argv[1])); drums(); cats(); dogs(); box(); robot()
