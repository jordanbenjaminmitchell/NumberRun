"""Cuts every building in Siren City out of paper: python siren/tools/buildings.py [name ...]  (needs bpy and numpy)"""
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from paperkit import *

OUT = os.path.join(os.path.dirname(__file__), "..", "models")
MADE = {}
def make(f): MADE[f.__name__] = f; return f
FRONT = lambda d: move(0, 0, d / 2)
def BACK(d): return spin(0, 180) @ move(0, 0, d / 2)
def RIGHT(w): return spin(0, 90) @ move(0, 0, w / 2)
def LEFT(w): return spin(0, -90) @ move(0, 0, w / 2)
def sides(p, w, d, h, y=1.3, ww=0.8, wh=1.1, **k):
    for m in (LEFT(w), RIGHT(w)):
        with p(m):
            for x in (-d / 4, d / 4): p.win(x, y, ww, wh, **k)
    with p(BACK(d)):
        for x in (-w / 3.2, 0, w / 3.2): p.win(x, y, ww, wh, **k)

@make
def fire(p):
    W, D, H, c = 7.0, 5.7, 3.9, "bf4a33"
    p.walls(0, 0, 0, W, H, D, c)
    with p(FRONT(D)):
        p.bricks(W, H, c, 26)
        for x in (-2.05, 0.35):
            with p(move(x)):
                p.sheet(p.arch(2.2, 2.75), 0.1, WHITE); p.sheet(p.arch(1.86, 2.55), 0.13, "f3e3c4")
                for k in range(5): p.box(0, 0.18 + k * 0.36, 0.12, 1.7, 0.05, 0.05, "c9b48c", bev=0.01)
                for k in (-0.52, 0, 0.52):
                    with p(move(k, 1.5)): p.sheet(p.rect(0.4, 0.42), 0.15, GLASS, al=p.rng.random() * 0.2, bev=0.02)
        p.door(2.55, 0.95, 1.9, "2f5d8a", steps=1)
        p.win(2.55, 2.55, 0.7, 0.7)
    for m in (LEFT(W), RIGHT(W), BACK(D)):
        with p(m): p.bricks(D if m is not None else W, H, c, 14)
    sides(p, W, D, H, 1.5, box=None)
    p.gable(0, H, 0, W, D, 1.75, "46637c", wall=c)
    # The tower where the hoses dry, with a bell
    p.box(2.35, H + 0.2, -1.35, 1.7, 2.6, 1.7, c); p.box(2.35, H + 2.65, -1.35, 1.95, 0.2, 1.95, CREAM)
    with p(move(2.35, H + 1.55, -0.5)):
        p.sheet(p.arch(0.8, 0.95), 0.05, INK); p.ball(0, 0.42, 0.1, 0.27, GOLD, 10, 6)
    p.hip(2.35, H + 2.85, -1.35, 1.7, 1.7, 1.15, "46637c", 0.22); p.ball(2.35, H + 4.05, -1.35, 0.15, GOLD, 8, 5)
    p.sign(-0.75, H + 0.05, D / 2 + 0.12, "FIRE", "a63a2a", 3.7, 1.15)

@make
def cafe(p):
    W, D, H, c = 7.0, 5.9, 3.7, "f0dcb8"
    p.walls(0, 0, 0, W, H, D, c, "2a7f7a")
    with p(FRONT(D)):
        p.win(-1.85, 0.75, 2.4, 1.45, bars=(3, 1), frame="2a7f7a"); p.win(2.35, 0.75, 1.35, 1.45, bars=(2, 1), frame="2a7f7a")
        p.door(0.6, 1.05, 2.0, "c4472d", frame="2a7f7a")
        p.awning(0, 3.05, 6.7, "2a7f7a", out=1.05, drop=0.55)
        for x in (-3.1, 3.2): p.flowers(x, 0, 0.35, 0.7, ["e4848e", "f6d68a"])
    sides(p, W, D, H, 1.2, box=["c4472d", "f6d68a"], frame="2a7f7a")
    # Tables on the roof
    p.flat(0, H, 0, W, D, "c08a56", "2a7f7a", 0.5)
    for k in range(9): p.box(0, H + 0.05, -2.3 + k * 0.58, 6.4, 0.03, 0.06, "9a6638", bev=0.0)
    p.parasol(-2.1, H + 0.06, -1.3, 1.05, "c4472d"); p.parasol(2.15, H + 0.06, -1.25, 1.05, "2a7f7a")
    for x in (-3.0, -1.0, 1.0, 3.0): p.bush(x, -2.35, 0.34, H + 0.1)
    p.bulbs((-3.3, H + 1.7, 1.9), (0, H + 1.8, 1.2), 7); p.bulbs((0, H + 1.8, 1.2), (3.3, H + 1.7, 1.9), 7)
    for x in (-3.3, 3.3): p.cyl(x, H + 0.3, 1.9, 0.06, 1.5, "8a5a3a", n=8)
    # A cup of cocoa as big as a car
    with p(move(0.05, H + 0.05, -0.2)):
        p.cyl(0, 0, 0, 1.0, 0.1, WHITE, n=20); p.cyl(0, 0.1, 0, 0.5, 0.85, "c4472d", 0.74, n=18, cap="5f3d28"); p.cyl(0, 0.5, 0, 0.64, 0.16, WHITE, 0.68, n=18)
        with p(move(0.78, 0.52)): p.sheet([(0.02 + 0.32 * math.cos(a), 0.3 * math.sin(a)) for a in [math.radians(-90 + 20 * k) for k in range(10)]] + [(0.02 + 0.16 * math.cos(a), 0.15 * math.sin(a)) for a in [math.radians(90 - 20 * k) for k in range(10)]], 0.14, "c4472d", z=-0.07, back=True)
        for q in ((-0.2, 0.05), (0.18, 0.2), (0.1, -0.22)): p.box(q[0], 0.9, q[1], 0.2, 0.16, 0.2, WHITE, bev=0.03)
    p.sign(0, H + 0.36, D / 2 + 0.1, "CAFÉ", "8a4a2c", 3.6, 1.1)

@make
def clinic(p):
    W, D, H, c = 7.0, 5.8, 4.0, "f4ecdc"
    p.walls(0, 0, 0, W, H, D, c, "57879a")
    with p(FRONT(D)):
        p.box(0, 2.02, 0.02, W + 0.02, 0.22, 0.06, "c4472d", bev=0.01)
        p.door(0, 1.7, 1.75, "57879a", two=True)
        p.box(0, 2.0, 0.6, 2.6, 0.16, 1.2, "c4472d")
        for x in (-2.5, 2.5): p.win(x, 0.85, 1.2, 0.95, frame="57879a"); p.win(x, 2.5, 1.2, 0.95, frame="57879a")
        p.win(0, 2.5, 1.4, 0.95, frame="57879a", bars=(3, 1))
    sides(p, W, D, H, 0.85, wh=0.95, frame="57879a"); sides(p, W, D, H, 2.5, wh=0.95, frame="57879a")
    p.flat(0, H, 0, W, D, "a9cdbd", WHITE, 0.45)
    # A landing place for the helicopter
    p.cyl(0.95, H + 0.05, -0.55, 2.05, 0.16, "4a5f70", n=28); 
    for i in range(28):
        a = i * math.tau / 28
        if i % 2 == 0: p.box(0.95 + 1.78 * math.cos(a), H + 0.2, -0.55 + 1.78 * math.sin(a), 0.2, 0.05, 0.2, GOLD, bev=0.01, al=0.5)
    with p(move(0.95, H + 0.2, -0.55), spin(-90)): p.text("H", 1.7, WHITE, 0.05)
    p.box(-2.35, H, -1.5, 1.5, 1.0, 1.5, "f4ecdc"); p.box(-2.35, H + 1.0, -1.5, 1.7, 0.14, 1.7, "57879a")
    with p(move(-2.35, H, -0.75)): p.door(0, 0.7, 0.8, "57879a", steps=0)
    # The red cross
    with p(move(-2.35, H + 0.3, 1.85), spin(-38), move(0, 0.72)):
        p.sheet([(0.82 * math.cos(i * math.tau / 24), 0.82 * math.sin(i * math.tau / 24)) for i in range(24)], 0.12, WHITE, z=-0.12, back=True)
        p.sheet([(-0.2, -0.56), (0.2, -0.56), (0.2, -0.2), (0.56, -0.2), (0.56, 0.2), (0.2, 0.2), (0.2, 0.56), (-0.2, 0.56), (-0.2, 0.2), (-0.56, 0.2), (-0.56, -0.2), (-0.2, -0.2)], 0.07, "c4472d", al=0.5)
    p.sign(1.0, H + 0.3, D / 2 + 0.05, "CLINIC", "2f6f8f", 4.0, 1.0)

@make
def bank(p):
    W, D, H, c = 7.0, 5.4, 3.9, "e0cda6"
    p.walls(0, 0, -0.3, W, H, D - 0.6, c, "f3e8d0")
    for k in range(3): p.box(0, k * 0.14, D / 2 - 0.05 - k * 0.14, 5.6 - k * 0.3, 0.14, 1.4, "d8cfbd")
    with p(move(0, 0, D / 2 - 0.6)):
        p.door(0, 1.5, 2.3, "4e7f4b", arch=True, two=True, steps=3)
        for x in (-2.9, 2.9): p.win(x, 1.0, 0.75, 1.7, arch=True)
    for x in (-2.35, -1.15, 1.15, 2.35):
        p.cyl(x, 0.4, D / 2 + 0.05, 0.27, 2.9, "f7efdc", 0.22, n=14); p.box(x, 0.38, D / 2 + 0.05, 0.66, 0.18, 0.66, "f3e8d0"); p.box(x, 3.2, D / 2 + 0.05, 0.62, 0.2, 0.62, "f3e8d0")
    p.box(0, 3.4, D / 2 - 0.2, 5.8, 0.42, 1.25, "f3e8d0")
    p.front_gable(0, 3.82, D / 2 - 0.95, 5.5, 2.6, 1.25, "4f8a80", "f3e8d0", 0.2)
    with p(move(0, 4.42, D / 2 + 0.36)): p.cyl(0, 0, 0, 0.01, 0.01, GOLD); p.sheet([(0.4 * math.cos(i * math.tau / 18), 0.4 * math.sin(i * math.tau / 18)) for i in range(18)], 0.09, GOLD, al=0.5)
    sides(p, W, D - 0.6, H, 1.2, wh=1.5, arch=True)
    p.hip(0, H, -0.45, W, D - 0.9, 1.5, "4f8a80", 0.25, 0.35)
    # A gold coin on top
    with p(move(0, H + 1.75, -0.4), spin(-38), move(0, 1.0)):
        ring = lambda r: [(r * math.cos(i * math.tau / 28), r * math.sin(i * math.tau / 28)) for i in range(28)]
        p.sheet(ring(1.0), 0.2, "d99a2b", light(GOLD, 0.5), z=-0.2, back=True); p.sheet(ring(0.8), 0.04, GOLD)
        with p(move(0, 0, 0.04)): p.text("1¢", 0.8, "8a5a1e", al=1.0, wide=1.15)
    p.sign(-2.5, H + 0.62, 1.75, "BANK", "3f6b4c", 2.3, 0.85); p.sign(2.5, H + 0.62, 1.75, "OPEN", "a8602f", 2.3, 0.85)

@make
def shop(p):
    W, D, H, c = 7.0, 5.7, 3.8, "e9b95a"
    p.walls(0, 0, 0, W, H, D, c, WHITE)
    with p(FRONT(D)):
        p.win(-2.0, 0.6, 2.3, 1.6, bars=(3, 1)); p.win(2.0, 0.6, 2.3, 1.6, bars=(3, 1)); p.door(0, 1.15, 2.05, "7a3e5d")
        for x, k in ((-2.6, "c4472d"), (-2.0, "2f5d8a"), (-1.4, "6f9a55"), (1.4, "b0476a"), (2.0, "e07a2f"), (2.6, "2a7f7a")): p.box(x, 0.62, 0.14, 0.36, 0.42, 0.1, k, bev=0.03)
        p.awning(0, 3.15, 6.7, "7a3e5d", out=1.0, drop=0.55)
    sides(p, W, D, H, 1.2, shut="7a3e5d")
    p.flat(0, H, 0, W, D, "cf8f7c", WHITE, 0.45)
    for x in (-2.35, -0.95): # skylights
        with p(move(x, H + 0.05, -1.3)): p.box(0, 0, 0, 1.1, 0.34, 1.9, WHITE); p.box(0, 0.3, 0, 0.9, 0.1, 1.7, GLASS, al=0.05); p.box(0, 0.36, 0, 0.06, 0.08, 1.7, WHITE, bev=0.01)
    for z in (0.6, 1.3): p.flowers(-1.7, H + 0.05, z, 2.4, ["e4848e", "f6d68a", "fbf3e0"], "8a5a3a")
    # A shopping bag with a star on it
    with p(move(1.75, H + 0.05, -0.55), spin(0, -14)):
        p.box(0, 0, 0, 2.0, 2.0, 1.15, "2f6f8f"); 
        for k in range(7): p.box(-0.85 + k * 0.285, 1.96, 0.54, 0.2, 0.12, 0.08, light("2f6f8f", 0.4), bev=0.01)
        for z in (-0.35, 0.4):
            with p(move(0, 1.9, z)): p.sheet([(0.6 * math.cos(math.pi * k / 10), 0.75 * math.sin(math.pi * k / 10)) for k in range(11)] + [(0.46 * math.cos(math.pi * k / 10), 0.6 * math.sin(math.pi * k / 10)) for k in range(10, -1, -1)], 0.09, WHITE, back=True)
        with p(move(0, 1.0, 0.57)): p.sheet([((0.62 if k % 2 == 0 else 0.29) * math.cos(math.pi / 2 + k * math.pi / 5), (0.62 if k % 2 == 0 else 0.29) * math.sin(math.pi / 2 + k * math.pi / 5)) for k in range(10)], 0.07, GOLD, al=0.5)
        p.box(-0.45, 1.9, 0, 0.6, 0.5, 0.6, "c4472d"); p.ball(0.35, 2.15, 0.05, 0.4, "6f9a55", 10, 6)
    p.sign(-1.0, H + 0.32, D / 2 + 0.1, "SHOP", "b0476a", 3.4, 1.05)

@make
def bakery(p):
    W, D, H, c = 7.0, 5.7, 3.6, "f5dfb4"
    p.walls(0, 0, 0, W, H, D, c, "a8602f")
    with p(FRONT(D)):
        p.win(-1.35, 0.65, 3.4, 1.5, bars=(1, 2), frame="fbf3e0")
        for i in range(6):
            q = -2.75 + i * 0.56; k = ["e4848e", "e9b23b", "8a5a3a", "fbf3e0", "c4472d", "d9a16c"]
            p.ball(q, 1.52, 0.14, 0.19, k[i], 8, 4); p.ball(q + 0.1, 0.78, 0.14, 0.18, k[(i + 3) % 6], 8, 4)
        p.door(2.1, 1.1, 2.0, "2f5d8a"); p.awning(0, 3.1, 6.7, "c4472d", out=1.0, drop=0.55)
    sides(p, W, D, H, 1.2, box=["e4848e", "fbf3e0"])
    p.gable(0, H, 0, W, D, 1.9, "a85f35", wall=c)
    p.chimney(2.4, H + 0.6, -1.3, 2.0)
    for m, x in ((LEFT(W), 0), (RIGHT(W), 0)):
        with p(m): p.win(0, H + 0.35, 0.6, 0.7, arch=True)
    # The big loaf, like the one in Our Town
    with p(move(-0.55, H + 1.35, 1.95), spin(-38), move(0, 0.85)):
        loaf = [(-1.75, -0.45), (1.75, -0.45), (1.95, -0.05), (1.8, 0.35), (1.3, 0.62), (0.6, 0.78), (0, 0.82), (-0.6, 0.78), (-1.3, 0.62), (-1.8, 0.35), (-1.95, -0.05)]
        p.sheet([(x * 1.07, y * 1.1) for x, y in loaf], 0.12, WHITE, z=-0.14, back=True); p.sheet(loaf, 0.3, "c9813c", "e9b777", bev=0.14)
        for x in (-1.0, 0, 1.0): p.sheet([(x - 0.3, -0.12), (x - 0.12, -0.2), (x + 0.32, 0.4), (x + 0.12, 0.48)], 0.35, "f6e0b0", bev=0.02)
    p.sign(-0.55, H - 0.12, D / 2 + 0.55, "BAKERY", "2f5d8a", 4.2, 0.95, posts=False)

@make
def school(p):
    W, D, H, c = 7.1, 5.3, 3.9, "c05a3c"
    p.walls(0, 0, 0, W, H, D, c)
    with p(FRONT(D)):
        p.bricks(W, H, c, 26)
        for x in (-2.75, -1.75, 1.75, 2.75):
            for y in (0.8, 2.35): p.win(x, y, 0.66, 0.95)
    sides(p, W, D, H, 0.8, wh=0.95); sides(p, W, D, H, 2.35, wh=0.95)
    p.gable(0, H, 0, W, D, 1.75, "3f5f7f", wall=c)
    # The clock tower
    p.box(0, 0, D / 2 - 0.35, 2.3, 5.7, 1.5, c); p.box(0, 5.6, D / 2 - 0.35, 2.6, 0.22, 1.8, CREAM); p.box(0, 3.55, D / 2 - 0.35, 2.45, 0.16, 1.62, CREAM)
    with p(move(0, 0, D / 2 + 0.4)):
        p.door(0, 1.4, 2.1, "3f6b4c", arch=True, two=True, steps=2)
        with p(move(0, 4.65)):
            ring = lambda r: [(r * math.cos(i * math.tau / 24), r * math.sin(i * math.tau / 24)) for i in range(24)]
            p.sheet(ring(0.82), 0.1, GOLD); p.sheet(ring(0.7), 0.13, WHITE, al=0.5)
            for k in range(12): a = k * math.tau / 12; p.box(0.56 * math.sin(a), 0.56 * math.cos(a) - 0.035, 0.14, 0.07, 0.07, 0.04, INK, bev=0.0)
            for a, l in ((-60, 0.34), (60, 0.5)):
                with p(spin(0, 0, -a)): p.box(0, 0, 0.16, 0.08, l, 0.03, INK, bev=0.0)
    for s in (-1, 1): p.box(s * 0.85, 5.8, D / 2 - 0.35, 0.24, 0.95, 1.1, CREAM)
    p.ball(0, 6.3, D / 2 - 0.35, 0.36, GOLD, 12, 7); p.hip(0, 6.75, D / 2 - 0.35, 1.9, 1.3, 1.2, "3f5f7f", 0.25); p.flag(0, 7.75, D / 2 - 0.35, 1.5, "c4472d")
    p.sign(-2.5, H + 0.1, D / 2 + 0.3, "SCHOOL", "3f6b4c", 2.3, 0.85, posts=False); 
    p.sign(2.5, H + 0.1, D / 2 + 0.3, "ABC 123", "e07a2f", 2.3, 0.85, posts=False)

@make
def garage(p):
    W, D, H, c = 7.1, 5.8, 3.2, "7fa3ad"
    p.walls(0, 0, 0, W, H, D, c, WHITE)
    with p(FRONT(D)):
        for x in (-2.1, 0.55):
            with p(move(x)):
                p.sheet(p.rect(2.3, 2.5), 0.1, WHITE); p.sheet(p.rect(2.0, 2.35), 0.13, "e07a2f")
                for k in range(5): p.box(0, 0.3 + k * 0.4, 0.13, 1.96, 0.06, 0.05, "b9592a", bev=0.01)
                for k in (-0.6, 0, 0.6):
                    with p(move(k, 1.55)): p.sheet(p.rect(0.42, 0.36), 0.15, GLASS, al=p.rng.random() * 0.2, bev=0.02)
        p.door(2.7, 0.95, 1.9, "2f5d8a")
        for k in range(12): p.box(-3.2 + k * 0.58, 2.68, 0.05, 0.29, 0.26, 0.06, INK if k % 2 else WHITE, bev=0.01)
    sides(p, W, D, H, 1.2)
    # A round roof in stripes
    n, R = 14, D / 2 + 0.25
    prof = [(-R * math.cos(math.pi * k / n), 1.75 * math.sin(math.pi * k / n)) for k in range(n + 1)]
    for k in range(n):
        (z0, y0), (z1, y1) = prof[k], prof[k + 1]; cc = "c4472d" if k % 2 else "f3e3c4"; hw = W / 2 + 0.25
        p.quad((-hw, H + y0 + 0.1, z0), (-hw, H + y1 + 0.1, z1), (hw, H + y1 + 0.1, z1), (hw, H + y0 + 0.1, z0), cc)
    for m in (LEFT(W), RIGHT(W)):
        with p(m, move(0, H, -0.1)):
            p.sheet([(-x, y) for x, y in prof], 0.12, c); p.win(0, 0.55, 1.0, 0.7, arch=True)
            p.sheet([(-x, y + 0.12) for x, y in prof] + [(x, y - 0.12) for x, y in [(-q[0] * 0.95, q[1] * 0.92 + 0.02) for q in prof][::-1]], 0.4, WHITE)
    # A wheel and a wrench
    with p(move(2.2, H + 1.75, 0.95), spin(-38), move(0, 1.0)):
        ring = lambda r: [(r * math.cos(i * math.tau / 24), r * math.sin(i * math.tau / 24)) for i in range(24)]
        p.sheet(ring(1.0), 0.34, "3d3833", "6d655c", z=-0.3, back=True, bev=0.1); p.sheet(ring(0.6), 0.09, "d8cfbd"); p.sheet(ring(0.2), 0.15, "c4472d")
        for k in range(5): p.sheet([(0.4 * math.cos(k * 1.257) + 0.08 * math.cos(i * 1.047), 0.4 * math.sin(k * 1.257) + 0.08 * math.sin(i * 1.047)) for i in range(6)], 0.12, "59606e", bev=0.0)
    p.sign(-1.1, H + 0.95, D / 2 - 0.35, "GARAGE", "2f5d8a", 4.2, 1.05, posts=False)
    for k in range(3): p.cyl(3.25, k * 0.26, D / 2 + 0.5, 0.4, 0.26, "3d3833", n=14, cap="59606e")

@make
def city(p):
    W, D, H, c = 7.2, 5.0, 3.7, "f1e6cf"
    p.walls(0, 0, -0.3, W, H, D, c, "fbf3e0", "b9b0a0")
    for k in range(4): p.box(0, k * 0.13, D / 2 + 0.05 - k * 0.12, 4.6 - k * 0.24, 0.13, 1.5, "d8cfbd")
    with p(move(0, 0, D / 2 - 0.3)):
        p.door(0, 1.4, 2.2, "2f5d8a", arch=True, two=True, steps=4)
        for x in (-3.0, 3.0): p.win(x, 0.7, 0.62, 1.0); p.win(x, 2.2, 0.62, 0.9, arch=True)
    for x in (-1.75, -0.95, 0.95, 1.75): p.cyl(x, 0.5, D / 2 + 0.25, 0.21, 2.75, "fbf3e0", 0.18, n=12); p.box(x, 3.2, D / 2 + 0.25, 0.5, 0.16, 0.5, "fbf3e0")
    p.box(0, 3.36, D / 2 - 0.05, 4.5, 0.36, 1.2, "fbf3e0"); p.front_gable(0, 3.72, D / 2 - 0.75, 4.3, 2.2, 0.95, "57879a", "fbf3e0", 0.16)
    with p(BACK(D), move(0, 0, 0.3)):
        for x in (-2.4, -0.8, 0.8, 2.4): p.win(x, 1.1, 0.7, 1.5, arch=True)
    with p(move(0, 0, -0.3)): sides(p, W, D, H, 1.1, wh=1.4, arch=True)
    p.flat(0, H, -0.3, W, D, "b9c4b4", "fbf3e0", 0.4)
    # The dome
    z = -0.75
    p.cyl(0, H, z, 1.85, 0.35, "fbf3e0", n=24); p.cyl(0, H + 0.35, z, 1.5, 1.05, "f1e6cf", n=24)
    for k in range(12):
        with p(move(0, H + 0.45, z), spin(0, k * 30 + 15), move(0, 0, 1.46)): p.sheet(p.arch(0.4, 0.75), 0.06, GLASS, al=0.03, bev=0.02)
    p.cyl(0, H + 1.4, z, 1.72, 0.18, "fbf3e0", n=24); p.ball(0, H + 1.55, z, 1.58, "57879a", 24, 7, 1.0, True, two="6d9cae"); p.cyl(0, H + 3.05, z, 0.34, 0.5, "fbf3e0", n=12); p.cyl(0, H + 3.55, z, 0.4, 0.5, GOLD, 0.0, n=12)
    for x, k in ((-3.0, "c4472d"), (3.0, "2f5d8a")): p.flag(x, H + 0.3, 1.2, 2.1, k)
    for x in (-2.5, 2.5): p.bush(x * 0.98, -2.0, 0.4, H + 0.05); p.bush(x, 0.1, 0.34, H + 0.05)
    p.sign(0, H + 1.02, D / 2 - 0.55, "CITY HALL", "2f5d8a", 4.0, 0.85)

@make
def jail(p):
    W, D, H, c = 6.3, 5.4, 3.9, "9aa7b0"
    p.walls(0, 0, 0, W, H, D, c, "c9cfcf", "6d7780", corners=False)
    with p(FRONT(D)):
        p.bricks(W - 1.2, H, c, 22)
        p.door(0, 1.5, 2.1, "2f5d8a", arch=True, two=True, steps=2)
        for x in (-1.75, 1.75):
            p.win(x, 0.95, 0.95, 0.95, bars=(4, 1), frame="59606e"); p.win(x, 2.5, 0.95, 0.8, bars=(4, 1), frame="59606e")
        with p(move(0, 2.95)): p.sheet([((0.52 if k % 2 == 0 else 0.27) * math.cos(math.pi / 2 + k * math.pi / 5), (0.52 if k % 2 == 0 else 0.27) * math.sin(math.pi / 2 + k * math.pi / 5)) for k in range(10)], 0.12, GOLD, al=0.5)
    sides(p, W, D, H, 1.7, bars=(4, 1), frame="59606e")
    p.quad((-W / 2, H + 0.1, D / 2), (W / 2, H + 0.1, D / 2), (W / 2, H + 0.1, -D / 2), (-W / 2, H + 0.1, -D / 2), "c9744a")
    # The wall on top, like a castle, round a place to play ball
    for s in (-1, 1):
        p.box(0, H, s * (D / 2 - 0.05), W, 0.4, 0.34, "c9cfcf"); p.box(s * (W / 2 - 0.05), H, 0, 0.34, 0.4, D, "c9cfcf")
        for k in range(5): p.box(-2.0 + k, H + 0.38, s * (D / 2 - 0.05), 0.5, 0.36, 0.34, "c9cfcf")
        for k in range(4): p.box(s * (W / 2 - 0.05), H + 0.38, -1.5 + k, 0.34, 0.36, 0.5, "c9cfcf")
    with p(move(0, H + 0.11, -0.3), spin(-90)):
        ring = [(0.8 * math.cos(i * math.tau / 24), 0.8 * math.sin(i * math.tau / 24)) for i in range(24)]; inn = [(q[0] * 0.88, q[1] * 0.88) for q in ring]
        for i in range(24): p.quad((*inn[i], 0.02), (*ring[i], 0.02), (*ring[(i + 1) % 24], 0.02), (*inn[(i + 1) % 24], 0.02), WHITE)
        for x in (-2.3, 0, 2.3): p.box(x, -1.8, 0, 0.09, 3.6, 0.03, WHITE, bev=0.0)
    p.ball(0.9, H + 0.32, 0.5, 0.27, "e07a2f", 10, 6)
    for s in (-1, 1):
        p.cyl(s * W / 2, 0, D / 2 - 0.1, 0.8, H + 0.75, light(c, 0.1), n=16); p.cyl(s * W / 2, H + 0.75, D / 2 - 0.1, 0.98, 0.3, "c9cfcf", n=16); p.cyl(s * W / 2, H + 1.05, D / 2 - 0.1, 1.05, 1.35, "2f5d8a", 0.0, n=16)
        p.ball(s * W / 2, H + 2.45, D / 2 - 0.1, 0.13, GOLD, 8, 5)
        with p(move(s * W / 2, 2.4, D / 2 + 0.67)): p.win(0, 0, 0.42, 0.8, arch=True, bars=(1, 1), frame="59606e")
    p.sign(0, H + 0.72, D / 2 + 0.2, "JAIL", "2f4a66", 3.3, 1.05)

# ------------------------------------------------------------------ streets of houses
def rowhouse(p, x, w, D, h, wall, roof, kind, door, trim=WHITE):
    """One narrow house in a row. The windows are on both sides, because the rows are seen from all around."""
    with p(move(x)):
        p.walls(0, 0, 0, w, h, D, wall, trim, corners=False)
        for m in (FRONT(D), BACK(D)):
            with p(m):
                p.bricks(w - 0.2, h, wall, 7)
                p.door(-w * 0.24, 0.72, 1.6, door, arch=p.rng.random() < 0.5); p.win(w * 0.24, 0.75, 0.72, 0.9, shut=None, box=["e4848e", "f6d68a"])
                for y in ([2.35] if h < 4 else [2.3, 3.75] if h > 4.9 else [2.4]):
                    for q in (-w * 0.25, w * 0.25): p.win(q, y, 0.66, 0.95, arch=kind == "step")
                if kind == "step":
                    top = [(-w / 2, h), (w / 2, h), (w / 2, h + 0.55), (w * 0.32, h + 0.55), (w * 0.32, h + 1.05), (w * 0.16, h + 1.05), (w * 0.16, h + 1.5), (-w * 0.16, h + 1.5), (-w * 0.16, h + 1.05), (-w * 0.32, h + 1.05), (-w * 0.32, h + 0.55), (-w / 2, h + 0.55)]
                    with p(move(0, 0, -0.2)): p.sheet(top, 0.24, wall, trim, back=True, bev=0.07)
                    with p(move(0, h + 0.35, 0.04)): p.win(0, 0, 0.5, 0.6, arch=True)
        if kind in ("step", "gable"): p.front_gable(0, h, 0, w - (0.14 if kind == "step" else 0.0), D - (0.5 if kind == "step" else 0), 1.35, roof, wall, 0.02 if kind == "step" else 0.16)
        elif kind == "hip": p.hip(0, h, 0, w, D, 1.2, roof, 0.18)
        elif kind == "garden":
            p.flat(0, h, 0, w, D, "8fae78", trim, 0.4)
            for k in range(3): p.flowers(0, h + 0.1, -1.2 + k * 1.1, w * 0.6, ["e4848e", "f6d68a", "fbf3e0"][k:] + ["c4472d"], "8a5a3a")
            p.bush(-w * 0.32, -1.5, 0.32, h + 0.1); p.bush(w * 0.3, 1.3, 0.32, h + 0.1)
        elif kind == "tank":
            p.flat(0, h, 0, w, D, roof, trim, 0.4)
            for a in (-0.4, 0.4):
                for b in (-0.4, 0.4): p.box(a, h + 0.1, b - 0.5, 0.1, 0.9, 0.1, "6b4430")
            p.cyl(0, h + 0.95, -0.5, 0.72, 1.0, "a8703f", n=16); p.cyl(0, h + 1.95, -0.5, 0.85, 0.6, "8a5a3a", 0.0, n=16)
            p.box(0, h + 0.1, 1.2, 0.9, 0.35, 0.9, WHITE); p.box(0, h + 0.42, 1.2, 0.72, 0.08, 0.72, GLASS, al=0.1)
        if kind in ("gable", "hip"): p.chimney(w * 0.28, h + 0.45, -0.9, 1.25, w=0.5)

ROWS = {
    "row1": [(2.6, 4.2, "c05a3c", "46637c", "step", "3f6b4c"), (2.6, 4.9, "e9c27a", "8a4a34", "step", "2f5d8a"), (2.6, 4.0, "7fa3ad", "46637c", "step", "c4472d")],
    "row2": [(2.7, 4.4, "f0dcb8", "a85f35", "gable", "2a7f7a"), (2.4, 3.8, "d98a78", "4f8a80", "gable", "7a3e5d"), (2.7, 4.6, "8fae9c", "8a4a34", "gable", "e07a2f")],
    "row3": [(3.9, 4.3, "b7a5cc", "4a5f80", "hip", "e9b23b"), (3.9, 3.7, "f3e3c4", "a63a2a", "hip", "2f5d8a")],
    "row4": [(3.8, 5.0, "b5654a", "b9b0a0", "tank", "3f6b4c"), (4.0, 4.0, "e6cf9f", "8fae78", "garden", "c4472d")],
    "row5": [(2.6, 4.7, "57879a", "8a4a34", "step", "f6d68a"), (2.6, 4.0, "f3e3c4", "4f8a80", "step", "c4472d"), (2.6, 4.4, "b0665a", "46637c", "step", "2f5d8a")],
    "row6": [(4.0, 4.1, "cfe0c4", "8fae78", "garden", "7a3e5d"), (3.8, 4.8, "7a93a8", "c9a077", "tank", "c4472d")],
}
def street(name, list):
    def f(p):
        D = 4.4; x = -sum(q[0] for q in list) / 2
        for w, h, wall, roof, kind, door in list:
            rowhouse(p, x + w / 2, w, D, h, wall, roof, kind, door); x += w
        total = sum(q[0] for q in list)
        for m, q in ((LEFT(total), list[0]), (RIGHT(total), list[-1])): # the two ends of the row
            with p(m):
                p.bricks(D - 0.6, q[1], q[2], 8)
                for u in (-1.05, 1.05):
                    p.win(u, 0.85, 0.8, 1.0, box=["f6d68a", "e4848e"])
                    for y in ([2.35] if q[1] < 4.9 else [2.3, 3.75]): p.win(u, y, 0.75, 0.95)
    f.__name__ = name; make(f)
for name, list_ in ROWS.items(): street(name, list_)

def cottage(p, wall, roof, door, shut, flip=1, logs=False):
    W, D, H = 4.6, 5.0, 2.7
    x0 = -1.45 * flip; x1 = 1.95 * flip
    for x, w, d, z, h in ((x0, W, D, 0.0, H), (x1, 3.3, 3.9, 0.45, H - 0.25)):
        with p(move(x, 0, z)):
            p.walls(0, 0, 0, w, h, d, wall, WHITE if not logs else "a8703f", corners=not logs)
            if logs:
                for m, ww in ((FRONT(d), w), (BACK(d), w), (LEFT(w), d), (RIGHT(w), d)):
                    with p(m):
                        for k in range(7): p.box(0, 0.36 + k * 0.32, 0.02, ww + 0.2, 0.27, 0.12, dark(wall, 0.12) if k % 2 else light(wall, 0.12), bev=0.06)
    lift = 0.07 if logs else 0.0
    with p(move(x0, 0, D / 2 + lift)): p.win(-1.05, 0.85, 1.05, 1.05, shut=shut, box=["e4848e", "f6d68a"]); p.win(1.0, 0.85, 1.05, 1.05, shut=shut, box=["c4472d", "fbf3e0"]); p.win(0, H + 0.28, 0.75, 0.8, arch=True)
    with p(move(x1, 0, 0.45 + 1.95 + lift)): p.door(-0.35, 0.95, 1.85, door, arch=True, steps=2); p.win(1.0, 0.95, 0.6, 0.9)
    for m, k in ((LEFT(W), x0), (RIGHT(W), x0), (BACK(D), x0)):
        with p(move(k), m, move(0, 0, lift)):
            for q in (-1.1, 1.1): p.win(q, 0.95, 0.8, 0.95)
    p.front_gable(x0, H, 0, W, D, 1.75, roof, wall)
    p.gable(x1, H - 0.25, 0.45, 3.3, 3.9, 1.3, roof, wall=wall)
    # A porch with a little roof of its own
    p.box(x1, 0, 0.45 + 1.95 + 0.65, 2.9, 0.16, 1.2, "c9a077")
    for q in (-1.25, 1.25): p.box(x1 + q, 0.1, 0.45 + 1.95 + 1.1, 0.16, 2.0, 0.16, WHITE)
    with p(move(x1, 2.55, 0.45 + 1.95 - 0.05), spin(16)): p.shingles(3.2, 1.45, light(roof, 0.12), rows=2)
    p.chimney(x1 + 0.75 * flip, H + 0.2, -0.5, 1.75)
    p.bush(x0 - 1.6, D / 2 + 0.55, 0.42); p.bush(x0 + 0.1, D / 2 + 0.5, 0.34); p.bush(x0 + 1.75, D / 2 + 0.55, 0.4)

@make
def home1(p): cottage(p, "f3e3c4", "b5503a", "2f5d8a", "2a7f7a")
@make
def home2(p): cottage(p, "a9c6cc", "46637c", "e9b23b", "fbf3e0", -1)
@make
def home3(p): cottage(p, "f0c9a8", "4f8a80", "c4472d", "7a3e5d")
@make
def home4(p): cottage(p, "e9d08a", "8a4a34", "3f6b4c", "c4472d", -1)
@make
def cabin(p): cottage(p, "a8703f", "3f6b4c", "c4472d", "e9b23b", 1, True)

# ------------------------------------------------------------------ farm, airport, quarry
@make
def barn(p):
    W, D, H, c = 10.4, 8.6, 3.4, "b8402e"
    p.walls(0, 0, 0, W, H, D, c, WHITE)
    prof = [(-W / 2, 0), (W / 2, 0), (W / 2 - 1.15, 2.1), (0, 3.4), (-W / 2 + 1.15, 2.1)]
    for m in (FRONT(D), BACK(D)):
        with p(m):
            for k in range(17): p.box(-W / 2 + 0.5 + k * (W - 1) / 16, 0.4, 0, 0.07, H - 0.6, 0.05, dark(c, 0.2), bev=0.01)
            with p(move(0, H, -0.12)): p.sheet(prof, 0.12, c)
            p.sheet(p.rect(3.9, 3.1), 0.1, WHITE)
            for s in (-1, 1):
                with p(move(s * 0.93)):
                    p.sheet(p.rect(1.75, 2.95), 0.13, "8f2f22")
                    for q in (0.06, 1.42, 2.74): p.box(0, q, 0.14, 1.7, 0.16, 0.06, WHITE, bev=0.01)
                    for a in (0.8, 2.15):
                        for t in (-39, 39):
                            with p(move(0, a, 0.13), spin(0, 0, t)): p.box(-0.95, -0.07, 0, 0.0001, 0.0001, 0.0001, WHITE, bev=0); p.box(0, -0.07, 0, 2.05, 0.14, 0.04, WHITE, bev=0.01)
            for x in (-3.7, 3.7): p.win(x, 1.1, 1.2, 1.2)
            with p(move(0, H + 0.45)): p.sheet(p.rect(1.7, 1.6), 0.12, WHITE); p.sheet(p.rect(1.4, 1.4), 0.15, "5f3d28"); p.ball(-0.3, 0.3, 0.15, 0.42, GOLD, 8, 4); p.ball(0.35, 0.28, 0.15, 0.38, "d99a2b", 8, 4)
    for m in (LEFT(W), RIGHT(W)):
        with p(m):
            for x in (-2.6, 0, 2.6): p.win(x, 1.2, 1.0, 1.1)
    for s in (0, 180): # two slopes on each side
        for (x0, y0), (x1, y1) in (((0, 3.4), (W / 2 - 1.15, 2.1)), ((W / 2 - 1.15, 2.1), (W / 2 + 0.3, -0.45))):
            run = math.hypot(x1 - x0, y1 - y0); a = math.degrees(math.atan2(y0 - y1, x1 - x0))
            with p(spin(0, s + 90), move(0, H + y0 + 0.08, x0), spin(a)): p.shingles(D + 0.7, run + 0.05, "6d7f8c", rows=3, tabs=12)
    p.box(0, H + 3.42, 0, 0.3, 0.18, D + 0.8, WHITE)
    p.box(0, H + 3.3, 0, 1.3, 1.1, 1.3, WHITE); p.hip(0, H + 4.4, 0, 1.3, 1.3, 0.9, "b8402e", 0.2)
    p.cyl(0, H + 5.2, 0, 0.04, 0.9, INK, n=6)
    with p(move(0, H + 5.95, 0)): p.sheet([(-0.7, 0), (-0.35, 0.05), (-0.05, -0.1), (0.3, 0.05), (0.4, 0.4), (0.62, 0.3), (0.5, 0.62), (0.28, 0.6), (0.12, 0.25), (-0.3, 0.28), (-0.6, 0.55), (-0.85, 0.4)], 0.07, GOLD, back=True)
    for x, z in ((-3.4, D / 2 + 0.75), (3.6, D / 2 + 0.7)): p.box(x, 0, z, 1.3, 0.75, 0.85, GOLD); p.box(x, 0.02, z, 0.12, 0.78, 0.9, "a8602f", bev=0.01)

@make
def silo(p):
    for k in range(7): p.cyl(0, k * 1.0, 0, 1.95, 1.0, "c9cfcf" if k % 2 else "b3bdc0", n=22, edge="fbf3e0")
    p.ball(0, 7.0, 0, 1.98, "b8402e", 20, 6, 0.85, True, two="c9594a"); p.cyl(0, 8.6, 0, 0.3, 0.35, WHITE, n=10)
    for k in range(13): p.box(0, 0.4 + k * 0.52, 2.0, 0.7, 0.07, 0.1, "59606e", bev=0.01)
    for s in (-0.37, 0.37): p.box(s, 0.2, 2.0, 0.08, 6.9, 0.1, "59606e", bev=0.01)

@make
def airport(p):
    W, D, H = 18.4, 7.6, 3.9
    p.walls(0, 0, 0, W, H, D, "f1e6cf", WHITE, "57879a")
    for m in (FRONT(D), BACK(D)):
        with p(m):
            for k in range(8):
                if k in (3, 4): continue
                p.win(-7.7 + k * 2.2, 0.8, 1.75, 2.2, bars=(2, 2), frame="57879a")
            p.door(0, 2.6, 2.3, "2f6f8f", two=True, frame=WHITE); p.box(0, 2.75, 0.9, 4.6, 0.2, 1.8, "e07a2f")
            for s in (-1, 1): p.cyl(s * 2.0, 0, 1.55, 0.1, 2.75, WHITE, n=10)
    sides(p, W, D, H, 1.0, ww=1.4, wh=1.7, frame="57879a")
    # A roof like three waves
    for q in range(3):
        n = 10; R = W / 6 + 0.12
        for k in range(n):
            a, b = math.pi * k / n, math.pi * (k + 1) / n; c = ["2f6f8f", "57879a", "2f6f8f"][q] if k % 2 else ["3b7f9d", "6d9cae", "3b7f9d"][q]
            P = lambda t, z: (-W / 3 + q * W / 3 - R * math.cos(t), H + 0.05 + 1.35 * math.sin(t), z)
            p.quad(P(a, D / 2 + 0.5), P(b, D / 2 + 0.5), P(b, -D / 2 - 0.5), P(a, -D / 2 - 0.5), c)
        for s in (0, 180):
            with p(move(-W / 3 + q * W / 3, H + 0.05, 0), spin(0, s), move(0, 0, D / 2 - 0.1)):
                arc = [(-R * math.cos(math.pi * k / n), 1.35 * math.sin(math.pi * k / n)) for k in range(n + 1)]
                p.sheet(arc, 0.12, GLASS, al=0.12)
                p.sheet([(x, y + 0.03) for x, y in arc] + [(x * 0.9, y * 0.84 - 0.02) for x, y in arc[::-1]], 0.66, WHITE)
    # A little plane on the roof
    with p(move(-W / 3, H + 2.0, -0.3), spin(-52, 0, 0), spin(0, 0, 24)):
        p.sheet([(0, 1.75), (0.28, 1.35), (0.3, 0.55), (1.9, -0.35), (1.9, -0.75), (0.3, -0.3), (0.24, -1.1), (0.75, -1.5), (0.75, -1.8), (0, -1.6), (-0.75, -1.8), (-0.75, -1.5), (-0.24, -1.1), (-0.3, -0.3), (-1.9, -0.75), (-1.9, -0.35), (-0.3, 0.55), (-0.28, 1.35)], 0.22, "c4472d", WHITE, back=True, z=0.1)
    p.sign(0, H + 1.25, D / 2 + 0.75, "AIRPORT", "2f4a66", 6.0, 1.35, posts=False)

@make
def tower(p):
    p.box(0, 0, 0, 5.4, 1.0, 5.4, "b9b0a0"); p.box(0, 1.0, 0, 3.6, 8.4, 3.6, "f1e6cf")
    for m in (FRONT(3.6), BACK(3.6), LEFT(3.6), RIGHT(3.6)):
        with p(m):
            for k in range(4): p.win(0, 1.9 + k * 1.75, 0.9, 1.05, frame="57879a")
    for k in range(3): p.box(0, 3.3 + k * 1.75, 0, 3.72, 0.22, 3.72, "e07a2f")
    with p(FRONT(3.6)): p.door(0, 1.1, 1.0, "2f5d8a", steps=0)
    p.cyl(0, 9.3, 0, 2.2, 0.8, "e07a2f", 3.2, n=16); p.cyl(0, 10.1, 0, 3.4, 0.25, WHITE, n=16)
    p.cyl(0, 10.35, 0, 2.9, 1.7, GLASS, 3.2, n=16, al=0.05, edge=WHITE)
    for k in range(16):
        with p(move(0, 10.35, 0), spin(0, k * 22.5 + 11.25)): p.box(0, 0, 2.98, 0.14, 1.75, 0.16, WHITE, bev=0.02)
    p.cyl(0, 12.05, 0, 3.7, 0.35, WHITE, n=16, cap="57879a"); p.cyl(0, 12.4, 0, 2.6, 0.5, "57879a", 1.2, n=16, cap="2f6f8f")
    p.cyl(1.9, 12.4, -1.0, 0.07, 1.9, "c4472d", n=8); p.ball(1.9, 14.3, -1.0, 0.16, "c4472d", 8, 5, al=0.5)

@make
def quarry(p):
    p.walls(-1.6, 0, 0.3, 5.2, 3.6, 6.4, "d9a24a", WHITE, "6d655c")
    with p(move(-1.6, 0, 3.5)):
        p.sheet(p.rect(2.6, 2.5), 0.1, WHITE); p.sheet(p.rect(2.3, 2.35), 0.13, "59606e")
        for k in range(5): p.box(0, 0.25 + k * 0.42, 0.13, 2.25, 0.06, 0.05, "3d4350", bev=0.01)
        for k in range(8): p.box(-2.3 + k * 0.66, 2.85, 0.03, 0.33, 0.3, 0.06, INK if k % 2 else GOLD, bev=0.01)
    with p(move(-1.6, 0, 0.3)): sides(p, 5.2, 6.4, 3.6, 1.2)
    p.gable(-1.6, 3.6, 0.3, 5.2, 6.4, 1.5, "6d655c", wall="d9a24a")
    # The big funnel and the belt that carries the stones up to it
    for a in (-1, 1):
        for b in (-1, 1): p.box(2.7 + a * 1.05, 0, -0.9 + b * 1.05, 0.26, 3.2, 0.26, "59606e")
    p.cyl(2.7, 2.6, -0.9, 0.6, 1.3, "8d9aa3", 1.6, n=16); p.cyl(2.7, 3.9, -0.9, 1.65, 1.2, "c4472d", n=16, cap="6b4430")
    for q in ((2.3, -0.6), (3.1, -1.2), (2.8, -0.4), (2.4, -1.4)): p.ball(q[0], 5.1, q[1], 0.42, "c98a55", 6, 4)
    p.ball(2.7, 0.2, -0.9, 0.9, "c98a55", 9, 4, 0.8, True)
    a = math.degrees(math.atan2(4.7, 3.6))
    with p(move(2.7, 0.35, 3.7), spin(a)): p.box(0, -0.12, -2.9, 1.2, 0.24, 5.9, "3d4350"); [p.box(s * 0.62, -0.1, -2.9, 0.12, 0.4, 5.9, GOLD) for s in (-1, 1)]; [p.ball(0.15 * (-1) ** k, 0.26, -0.7 - k * 1.05, 0.3, "c98a55", 6, 4) for k in range(5)]
    p.sign(-1.6, 3.85, 3.75, "ROCKS", "8a4a34", 3.9, 1.05, posts=False)

# ------------------------------------------------------------------ the drive-in stations, open in front and behind
def station(name, word, wall, roof, trim, badge):
    def f(p):
        for s in (-1, 1):
            p.box(s * 3.15, 0, 0, 0.86, 3.5, 2.85, wall); p.box(s * 3.15, 0, 0, 1.0, 0.5, 3.0, "a39a8a")
            for m in (FRONT(2.85), BACK(2.85)):
                with p(move(s * 3.15), m): p.win(0, 1.5, 0.42, 1.1, arch=True, bars=(1, 2))
        p.box(0, 3.45, 0, 7.3, 0.62, 3.1, wall, floor=True); p.box(0, 4.02, 0, 7.55, 0.2, 3.35, trim)
        for m in (FRONT(3.1), BACK(3.1)):
            with p(m):
                for k in range(12): p.box(-3.2 + k * 0.582, 3.52, 0.02, 0.29, 0.3, 0.06, trim if k % 2 else roof, bev=0.01)
        for s in (-1, 1): # the bulbs over the door
            for k in range(5): p.ball(-2.0 + k, 3.4, s * 1.58, 0.1, "f6d68a", 7, 4, al=0.5)
        p.gable(0, 4.2, 0, 7.1, 2.9, 1.25, roof, 0.2, wall=wall)
        with p(move(0, 0, 0.0)): badge(p)
        p.sign(0, 4.12, 1.72, word, dark(roof, 0.25), 5.6, 1.1, posts=False)
    f.__name__ = name; make(f)
def on_top(p, f):
    with p(move(0, 5.75, -0.1), spin(-38), move(0, 0.55)):
        p.sheet([(0.72 * math.cos(i * math.tau / 24), 0.72 * math.sin(i * math.tau / 24)) for i in range(24)], 0.12, WHITE, z=-0.12, back=True); f(p)
STAR = [((0.58 if k % 2 == 0 else 0.28) * math.cos(math.pi / 2 + k * math.pi / 5), (0.58 if k % 2 == 0 else 0.28) * math.sin(math.pi / 2 + k * math.pi / 5)) for k in range(10)]
PLUS = [(-0.17, -0.48), (0.17, -0.48), (0.17, -0.17), (0.48, -0.17), (0.48, 0.17), (0.17, 0.17), (0.17, 0.48), (-0.17, 0.48), (-0.17, 0.17), (-0.48, 0.17), (-0.48, -0.17), (-0.17, -0.17)]
FLAME = [(0, -0.52), (0.36, -0.34), (0.42, 0.02), (0.24, 0.3), (0.2, 0.08), (0.08, 0.3), (0.06, 0.56), (-0.2, 0.3), (-0.3, 0.05), (-0.42, -0.1), (-0.32, -0.38)]
def letter(p):
    p.sheet([(-0.5, -0.33), (0.5, -0.33), (0.5, 0.33), (-0.5, 0.33)], 0.07, "8fc0c8"); p.sheet([(-0.5, 0.33), (0, -0.08), (0.5, 0.33)], 0.11, "e9b23b")
def cone(p):
    p.sheet([(-0.46, -0.42), (0.46, -0.42), (0.46, -0.28), (0.28, -0.28), (0.09, 0.5), (-0.09, 0.5), (-0.28, -0.28), (-0.46, -0.28)], 0.08, "e07a2f"); p.sheet([(-0.2, -0.05), (0.2, -0.05), (0.15, 0.14), (-0.15, 0.14)], 0.12, WHITE)
station("hq_fire", "FIRE HQ", "c4472d", "8f2f22", "f3e3c4", lambda p: on_top(p, lambda p: p.sheet(FLAME, 0.08, "e07a2f", GOLD, al=0.5)))
station("hq_police", "POLICE HQ", "57879a", "2f5d8a", "f3e3c4", lambda p: on_top(p, lambda p: p.sheet(STAR, 0.08, GOLD, al=0.5)))
station("hq_medic", "MEDIC HQ", "f1e6cf", "c4472d", "f3e3c4", lambda p: on_top(p, lambda p: p.sheet(PLUS, 0.08, "c4472d", al=0.5)))
station("hq_mail", "MAIL DEPOT", "e9c27a", "2f6f8f", "f3e3c4", lambda p: on_top(p, letter))
station("hq_build", "BUILD YARD", "e9b23b", "59606e", "3d4350", lambda p: on_top(p, cone))

# The houses with a picture on the roof, where a rescue can end
def picture(name, wall, roof):
    def f(p):
        W, D, H = 6.8, 3.7, 2.9
        p.walls(0, 0, 0, W, H, D, wall)
        for m in (FRONT(D), BACK(D)):
            with p(m):
                p.sheet(p.arch(2.7, 2.4, 10), 0.1, WHITE); p.sheet(p.arch(2.35, 2.2, 10), 0.13, dark(roof, 0.15))
                for k in range(4): p.box(0, 0.3 + k * 0.4, 0.13, 2.2, 0.05, 0.05, light(roof, 0.25), bev=0.01)
                for x in (-2.35, 2.35): p.win(x, 0.95, 0.95, 1.1, box=["e4848e", "f6d68a"])
        for m in (LEFT(W), RIGHT(W)):
            with p(m): p.win(0, 1.0, 1.0, 1.1)
        p.gable(0, H, 0, W, D, 1.35, roof, wall=wall)
        with p(move(0, H + 0.75, 1.25), spin(-38), move(0, 1.2)): # Main.gd puts the picture on this
            ring = lambda r: [(r * math.cos(i * math.tau / 28), r * math.sin(i * math.tau / 28)) for i in range(28)]
            p.sheet(ring(1.42), 0.14, light(roof, 0.1), WHITE, z=-0.14, back=True, bev=0.08); p.sheet(ring(1.22), 0.05, WHITE)
    f.__name__ = name; make(f)
picture("pic1", "e08a78", "a63a2a"); picture("pic2", "a9c6cc", "2f5d8a"); picture("pic3", "e6e0c8", "2a7f7a"); picture("pic4", "f0d080", "b9682a")

# ------------------------------------------------------------------ the funfair, the beach, the mountains, the islands
def stripes(p, y, r0, r1, h, n, a, b, hang=0.0, sag=0.0):
    """A striped cloth cone with a scalloped edge."""
    for i in range(n):
        t0, t1 = i * math.tau / n, (i + 1) * math.tau / n; c = a if i % 2 else b; steps = 4 if sag else 1
        q = lambda t, k: (math.cos(t) * (r0 + (r1 - r0) * k), y + h * (k ** (1 + sag)), math.sin(t) * (r0 + (r1 - r0) * k))
        for s in range(steps): p.quad(q(t1, s / steps), q(t0, s / steps), q(t0, (s + 1) / steps), q(t1, (s + 1) / steps), c if s % 2 == 0 else dark(c, 0.03))
        if hang:
            m = (t0 + t1) / 2; w = 2 * r0 * math.sin((t1 - t0) / 2)
            with p(spin(0, 90 - math.degrees(m)), move(0, y, r0 * math.cos((t1 - t0) / 2) - 0.02)):
                p.sheet([(-w / 2, 0.02)] + [(-w / 2 * math.cos(math.pi * k / 6), -hang * (0.45 + 0.55 * math.sin(math.pi * k / 6))) for k in range(7)] + [(w / 2, 0.02)], 0.07, c, light(c, 0.35), bev=0.02, back=True)

@make
def canopy(p):
    stripes(p, 5.35, 5.75, 0.5, 2.1, 20, "c4472d", WHITE, 0.75)
    p.cyl(0, 7.3, 0, 0.62, 0.35, GOLD, n=14); stripes(p, 7.6, 0.8, 0.02, 1.0, 10, "2f6f8f", WHITE); p.ball(0, 8.7, 0, 0.22, GOLD, 8, 5)
    p.cyl(0, 4.95, 0, 5.4, 0.42, GOLD, n=20)
    for i in range(20):
        a = (i + 0.5) * math.tau / 20; p.ball(5.72 * math.cos(a), 5.45, 5.72 * math.sin(a), 0.13, "f6d68a", 7, 4, al=0.5)

@make
def bigtop(p):
    n = 24
    for i in range(n):
        t0, t1 = i * math.tau / n, (i + 1) * math.tau / n; c = "c4472d" if i % 2 else WHITE
        p.quad((5.9 * math.cos(t1), 0, 5.9 * math.sin(t1)), (5.9 * math.cos(t0), 0, 5.9 * math.sin(t0)), (6.1 * math.cos(t0), 4.4, 6.1 * math.sin(t0)), (6.1 * math.cos(t1), 4.4, 6.1 * math.sin(t1)), c)
    stripes(p, 4.4, 6.35, 0.35, 4.6, n, "c4472d", WHITE, 0.8, 0.75)
    p.flag(0, 8.8, 0, 1.9, GOLD)
    for k in range(4):
        a = k * math.tau / 4 + math.tau / 8
        with p(move(4.6 * math.cos(a), 5.0, 4.6 * math.sin(a))): p.flag(0, 0, 0, 1.6, ["2f6f8f", GOLD, "6f9a55", "b0476a"][k])
    with p(move(0, 0, 5.75)):
        p.sheet(p.arch(2.9, 3.3, 10), 0.3, GOLD); p.sheet(p.arch(2.4, 3.0, 10), 0.34, "5a2c3a")
        for s in (-1, 1): p.sheet([(s * 1.2, 0), (s * 1.2, 2.6), (s * 0.15, 2.9), (s * 0.9, 1.2)], 0.4, "c4472d")
    p.sign(0, 3.75, 7.0, "CIRCUS", "2f5d8a", 4.2, 1.1, posts=False)

def umbrella(name, c):
    def f(p):
        p.cyl(0, 0, 0, 0.09, 3.2, "d8cfbd", n=8); stripes(p, 2.7, 2.1, 0.02, 0.85, 14, c, WHITE, 0.28); p.ball(0, 3.58, 0, 0.13, GOLD, 8, 5)
        with p(move(0.3, 0.02, 0.5), spin(0, 20)): p.box(0, 0, 0, 1.3, 0.05, 2.2, light(c, 0.2)); [p.box(0, 0.04, -0.8 + k * 0.4, 1.3, 0.02, 0.14, WHITE, bev=0) for k in range(5)]
        p.ball(-1.0, 0.32, 0.9, 0.32, "c4472d", 10, 6, two=WHITE)
    f.__name__ = name; make(f)
for i, c in enumerate(["c4472d", "e9b23b", "2f6f8f", "6f9a55"]): umbrella("umbrella%d" % (i + 1), c)

def rocks(p, w, d, base, top, col, snow, line, n=9, seed=3, soft=0.0):
    """A mountain folded from one sheet of paper."""
    r = random.Random(seed); m = n + 1; g = {}
    for i in range(m):
        for j in range(m):
            u, v = i / n * 2 - 1, j / n * 2 - 1; e = max(abs(u), abs(v)); k = max(0.0, 1 - e) ** 0.85
            jig = 0 if e > 0.99 else 1
            f = 1 - soft * min(abs(u), abs(v)) ** 2; u *= f; v *= f
            g[i, j] = (u * w / 2 + jig * r.uniform(-0.3, 0.3) * w / n, base + (top - base) * k * r.uniform(0.82, 1.05), v * d / 2 + jig * r.uniform(-0.3, 0.3) * d / n)
    for i in range(n):
        for j in range(n):
            a, b, c, e = g[i, j], g[i, j + 1], g[i + 1, j + 1], g[i + 1, j]
            for t in ((a, b, c), (a, c, e)) if (i + j) % 2 else ((a, b, e), (b, c, e)):
                y = sum(q[1] for q in t) / 3; q = "f2f7f8" if y > line + r.uniform(-0.5, 0.5) else mix(col, "2a2622" if r.random() < 0.5 else "fff7e4", r.uniform(0.0, 0.14)); p.tri(t, q if snow or y <= line else col)

def pine(p, x, y, z, h, c="3f6b4c"):
    p.cyl(x, y, z, h * 0.07, h * 0.3, "8a5a3a", n=7)
    for k in range(3): p.cyl(x, y + h * (0.2 + k * 0.24), z, h * (0.32 - k * 0.075), h * 0.36, light(c, 0.06 * k), 0.0, n=9)

@make
def peak(p):
    rocks(p, 14.4, 14.4, 0, 11.5, "7d8894", True, 5.6, 9, 5, 0.24)
    for x, z in ((-5.4, 5.8), (-3.2, 6.9), (5.3, 5.7), (6.8, 3.0), (-7.0, 2.2)): pine(p, x, 0, z, 2.6)

@make
def tunnel(p):
    """You drive through it along z, between x = -4.3 and 4.3."""
    n = 9
    for s in (-1, 1):
        for k in range(n):
            z0, z1 = -7 + 14 * k / n, -7 + 14 * (k + 1) / n; r = p.rng.uniform; a, b, c = 7.3 + r(-0.3, 0.3), 6.6 + r(-0.4, 0.4), 5.4
            sh = lambda: mix("7d8894", "2a2622" if p.rng.random() < 0.5 else "fff7e4", r(0, 0.14))
            q = [(s * a, 0, z0), (s * a, 0, z1), (s * b, 3.4, z1), (s * b, 3.4, z0)]; t = [(s * b, 3.4, z0), (s * b, 3.4, z1), (s * 6.9, 5.6, z1), (s * 6.9, 5.6, z0)]
            for f in (q, t): p.quad(*(f if s < 0 else f[::-1]), sh())
            i = [(s * 4.3, 0, z0), (s * 4.3, 0, z1), (s * 4.3, 5.2, z1), (s * 4.3, 5.2, z0)]; p.quad(*(i if s > 0 else i[::-1]), "4a4d55")
    rocks(p, 14.2, 14.0, 5.4, 10.6, "7d8894", True, 7.3, 9, 8)
    for s in (0, 180): # a stone arch at each end
        with p(spin(0, s), move(0, 0, 6.85)):
            out = [(-7.2, 0), (-4.3, 0), (-4.3, 3.2)] + [(-4.3 * math.cos(math.pi * k / 12), 3.2 + 2.1 * math.sin(math.pi * k / 12)) for k in range(1, 12)] + [(4.3, 3.2), (4.3, 0), (7.2, 0), (7.0, 5.7), (-7.0, 5.7)]
            p.sheet(out, 0.3, "8d9aa3", "c9cfcf", back=True)
            for k in range(13):
                a = math.pi * k / 12
                with p(move(-4.62 * math.cos(a), 3.2 + 2.42 * math.sin(a), 0.28), spin(0, 0, 90 - k * 15)): p.box(0, -0.36, 0, 1.0, 0.72, 0.3, "d8cfbd" if k % 2 else "c9bfa9")
            for q in range(4):
                for u in (-1, 1): p.box(u * 4.68, q * 0.8, 0.28, 0.74, 0.76, 0.3, "d8cfbd" if q % 2 else "c9bfa9")
            for u in (-1, 1): p.ball(u * 3.3, 4.2, 0.3, 0.16, "f6d68a", 8, 5, al=0.5)
            for x in (-6.6, 6.5): pine(p, x, 0, 0.9, 2.4)
    for x, z in ((-5.2, 5.6), (5.4, 5.3), (-5.6, -5.0), (5.4, -5.4)): pine(p, x, 5.6, z, 1.8)

@make
def lighthouse(p):
    for k in range(5):
        r = lambda q: 2.2 - q * 0.155
        p.cyl(0, k * 2.1, 0, r(k), 2.1, "c4472d" if k % 2 == 0 else WHITE, r(k + 1), n=20)
    with p(move(0, 0, 2.05)): p.door(0, 1.1, 1.9, "2f5d8a", arch=True)
    for y, z in ((3.4, 1.92), (5.5, 1.77), (7.6, 1.62)):
        with p(move(0, y, z)): p.win(0, 0, 0.5, 0.8, arch=True)
    p.cyl(0, 10.5, 0, 1.55, 0.35, WHITE, 2.1, n=20); p.cyl(0, 10.85, 0, 2.1, 0.14, "3d4350", n=20)
    for k in range(14): a = k * math.tau / 14; p.box(2.0 * math.cos(a), 10.95, 2.0 * math.sin(a), 0.07, 0.6, 0.07, WHITE, bev=0.01)
    p.cyl(0, 11.55, 0, 2.05, 0.08, WHITE, 2.05, n=20); p.cyl(0, 10.95, 0, 1.25, 1.65, "f6d68a", n=12, al=0.5)
    for k in range(6): a = k * math.tau / 6; p.box(1.26 * math.cos(a), 10.95, 1.26 * math.sin(a), 0.13, 1.65, 0.13, WHITE, bev=0.02)
    p.cyl(0, 12.6, 0, 1.7, 0.16, WHITE, n=16); stripes(p, 12.76, 1.62, 0.02, 1.25, 12, "c4472d", "a63a2a"); p.ball(0, 14.1, 0, 0.18, GOLD, 8, 5)

@make
def boathouse(p):
    W, D, H, c = 8.2, 9.6, 3.4, "c4472d"
    p.walls(0, 0, 0, W, H, D, c)
    with p(FRONT(D)): p.win(-2.4, 1.0, 1.2, 1.3); p.door(0, 1.3, 2.1, "2f5d8a"); p.win(2.4, 1.0, 1.2, 1.3); 
    with p(RIGHT(W)):
        p.sheet(p.arch(4.8, 3.1, 12), 0.1, WHITE); p.sheet(p.arch(4.3, 2.85, 12), 0.13, "2f4a66")
        for k in range(5): p.box(0, 0.35 + k * 0.45, 0.13, 4.0, 0.06, 0.05, "57879a", bev=0.01)
    with p(LEFT(W)): [p.win(x, 1.0, 1.1, 1.2) for x in (-2.8, 0, 2.8)]
    p.gable(0, H, 0, W, D, 2.2, "46637c", wall=c)
    with p(move(0, H + 1.55, 2.9), spin(-38), move(0, 0.9)): # a life ring
        ring = lambda r: [(r * math.cos(i * math.tau / 24), r * math.sin(i * math.tau / 24)) for i in range(24)]; o, q = ring(1.0), ring(0.55)
        for i in range(24):
            j = (i + 1) % 24; cc = "c4472d" if (i // 3) % 2 else WHITE
            p.quad((*q[i], 0.16), (*o[i], 0.16), (*o[j], 0.16), (*q[j], 0.16), cc); p.quad((*o[i], -0.1), (*o[j], -0.1), (*o[j], 0.16), (*o[i], 0.16), dark(cc, 0.1)); p.quad((*q[j], -0.1), (*q[i], -0.1), (*q[i], 0.16), (*q[j], 0.16), dark(cc, 0.2))

@make
def tiki(p):
    for a in (-1, 1):
        for b in (-1, 1): p.cyl(a * 2.4, 0, b * 2.4, 0.17, 2.9, "8a5a3a", n=9)
    p.box(0, 0, -0.3, 4.4, 2.6, 4.0, "d9a86c")
    with p(FRONT(3.4)):
        for k in range(11): p.box(-2.0 + k * 0.4, 0.1, 0, 0.1, 2.4, 0.06, "b98147", bev=0.01)
        p.door(0, 1.3, 2.0, "2a7f7a", arch=True); p.win(-1.55, 1.0, 0.7, 0.8); p.win(1.55, 1.0, 0.7, 0.8)
    for q, (y, w, h, c) in enumerate(((2.7, 7.0, 1.5, "dcb35c"), (3.75, 5.0, 1.3, "e6c274"), (4.65, 3.0, 1.35, "f0d38a"))): p.hip(0, y, 0, w - 0.5, w - 0.5, h, c, 0.25, 0.0 if q == 2 else 0.3)
    p.ball(0, 6.1, 0, 0.2, "c4472d", 8, 5); p.bulbs((-2.4, 2.75, 2.5), (2.4, 2.75, 2.5), 8, 0.3)

@make
def shack(p):
    W, D, H, c = 5.0, 4.2, 2.6, "6fa3b5"
    p.walls(0, 0, 0, W, H, D, c)
    with p(FRONT(D)): p.door(1.3, 1.0, 1.85, "c4472d"); p.win(-0.95, 0.85, 1.5, 1.1, shut="f3e8d0", box=["e4848e", "f6d68a"])
    for m in (LEFT(W), RIGHT(W), BACK(D)):
        with p(m): p.win(0, 0.95, 0.9, 1.0)
    p.gable(0, H, 0, W, D, 1.3, "f0dcb8", wall=c)
    with p(move(0, H + 0.6, 1.35), spin(-38), move(0, 0.55)): # a fish
        p.sheet([(-1.1, 0.05), (-0.6, 0.42), (0.1, 0.45), (0.6, 0.14), (1.15, 0.45), (1.0, 0.02), (1.15, -0.4), (0.6, -0.1), (0.1, -0.38), (-0.6, -0.34)], 0.14, "e07a2f", WHITE, z=-0.1, back=True); p.ball(-0.65, 0.12, 0.05, 0.08, INK, 6, 4)

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.startswith("-")]
    for name, f in MADE.items():
        if want and name not in want: continue
        p = Paper(sum(map(ord, name))); f(p); t, lo, hi = p.save(os.path.join(OUT, "b_%s.glb" % name))
        print("%-10s %5d triangles  %s to %s" % (name, t, np.round(lo, 1), np.round(hi, 1)))
