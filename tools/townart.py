"""Hand-cut buildings for Mitchell Fam Town, into art/t_<name>.png. Usage: python3 tools/townart.py [name ...]
Every building stands on the bottom edge of its picture, eight pixels up."""
import sys
from pathlib import Path
from paper import *
OUT = Path(__file__).resolve().parents[1] / "art"
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d", "2a7f7a"
WOOD, DARK, GLASS, STONE = "a8713f", "7a4e2c", "8fc0c4", "8d867b"
SOFT = (2, 3, 2.5, .3); DEEP = (4, 7, 6, .34)
P = {}
def pic(w, h, name=None):
    def deco(f): P[name or f.__name__] = (w, h, f); return f
    return deco
def dot(s, x, y, r, c, sh=None): s.cut(oval(x, y, r, n=14), c, step=max(5, r * .8), wob=min(.8, r * .08), shadow=sh, edge=.05 if r > 8 else 0)
def star(x, y, r, n=5, k=.48): return [(x + math.cos(-math.pi / 2 + i * math.pi / n) * r * (1 if i % 2 == 0 else k), y + math.sin(-math.pi / 2 + i * math.pi / n) * r * (1 if i % 2 == 0 else k)) for i in range(n * 2)]
def window(s, x, y, w, h, frame=CREAM, glass=GLASS):
    s.cut(box(x - 6, y - 6, w + 12, h + 12), frame, step=60, wob=1, shadow=SOFT); s.cut(box(x, y, w, h), glass, step=60, wob=.8, shadow=None)
    s.cut(box(x + w / 2 - 3, y, 6, h), frame, step=60, wob=.6, shadow=None); s.cut(box(x, y + h / 2 - 3, w, 6), frame, step=60, wob=.6, shadow=None)
def door(s, x, y, w, h, c, knob=YELLOW): s.cut(box(x - 7, y - 7, w + 14, h + 7), CREAM, step=60, wob=1, shadow=SOFT); s.cut(box(x, y, w, h), c, step=60, wob=1, shadow=None); s.cut(box(x + 10, y + 12, w - 20, h * .32), mix(c, "000000", .16), step=40, wob=.8, shadow=None); dot(s, x + w - 13, y + h * .56, 5, knob, SOFT)
def bricks(s, x, y, w, h, c, n=16):
    r = s.rng
    for _ in range(n): bx, by = x + r.uniform(8, w - 44), y + r.uniform(8, h - 20); s.cut(box(bx, by, r.uniform(26, 38), 11), c, step=40, wob=.8, shadow=None, alpha=.75)
def awning(s, x, y, w, h, a, b, n=8):
    k = w / n
    for i in range(n): q = x + i * k; s.cut([(q, y), (q + k + .5, y), (q + k + .5, y + h * .7), *[(q + k / 2 + math.cos(t) * k / 2, y + h * .7 + math.sin(t) * h * .3) for t in np.linspace(0, math.pi, 8)], (q, y + h * .7)], a if i % 2 == 0 else b, step=26, wob=.8, shadow=(1, 5, 5, .32))
def plinth(s, x, w, y=444): s.cut(box(x, y, w, 10), STONE, step=70, wob=1.2, shadow=SOFT)
def grass(s, x0, x1, y=452, c="4e7f4b"):
    r = s.rng; pts = [(x0, y)]; x = x0
    while x < x1: pts += [(x + 6, y - r.uniform(8, 20)), (x + 13, y - 3)]; x += 13
    s.cut(pts + [(x1, y)], c, step=40, wob=.6, shadow=SOFT)

def house(wall, roof, dr, shut):
    def f(s):
        s.cut(box(292, 60, 40, 110), "a85a3c", step=40, wob=1.4, shadow=DEEP); s.cut(box(286, 52, 52, 18), "8d867b", step=40, wob=1, shadow=SOFT)
        s.cut(box(52, 188, 296, 260), wall, step=90, wob=2, shadow=DEEP); s.cut([(52, 190), (200, 74), (348, 190)], wall, step=60, wob=1.6, shadow=None)
        for i in range(6): s.crayon([(60, 226 + i * 38), (342, 228 + i * 38)], 2.5, mix(wall, "000000", .2), .5)
        s.cut([(200, 40), (384, 184), (368, 210), (200, 82), (32, 210), (16, 184)], roof, step=60, wob=2.2, shadow=DEEP)
        s.cut([(200, 40), (384, 184), (379, 192), (200, 54), (21, 192), (16, 184)], mix(roof, "ffffff", .16), step=60, wob=1.4, shadow=None)
        s.cut(oval(200, 150, 27, n=26), CREAM, step=12, wob=1, shadow=SOFT); s.cut(oval(200, 150, 20, n=22), GLASS, step=11, wob=.8, shadow=None); s.cut(box(197, 130, 6, 40), CREAM, step=40, wob=.5, shadow=None)
        for x in (82, 254):
            for k in (-16, 66): s.cut(box(x + k, 244, 16, 74), shut, step=40, wob=1, shadow=SOFT)
            window(s, x + 4, 250, 58, 62); s.cut(box(x - 4, 322, 74, 20), "8a5a3a", step=40, wob=1, shadow=SOFT)
            for k in range(4): dot(s, x + 8 + k * 17, 318, 8, (RED, YELLOW, "e4848e", CREAM)[(k + (x > 200)) % 4], SOFT)
        door(s, 166, 316, 68, 130, dr); s.cut(box(152, 440, 96, 12), STONE, step=50, wob=1, shadow=SOFT); plinth(s, 46, 100, 446); plinth(s, 254, 100, 446); grass(s, 40, 140); grass(s, 262, 360)
    return f
for i, a in enumerate((("efe0bd", RED, BLUE, "57879a"), ("cfe0dc", BLUE, "d9692a", "2f5d8a"), ("f3d7a8", GREEN, PLUM, "7a9a5a"), ("ead3dc", PLUM, TEAL, "b0476a"))): P[f"house{i}"] = (400, 460, house(*a))

@pic(470, 470)
def fire(s):
    s.cut(box(330, 44, 96, 410), "b0402a", step=90, wob=2, shadow=DEEP); s.cut([(318, 56), (378, 4), (438, 56)], "59606e", step=50, wob=1.6, shadow=DEEP); s.cut(box(350, 78, 56, 64), INK, step=40, wob=1, shadow=None); s.cut(box(344, 140, 68, 10), CREAM, step=50, wob=.8, shadow=SOFT)
    window(s, 356, 196, 44, 54); window(s, 356, 300, 44, 54)
    s.cut(box(24, 146, 320, 308), RED, step=100, wob=2.2, shadow=DEEP); bricks(s, 24, 150, 320, 90, "a63a2a", 16); s.cut(box(14, 128, 340, 26), CREAM, step=90, wob=1.4, shadow=DEEP)
    s.cut(box(40, 246, 200, 206), CREAM, step=70, wob=1.4, shadow=SOFT); s.cut(box(50, 256, 180, 196), "3b3a48", step=70, wob=1, shadow=None)
    window(s, 266, 262, 50, 60); door(s, 262, 358, 58, 94, BLUE)
    s.cut(oval(184, 196, 30, n=24), YELLOW, step=13, wob=1, shadow=SOFT); s.cut(curve([(184, 172), (200, 194), (196, 212), (184, 218), (172, 212), (168, 194)], 6), RED, step=9, wob=.8, shadow=None); s.cut(curve([(184, 190), (191, 203), (184, 213), (177, 203)], 6), "f0a23a", step=8, wob=.5, shadow=None)
@pic(196, 210)
def firedoor(s):
    s.cut(box(6, 4, 184, 200), "e8d9b5", step=70, wob=1, shadow=SOFT)
    for i in range(4): s.cut(box(12, 10 + i * 49, 172, 42), CREAM, step=60, wob=.8, shadow=SOFT)
    for k in range(3): s.cut(box(24 + k * 52, 66, 40, 28), GLASS, step=40, wob=.7, shadow=None)
@pic(110, 120)
def bell(s): s.cut(box(48, 4, 14, 18), "8a5a3a", step=20, wob=.8, shadow=SOFT); dot(s, 55, 102, 10, "8a5a3a", SOFT); s.cut(curve([(55, 14), (80, 30), (86, 70), (100, 96), (55, 102), (10, 96), (24, 70), (30, 30)], 8), YELLOW, step=16, wob=1, shadow=DEEP); s.cut(curve([(38, 34), (46, 30), (44, 66), (32, 80)], 6), "f6d68a", step=12, wob=.7, shadow=None)
@pic(480, 470)
def school(s):
    s.cut(box(18, 214, 444, 240), "d98f5f", step=100, wob=2, shadow=DEEP); bricks(s, 18, 214, 444, 236, "c4754a", 26); s.cut([(4, 220), (40, 168), (440, 168), (476, 220)], "59606e", step=80, wob=2, shadow=DEEP)
    s.cut(box(168, 116, 144, 338), "e6a878", step=80, wob=1.8, shadow=DEEP); s.cut(box(196, 40, 88, 78), CREAM, step=60, wob=1.4, shadow=SOFT); s.cut(box(206, 50, 68, 62), "3b3a48", step=40, wob=1, shadow=None); s.cut([(180, 46), (240, 2), (300, 46)], RED, step=50, wob=1.6, shadow=DEEP); s.cut([(156, 122), (324, 122), (312, 104), (168, 104)], "59606e", step=60, wob=1.2, shadow=SOFT)
    for x in (44, 104, 330, 390): window(s, x, 260, 42, 62)
    for x in (44, 104, 330, 390): window(s, x, 360, 42, 56)
    window(s, 214, 176, 52, 58); door(s, 194, 336, 44, 116, GREEN); door(s, 242, 336, 44, 116, GREEN); s.cut(box(178, 270, 124, 38), YELLOW, step=60, wob=1.2, shadow=SOFT); plinth(s, 10, 160); plinth(s, 310, 160)
@pic(450, 440)
def library(s):
    s.cut(box(28, 144, 394, 280), "e8dcc0", step=100, wob=2, shadow=DEEP); s.cut([(10, 150), (225, 22), (440, 150)], "57879a", step=80, wob=2, shadow=DEEP); s.cut([(52, 142), (225, 42), (398, 142)], "e8dcc0", step=70, wob=1.4, shadow=SOFT)
    s.cut([(160, 126), (225, 116), (225, 76), (160, 86)], RED, step=30, wob=1, shadow=SOFT); s.cut([(290, 126), (225, 116), (225, 76), (290, 86)], "d8694f", step=30, wob=1, shadow=SOFT); s.cut([(167, 118), (222, 110), (222, 78), (167, 86)], CREAM, step=30, wob=.8, shadow=None); s.cut([(283, 118), (228, 110), (228, 78), (283, 86)], CREAM, step=30, wob=.8, shadow=None)
    for x in (92, 296): window(s, x, 204, 62, 108)
    for x in (44, 176, 246, 378): s.cut(box(x, 168, 28, 254), CREAM, step=80, wob=1.2, shadow=DEEP); s.cut(box(x - 6, 158, 40, 16), "d3c096", step=40, wob=1, shadow=SOFT); s.cut(box(x - 6, 410, 40, 14), "d3c096", step=40, wob=1, shadow=SOFT)
    door(s, 208, 300, 34, 122, PLUM); s.cut(box(8, 420, 434, 14), STONE, step=80, wob=1.2, shadow=SOFT)
@pic(420, 420)
def ice(s):
    s.cut(box(48, 150, 324, 262), "f2c9cf", step=90, wob=2, shadow=DEEP)
    for i in range(5): s.cut(box(60 + i * 64, 296, 34, 112), "e4a0ac", step=70, wob=1, shadow=None)
    s.cut(box(82, 178, 256, 96), "3b3a48", step=70, wob=1.2, shadow=SOFT); s.cut(box(34, 270, 352, 24), CREAM, step=80, wob=1.4, shadow=DEEP); awning(s, 26, 122, 368, 74, TEAL, CREAM, 8)
    s.cut([(186, 86), (234, 86), (210, 150)], "d99a4a", step=30, wob=1.2, shadow=DEEP); s.cut(oval(210, 74, 34, 30, n=26), "e4848e", step=12, wob=1.2, shadow=SOFT); s.cut(oval(210, 38, 27, 25, n=24), CREAM, step=11, wob=1.2, shadow=SOFT); dot(s, 212, 12, 9, RED, SOFT)
@pic(430, 430)
def shop(s):
    s.cut(box(40, 96, 350, 326), "7a3e5d", step=90, wob=2, shadow=DEEP); s.cut(box(28, 82, 374, 26), CREAM, step=90, wob=1.4, shadow=SOFT); window(s, 74, 128, 56, 54); window(s, 300, 128, 56, 54)
    s.cut(star(215, 142, 48), YELLOW, step=22, wob=1, shadow=DEEP); awning(s, 24, 206, 382, 76, YELLOW, CREAM, 9)
    s.cut(box(66, 290, 176, 108), CREAM, step=60, wob=1.2, shadow=SOFT); s.cut(box(74, 298, 160, 92), GLASS, step=60, wob=1, shadow=None); door(s, 276, 290, 78, 130, TEAL); s.cut(box(34, 412, 362, 12), STONE, step=80, wob=1.2, shadow=SOFT)
@pic(450, 440)
def bakery(s):
    s.cut(box(318, 22, 44, 90), "a85a3c", step=40, wob=1.4, shadow=DEEP); s.cut(box(311, 14, 58, 18), STONE, step=40, wob=1, shadow=SOFT)
    s.cut(box(40, 92, 370, 340), "f3d7a8", step=90, wob=2, shadow=DEEP); s.cut(box(28, 76, 394, 28), "8a5a3a", step=90, wob=1.4, shadow=SOFT); window(s, 74, 126, 54, 50); window(s, 322, 126, 54, 50)
    # A loaf of bread for a sign
    s.cut(curve([(158, 168), (150, 132), (178, 106), (225, 98), (272, 106), (300, 132), (292, 168)], 8), "c98a45", step=16, wob=1.2, shadow=DEEP); [s.cut(ribbon([(x, 120), (x + 16, 146)], 8), "f0d6a0", step=20, wob=.7, shadow=None) for x in (184, 218, 252)]
    awning(s, 24, 200, 402, 78, RED, CREAM, 9)
    s.cut(box(64, 290, 196, 104), CREAM, step=60, wob=1.2, shadow=SOFT); s.cut(box(72, 298, 180, 88), GLASS, step=60, wob=1, shadow=None); s.cut(box(72, 340, 180, 6), WOOD, step=60, wob=.6, shadow=SOFT)
    for x, c in ((94, "d99a4a"), (130, "e4848e"), (166, "d99a4a"), (202, "f0c468"), (234, "e4848e")): s.cut(curve([(x - 14, 340), (x - 11, 324), (x, 317), (x + 11, 324), (x + 14, 340)], 6), c, step=8, wob=.7, shadow=SOFT)
    for x, c in ((98, "8a5a3a"), (146, "c4472d"), (194, "e9b23b"), (232, "8a5a3a")): dot(s, x, 372, 13, c, SOFT); dot(s, x, 372, 4, CREAM)
    door(s, 292, 296, 78, 134, BLUE); s.cut(box(34, 422, 382, 12), STONE, step=80, wob=1.2, shadow=SOFT)
@pic(470, 440)
def post(s):
    s.cut(box(34, 134, 402, 298), "cfd8dc", step=90, wob=2, shadow=DEEP); [s.crayon([(42, y), (428, y + 1)], 2.5, "a9bcc0", .5) for y in range(160, 420, 28)]
    s.cut([(14, 140), (235, 26), (456, 140), (440, 156), (30, 156)], BLUE, step=70, wob=2, shadow=DEEP); s.cut(box(228, 0, 8, 44), "59606e", step=40, wob=.6, shadow=SOFT); s.cut([(236, 2), (282, 12), (236, 24)], RED, step=30, wob=1, shadow=SOFT)
    # A big letter over the door
    s.cut(box(178, 168, 114, 76), CREAM, step=50, wob=1.4, shadow=DEEP); s.crayon([(182, 172), (235, 212), (288, 172)], 5, STONE, .9); dot(s, 235, 214, 11, RED, SOFT)
    window(s, 66, 196, 74, 74); window(s, 330, 196, 74, 74); door(s, 194, 284, 82, 146, RED)
    # The box where letters go in
    s.cut(box(338, 340, 62, 92), BLUE, step=40, wob=1.2, shadow=DEEP); s.cut(curve([(334, 344), (338, 318), (369, 306), (400, 318), (404, 344)], 6), "4a7db0", step=14, wob=1, shadow=SOFT); s.cut(box(348, 350, 42, 9), INK, step=30, wob=.6, shadow=None); s.cut(star(369, 392, 14), CREAM, step=10, wob=.6, shadow=SOFT)
    s.cut(box(66, 352, 74, 80), "8a5a3a", step=50, wob=1.2, shadow=DEEP); s.cut(box(60, 344, 86, 14), WOOD, step=50, wob=1, shadow=SOFT); [s.cut(box(74 + i * 20, 326 - (i % 2) * 7, 26, 22), (CREAM, "f0d6a0", CREAM)[i], step=24, wob=.9, shadow=SOFT) for i in range(3)]
    s.cut(box(26, 424, 418, 12), STONE, step=80, wob=1.2, shadow=SOFT)
@pic(300, 560)
def clock(s):
    s.cut([(62, 208), (238, 208), (252, 552), (48, 552)], "a8a093", step=80, wob=2, shadow=DEEP); r = s.rng
    for i in range(20): s.cut(rbox(r.uniform(66, 196), 226 + i * 15, r.uniform(30, 44), 13, 4), ("b9b1a3", "968e81", "8d867b")[i % 3], step=16, wob=.8, shadow=None)
    s.cut(box(46, 74, 208, 172), "d3c096", step=70, wob=1.8, shadow=DEEP); s.cut([(30, 82), (150, 4), (270, 82)], TEAL, step=60, wob=2, shadow=DEEP); s.cut(box(40, 236, 220, 18), CREAM, step=70, wob=1.2, shadow=SOFT); door(s, 122, 460, 56, 92, RED); window(s, 128, 340, 44, 56); plinth(s, 36, 228, 546)
@pic(560, 150)
def pond(s):
    s.cut(oval(280, 92, 272, 52, n=60), "d9b98a", step=26, wob=2.4, shadow=SOFT); s.cut(oval(280, 88, 250, 43, n=56), "4f8fa6", step=26, wob=2, shadow=None); s.cut(oval(280, 82, 222, 32, n=50), "6aa8ba", step=26, wob=2, shadow=None)
    for x, y, w in ((150, 76, 60), (330, 92, 80), (420, 72, 44), (240, 104, 50)): s.crayon([(x, y), (x + w * .5, y - 4), (x + w, y)], 4, "bfe0ea", .8)
    for x, h in ((30, 66), (44, 88), (60, 58), (506, 82), (522, 60), (492, 54)): s.cut(ribbon([(x, 104), (x + 2, 104 - h)], 6), "3f6b4c", step=30, wob=.8, shadow=SOFT); s.cut(oval(x + 2, 104 - h, 6, 15, n=14), "7a4e2c", step=8, wob=.6, shadow=SOFT)
@pic(560, 400)
def play(s):
    for x in (44, 88): s.cut(box(x, 118, 14, 276), WOOD, step=60, wob=1, shadow=SOFT)
    for i in range(7): s.cut(box(46, 150 + i * 34, 54, 11), "c99a55", step=40, wob=.8, shadow=SOFT)
    s.cut(box(34, 108, 104, 18), YELLOW, step=50, wob=1, shadow=SOFT); s.cut(box(120, 60, 12, 334), WOOD, step=60, wob=1, shadow=SOFT); s.cut([(28, 66), (84, 18), (140, 66)], RED, step=40, wob=1.4, shadow=DEEP); s.cut(box(40, 60, 10, 54), WOOD, step=40, wob=.8, shadow=SOFT)
    c = [(128, 116), (166, 150), (206, 226), (246, 306), (286, 356), (328, 366)]; s.cut(ribbon(c, 30), BLUE, step=30, wob=1.4, shadow=DEEP); s.cut(ribbon([(x, y - 9) for x, y in c], 8), "57879a", step=30, wob=1, shadow=None)
    for a, b in (((356, 392), (392, 72)), ((432, 392), (396, 72)), ((492, 392), (528, 72)), ((560 - 4, 392), (532, 72))): s.cut(ribbon([a, b], 13), GREEN, step=60, wob=1, shadow=SOFT)
    s.cut(box(378, 62, 172, 16), GREEN, step=60, wob=1.2, shadow=DEEP)
@pic(110, 26)
def seat(s): s.cut(rbox(4, 4, 102, 16, 5), RED, step=40, wob=.8, shadow=SOFT)
@pic(480, 330)
def band(s):
    for x in (30, 432): s.cut(box(x, 88, 20, 214), CREAM, step=60, wob=1, shadow=SOFT)
    s.cut([(4, 96), (240, 4), (476, 96), (460, 118), (20, 118)], PLUM, step=70, wob=2, shadow=DEEP); awning(s, 12, 104, 456, 40, YELLOW, CREAM, 12); s.cut(box(6, 284, 468, 40), WOOD, step=80, wob=1.6, shadow=DEEP)
    for i in range(7): s.cut(box(14 + i * 66, 296, 58, 24), DARK, step=50, wob=1, shadow=None)
    s.cut(star(240, 62, 24), YELLOW, step=16, wob=.8, shadow=SOFT)
@pic(420, 420)
def wheel(s):
    for k in range(8): a = k * math.tau / 8; s.cut(ribbon([(210, 210), (210 + math.cos(a) * 186, 210 + math.sin(a) * 186)], 9), CREAM, step=60, wob=.8, shadow=SOFT)
    s.cut(oval(210, 210, 192, n=80), RED, step=26, wob=1.2, shadow=DEEP, holes=[oval(210, 210, 174, n=76)]); s.cut(oval(210, 210, 116, n=60), YELLOW, step=22, wob=1, shadow=SOFT, holes=[oval(210, 210, 104, n=56)]); dot(s, 210, 210, 28, BLUE, DEEP); dot(s, 210, 210, 13, YELLOW, SOFT)
    for k in range(8): a = (k + .5) * math.tau / 8; dot(s, 210 + math.cos(a) * 183, 210 + math.sin(a) * 183, 7, YELLOW, SOFT)
@pic(320, 300)
def wheelbase(s): [s.cut(ribbon([a, (160, 24)], 18), BLUE, step=70, wob=1.2, shadow=DEEP) for a in ((40, 288), (280, 288))]; s.cut(box(84, 188, 152, 14), "57879a", step=60, wob=1, shadow=SOFT); s.cut(box(8, 276, 304, 18), WOOD, step=80, wob=1.4, shadow=DEEP)
@pic(96, 92)
def car(s): s.cut(ribbon([(48, 2), (48, 30)], 6), "59606e", step=30, wob=.5, shadow=None); s.cut(curve([(10, 34), (86, 34), (80, 70), (48, 84), (16, 70)], 6), TEAL, step=16, wob=1, shadow=DEEP); s.cut(box(8, 32, 80, 11), YELLOW, step=40, wob=.8, shadow=SOFT)
@pic(200, 380)
def rocket(s):
    for f in (-1, 1): s.cut([(100 + f * 40, 220), (100 + f * 88, 300), (100 + f * 84, 356), (100 + f * 40, 316)], RED, step=40, wob=1.6, shadow=DEEP)
    s.cut(box(74, 318, 52, 28), "59606e", step=40, wob=1, shadow=SOFT); s.cut(curve([(100, 6), (146, 90), (152, 220), (136, 330), (64, 330), (48, 220), (54, 90)], 10), CREAM, step=30, wob=1.6, shadow=DEEP); s.cut(curve([(100, 6), (134, 62), (139, 88), (61, 88), (66, 62)], 6), RED, step=22, wob=1.2, shadow=None)
    s.cut(oval(100, 150, 32, n=26), "59606e", step=13, wob=1, shadow=SOFT); s.cut(oval(100, 150, 23, n=22), GLASS, step=11, wob=.8, shadow=None); s.cut(box(52, 236, 97, 18), BLUE, step=50, wob=1, shadow=None); s.cut(star(100, 286, 21), YELLOW, step=14, wob=.7, shadow=SOFT)
@pic(360, 420)
def pad(s):
    s.cut(box(22, 34, 26, 366), "8d867b", step=80, wob=1.2, shadow=DEEP); s.cut(box(74, 34, 14, 366), "8d867b", step=80, wob=1, shadow=SOFT)
    for i in range(9): s.cut(ribbon([(35, 54 + i * 40), (82, 84 + i * 40)], 9), YELLOW if i % 2 else ORANGE, step=50, wob=.8, shadow=SOFT)
    for y in (96, 240): s.cut(box(80, y, 72, 14), "59606e", step=40, wob=1, shadow=SOFT)
    s.cut(box(6, 392, 348, 24), "59606e", step=90, wob=1.4, shadow=DEEP); [s.cut([(110 + i * 40, 394), (130 + i * 40, 394), (120 + i * 40, 414), (100 + i * 40, 414)], YELLOW, step=30, wob=.6, shadow=None) for i in range(6)]
@pic(440, 500)
def crane(s):
    s.cut(box(28, 60, 30, 420), YELLOW, step=90, wob=1.2, shadow=DEEP); [s.cut(ribbon([(32, 84 + i * 44), (54, 116 + i * 44)], 7), "b98230", step=40, wob=.7, shadow=None) for i in range(9)]
    s.cut(box(8, 44, 412, 22), YELLOW, step=90, wob=1.4, shadow=DEEP); s.cut(box(14, 66, 62, 50), RED, step=40, wob=1.2, shadow=DEEP); s.cut(box(26, 74, 38, 26), GLASS, step=30, wob=.8, shadow=None); s.cut(box(6, 474, 428, 20), WOOD, step=90, wob=1.4, shadow=DEEP)
@pic(150, 190)
def sign(s): s.cut(box(66, 70, 18, 116), DARK, step=60, wob=1.2, shadow=SOFT); s.cut([(6, 12), (142, 6), (146, 92), (10, 98)], "c99a55", step=60, wob=2, shadow=DEEP); s.cut([(14, 20), (134, 14), (138, 84), (18, 90)], CREAM, step=60, wob=1.4, shadow=None)
@pic(90, 260)
def lamp(s): s.cut(box(39, 70, 12, 186), "3b3a48", step=70, wob=.8, shadow=SOFT); s.cut(box(28, 246, 34, 10), "3b3a48", step=30, wob=.8, shadow=SOFT); s.cut([(24, 26), (66, 26), (58, 76), (32, 76)], "f6d68a", step=30, wob=1, shadow=SOFT); s.cut([(16, 28), (45, 4), (74, 28)], "3b3a48", step=30, wob=1, shadow=SOFT)
@pic(210, 110)
def bench(s): [s.cut(box(x, 40, 12, 66), "3b3a48", step=40, wob=.8, shadow=SOFT) for x in (28, 170)]; [s.cut(box(10, y, 190, 15), WOOD, step=70, wob=1, shadow=SOFT) for y in (8, 28)]; s.cut(box(4, 58, 202, 17), "c99a55", step=70, wob=1, shadow=DEEP)
@pic(130, 110)
def plot(s): s.cut(curve([(10, 100), (26, 74), (65, 62), (104, 74), (120, 100)], 6), "8a5a3a", step=16, wob=1.6, shadow=SOFT)
# ---- inside a house
@pic(210, 330)
def fridge(s): s.cut(rbox(8, 8, 194, 312, 16), "dfe9ea", step=60, wob=1.6, shadow=DEEP); s.cut(box(12, 112, 186, 7), "a9bcc0", step=60, wob=.8, shadow=None); [s.cut(rbox(164, y, 14, h, 5), "59606e", step=30, wob=.6, shadow=SOFT) for y, h in ((52, 46), (140, 80))]; s.cut(star(60, 62, 20), YELLOW, step=14, wob=.7, shadow=SOFT); s.cut(oval(96, 186, 17, n=18), RED, step=9, wob=.7, shadow=SOFT); s.cut(box(40, 224, 58, 44), CREAM, step=40, wob=1, shadow=SOFT); s.crayon([(50, 252), (62, 236), (74, 250), (88, 234)], 4, BLUE, .9)
@pic(330, 330)
def fridge_open(s):
    s.cut(rbox(8, 8, 194, 312, 16), "dfe9ea", step=60, wob=1.6, shadow=DEEP); s.cut(box(24, 24, 162, 280), "f8f4e6", step=60, wob=1, shadow=None)
    for y in (96, 168, 240): s.cut(box(24, y, 162, 8), "a9bcc0", step=60, wob=.7, shadow=SOFT)
    s.cut(box(38, 46, 30, 50), CREAM, step=30, wob=.8, shadow=SOFT); s.cut(box(38, 62, 30, 16), BLUE, step=30, wob=.6, shadow=None); dot(s, 104, 80, 16, RED, SOFT); dot(s, 142, 80, 16, GREEN, SOFT); s.cut([(44, 166), (106, 166), (98, 132)], YELLOW, step=30, wob=1, shadow=SOFT); s.cut(rbox(120, 138, 52, 30, 7), ORANGE, step=24, wob=.8, shadow=SOFT); [dot(s, 56 + i * 26, 228, 12, PLUM, SOFT) for i in range(4)]; s.cut(box(40, 262, 128, 40), "c9d8da", step=50, wob=1, shadow=SOFT)
    s.cut([(200, 10), (318, 34), (318, 302), (200, 320)], "c9d8da", step=60, wob=1.6, shadow=DEEP); [s.cut([(210, y), (306, y + 4), (306, y + 20), (210, y + 18)], "a9bcc0", step=50, wob=.8, shadow=SOFT) for y in (112, 208)]
@pic(330, 330)
def tv(s): s.cut(box(30, 236, 270, 84), "8a5a3a", step=70, wob=1.6, shadow=DEEP); [s.cut(box(40 + i * 128, 250, 120, 56), WOOD, step=50, wob=1, shadow=None) for i in range(2)]; [dot(s, x, 278, 6, YELLOW, SOFT) for x in (146, 184)]; s.crayon([(120, 34), (165, 62)], 7, "59606e", 1, 0); s.crayon([(214, 26), (165, 62)], 7, "59606e", 1, 0); s.cut(rbox(28, 52, 274, 186, 18), "3b3a48", step=60, wob=1.4, shadow=DEEP); s.cut(rbox(44, 68, 206, 154, 14), "233f60", step=50, wob=1, shadow=None); [dot(s, 276, y, 9, c, SOFT) for y, c in ((100, RED), (136, YELLOW), (172, GREEN))]
@pic(250, 180)
def toybox(s): s.cut(box(14, 56, 222, 116), RED, step=60, wob=1.6, shadow=DEEP); s.cut(box(4, 40, 242, 26), YELLOW, step=60, wob=1.2, shadow=SOFT); s.cut(star(125, 118, 34), YELLOW, step=20, wob=.9, shadow=SOFT); [dot(s, x, 118, 13, c, SOFT) for x, c in ((52, BLUE), (198, GREEN))]
@pic(330, 210)
def tub(s): [s.cut(oval(x, 190, 16, 13, n=16), YELLOW, step=9, wob=.7, shadow=SOFT) for x in (76, 254)]; s.cut(curve([(20, 70), (310, 70), (296, 150), (250, 186), (80, 186), (34, 150)], 8), "8fc0c4", step=24, wob=1.6, shadow=DEEP); s.cut(rbox(6, 54, 318, 28, 12), CREAM, step=50, wob=1.2, shadow=SOFT); s.crayon([(288, 56), (288, 18), (258, 18), (258, 32)], 11, "8b9096", 1, 0)
@pic(560, 90)
def rug(s): s.cut(oval(280, 45, 272, 40, n=60), TEAL, step=22, wob=1.8, shadow=SOFT); s.cut(oval(280, 45, 226, 31, n=54), CREAM, step=20, wob=1.4, shadow=None); s.cut(oval(280, 45, 176, 22, n=46), "d8694f", step=18, wob=1.2, shadow=None)
@pic(260, 250)
def pane(s): s.cut(box(10, 10, 240, 214), CREAM, step=70, wob=1.6, shadow=DEEP, holes=[box(28, 28, 98, 80), box(134, 28, 98, 80), box(28, 116, 98, 90), box(134, 116, 98, 90)]); s.cut(box(2, 214, 256, 22), WOOD, step=70, wob=1.2, shadow=SOFT)
@pic(420, 220)
def bigbed(s):
    s.cut(box(6, 20, 26, 194), DARK, step=60, wob=1.2, shadow=DEEP); s.cut(box(388, 72, 24, 142), DARK, step=60, wob=1.2, shadow=DEEP); s.cut(box(24, 148, 370, 40), WOOD, step=70, wob=1.2, shadow=SOFT); s.cut(rbox(28, 104, 364, 52, 14), CREAM, step=60, wob=1.4, shadow=SOFT)
    s.cut(rbox(40, 78, 92, 42, 16), "dfe9ea", step=30, wob=1.2, shadow=DEEP); s.cut([(140, 98), (394, 98), (398, 170), (136, 172)], BLUE, step=60, wob=2, shadow=DEEP); [s.cut(star(178 + i * 58, 134 + (i % 2) * 8, 15), YELLOW, step=10, wob=.6, shadow=SOFT) for i in range(4)]
if __name__ == "__main__":
    for n, (w, h, f) in P.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]: continue
        s = Sheet(w, h, seed_of("t_" + n)); f(s); s.img().save(OUT / f"t_{n}.png")
