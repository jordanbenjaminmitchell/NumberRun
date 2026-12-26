"""The workbench for tools/pictures.py: every small picture in the app is cut and glued here, on a sheet of 256 by 256.
A picture is a function that gets a Bench. Names go to art/e_<name>.png, numbers to siren/art/<number>.png."""
import math, zlib
from contextlib import contextmanager
import numpy as np
from scipy import ndimage
from paper import Sheet, oval, rbox, box, curve, ribbon
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d", "2a7f7a"
PINK, SKY, BROWN, DARK, TAN, GREY, PALE, SLATE, WOOD, WHITE, LEAF, STEEL, NIGHT = "e4848e", "8fc0c4", "8a5a3a", "5f3f2c", "d8b382", "8d867b", "c9bfae", "57879a", "a8713f", "f4efe2", "6f9a55", "a9b4ba", "35405f"
SKIN = ["f0c49a", "8a5a3c", "d9a06c", "b97a4e", "f3d0ae", "6b4430"]
PICS = {}
def pic(*names):
    def deco(f):
        for n in names: PICS[n] = f
        return f
    return deco
N = 256
class Bench:
    def __init__(p, seed): p.s = Sheet(N, N, seed); p.T = lambda q: q; p.k = 1.0
    @contextmanager
    def at(p, x=0, y=0, turn=0.0, k=1.0, flip=1):
        """Everything inside is moved, turned (in turns of a clock hand, degrees), scaled or flipped."""
        old, ok = p.T, p.k; c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        p.T = lambda q: old([(x + k * (a * flip * c - b * s), y + k * (a * flip * s + b * c)) for a, b in q]); p.k = ok * k
        yield p
        p.T, p.k = old, ok
    def cut(p, pts, c, sh=1, holes=(), size=None, turn=False, alpha=1.0, brush=.6, clip=None):
        q = p.T(pts); a = np.array(q); size = size or max(np.ptp(a[:, 0]), np.ptp(a[:, 1])); step = max(4.0, min(24, size * .16)); z = min(1.5, max(.25, size * .012))
        p.s.cut(q, c, step=step, wob=z, shadow=[None, (2, 3, 2.5, .28), (3, 5, 4, .32)][sh], edge=.10 if size > 14 else .04, holes=[p.T(h) for h in holes], turn=turn, alpha=alpha, brush=brush, clip=clip)
    def o(p, x, y, rx, ry=None, c=CREAM, sh=1, **k): p.cut(oval(x, y, rx, ry or rx, n=max(12, int(18 + rx * p.k * .4))), c, sh, **k)
    def b(p, x, y, w, h, c, r=0, sh=1, **k): p.cut(rbox(x, y, w, h, r) if r else box(x, y, w, h), c, sh, **k)
    def f(p, pts, c, sh=1, **k): p.cut(pts, c, sh, **k)
    def cv(p, pts, c, sh=1, n=7, **k): p.cut(curve(pts, n), c, sh, **k)
    def l(p, pts, w, c, w1=None, sh=1, bend=True):
        """A strip of paper along a line."""
        if bend and len(pts) > 2: pts = soft(pts)
        p.cut(ribbon(pts, w, w1), c, sh, size=max(20, w * 3))
    def kr(p, pts, w, c=INK, alpha=1.0, dry=0.0, bend=True):
        if bend and len(pts) > 2: pts = soft(pts)
        p.s.crayon(p.T(pts), max(1.2, w * p.k), c, alpha, dry)
    def d(p, x, y, r, c=INK): p.cut(oval(x, y, r, n=14), c, 0)
    def arc(p, x, y, rx, ry, a, b, n=12): return [(x + math.cos(math.radians(a + (b - a) * i / n)) * rx, y + math.sin(math.radians(a + (b - a) * i / n)) * ry) for i in range(n + 1)]
    # ---------------------------------------------------------------- faces
    def eyes(p, x, y, gap=22, r=6.5, shut=False, look=0):
        for q in (-1, 1):
            if shut: p.kr(p.arc(x + q * gap, y - 2, r * 1.5, r * 1.1, 10, 170), 4)
            else: p.o(x + q * gap, y, r, r * 1.15, INK, 0); p.d(x + q * gap - r * .3 + look, y - r * .4, max(1.4, r * .3), CREAM)
    def cheeks(p, x, y, gap=36, r=9, c=PINK): [p.o(x + q * gap, y, r, r * .72, c, 0, alpha=.75) for q in (-1, 1)]
    def smile(p, x, y, w=14, h=8, t=4, c=INK): p.kr(p.arc(x, y, w, h, 12, 168), t, c)
    def nose(p, x, y, w=11, h=8, c=INK): p.cv([(x - w, y - h * .5), (x, y - h * .8), (x + w, y - h * .5), (x, y + h)], c, 0)
    def face(p, x, y, gap=22, r=6.5, cheeks=True, mouth=True, shut=False, drop=16):
        if cheeks: p.cheeks(x, y + drop * .95, gap + 13, r * 1.35)
        p.eyes(x, y, gap, r, shut)
        if mouth: p.smile(x, y + drop)
    # ---------------------------------------------------------------- small helpers
    def star(p, x, y, r, c=YELLOW, n=5, inner=.48, turn=0, sh=1): p.f([(x + math.cos(-math.pi / 2 + math.radians(turn) + i * math.pi / n) * r * (1 if i % 2 == 0 else inner), y + math.sin(-math.pi / 2 + math.radians(turn) + i * math.pi / n) * r * (1 if i % 2 == 0 else inner)) for i in range(n * 2)], c, sh)
    def wheel(p, x, y, r, hub=PALE, tyre="33323c"): p.o(x, y, r, r, tyre); p.o(x, y, r * .52, r * .52, hub, 0); p.d(x, y, r * .17, tyre)
    def windowpane(p, x, y, w, h, c=SKY, frame=CREAM, bar=True):
        p.b(x - 4, y - 4, w + 8, h + 8, frame); p.b(x, y, w, h, c, sh=0)
        if bar: p.b(x + w / 2 - 1.5, y, 3, h, frame, sh=0); p.b(x, y + h / 2 - 1.5, w, 3, frame, sh=0)
    def leaf(p, x, y, l=34, w=13, turn=0, c=GREEN, vein="3a6340"):
        with p.at(x, y, turn): p.cv([(0, 0), (w, -l * .45), (0, -l), (-w, -l * .45)], c); p.kr([(0, -4), (0, -l * .8)], 2.5, vein, .8)
    def grass(p, x0, x1, y=238, c=GREEN):
        r = p.s.rng; pts = [(x0, y + 8)]; x = x0
        while x < x1: pts += [(x + 5, y - r.uniform(6, 14)), (x + 11, y - 1)]; x += 11
        p.f(pts + [(x1, y + 8)], c, size=60)
def soft(P, n=6):
    P = [P[0]] + list(P) + [P[-1]]; o = []
    for i in range(1, len(P) - 2):
        a, b, c, d = (np.array(P[j], float) for j in (i - 1, i, i + 1, i + 2))
        o += [tuple(.5 * ((2*b) + (c - a)*t + (2*a - 5*b + 4*c - d)*t*t + (3*b - a - 3*c + d)*t**3)) for t in (k / n for k in range(n))]
    return o + [tuple(P[-1])]
def edge(sheet, r=5.0):
    """The strip of cream paper left around a picture, so that it can be seen on any color."""
    a = sheet.a; d = ndimage.distance_transform_edt(a < .5); m = np.clip(r + .5 - d, 0, 1) * (a < .5) + (a >= .5)
    # small holes are filled, the way scissors would leave them
    solid = ndimage.binary_fill_holes(m > .5); lab, n = ndimage.label(solid & ~(m > .5))
    for i in range(1, n + 1):
        if (lab == i).sum() < 90: m[lab == i] = 1
    m = ndimage.gaussian_filter(m.astype(np.float32), .7); out = Sheet(N, N, 7); out.put(m, out.paint(CREAM, 0, 0, N, N, .25), 0, 0, (2, 4, 3, .32)); out.lay(sheet, 0, 0); return out
def make(name):
    b = Bench(zlib.crc32(str(PICS[name].__name__).encode()) % 9999); PICS[name](b); return edge(b.s).img()
