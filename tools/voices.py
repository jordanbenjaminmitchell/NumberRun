"""Make every spoken line. Usage: python3 tools/voices.py path/to/en_US-lessac-medium.onnx
Needs piper-tts and lameenc. See CREDITS.md."""
import io, sys, wave
from pathlib import Path
import lameenc
from piper import PiperVoice, SynthesisConfig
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
  almost="Good try!", boss="Uh oh! A silly monster is holding the gate!", bosswin="You made the monster dance!", shop="Star shop! Pick something to wear.",
  poor="Run some more to get more stars!", settings="Settings.", pace_wait="Wait for me.", pace_slow="Turtle speed.", pace_fast="Rabbit speed.",
  s_guess="Guess first.", s_big="Big words.", s_contrast="Easy to see.", s_calm="Calm mode.", s_slowvoice="Slow talking.")
for n in range(101):
    L[f"get_{n}"] = f"Get to {num(n)}!"; L[f"have_{n}"] = f"You have {num(n)}."; L[f"wi_{n}"] = f"What is {num(n)}"
    L[f"now_{n}"] = f"That makes {num(n)}!"; c = "cent" if n == 1 else "cents"
    L[f"cget_{n}"] = f"Get to {num(n)} {c}!"; L[f"cnow_{n}"] = f"That makes {num(n)} {c}!"
for d in (1, 2, 3, 4, 5, 10, 20, 25, 30, 40, 50):
    L[f"pl_{d}"] = f"plus {num(d)}?"; L[f"mi_{d}"] = f"take away {num(d)}?"
for d, w in ((1, "a penny"), (5, "a nickel"), (10, "a dime"), (25, "a quarter")):
    L[f"cpl_{d}"] = f"plus {w}?"; L[f"cmi_{d}"] = f"take away {w}?"
STORY = dict(num_1="Welcome to Sunny Meadow! Bramble is hiding Bunny. Let's run!", num_2="Dive into Coral Bay! Old Crab won't let Octopus go.", num_3="Mmm, Candy Land! Cake Grump has Bear.", num_4="Blast off to Star Moon! Make a ten to get past Longshanks.",
  clock_1="Welcome to Clock Town! Tick Tock locked Owl in the tower. Mind the time!", clock_2="Brr, Snowy Peaks! Shag the yeti has Penguin.", clock_3="Back to Sunny Meadow! Bunny got lost in time.", clock_4="Up to Star Moon! Read the clocks to get past Longshanks.",
  puz_1="Welcome to Balance Peak! Shag jammed the scale. Make both sides equal.", puz_2="Tower Town! Stack blocks to reach Owl.", puz_3="Cannon Moon! Launch the right numbers past Longshanks.", puz_4="Mix it up in Candy Land! Every machine is here.",
  big_1="Candy Land bakes by the ten! Jump by tens to find Bear.", big_2="Coral Bay is full of big numbers. Octopus needs you!", big_3="Snowy Peaks! Skip count up the hill to Penguin.", big_4="It's market day in Clock Town! Use your coins to help Owl.",
  times_1="It's an egg hunt in Sunny Meadow! Put the same number in every basket.", times_2="Welcome to Carrot Farm! Corvin the crow is after Chick. Plant in rows.", times_3="Leap Moon! Help Frog hop the same size every time.", times_4="It's the Times Market! Show Tick Tock what you know.")
for k, s in STORY.items(): L["story_" + k] = s
L |= dict(big="Big numbers!", saved="You saved a friend!", duo="Two players!", race="Ready, set, go!", team="Work together! Add your numbers to make the team number.", both="You did it together!", p1="Blue player wins!", p2="Orange player wins!", hold="Almost! One more try together.")
L |= dict(puzzles="Physics puzzles!", do_balance="Put blocks on the empty side. Make both sides equal!", do_stack="Stack the blocks up to the flag!", do_launch="Load a ball, aim, and launch it into the tank!",
  equal="Both sides are equal!", tower="Your tower is just right!", tank="You filled the tank just right!", balloon="Balloons take weight away!", hint="Try the glowing one.", takeoff="Try taking one off.")
for n in range(1, 100): L[f"w_{n}"] = num(n)
L |= dict(w_hundred="hundred", w_thousand="thousand", w_million="million", w_morethan="More than", mega="Big Number! How high can you go?", which="Which one makes more?",
  m_100="Wow! One hundred!", m_1000="Amazing! One thousand!", m_10000="Ten thousand! Wow!", m_100000="One hundred thousand!", m_million="One million! That is huge!",
  m_10million="Ten million! Unbelievable!", m_100million="One hundred million! Almost there!", m_win="You did it! Nine hundred ninety nine million, nine hundred ninety nine thousand, nine hundred ninety nine! The biggest number!")
AB = [(a, b) for a in range(2, 7) for b in (2, 3, 4, 5, 6, 10)]
for a, b in AB:
    n = a * b; L[f"gr_{a}_{b}"] = f"Make {num(a)} groups of {num(b)}."; L[f"ar_{a}_{b}"] = f"Plant {num(a)} rows of {num(b)}."; L[f"rows_{a}_{b}"] = f"Plant {num(n)} carrots in {num(a)} rows."
    L[f"tm_{a}_{b}"] = f"{num(a)} times {num(b)} makes {num(n)}!".capitalize(); L[f"tq_{a}_{b}"] = f"What is {num(a)} times {num(b)}?"; L[f"any_{n}"] = f"Plant {num(n)} carrots. Use more than one row!"; L[f"hop_{n}"] = f"Hop to {num(n)}! Pick one jump size."
L |= dict(times="Times tables!", howmany="How many altogether?", countagain="Let's count again.", toofar="Oops, too far! Try another jump size.", notyet="Not quite yet. Look at the rows.", onemore="Use more than one row.",
  build="Build your own!", canwin="Ready to play!", needmore="Add more blocks.", daily="Today's journey! Five stops.", dailynext="Next stop!", dailydone="You finished today's journey! Pick a sticker.", dailyall="All done for today. See you tomorrow!", stickers="Your sticker book!")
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
