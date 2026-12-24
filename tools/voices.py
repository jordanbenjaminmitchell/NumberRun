"""Make every spoken line. Usage: python3 tools/voices.py folder/with/kokoro-v1.0.onnx/and/voices-v1.0.bin [--missing] [name ...]
Needs Python 3.12 with kokoro-onnx, misaki[en] and lameenc. See CREDITS.md."""
import sys
from pathlib import Path
out = Path(__file__).resolve().parents[1] / "voice"
W = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty".split()
def num(n):
    if n == 100: return "one hundred"
    return W[n] if n <= 20 else {2:"twenty",3:"thirty",4:"forty",5:"fifty",6:"sixty",7:"seventy",8:"eighty",9:"ninety"}[n//10] + ("" if n % 10 == 0 else " " + W[n % 10])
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
L |= dict(how="Run into a number to grab it. Tap to jump over it!", numbers="Number journey!", clocks="Clock journey!", paint="Paint your number!",
  again="Keep running!", toobig="That's too many!", toosmall="You don't have enough to take away!", tfar="That's too far!",
  win0="You did it!", win1="Hooray! You got it!", win2="Amazing running!", win3="Great math!")
L |= dict(asktime="What time will it be?", gate="Get to the time on the gate!", choose="Grab it, or jump over it?", yes0="Yes!", yes1="That's right!", yes2="You got it!",
  almost="Good try!", boss="Uh oh! A silly monster is holding the gate!", bosswin="Bonk! You got past the monster!", shop="Star shop! Pick something to wear.",
  poor="Run some more to get more stars!", settings="Settings.", pace_wait="Wait for me.", pace_slow="Turtle speed.", pace_fast="Rabbit speed.",
  s_guess="Guess first.", s_big="Big words.", s_contrast="Easy to see.", s_calm="Calm mode.", s_slowvoice="Slow talking.")
for n in range(101):
    L[f"get_{n}"] = f"Get to {num(n)}!"; L[f"have_{n}"] = f"You have {num(n)}."; L[f"wi_{n}"] = f"What is {num(n)},"
    L[f"now_{n}"] = f"That makes {num(n)}!"; c = "cent" if n == 1 else "cents"
    L[f"cget_{n}"] = f"Get to {num(n)} {c}!"; L[f"cnow_{n}"] = f"That makes {num(n)} {c}!"
for d in (1, 2, 3, 4, 5, 10, 20, 25, 30, 40, 50):
    L[f"pl_{d}"] = f"plus {num(d)}?"; L[f"mi_{d}"] = f"take away {num(d)}?"
for d, w in ((1, "a penny"), (5, "a nickel"), (10, "a dime"), (25, "a quarter")):
    L[f"cpl_{d}"] = f"plus {w}?"; L[f"cmi_{d}"] = f"take away {w}?"
STORY = dict(num_1="Welcome to Sunny Meadow! Bramble is hiding Bunny. Let's run!", num_2="Dive into Coral Bay! Old Crab won't let Octopus go.", num_3="Yum, Candy Land! Cake Grump has Bear.", num_4="Blast off to Star Moon! Make a ten to get past Longshanks.",
  clock_1="Welcome to Clock Town! Tick Tock locked Owl in the tower. Mind the time!", clock_2="Brr, Snowy Peaks! Shag the yeti has Penguin.", clock_3="Back to Sunny Meadow! Bunny got lost in time.", clock_4="Up to Star Moon! Read the clocks to get past Longshanks.",
  puz_1="Welcome to Balance Peak! Shag jammed the scale. Make both sides equal.", puz_2="Tower Town! Stack blocks to reach Owl.", puz_3="Cannon Moon! Launch the right numbers past Longshanks.", puz_4="Mix it up in Candy Land! Every machine is here.",
  big_1="Candy Land bakes by the ten! Jump by tens to find Bear.", big_2="Coral Bay is full of big numbers. Octopus needs you!", big_3="Snowy Peaks! Skip count up the hill to Penguin.", big_4="It's market day in Clock Town! Use your coins to help Owl.",
  times_1="It's an egg hunt in Sunny Meadow! Put the same number in every basket.", times_2="Welcome to Carrot Farm! Corvin the crow is after Chick. Plant in rows.", times_3="Leap Moon! Help Frog hop the same size every time.", times_4="It's the Times Market! Show Tick Tock what you know.")
for k, s in STORY.items(): L["story_" + k] = s
L |= dict(big="Big numbers!", saved="You saved a friend!", duo="Two players!", race="Ready, set, go!", team="Work together! Add your numbers to make the team number.", both="You did it together!", p1="Blue player wins!", p2="Orange player wins!", hold="Almost! One more try together.")
L |= dict(puzzles="Physics puzzles!", do_balance="Put blocks on the empty side. Make both sides equal!", do_stack="Stack the blocks up to the flag!", do_launch="Load a ball, aim, and launch it into the tank!",
  equal="Both sides are equal!", tower="Your tower is just right!", tank="You filled the tank just right!", balloon="Balloons take weight away!", hint="Try the glowing one.", takeoff="Try taking one off.")
for n in range(1, 100): L[f"w_{n}"] = num(n) + ","
L |= dict(w_hundred="hundred,", w_thousand="thousand,", w_million="million,", w_morethan="More than", mega="Big Number! How high can you go?", which="Which one makes more?",
  m_100="Wow! One hundred!", m_1000="Amazing! One thousand!", m_10000="Ten thousand! Wow!", m_100000="One hundred thousand!", m_million="One million! That is huge!",
  m_10million="Ten million! Unbelievable!", m_100million="One hundred million! Almost there!", m_win="You did it! Nine hundred ninety nine million, nine hundred ninety nine thousand, nine hundred ninety nine! The biggest number!")
AB = [(a, b) for a in range(2, 7) for b in (2, 3, 4, 5, 6, 10)]
for a, b in AB:
    n = a * b; L[f"gr_{a}_{b}"] = f"Make {num(a)} groups of {num(b)}."; L[f"ar_{a}_{b}"] = f"Plant {num(a)} rows of {num(b)}."; L[f"rows_{a}_{b}"] = f"Plant {num(n)} carrots in {num(a)} rows."
    L[f"tm_{a}_{b}"] = f"{num(a)} times {num(b)} makes {num(n)}!".capitalize(); L[f"tq_{a}_{b}"] = f"What is {num(a)} times {num(b)}?"; L[f"any_{n}"] = f"Plant {num(n)} carrots. Use more than one row!"; L[f"hop_{n}"] = f"Hop to {num(n)}! Pick one jump size."
L |= dict(times="Times tables!", howmany="How many altogether?", countagain="Let's count again.", toofar="Oops, too far! Try another jump size.", notyet="Not quite yet. Look at the rows.", onemore="Use more than one row.",
  build="Build your own!", canwin="Ready to play!", needmore="Add more blocks.", daily="Today's journey! Five stops.", dailynext="Next stop!", dailydone="You finished today's journey! Pick a sticker.", dailyall="All done for today. See you tomorrow!", stickers="Your sticker book!")
L |= dict(addup="Add it up! Grab the blocks, and make the biggest number you can!", add_go="Keep going! Make it even bigger!", add_made="Look! You made,", add_best="That is your biggest number ever!")
# Whole phrases, so a long number sounds like one number: "nine hundred" "eighty seven million" "six hundred" "fifty four thousand" "twenty one"
for n in range(1, 100): L[f"wm_{n}"] = num(n) + " million,"; L[f"wk_{n}"] = num(n) + " thousand,"; L[f"we_{n}"] = num(n) + "."
for n in range(1, 10): L[f"wh_{n}"] = W[n] + " hundred,"; L[f"whe_{n}"] = W[n] + " hundred."
L |= dict(wke="thousand.", wme="million.", s_full="Read the whole number.")
for d in (6, 7, 8, 9, 11, 12): L[f"pl_{d}"] = f"plus {num(d)}?"
L |= dict(bonk0="Bonk! Right on the head!", bonk1="Boing! Look at those dizzy eyes!", bonk2="Oopsie! Seeing stars!", bonk3="Bonk! Now he is all wobbly!", tickle0="Hee hee! That tickles!", tickle1="Ha ha ha! Stop that!")
def load(folder):
    import types; sys.modules.setdefault("spacy_curated_transformers", types.ModuleType("spacy_curated_transformers"))
    import onnxruntime as ort
    from kokoro_onnx import Kokoro
    from misaki import en, espeak
    o = ort.SessionOptions(); o.intra_op_num_threads = 1
    return en.G2P(trf=False, british=False, fallback=espeak.EspeakFallback(british=False)), Kokoro.from_session(ort.InferenceSession(str(Path(folder) / "kokoro-v1.0.onnx"), o, providers=["CPUExecutionProvider"]), str(Path(folder) / "voices-v1.0.bin"))
def make(g, v, k, speed=None):
    import numpy as np, lameenc
    s = L[k]; ph = g(s)[0].replace("wˌʌt ɪz", "wˌʌt ˈɪz")
    # Very short lines need a little more time to be clear
    a, sr = v.create(ph, voice="af_heart", speed=speed or {"we_2": .96, "we_6": 1.06, "we_60": .96, "we_80": .96}.get(k) or (.88 if len(s.split()) < 3 else .94), is_phonemes=True)
    loud = np.flatnonzero(np.abs(a) > .012); a = a[max(0, loud[0] - int(sr * .03)):loud[-1] + int(sr * (.05 if s[-1] == "," else .12))]
    # Same loudness for every line, with soft ends
    e = np.sort(np.abs(a))[int(len(a) * .6):]; a = a * min(.11 / np.sqrt((e ** 2).mean()) * 1.35, .93 / np.abs(a).max()); f = int(sr * .012); a[:f] *= np.linspace(0, 1, f); a[-f * 2:] *= np.linspace(1, 0, f * 2)
    m = lameenc.Encoder(); m.set_bit_rate(56); m.set_in_sample_rate(sr); m.set_channels(1); m.set_quality(2); m.silence()
    (out / f"{k}.mp3").write_bytes(bytes(m.encode((a * 32000).astype("<i2").tobytes()) + m.flush()))
if __name__ == "__main__":
    only = [x for x in sys.argv[2:] if not x.startswith("--")]; g, v = load(sys.argv[1])
    for k in L:
        if not (only and k not in only or "--missing" in sys.argv and (out / f"{k}.mp3").exists()): make(g, v, k)
    print(len(L), "lines")
