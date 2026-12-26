"""Hand-cut pictures for My Garden, into art/g_<name>.png. Usage: python3 tools/gardenart.py [name ...]"""
import sys
from pathlib import Path
from paper import *
OUT = Path(__file__).resolve().parents[1] / "art"
GREEN, LEAF, DARK, YELLOW, BLUE, CREAM, CLAY, RIM = "4e7f4b", "6f9f55", "3a6340", "e9b23b", "2f5d8a", "fbf3e0", "c4633a", "d98350"
SOFT = (2, 3, 2.5, .3); DEEP = (4, 7, 6, .34)
def blade(s, x, y, l, w, turn, c, vein=DARK):
    s.cut(move(curve([(0, 0), (-w, -l * .45), (0, -l), (w, -l * .45)], 8), x, y, 1, turn), c, step=16, wob=1.1, shadow=SOFT)
    s.crayon(move([(0, -l * .1), (0, -l * .82)], x, y, 1, turn), 3, vein, .8, .2)
def pot(s, body, rim, spots=None):
    s.cut([(22, 40), (138, 40), (122, 146), (38, 146)], body, step=40, wob=1.6, shadow=DEEP)
    s.cut([(10, 14), (150, 14), (146, 48), (14, 48)], rim, step=46, wob=1.4, shadow=SOFT)
    if spots:
        for x, y in ((56, 82), (80, 112), (104, 82)): s.cut([(x, y - 13), (x + 11, y), (x, y + 13), (x - 11, y)], spots, step=14, wob=.6, shadow=None)
P = {}
def pic(w, h):
    def deco(f): P[f.__name__] = (w, h, f); return f
    return deco
@pic(160, 160)
def pot1(s): pot(s, CLAY, RIM)
@pic(160, 160)
def pot2(s): pot(s, YELLOW, "f3cf6b", CREAM)
@pic(170, 70)
def soil(s): s.cut(curve([(8, 60), (40, 26), (84, 14), (130, 26), (162, 60)]), "6b4427", step=18, wob=1.8, shadow=SOFT); [s.cut(oval(x, y, 5, 4, n=9), "8a5a3a", step=6, wob=.4, shadow=None) for x, y in ((50, 40), (86, 30), (116, 42), (74, 50))]
@pic(160, 170)
def sprout(s):
    s.cut(ribbon([(80, 166), (77, 120), (82, 84)], 11, 8), GREEN, step=20, wob=.8, shadow=SOFT)
    blade(s, 81, 92, 66, 20, math.radians(-58), LEAF); blade(s, 81, 90, 60, 19, math.radians(54), GREEN)
@pic(180, 250)
def bud(s):
    s.cut(ribbon([(90, 246), (86, 170), (92, 92)], 13, 9), GREEN, step=24, wob=.9, shadow=SOFT)
    blade(s, 88, 206, 82, 22, math.radians(-62), GREEN); blade(s, 89, 176, 78, 21, math.radians(60), LEAF)
    s.cut(curve([(92, 10), (122, 52), (112, 92), (72, 92), (62, 52)], 9), "d9587a", step=16, wob=1.1, shadow=DEEP)
    s.cut(curve([(92, 26), (106, 60), (92, 90), (78, 60)], 8), "ea86a0", step=14, wob=.8, shadow=SOFT)
    s.cut([(58, 66), (74, 84), (92, 70), (110, 84), (126, 66), (116, 104), (92, 114), (68, 104)], GREEN, step=18, wob=1, shadow=SOFT)
@pic(300, 230)
def can(s):
    s.cut(ribbon([(190, 70), (262, 66), (270, 150), (196, 172)], 17), "23486c", step=26, wob=1.2, shadow=SOFT)
    s.cut(ribbon([(104, 150), (60, 104), (30, 58)], 34, 20), BLUE, step=26, wob=1.2, shadow=SOFT)
    s.cut(move(rbox(-36, -13, 72, 26, 8), 28, 52, 1, math.radians(-38)), YELLOW, step=22, wob=1, shadow=SOFT)
    s.cut([(92, 76), (208, 76), (218, 214), (84, 214)], BLUE, step=44, wob=1.8, shadow=DEEP)
    s.cut(oval(150, 76, 60, 15), "1d3a57", step=16, wob=.8, shadow=None)
    s.cut(ribbon([(96, 78), (150, 14), (206, 78)], 14), "23486c", step=22, wob=1, shadow=SOFT)
    s.cut([(150 + math.cos(-math.pi / 2 + i * math.pi / 5) * (30 if i % 2 == 0 else 14), 148 + math.sin(-math.pi / 2 + i * math.pi / 5) * (30 if i % 2 == 0 else 14)) for i in range(10)], YELLOW, step=20, wob=.8, shadow=SOFT)
@pic(90, 120)
def drop(s):
    s.cut(curve([(45, 6), (76, 62), (68, 100), (45, 112), (22, 100), (14, 62)], 8), CREAM, step=18, wob=.8, shadow=SOFT)
    s.cut(curve([(45, 20), (68, 64), (61, 95), (45, 103), (29, 95), (22, 64)], 8), "4a8fc4", step=16, wob=.8, shadow=None)
    s.cut(curve([(36, 62), (42, 74), (38, 88), (31, 76)], 6), "a9d4ec", step=8, wob=.4, shadow=None)
if __name__ == "__main__":
    for n in sys.argv[1:] or P:
        w, h, f = P[n]; s = Sheet(w, h, seed_of("g_" + n)); f(s); s.img().save(OUT / f"g_{n}.png")
