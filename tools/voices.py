"""Make every spoken line. Usage: python3 tools/voices.py path/to/en_US-lessac-medium.onnx
Needs piper-tts and lameenc. See CREDITS.md."""
import io, sys, wave
from pathlib import Path
import lameenc
from piper import PiperVoice, SynthesisConfig
out = Path(__file__).resolve().parents[1] / "voice"
W = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty".split()
def num(n): return W[n] if n <= 20 else {2:"twenty",3:"thirty",4:"forty",5:"fifty"}[n//10] + ("" if n % 10 == 0 else " " + W[n % 10])
def clock(v):
    h, m = (v // 60) % 12 or 12, v % 60
    return W[h] + (" o'clock" if m == 0 else " oh " + W[m] if m < 10 else " " + num(m))
L = {}
for n in range(21):
    L[f"get_{n}"] = f"Get to {num(n)}!"; L[f"have_{n}"] = f"You have {num(n)}."
    for d in range(1, 11):
        if n + d <= 20: L[f"ask_{n}_p{d}"] = f"What is {num(n)} plus {num(d)}?"; L[f"eq_{n}_p{d}"] = f"{num(n)} plus {num(d)} makes {num(n+d)}!".capitalize()
        if n - d >= 0: L[f"ask_{n}_m{d}"] = f"What is {num(n)} take away {num(d)}?"; L[f"eq_{n}_m{d}"] = f"{num(n)} take away {num(d)} makes {num(n-d)}!".capitalize()
for v in range(0, 720, 5):
    L[f"tget_{v}"] = f"Get to {clock(v)}!"; L[f"tis_{v}"] = f"It's {clock(v)}."
for d in (5, 10, 15, 20, 30, 60):
    w = "one hour" if d == 60 else num(d) + " minutes"
    L[f"t_p{d}"] = f"Plus {w}."; L[f"t_m{d}"] = f"Go back {w}."
L |= dict(how="Run into a number to grab it. Tap to jump over it!", numbers="Number run!", clocks="Clock run!", paint="Paint your number!",
  again="Keep running!", toobig="That's too many!", toosmall="You don't have enough to take away!", tfar="That's too far!",
  win0="You did it!", win1="Hooray! You got it!", win2="Amazing running!", win3="Great math!")
L |= dict(asktime="What time will it be?", gate="Get to the time on the gate!", choose="Grab it, or jump over it?", yes0="Yes!", yes1="That's right!", yes2="You got it!",
  almost="Good try!", boss="Uh oh! A silly monster is holding the gate!", bosswin="You made the monster dance!", shop="Star shop! Pick something to wear.",
  poor="Run some more to get more stars!", settings="Settings.", pace_wait="Wait for me.", pace_slow="Turtle speed.", pace_fast="Rabbit speed.",
  s_guess="Guess first.", s_big="Big words.", s_contrast="Easy to see.", s_calm="Calm mode.", s_slowvoice="Slow talking.")
if __name__ == "__main__":
    v = PiperVoice.load(sys.argv[1]); cfg = SynthesisConfig(length_scale=1.08)
    for k, s in L.items():
        if "--missing" in sys.argv and (out / f"{k}.mp3").exists(): continue
        b = io.BytesIO()
        with wave.open(b, "wb") as w: v.synthesize_wav(s, w, syn_config=cfg)
        b.seek(0); r = wave.open(b); e = lameenc.Encoder()
        e.set_bit_rate(48); e.set_in_sample_rate(r.getframerate()); e.set_channels(1); e.set_quality(2); e.silence()
        (out / f"{k}.mp3").write_bytes(e.encode(r.readframes(r.getnframes())) + e.flush())
    print(len(L), "lines")
