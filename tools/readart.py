"""Hand-cut pictures for the reading world, into art/. Usage: python3 tools/readart.py [name ...]"""
import sys
from pathlib import Path
from paper import *
OUT = Path(__file__).resolve().parents[1] / "art"
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d", "2a7f7a"
SOFT = (2, 3, 2.5, .3); DEEP = (4, 7, 6, .34); P = {}
def pic(w, h, name=None):
    def deco(f): P[name or f.__name__] = (w, h, f); return f
    return deco
def dot(s, x, y, r, c, sh=None): s.cut(oval(x, y, r, n=16), c, step=max(5, r * .8), wob=min(.8, r * .08), shadow=sh, edge=.05 if r > 8 else 0)
def wheel(s, x, y, r):
    s.cut(oval(x, y, r, n=30), "3b3a48", step=16, wob=1, shadow=SOFT); s.cut(oval(x, y, r * .68, n=24), YELLOW, step=14, wob=.8, shadow=None)
    for i in range(3): a = i * math.pi / 3 + .3; s.crayon([(x - math.cos(a) * r * .62, y - math.sin(a) * r * .62), (x + math.cos(a) * r * .62, y + math.sin(a) * r * .62)], 5, "3b3a48", 1, 0)
    dot(s, x, y, r * .22, "3b3a48")
@pic(420, 368)
def r_engine(s):
    s.cut(box(24, 250, 372, 34), "3b3a48", step=60, wob=1.2, shadow=SOFT)
    s.cut(box(40, 84, 128, 172), RED, step=60, wob=1.6, shadow=DEEP); s.cut(box(64, 112, 80, 72), "bfe3ea", step=50, wob=1, shadow=SOFT); s.cut(box(22, 62, 166, 30), YELLOW, step=60, wob=1.4, shadow=DEEP)
    s.cut(rbox(160, 134, 208, 120, 26), RED, step=50, wob=1.6, shadow=DEEP)
    for x in (206, 262, 318): s.cut(box(x, 134, 12, 120), YELLOW, step=50, wob=.8, shadow=None)
    s.cut([(296, 136), (340, 136), (334, 72), (302, 72)], "3b3a48", step=40, wob=1, shadow=SOFT); s.cut(box(288, 54, 60, 24), YELLOW, step=40, wob=1, shadow=SOFT)
    s.cut(oval(232, 132, 24, 26, n=20), YELLOW, step=16, wob=1, shadow=SOFT)
    s.cut(oval(366, 190, 26, 30, n=22), "f6e27a", step=16, wob=1, shadow=SOFT)
    s.cut([(352, 252), (404, 300), (330, 300)], BLUE, step=40, wob=1.2, shadow=SOFT)
    for x, r in ((86, 46), (204, 38), (296, 38)): wheel(s, x, 356 - r - 6, r)
def car(c, d):
    def f(s):
        s.cut(box(12, 60, 316, 88), c, step=60, wob=1.8, shadow=DEEP); s.cut(box(4, 48, 332, 24), d, step=60, wob=1.4, shadow=SOFT)
        for x in (60, 130, 200, 270): s.crayon([(x, 80), (x, 140)], 4, mix(c, "000000", .3), .6)
        for x in (78, 262): wheel(s, x, 156, 32)
    return f
for i, (c, d) in enumerate(((BLUE, YELLOW), (GREEN, ORANGE), (ORANGE, TEAL))): P[f"r_car{i}"] = (340, 200, car(c, d))
@pic(360, 440)
def r_jar(s):
    s.cut(curve([(60, 110), (300, 110), (328, 180), (328, 360), (300, 420), (60, 420), (32, 360), (32, 180)], 6), "a9cdd6", step=40, wob=1.4, shadow=None, alpha=.42)
    s.crayon([(64, 190), (60, 270), (66, 350)], 12, "ffffff", .7, 0); s.cut(box(66, 86, 228, 30), "c9d8dc", step=50, wob=1, shadow=None, alpha=.8)
    s.cut(rbox(52, 40, 256, 52, 8), "a8713f", step=50, wob=1.6, shadow=DEEP)
    for x in (110, 180, 250): dot(s, x, 62, 7, INK)
def monster(mouth, eyes):
    def f(s):
        FUR, DARK = "6d5a9c", "50417a"
        for q in (-1, 1):
            s.cut(curve([(240 + q * 70, 440), (240 + q * 140, 440), (240 + q * 134, 474), (240 + q * 62, 474)], 6), YELLOW, step=18, wob=1.4, shadow=SOFT)
            s.cut(curve([(240 + q * 160, 210), (240 + q * 216, 250), (240 + q * 226, 320), (240 + q * 196, 338), (240 + q * 180, 290), (240 + q * 150, 270)], 6), DARK, step=18, wob=1.6, shadow=DEEP)
            s.cut([(240 + q * 90, 104), (240 + q * 138, 22), (240 + q * 146, 122)], YELLOW, step=24, wob=1.4, shadow=SOFT)
        r = s.rng; pts = []
        for i in range(64):
            a = math.tau * i / 64; k = 1.0 if i % 2 else 1.055; pts.append((240 + math.cos(a) * 184 * k, 268 + math.sin(a) * (200 if math.sin(a) > 0 else 196) * k))
        s.cut(pts, FUR, step=40, wob=1.6, shadow=DEEP)
        for _ in range(40): a, d = r.uniform(0, 6.28), math.sqrt(r.random()) * 165; x, y = 240 + math.cos(a) * d, 270 + math.sin(a) * d; s.crayon([(x, y), (x + r.uniform(-4, 4), y + 14)], 4, DARK, .5)
        s.cut(oval(240, 372, 104, 76, n=36), "a898d0", step=24, wob=1.8, shadow=None)
        for x, y, z in ((150, 160, 44), (330, 160, 44), (240, 118, 54)):
            s.cut(oval(x, y, z, z * 1.04, n=30), CREAM, step=18, wob=1, shadow=SOFT)
            if eyes == "shut": s.crayon([(x - z * .55 + z * 1.1 * i / 10, y + (6 if i % 2 else -2)) for i in range(11)], 8, INK, 1, 0)
            else: s.cut(oval(x - 5, y + 9, z * .46, z * .52, n=22), INK, step=10, wob=.5, shadow=None, edge=0); dot(s, x + 3, y - 1, z * .14, CREAM)
        if mouth == "open":
            s.cut(oval(240, 300, 112, 78, n=44), "3a1c2c", step=24, wob=1.4, shadow=None); s.cut(oval(240, 344, 72, 32, n=30), "d86a72", step=18, wob=1, shadow=None)
            for x in (160, 200, 240, 280, 320): t = 300 - 78 * math.sqrt(max(0, 1 - ((x - 240) / 112) ** 2)); s.cut([(x - 17, t + 1), (x + 17, t + 1), (x, t + 34)], CREAM, step=16, wob=.6, shadow=SOFT)
        elif mouth == "yuck":
            s.crayon([(150 + 18 * i, 296 + (12 if i % 2 else -12)) for i in range(11)], 13, "3a1c2c", 1, 0); s.cut(curve([(222, 300), (290, 300), (286, 356), (256, 372), (226, 356)], 6), "d86a72", step=16, wob=1, shadow=SOFT)
        else:
            s.crayon([(140 + 20 * i, 276 + 44 * math.sin(math.pi * i / 10)) for i in range(11)], 13, "3a1c2c", 1, 0)
            for i in (3, 7): x = 140 + 20 * i; y = 280 + 44 * math.sin(math.pi * i / 10); s.cut([(x - 13, y - 4), (x + 13, y - 4), (x, y + 24)], CREAM, step=14, wob=.6, shadow=SOFT)
    return f
P["r_monster"] = (480, 486, monster("smile", "")); P["r_monster_open"] = (480, 486, monster("open", "")); P["r_monster_yuck"] = (480, 486, monster("yuck", "shut"))
@pic(256, 256)
def e_igloo(s):
    s.cut(oval(128, 226, 118, 16, n=30), "dcecee", step=24, wob=1, shadow=SOFT)
    s.cut([(128 + math.cos(a) * 104, 222 + math.sin(a) * 156) for a in np.linspace(math.pi, math.tau, 26)], "eef6f7", step=26, wob=1.4, shadow=DEEP)
    for k, h in enumerate((44, 86, 124)):
        w = 104 * math.sqrt(1 - (h / 156) ** 2); s.crayon([(128 - w, 222 - h), (128 + w, 222 - h)], 5, "8fb3bd", 1, 0); n = 4 - k
        for i in range(n): x = 128 - w + (i + (.6 if k % 2 else .35)) * 2 * w / n; s.crayon([(x, 222 - h), (x, 222 - h + 40)], 5, "8fb3bd", 1, 0)
    s.cut([(76, 224), *[(128 + math.cos(a) * 52, 172 + math.sin(a) * 52) for a in np.linspace(math.pi, math.tau, 16)], (180, 224)], "cfe0e4", step=22, wob=1.2, shadow=SOFT)
    s.cut([(94, 224), *[(128 + math.cos(a) * 34, 182 + math.sin(a) * 38) for a in np.linspace(math.pi, math.tau, 14)], (162, 224)], "35506b", step=20, wob=1, shadow=None)
if __name__ == "__main__":
    for n in sys.argv[1:] or P: w, h, f = P[n]; s = Sheet(w, h, sum(map(ord, n)) % 97); f(s); s.img().save(OUT / f"{n}.png")
