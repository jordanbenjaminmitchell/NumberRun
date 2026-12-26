"""Hand-cut pictures for the K-2 activities, into art/k_<name>.png. Usage: python3 tools/k2art.py [name ...]"""
import sys
from pathlib import Path
from paper import *
OUT = Path(__file__).resolve().parents[1] / "art"
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d", "2a7f7a"
SOFT = (2, 3, 2.5, .3); DEEP = (4, 7, 6, .34)
def dot(l, x, y, r, c, sh=None): l.cut(oval(x, y, r, n=14), c, step=max(5, r * .8), wob=min(.8, r * .08), shadow=sh, edge=.05 if r > 8 else 0)
def eye(l, x, y, r=13, look=(.18, .08), white=CREAM): l.cut(oval(x, y, r, r * 1.12, n=20), white, step=r * .8, wob=.5, shadow=(1, 2, 1.5, .3)); l.cut(oval(x + look[0] * r, y + look[1] * r, r * .48, r * .58, n=12), INK, step=r * .5, wob=.3, shadow=None, edge=0); dot(l, x + look[0] * r - r * .16, y + look[1] * r - r * .2, r * .15, CREAM)
P = {}
def pic(w, h):
    def deco(f): P[f.__name__] = (w, h, f); return f
    return deco
# The crocodile faces right. The jaws turn around the left end of their pictures: (40, 118) on top, (40, 32) below.
@pic(560, 330)
def croc_body(s):
    s.cut(curve([(20, 250), (70, 214), (150, 226), (190, 250), (150, 286), (60, 282)]), "3f6b4c", step=26, wob=2)
    s.cut(curve([(110, 300), (120, 210), (200, 140), (330, 116), (440, 130), (500, 180), (500, 262), (430, 310), (250, 322)]), "5d8a50", step=30, wob=2.4, shadow=DEEP)
    s.cut(curve([(200, 312), (260, 262), (400, 246), (490, 226), (496, 262), (430, 306), (280, 320)]), "e6d9a0", step=26, wob=1.6, shadow=None)
    for i in range(6): x = 160 + i * 50; y = 186 - math.sin((i + .6) / 6.4 * math.pi) * 74; s.cut([(x - 24, y + 12), (x, y - 30), (x + 26, y + 6)], "3f6b4c", step=30, wob=1.2, shadow=SOFT)
    for x, y, r in ((210, 214, 13), (262, 182, 16), (326, 206, 12), (380, 172, 14), (300, 160, 9), (430, 200, 10)): s.cut(oval(x, y, r, r * .8, n=14), "4e7f4b", step=9, shadow=None)
    for x in (226, 408): s.cut(curve([(x - 26, 268), (x - 20, 312), (x - 34, 326), (x + 44, 326), (x + 36, 304), (x + 26, 262)], 6), "4e7f4b", step=16, wob=1.2, shadow=SOFT); [s.cut([(x - 22 + k * 22, 318), (x - 12 + k * 22, 318), (x - 17 + k * 22, 330)], CREAM, step=20, wob=.4, shadow=None) for k in range(3)]
@pic(420, 210)
def croc_top(s):
    for i in range(7): x = 118 + i * 42; s.cut([(x - 15, 122), (x + 15, 122), (x + 2, 160)], CREAM, step=30, wob=.7, shadow=SOFT)
    s.cut(curve([(16, 118), (30, 66), (90, 46), (170, 66), (290, 74), (380, 62), (408, 92), (398, 128), (280, 134), (120, 136), (40, 144)]), "5d8a50", step=26, wob=1.8, shadow=DEEP)
    s.cut(curve([(40, 76), (52, 28), (96, 14), (134, 34), (138, 70), (90, 84)]), "5d8a50", step=18, wob=1.4, shadow=SOFT); eye(s, 98, 48, 25, (.22, .1)); s.cut(curve([(64, 34), (96, 10), (132, 30), (124, 40), (96, 28), (72, 44)], 6), "3f6b4c", step=14, wob=1, shadow=SOFT)
    dot(s, 372, 78, 8, "2f5a3c"); dot(s, 350, 74, 6, "2f5a3c"); [s.cut(oval(x, y, r, r * .8, n=12), "4e7f4b", step=8, shadow=None) for x, y, r in ((190, 96, 11), (240, 104, 9), (290, 96, 12), (156, 108, 7))]
@pic(420, 150)
def croc_low(s):
    s.cut(curve([(30, 30), (120, 26), (300, 24), (360, 30), (340, 52), (200, 60), (60, 60)]), "b0476a", step=24, wob=1.2, shadow=None)
    for i in range(6): x = 142 + i * 42; s.cut([(x - 14, 46), (x + 14, 46), (x, 10)], CREAM, step=30, wob=.7, shadow=SOFT)
    s.cut(curve([(16, 26), (40, 44), (200, 50), (330, 42), (386, 34), (396, 60), (350, 88), (200, 104), (70, 92), (20, 62)]), "4e7f4b", step=26, wob=1.8, shadow=DEEP); s.cut(curve([(60, 74), (200, 80), (350, 66), (300, 90), (190, 100), (80, 90)]), "e6d9a0", step=26, wob=1.2, shadow=None)
@pic(340, 640)
def curtain(s):
    s.cut([(6, 0), (300, 0), (280, 200), (250, 430), (262, 628), (8, 634)], "a63a2a", step=70, wob=3, shadow=(8, 6, 9, .4))
    for i in range(6): x = 14 + i * 46; s.cut([(x, 0), (x + 24, 0), (x + 18 - i * 3, 300), (x + 20 - i * 4, 630), (x - 2 - i * 4, 630), (x + 2 - i * 3, 300)], "c4472d" if i % 2 == 0 else "8f2f22", step=90, wob=2, shadow=None)
    s.cut(ribbon([(0, 420), (120, 452), (268, 424)], 26), YELLOW, step=30, wob=1.4, shadow=SOFT); [s.cut(curve([(x, 446), (x + 12, 480), (x, 494), (x - 12, 480)], 5), YELLOW, step=8, wob=.6, shadow=SOFT) for x in (110, 130)]
@pic(1024, 150)
def valance(s):
    for i in range(8): x = i * 128; s.cut([(x - 4, 0), (x + 132, 0), (x + 130, 70), *[(x + 64 + math.cos(a) * 68, 66 + math.sin(a) * 66) for a in np.linspace(0, math.pi, 12)], (x - 2, 70)], "c4472d" if i % 2 == 0 else "a63a2a", step=30, wob=1.4, shadow=(1, 5, 5, .34)); s.crayon([(x + 64 + math.cos(a) * 58, 62 + math.sin(a) * 56) for a in np.linspace(.1, math.pi - .1, 20)], 6, YELLOW, 1, .1)
    s.cut([(0, 0), (1024, 0), (1024, 26), (0, 26)], YELLOW, step=120, wob=1.2, shadow=SOFT)
@pic(1000, 420)
def ship(s):
    s.cut([(650, 60), (724, 60), (716, 210), (658, 210)], RED, step=40, wob=1.6, shadow=DEEP); s.cut(box(652, 84, 70, 24), CREAM, step=40, wob=1, shadow=None)
    s.cut(rbox(600, 170, 270, 110, 12), CREAM, step=50, wob=1.6, shadow=DEEP); [(dot(s, x, 222, 24, BLUE, SOFT), dot(s, x, 222, 16, "bfe0ea")) for x in (654, 734, 814)]
    s.cut([(20, 262), (980, 250), (930, 344), (880, 412), (120, 412), (60, 344)], BLUE, step=80, wob=2.4, shadow=DEEP); s.cut([(20, 262), (980, 250), (970, 280), (30, 290)], "233f60", step=90, wob=1.6, shadow=None); s.cut([(64, 352), (926, 346), (884, 410), (118, 410)], RED, step=80, wob=1.8, shadow=None)
    s.crayon([(46, 318), (946, 308)], 6, CREAM, .9, .2)
@pic(150, 150)
def crate(s):
    s.cut(box(8, 8, 134, 134), "a8703f", step=60, wob=1.6, shadow=DEEP)
    for i in range(4): s.cut(box(14, 14 + i * 32, 122, 26), ("c98a45", "b97a3a")[i % 2], step=60, wob=1, shadow=None)
    s.cut(ribbon([(20, 130), (130, 20)], 18), "8a5a3a", step=50, wob=1, shadow=SOFT); [s.cut(box(x, 8, 16, 134), "8a5a3a", step=60, wob=1, shadow=SOFT) for x in (8, 126)]; [dot(s, x, y, 4, "e8d9b5") for x in (16, 134) for y in (20, 130)]
@pic(110, 90)
def tenbox(s):
    s.cut([(6, 26), (104, 26), (98, 84), (12, 84)], "2f6f8f", step=50, wob=1.2, shadow=DEEP); s.cut([(4, 20), (106, 20), (106, 36), (4, 36)], "57879a", step=50, wob=1, shadow=SOFT); s.cut(box(38, 50, 34, 14), CREAM, step=30, wob=.8, shadow=None)
    [s.cut(move(curve([(0, 0), (12, -8), (24, 0), (12, 8)], 5), 14 + i * 20, 16, 1), "8fc0c4", step=8, wob=.5, shadow=SOFT) for i in range(4)]
@pic(48, 48)
def one(s): s.cut(box(3, 3, 41, 41), "2a7f7a", step=40, wob=.8, shadow=(2, 3, 2, .34)); s.cut(box(8, 8, 30, 30), "57a69a", step=30, wob=.6, shadow=None)
@pic(48, 418)
def ten(s):
    s.cut(box(3, 3, 41, 411), "c9601f", step=90, wob=1, shadow=(2, 4, 3, .34)); [s.cut(box(8, 8 + i * 41, 30, 33), ORANGE, step=30, wob=.6, shadow=None) for i in range(10)]
@pic(418, 418)
def hun(s):
    s.cut(box(3, 3, 411, 411), "4a4e8a", step=120, wob=1.4, shadow=(3, 6, 4, .36)); [s.cut(box(8 + j * 41, 8 + i * 41, 33, 33), ("7276b0", "686ca6")[(i + j) % 2], step=30, wob=.6, shadow=None) for i in range(10) for j in range(10)]
@pic(300, 150)
def carton(s):
    s.cut(rbox(4, 30, 292, 112, 16), "8d78a8", step=40, wob=1.6, shadow=DEEP); [s.cut(oval(34 + i * 58, 58 + j * 50, 24, 20, n=20), "5f4f7a", step=12, wob=.8, shadow=None) for i in range(5) for j in range(2)]
@pic(300, 130)
def lid(s): s.cut(rbox(4, 8, 292, 114, 18), "a08cbc", step=40, wob=1.6, shadow=DEEP); [s.cut(oval(34 + i * 58, 40 + j * 46, 22, 17, n=20), "b6a5cc", step=12, wob=.8, shadow=SOFT) for i in range(5) for j in range(2)]
@pic(260, 220)
def bin(s): s.cut([(10, 40), (250, 40), (226, 212), (34, 212)], "e8d9b5", step=60, wob=1.8, shadow=DEEP); [s.cut([(34 + i * 52, 62), (54 + i * 52, 62), (54 + i * 47, 194), (38 + i * 47, 194)], "d3c096", step=60, wob=1, shadow=None) for i in range(4)]; s.cut(rbox(2, 22, 256, 34, 10), "f5ead0", step=50, wob=1.2, shadow=SOFT)
@pic(230, 80)
def lily(s): s.cut([*[(115 + math.cos(a) * 108, 40 + math.sin(a) * 32) for a in np.linspace(.35, math.tau - .05, 40)], (112, 40)], "5d8a50", step=22, wob=1.6, shadow=DEEP); [s.crayon([(112, 40), (115 + math.cos(a) * 84, 40 + math.sin(a) * 24)], 3, "3f6b4c", .7) for a in (1.2, 2.2, 3.2, 4.2, 5.2)]
@pic(230, 130)
def stone(s): s.cut(curve([(10, 90), (24, 40), (80, 14), (160, 16), (212, 46), (222, 94), (180, 122), (60, 124)]), "8d867b", step=24, wob=2, shadow=DEEP); s.cut(curve([(30, 58), (84, 24), (158, 24), (204, 54), (150, 74), (70, 76)]), "b9b0a0", step=22, wob=1.6, shadow=None)
@pic(340, 120)
def plate(s): s.cut(oval(170, 58, 162, 50, n=50), "8fc0c4", step=26, wob=1.6, shadow=DEEP); s.cut(oval(170, 52, 146, 41, n=46), CREAM, step=24, wob=1.4, shadow=SOFT); s.cut(oval(170, 54, 104, 27, n=40), "efe4c8", step=20, wob=1, shadow=None)
@pic(420, 230)
def nest(s):
    r = s.rng
    for i in range(70): a = r.uniform(.05, math.pi - .05); x, y = 210 + math.cos(a) * r.uniform(120, 190), 80 + math.sin(a) * r.uniform(60, 130); s.cut(move(box(-54, -5, 108, 10), x * .82 + 38, y, 1, r.uniform(-.5, .5)), r.choice(["b98147", "a8703f", "d3a45f", "8a5a3a"]), step=40, wob=1.2, shadow=(1, 2, 2, .3))
    s.cut(oval(210, 78, 170, 34, n=44), "6b4430", step=22, wob=1.6, shadow=None)
@pic(420, 190)
def straw(s):
    r = s.rng
    for i in range(60): x = r.uniform(30, 390); y = 100 + r.uniform(-4, 60) - (1 - ((x - 210) / 200) ** 2) * -14; s.cut(move(box(-50, -5, 100, 10), x * .8 + 42, y, 1, r.uniform(-.45, .45)), r.choice(["e6bb62", "d9a441", "f0cf7a", "c98f30"]), step=40, wob=1.2, shadow=(1, 2, 2, .28))
@pic(300, 200)
def table(s): [s.cut(box(x, 40, 22, 154), "8a5a3a", step=50, wob=1, shadow=SOFT) for x in (30, 248)]; s.cut(rbox(4, 20, 292, 34, 8), "b98147", step=60, wob=1.6, shadow=DEEP); s.crayon([(20, 34), (280, 38)], 3, "8a5a3a", .6)
@pic(200, 240)
def barrel(s): s.cut(curve([(34, 14), (166, 14), (190, 120), (166, 228), (34, 228), (10, 120)], 8), "a8703f", step=28, wob=1.6, shadow=DEEP); [s.cut(curve([(100 + k * 30 - 3, 16), (100 + k * 38, 120), (100 + k * 30 - 3, 226), (100 + k * 30 + 3, 226), (100 + k * 38 + 6, 120), (100 + k * 30 + 3, 16)], 6), "8a5a3a", step=26, wob=.8, shadow=None) for k in (-1.6, -.6, .5, 1.5)]; [s.cut([(12 + d, y), (188 - d, y), (188 - d, y + 20), (12 + d, y + 20)], "59606e", step=40, wob=1, shadow=SOFT) for y, d in ((52, 8), (170, 8))]
@pic(240, 200)
def bush(s): [s.cut(oval(x, y, r, n=26), c, step=16, wob=2, shadow=DEEP) for x, y, r, c in ((62, 128, 56, "3f6b4c"), (178, 126, 58, "3f6b4c"), (120, 92, 70, "5d8a50"), (92, 150, 44, "5d8a50"), (160, 152, 42, "4e7f4b"))]; [dot(s, x, y, 7, RED, SOFT) for x, y in ((88, 92), (140, 70), (164, 120), (70, 140), (124, 138))]
@pic(300, 260)
def counter(s): s.cut(box(14, 40, 272, 214), "8a5a3a", step=70, wob=1.6, shadow=DEEP); [s.cut(box(24 + i * 66, 66, 56, 178), "a8703f", step=60, wob=1, shadow=None) for i in range(4)]; s.cut(rbox(0, 16, 300, 38, 8), "d3a45f", step=60, wob=1.4, shadow=SOFT)
@pic(120, 130)
def pot(s): s.cut([(18, 34), (102, 34), (90, 124), (30, 124)], "c9705a", step=40, wob=1.2, shadow=DEEP); s.cut(rbox(8, 12, 104, 30, 6), "d98a5f", step=40, wob=1, shadow=SOFT)
@pic(140, 200)
def hook(s): s.cut(ribbon([(70, 0), (70, 96)], 9), "59606e", step=40, wob=.8, shadow=SOFT); s.cut(rbox(40, 84, 60, 30, 8), YELLOW, step=30, wob=1, shadow=SOFT); s.crayon([(70, 112), (70, 140), (92, 160), (80, 184), (52, 182), (44, 162)], 13, "59606e", 1, 0)
@pic(220, 220)
def snowball(s): s.cut(oval(110, 110, 96, n=40), "f6f3ea", step=22, wob=2, shadow=DEEP); s.cut(curve([(40, 130), (90, 170), (160, 160), (196, 110), (186, 160), (130, 200), (70, 188)]), "d5e2e0", step=20, wob=1.4, shadow=None)
@pic(520, 260)
def bridge(s):
    s.cut(curve([(6, 246), (60, 150), (150, 92), (260, 74), (370, 92), (460, 150), (514, 246), (430, 250), (392, 196), (330, 160), (260, 150), (190, 160), (128, 196), (90, 250)]), "8d867b", step=26, wob=2, shadow=DEEP)
    for k in range(13): a = math.pi * (k + .5) / 13; x, y = 260 - math.cos(a) * 218, 246 - math.sin(a) * 134; s.cut(oval(x, y, 19, 13, n=10), ("a8a093", "7a7368", "b9b1a3")[k % 3], step=9, wob=1.2, shadow=SOFT)
    s.cut(curve([(4, 160), (120, 72), (260, 44), (400, 72), (516, 160), (508, 176), (396, 94), (260, 68), (124, 94), (12, 176)]), "a8713f", step=26, wob=1.6, shadow=DEEP)
    for x, y in ((40, 122), (130, 58), (260, 34), (390, 58), (480, 122)): s.cut(box(x - 8, y - 32, 16, 52), "7a4e2c", step=40, wob=1, shadow=SOFT)
    s.cut(ribbon([(40, 96), (130, 34), (260, 10), (390, 34), (480, 96)], 10), "b98147", step=30, wob=1.2, shadow=SOFT)
@pic(300, 220)
def redhat(s):
    s.cut(oval(150, 172, 142, 34, n=26), "a63a2a", step=20, wob=1.6, shadow=DEEP)
    s.cut(curve([(68, 172), (72, 70), (106, 26), (150, 40), (196, 24), (230, 70), (234, 172), (150, 192)]), "c4472d", step=22, wob=1.8, shadow=DEEP)
    s.cut(curve([(66, 132), (150, 152), (236, 132), (236, 164), (150, 184), (66, 164)]), YELLOW, step=22, wob=1.2, shadow=SOFT); s.cut(curve([(110, 60), (122, 46), (132, 60), (118, 104), (104, 100)]), "d8694f", step=14, wob=.8, shadow=None)
# Coins at their real sizes next to each other (a quarter is 100 across), and paper money with plain numbers.
def coin(s, c, r, base, rim, light, art, reeds):
    if reeds: [s.cut(oval(c + math.cos(k * math.tau / 36) * (r - 3), c + math.sin(k * math.tau / 36) * (r - 3), 7, n=6), rim, step=6, wob=.2, shadow=None) for k in range(36)]
    s.cut(oval(c, c, r, n=44), rim, step=18, wob=.8, shadow=DEEP); s.cut(oval(c, c, r * .87, n=40), base, step=16, wob=.8, shadow=None); art(s, c, r * .87, light, rim)
def a_shield(s, c, r, light, dark): s.cut(curve([(c - r * .5, c - r * .55), (c, c - r * .42), (c + r * .5, c - r * .55), (c + r * .46, c + r * .2), (c, c + r * .68), (c - r * .46, c + r * .2)], 5), light, step=14, wob=.8, shadow=SOFT); [s.cut(box(c + x * r - r * .05, c - r * .1, r * .1, r * .5), dark, step=20, wob=.4, shadow=None) for x in (-.26, 0, .26)]
def a_house(s, c, r, light, dark):
    s.cut(box(c - r * .66, c + r * .0, r * 1.32, r * .44), light, step=20, wob=.8, shadow=SOFT); s.cut([(c - r * .36, c + r * .02), (c, c - r * .28), (c + r * .36, c + r * .02)], light, step=16, wob=.8, shadow=SOFT); s.cut(curve([(c - r * .24, c - r * .2), (c - r * .2, c - r * .5), (c, c - r * .62), (c + r * .2, c - r * .5), (c + r * .24, c - r * .2)], 5), light, step=10, wob=.6, shadow=SOFT)
    for x in (-.5, -.2, .2, .5): s.cut(box(c + x * r - r * .05, c + r * .1, r * .1, r * .34), dark, step=20, wob=.4, shadow=None)
def a_torch(s, c, r, light, dark): s.cut([(c - r * .13, c - r * .1), (c + r * .13, c - r * .1), (c + r * .07, c + r * .66), (c - r * .07, c + r * .66)], light, step=16, wob=.6, shadow=SOFT); s.cut(curve([(c, c - r * .72), (c + r * .24, c - r * .32), (c + r * .12, c - r * .1), (c - r * .12, c - r * .1), (c - r * .22, c - r * .34)], 5), light, step=10, wob=.6, shadow=SOFT); [s.cut(move(oval(0, 0, r * .1, r * .24, n=12), c + k * r * .4, c + r * .2, k * .5), light, step=8, wob=.4, shadow=SOFT) for k in (-1, 1)]
def a_bird(s, c, r, light, dark): [s.cut(curve([(c + k * r * .08, c - r * .2), (c + k * r * .5, c - r * .5), (c + k * r * .72, c - r * .2), (c + k * r * .6, c + r * .24), (c + k * r * .36, c + r * .1), (c + k * r * .12, c + r * .24)], 5), light, step=12, wob=.8, shadow=SOFT) for k in (-1, 1)]; s.cut(oval(c, c + r * .1, r * .18, r * .42, n=20), light, step=10, wob=.6, shadow=SOFT); dot(s, c, c - r * .42, r * .16, light)
@pic(200, 200)
def quarter(s): coin(s, 100, 92, "b9bcc0", "8b9096", "d9dbdd", a_bird, True)
@pic(176, 176)
def nickel(s): coin(s, 88, 80, "b4b3ab", "87867d", "d6d5cd", a_house, False)
@pic(160, 160)
def penny(s): coin(s, 80, 72, "b9683a", "8a4a26", "d98f5f", a_shield, False)
@pic(152, 152)
def dime(s): coin(s, 76, 68, "bcc3cb", "8a939d", "dde2e7", a_torch, True)
def bill(s, c, dark, light):
    s.cut(box(6, 6, 308, 134), c, step=60, wob=1.6, shadow=DEEP); s.cut(box(18, 17, 284, 112), light, step=60, wob=1.2, shadow=None); s.cut(box(25, 24, 270, 98), c, step=60, wob=1, shadow=None); s.cut(oval(160, 73, 54, 44, n=34), light, step=16, wob=1, shadow=SOFT); [s.cut(oval(x, y, 17, n=18), light, step=9, wob=.6, shadow=None) for x, y in ((48, 44), (272, 44), (48, 102), (272, 102))]
@pic(320, 148)
def bill1(s): bill(s, "8fae86", INK, "e3ecd8")
@pic(320, 148)
def bill5(s): bill(s, "a79bbd", INK, "ebe5f2")
@pic(320, 148)
def bill10(s): bill(s, "d6ab74", INK, "f7e8cf")
@pic(320, 148)
def bill20(s): bill(s, "7fb0a6", INK, "dff0ea")
@pic(420, 300)
def register(s):
    s.cut(box(20, 190, 380, 100), "7a4e2c", step=60, wob=1.6, shadow=DEEP); s.cut(box(34, 206, 352, 60), "a8713f", step=60, wob=1.2, shadow=SOFT); dot(s, 210, 236, 13, YELLOW, SOFT)
    s.cut([(60, 190), (96, 96), (324, 96), (360, 190)], TEAL, step=40, wob=1.6, shadow=DEEP); s.cut(box(110, 20, 200, 82), "3b3a48", step=50, wob=1.4, shadow=DEEP); s.cut(box(122, 32, 176, 58), "dff0ea", step=50, wob=1, shadow=None)
    for y in range(3):
        for x in range(5): s.cut(rbox(118 + x * 39 - y * 4 + (x - 2) * y * 4, 112 + y * 25, 26, 17, 4), (CREAM, YELLOW, RED)[(x + y) % 3], step=12, wob=.6, shadow=SOFT)
if __name__ == "__main__":
    for n in sys.argv[1:] or P: w, h, f = P[n]; s = Sheet(w, h, seed_of(n)); f(s); s.img().save(OUT / f"k_{n}.png")
    print(len(P))
