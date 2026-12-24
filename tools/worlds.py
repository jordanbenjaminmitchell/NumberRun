"""Paint the worlds, monsters, buddies, blocks and lighting. Needs cairocffi, NumPy, SciPy and Pillow."""
import math, random
from pathlib import Path
import cairocffi as cairo
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
root = Path(__file__).resolve().parents[1]
out = root / "art"
W = 2048
INK = (35, 32, 74)

def rgb(h): return tuple(int(h[i:i+2], 16) / 255 for i in (0, 2, 4)) if isinstance(h, str) else h
def mix(a, b, t): a, b = rgb(a), rgb(b); return tuple(x + (y - x) * t for x, y in zip(a, b))
def lite(c, t=.35): return mix(c, "ffffff", t)
def dark(c, t=.35): return mix(c, "1b1440", t)

class Layer:
    """A picture that wraps left to right."""
    def __init__(s, w, h, seed=1, haze=None):
        s.w, s.h = w, h
        s.f = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); s.c = cairo.Context(s.f); s.r = random.Random(seed); s.haze = haze
    def col(s, c): return mix(c, *s.haze) if s.haze else rgb(c)
    def wrap(s, fn, x, reach=260):
        for o in (0, -s.w, s.w):
            if -reach < x + o < s.w + reach:
                s.c.save(); s.c.translate(x + o, 0); fn(); s.c.restore()
    def fill(s, c, box=None, keep=False):
        """Light from the top left, shade at the bottom right."""
        c = s.col(c)
        x0, y0, x1, y1 = box or s.c.fill_extents()
        g = cairo.LinearGradient(x0, y0, x0 + (x1 - x0) * .55, y1)
        g.add_color_stop_rgb(0, *lite(c, .28)); g.add_color_stop_rgb(.45, *c); g.add_color_stop_rgb(1, *dark(c, .26))
        s.c.set_source(g)
        s.c.fill_preserve() if keep else s.c.fill()
    def ball(s, x, y, r, c, ry=None):
        c = s.col(c); s.c.save(); s.c.translate(x, y); s.c.scale(1, (ry or r) / r)
        g = cairo.RadialGradient(-r * .35, -r * .4, r * .08, 0, 0, r)
        g.add_color_stop_rgb(0, *lite(c, .5)); g.add_color_stop_rgb(.45, *c); g.add_color_stop_rgb(1, *dark(c, .3))
        s.c.set_source(g); s.c.arc(0, 0, r, 0, math.tau); s.c.fill(); s.c.restore()
    def poly(s, pts, c):
        s.c.new_path()
        for p in pts: s.c.line_to(*p)
        s.c.close_path(); s.fill(c)
    def rr(s, x, y, w, h, r, c):
        k = s.c; k.new_path()
        for cx, cy, a in ((x+w-r, y+r, -1), (x+w-r, y+h-r, 0), (x+r, y+h-r, 1), (x+r, y+r, 2)): k.arc(cx, cy, r, a*math.pi/2, (a+1)*math.pi/2)
        k.close_path(); s.fill(c)
    def line(s, pts, w, c, a=1):
        s.c.set_line_width(w); s.c.set_line_cap(cairo.LINE_CAP_ROUND); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.new_path()
        for p in pts: s.c.line_to(*p)
        s.c.set_source_rgba(*s.col(c), a); s.c.stroke()
    def hills(s, base, amps, c, rim=.35):
        """Rolling ground that lines up at the seam."""
        ph = [s.r.uniform(0, 6.3) for _ in amps]
        y = lambda x: base - sum(a * math.sin(math.tau * x * (i + 1) / s.w * m + ph[i]) for i, (a, m) in enumerate(amps))
        s.c.new_path(); s.c.move_to(0, s.h)
        for x in range(0, s.w + 9, 8): s.c.line_to(x, y(x))
        s.c.line_to(s.w, s.h); s.c.close_path()
        c = s.col(c); top = base - sum(abs(a) for a, _ in amps)
        g = cairo.LinearGradient(0, top, 0, s.h); g.add_color_stop_rgb(0, *lite(c, .22)); g.add_color_stop_rgb(.5, *c); g.add_color_stop_rgb(1, *dark(c, .22))
        s.c.set_source(g); s.c.fill()
        s.c.new_path()
        for x in range(0, s.w + 9, 8): s.c.line_to(x, y(x) + 3)
        s.c.set_source_rgba(1, 1, 1, rim); s.c.set_line_width(6); s.c.stroke()
        return y
    def img(s):
        a = np.ndarray((s.h, s.w, 4), np.uint8, s.f.get_data()).copy(); b = a.astype(np.float32); al = np.maximum(b[..., 3:], 1)
        b[..., :3] = b[..., :3] * 255 / al
        return Image.fromarray(np.clip(b[..., [2, 1, 0, 3]], 0, 255).astype(np.uint8))
    def save(s, name): s.img().save(out / f"{name}.png")

def sky(name, stops, extra=None):
    l = Layer(1600, 900, 5); g = cairo.LinearGradient(0, 0, 0, 900)
    for t, c in stops: g.add_color_stop_rgb(t, *rgb(c))
    l.c.set_source(g); l.c.paint()
    if extra: extra(l)
    l.img().convert("RGB").save(out / f"{name}_sky.png")
def glow(l, x, y, r, c, a=.8):
    g = cairo.RadialGradient(x, y, 0, x, y, r); g.add_color_stop_rgba(0, *rgb(c), a); g.add_color_stop_rgba(1, *rgb(c), 0)
    l.c.set_source(g); l.c.arc(x, y, r, 0, math.tau); l.c.fill()
def cloud(l, x, y, k, c="ffffff", a=.9):
    l.c.push_group()
    for dx, dy, r in ((-70, 8, 34), (-32, -16, 46), (18, -26, 54), (64, -4, 40), (0, 12, 44)): l.ball(x + dx * k, y + dy * k, r * k, c)
    l.c.pop_group_to_source(); l.c.paint_with_alpha(a)

def tree(l, x, y, k, leaf, trunk="8a5a3c"):
    def f():
        l.poly([(-9*k, y), (-6*k, y-70*k), (6*k, y-70*k), (11*k, y)], trunk)
        for dx, dy, r in ((-26, -84, 32), (26, -88, 32), (0, -70, 30), (0, -116, 38)): l.ball(dx*k, y + dy*k, r*k, leaf)
    l.wrap(f, x)
def pine(l, x, y, k, c, snow=True):
    def f():
        l.poly([(-7*k, y), (-7*k, y-26*k), (7*k, y-26*k), (7*k, y)], "7a5138")
        for i, (w, b, t) in enumerate(((52, -20, -84), (42, -56, -118), (30, -94, -152))):
            l.poly([(-w*k, y+b*k), (0, y+t*k), (w*k, y+b*k)], c)
            if snow: l.poly([(-w*.5*k, y+(b+t)/2*k), (0, y+t*k), (w*.5*k, y+(b+t)/2*k), (w*.2*k, y+(b+t)/2*k-7*k), (0, y+(b+t)/2*k+5*k), (-w*.2*k, y+(b+t)/2*k-7*k)], "f6fbff")
    l.wrap(f, x)
def peaks(l, c, tip, n=9, hi=(150, 270)):
    for i in range(n):
        x = i * W / n + l.r.uniform(-40, 40); h = l.r.uniform(*hi); w = l.r.uniform(150, 230)
        def f():
            l.poly([(-w, l.h), (0, l.h - h), (w, l.h)], c)
            l.c.set_source_rgba(*dark(l.col(c), .25), .45); l.c.move_to(0, l.h-h); l.c.line_to(w, l.h); l.c.line_to(w*.1, l.h); l.c.line_to(-w*.06, l.h-h*.55); l.c.fill()
            if tip: l.poly([(-w*.27, l.h-h*.73), (0, l.h-h), (w*.27, l.h-h*.73), (w*.12, l.h-h*.78), (0, l.h-h*.68), (-w*.12, l.h-h*.78)], tip)
        l.wrap(f, x)
def spread(l, n, jitter=.3):
    return [(i + .5 + l.r.uniform(-jitter, jitter)) * W / n for i in range(n)]
def flower(l, x, y, k, c):
    def f():
        l.line([(0, y), (2*k, y-24*k)], 4*k, "3f9b46")
        for i in range(5): a = math.tau*i/5; l.ball(2*k+math.cos(a)*8*k, y-26*k+math.sin(a)*8*k, 7*k, c)
        l.ball(2*k, y-26*k, 5*k, "ffd23f")
    l.wrap(f, x)

def ground(name, base, top, detail, cap=22):
    l = Layer(W, 300, 9); g = cairo.LinearGradient(0, 0, 0, 300)
    g.add_color_stop_rgb(0, *lite(base, .12)); g.add_color_stop_rgb(.35, *rgb(base)); g.add_color_stop_rgb(1, *dark(base, .4)); l.c.set_source(g); l.c.paint()
    detail(l); l.c.new_path(); l.c.move_to(0, 0)
    n = 32
    for i in range(n):
        x = i * W / n; d = cap + 9 * math.sin(i * 2.4); l.c.line_to(x, cap) if i == 0 else None
        l.c.curve_to(x + 8, cap + d, x + W/n - 8, cap + d, x + W/n, cap)
    l.c.line_to(W, 0); l.c.close_path(); l.fill(top, (0, -20, 0, cap * 2.6))
    l.c.set_source_rgba(1, 1, 1, .4); l.c.rectangle(0, 0, W, 5); l.c.fill(); l.save(name + "_ground")
def pebbles(c, n=70, lo=5, hi=16):
    def f(l):
        for _ in range(n):
            x, y, r = l.r.uniform(0, W), l.r.uniform(70, 280), l.r.uniform(lo, hi); l.wrap(lambda: l.ball(0, y, r, c, r*.65), x, 40)
    return f
H = 460
def make(name, haze, far, mid, near):
    for part, fn, hz, sd in (("far", far, .52, 3), ("mid", mid, .2, 7), ("near", near, 0, 11)):
        l = Layer(W, H, sd, (haze, hz) if hz else None); fn(l); l.save(f"{name}_{part}")

# --- Meadow
sky("meadow", [(0, "3aa5f5"), (.6, "a9e3ff"), (1, "fdf7d8")], lambda l: (glow(l, 1230, 210, 330, "fff3b0"), l.ball(1230, 210, 70, "ffe066"), [cloud(l, x, y, k) for x, y, k in ((240, 170, 1.1), (640, 280, .8), (960, 130, .9), (1450, 330, .8))]))
def m_mid(l):
    y = l.hills(330, [(38, 1), (22, 1)], "8fd672")
    for x in spread(l, 5): tree(l, x, y(x % W) + 10, l.r.uniform(.8, 1.15), l.r.choice(["4fae52", "6cc257", "3f9f5c"]))
    bx = 1150
    def barn(): l.poly([(-60, 330), (-60, 250), (0, 205), (60, 250), (60, 330)], "e2574c"); l.poly([(-70, 254), (0, 196), (70, 254), (60, 262), (0, 212), (-60, 262)], "fff1e0"); l.rr(-20, 275, 40, 55, 5, "7a3b32")
    l.wrap(barn, bx); l.hills(385, [(20, 1), (14, 2)], "62c05b")
def m_near(l):
    for x in spread(l, 9): l.wrap(lambda: [l.ball(dx, 440 + dy, r, "3f9f4f") for dx, dy, r in ((-34, 6, 30), (30, 8, 32), (0, -8, 38))], x)
    for x in spread(l, 26): flower(l, x, 458, l.r.uniform(.8, 1.2), l.r.choice(["ff6b8b", "ffffff", "b67cff", "ff9f43"]))
make("meadow", "cdeeff", lambda l: (peaks(l, "6fa8d6", "ffffff"), l.hills(400, [(26, 1), (14, 2)], "7fc99a")), m_mid, m_near)
ground("meadow", "a8713f", "5fc454", pebbles("c99a66"))

# --- Ocean
def rays(l):
    for x in range(0, 1600, 210):
        g = cairo.LinearGradient(0, 0, 0, 800); g.add_color_stop_rgba(0, 1, 1, 1, .3); g.add_color_stop_rgba(1, 1, 1, 1, 0)
        l.c.set_source(g); l.c.move_to(x, 0); l.c.line_to(x + 80, 0); l.c.line_to(x - 60, 800); l.c.line_to(x - 260, 800); l.c.fill()
sky("ocean", [(0, "4fe0e8"), (.45, "1e9fd6"), (1, "1b5fb0")], rays)
def weed(l, x, y, h, c, w=13):
    ph = l.r.uniform(0, 6); l.wrap(lambda: l.line([(math.sin(i * .7 + ph) * 13, y - h * i / 12) for i in range(13)], w, c), x)
def coral(l, x, y, k, c):
    def br(px, py, a, n, t):
        q = (px + math.cos(a) * n, py + math.sin(a) * n); l.line([(px, py), q], t, c); l.ball(*q, t * .62, lite(c, .15))
        if t > 8 * k: br(*q, a - .5, n * .74, t * .72); br(*q, a + .5, n * .74, t * .72)
    l.wrap(lambda: br(0, y, -math.pi / 2, 46 * k, 20 * k), x)
def o_mid(l):
    l.hills(360, [(34, 1), (18, 2)], "3f8fb8")
    for x in spread(l, 8): coral(l, x, 400, l.r.uniform(.9, 1.4), l.r.choice(["ff7a8a", "ffa552", "c77dff"]))
    def ship(): l.poly([(-130, 330), (150, 300), (110, 400), (-90, 400)], "8a6242"); l.line([(0, 320), (-14, 170)], 12, "7a5236"); l.poly([(-8, 180), (84, 236), (-2, 280)], "f4e6c8"); [l.ball(dx, 350 - dx * .06, 13, "2c4a66") for dx in (-60, 0, 60)]
    l.wrap(ship, 1050); l.hills(415, [(16, 1), (10, 3)], "58a8b8")
def o_near(l):
    for x in spread(l, 14): weed(l, x, 462, l.r.uniform(70, 170), l.r.choice(["2fa866", "49c07a", "208a5e"]))
    for x in spread(l, 7): coral(l, x, 462, l.r.uniform(.7, 1), l.r.choice(["ff5d7a", "ff9a3d", "b45cff", "ffd23f"]))
    for x in spread(l, 9): l.wrap(lambda: l.ball(0, 452, 24, "8596b8", 18), x)
make("ocean", "2fa8d8", lambda l: (peaks(l, "2673ae", None, 8, (120, 230)), [weed(l, x, 470, l.r.uniform(180, 330), "2b86a8", 20) for x in spread(l, 16)]), o_mid, o_near)
ground("ocean", "e6bd78", "ffe2a0", pebbles("fff2d0", 90, 4, 12), 14)

# --- Candy
sky("candy", [(0, "ff9ad5"), (.55, "ffd3ea"), (1, "fff4d6")], lambda l: (glow(l, 1200, 230, 300, "ffffff", .7), [cloud(l, x, y, k, c) for x, y, k, c in ((250, 170, 1.2, "ffffff"), (700, 270, .9, "ffe3f3"), (1080, 140, 1, "ffffff"), (1420, 300, .9, "e6dcff"))]))
def scoop(l, x, k):
    c = l.r.sample(["ffb3d1", "b8f0d0", "fff0c0", "c9a6ff", "ff8fc0"], 2)
    l.wrap(lambda: (l.ball(0, 440, 130 * k, c[0]), l.ball(0, 440 - 150 * k, 96 * k, c[1]), l.ball(0, 440 - 262 * k, 20 * k, "e8334a")), x)
def lolly(l, x, y, k, c):
    def f():
        l.line([(0, y), (0, y - 130 * k)], 11 * k, "fffaf0"); l.ball(0, y - 160 * k, 46 * k, c)
        l.line([(math.cos(t * .5) * t * 2.0 * k, y - 160 * k + math.sin(t * .5) * t * 2.0 * k) for t in range(0, 20)], 8 * k, "ffffff", .85)
    l.wrap(f, x)
def drop(l, x, y, r, c):
    def f(): l.c.new_path(); l.c.move_to(-r, y); l.c.curve_to(-r, y - r * 1.9, r, y - r * 1.9, r, y); l.c.close_path(); l.fill(c); l.c.set_source_rgba(1, 1, 1, .5); l.c.arc(-r * .35, y - r * .9, r * .16, 0, 7); l.c.fill()
    l.wrap(f, x)
def cane(l, x, y, k):
    def f():
        p = [(0, y), (0, y - 90 * k)] + [(22 * k - math.cos(a / 8 * math.pi) * 22 * k, y - 90 * k - math.sin(a / 8 * math.pi) * 22 * k) for a in range(9)] + [(44 * k, y - 76 * k)]
        l.line(p, 17 * k, "ffffff"); l.c.save(); l.c.set_dash([10 * k, 12 * k]); l.c.set_line_cap(cairo.LINE_CAP_BUTT); l.c.set_line_width(17 * k); l.c.new_path(); [l.c.line_to(*q) for q in p]; l.c.set_source_rgb(*rgb("ee3b55")); l.c.stroke(); l.c.restore()
    l.wrap(f, x)
def c_mid(l):
    l.hills(350, [(34, 1), (20, 2)], "ffa8cf")
    for x in spread(l, 9): lolly(l, x, 400, l.r.uniform(.8, 1.2), l.r.choice(["ff5fa2", "7ad7f0", "ffb347", "a57bff", "6fdc8c"]))
    l.hills(405, [(16, 1), (12, 3)], "c9f2d9")
def c_near(l):
    for x in spread(l, 15): drop(l, x, 462, l.r.uniform(20, 38), l.r.choice(["ff5c7a", "5cc8ff", "ffd23f", "7be07b", "b77bff"]))
    for x in spread(l, 6): cane(l, x, 464, l.r.uniform(.9, 1.2))
make("candy", "ffd9ec", lambda l: [scoop(l, x, l.r.uniform(.7, 1.15)) for x in spread(l, 8)], c_mid, c_near)
ground("candy", "7b4a2e", "ff9ccb", pebbles("ffd9a0", 60, 4, 9), 30)

# --- Space
def stars(l):
    glow(l, 420, 330, 420, "8a4fff", .4); glow(l, 1150, 180, 380, "2f7fff", .35)
    for _ in range(330): x, y, r = l.r.uniform(0, 1600), l.r.uniform(0, 900), l.r.choice([1.2, 1.6, 2.2, 3.4]); l.c.set_source_rgba(1, 1, 1, l.r.uniform(.5, 1)); l.c.arc(x, y, r, 0, 7); l.c.fill()
    l.ball(1230, 240, 96, "ff9d5c"); l.c.save(); l.c.translate(1230, 240); l.c.rotate(-.35); l.c.scale(1, .28); l.c.set_line_width(20); l.c.set_source_rgba(1, .9, .7, .9); l.c.arc(0, 0, 160, -.35, math.pi + .35); l.c.stroke(); l.c.restore(); l.ball(330, 180, 40, "7ad7f0")
sky("space", [(0, "120b35"), (.6, "35207a"), (1, "7a4fc0")], stars)
def rocket(l, x, y, k):
    def f():
        l.poly([(-30*k, y), (-52*k, y+4*k), (-26*k, y-54*k)], "e8334a"); l.poly([(30*k, y), (52*k, y+4*k), (26*k, y-54*k)], "e8334a")
        l.c.new_path(); l.c.move_to(-28*k, y-4*k); l.c.curve_to(-46*k, y-110*k, -14*k, y-160*k, 0, y-184*k); l.c.curve_to(14*k, y-160*k, 46*k, y-110*k, 28*k, y-4*k); l.c.close_path(); l.fill("f2f4ff"); l.ball(0, y-104*k, 17*k, "39b8ff")
    l.wrap(f, x)
def dome(l, x, y, r):
    def f(): l.ball(0, y, r, "9adfff"); l.rr(-r*1.1, y, r*2.2, 40, 8, "8f86b8"); [l.ball(dx*r*.6, y+16, 7, "ffe066") for dx in (-1, 0, 1)]
    l.wrap(f, x)
def crystal(l, x, y, k, c):
    l.wrap(lambda: [l.poly([(dx*k-w*k, y), (dx*k-w*.8*k, y-h*k*.75), (dx*k, y-h*k), (dx*k+w*.8*k, y-h*k*.72), (dx*k+w*k, y)], c) for dx, w, h in ((-22, 12, 58), (22, 12, 50), (0, 15, 88))], x)
def s_mid(l):
    y = l.hills(360, [(30, 1), (20, 2)], "7a63b8")
    for x in (300, 1500): rocket(l, x, 380, 1)
    for x in (780, 1050, 1900): dome(l, x, 372, l.r.uniform(50, 74))
    l.hills(410, [(14, 1), (12, 3)], "9a84cc")
def s_near(l):
    for x in spread(l, 9): crystal(l, x, 464, l.r.uniform(.6, 1), l.r.choice(["4fe3d6", "ff6fcf", "8f9bff"]))
    for x in spread(l, 10): l.wrap(lambda: l.ball(0, 454, 26, "a99bd0", 18), x)
make("space", "3a2480", lambda l: peaks(l, "4e3aa0", "8d78d8", 9, (110, 230)), s_mid, s_near)
def craters(l):
    for _ in range(26):
        x, y, r = l.r.uniform(0, W), l.r.uniform(80, 270), l.r.uniform(16, 44)
        def f(): l.c.save(); l.c.translate(0, y); l.c.scale(1, .42); l.c.arc(0, 0, r, 0, 7); l.c.set_source_rgba(*rgb("54478a"), .8); l.c.fill(); l.c.arc(0, r*.22, r, .3, 2.8); l.c.set_line_width(6); l.c.set_source_rgba(1, 1, 1, .35); l.c.stroke(); l.c.restore()
        l.wrap(f, x, 60)
ground("space", "8a7cba", "c3b8e8", craters, 12)

# --- Clock town
sky("town", [(0, "3d3a9c"), (.5, "b066b8"), (.85, "ff9f7a"), (1, "ffd9a0")], lambda l: (glow(l, 1180, 560, 420, "ffdf9a", .8), l.ball(1180, 560, 74, "fff0b8"), [cloud(l, x, y, k, "ffc9d6", .6) for x, y, k in ((260, 220, 1.1), (760, 150, .9), (1340, 260, 1))]))
def house(l, x, y, w, h, c, roof, lit="ffe28a"):
    def f():
        l.rr(-w/2, y-h, w, h, 4, c); l.poly([(-w/2-14, y-h+6), (0, y-h-w*.55), (w/2+14, y-h+6)], roof)
        for r in range(int(h // 62)):
            for q in (-1, 1): l.rr(q*w*.24-13, y-h+22+r*58, 26, 32, 5, lit)
        l.rr(-14, y-42, 28, 42, 6, "6b4332")
    l.wrap(f, x)
def t_mid(l):
    cs = ["f0a36b", "e87d7d", "8fb7d9", "f2cf8a", "b99be0"]; rf = ["a3435a", "5b4a8a", "8a4a3a"]
    for x in spread(l, 12, .1): house(l, x, 425, l.r.uniform(110, 150), l.r.uniform(110, 190), l.r.choice(cs), l.r.choice(rf))
    def tower():
        l.rr(-48, 130, 96, 300, 6, "d9b48f"); l.poly([(-62, 136), (0, 30), (62, 136)], "5b4a8a"); l.ball(0, 192, 38, "fffaf0"); l.line([(0, 192), (0, 166)], 6, "2a2350"); l.line([(0, 192), (18, 200)], 7, "2a2350")
    l.wrap(tower, 900); l.hills(430, [(4, 1)], "6a5a8a", .15)
def t_near(l):
    for x in spread(l, 7, .1):
        def lamp(): l.line([(0, 462), (0, 330)], 9, "2f2a52"); glow(l, 0, 318, 70, "ffe08a", .6); l.ball(0, 318, 19, "fff0b0")
        l.wrap(lamp, x)
    for x in spread(l, 12): l.wrap(lambda: [l.ball(dx, 448, 25, "3f7a68") for dx in (-28, 0, 28)], x)
def skyline(l):
    for x in spread(l, 26, .3):
        w, h = l.r.uniform(50, 100), l.r.uniform(120, 320); l.wrap(lambda: (l.rr(-w/2, H-h, w, h, 3, "4a3f8c"), [l.rr(q*w*.25-5, H-h+16+r*30, 10, 14, 2, "ffd98a") for r in range(int(h//34)) for q in (-1, 1) if l.r.random() > .4]), x)
make("town", "9a5fae", skyline, t_mid, t_near)
def cobbles(l):
    for r in range(8):
        for i in range(44):
            x = (i + (r % 2) * .5) * W / 44; c = l.r.choice(["8d86ad", "7c759e", "9a93ba"]); l.wrap(lambda: l.rr(-21, 28 + r * 34, 42, 29, 9, c), x, 40)
ground("town", "4f4874", "c9c2e0", cobbles, 9)

# --- Snow
def aurora(l):
    for i, c in enumerate(("7dffcf", "8fb8ff", "d79bff")):
        for x in range(0, 1600, 10):
            y = 190 + i * 40 + math.sin(x / 190 + i) * 46; g = cairo.LinearGradient(0, y - 130, 0, y + 30); g.add_color_stop_rgba(0, *rgb(c), 0); g.add_color_stop_rgba(.8, *rgb(c), .28); g.add_color_stop_rgba(1, *rgb(c), 0); l.c.set_source(g); l.c.rectangle(x, y - 130, 10, 160); l.c.fill()
sky("snow", [(0, "3f7fd0"), (.55, "a8d8ff"), (1, "f4fbff")], aurora)
def igloo(l, x, y, r):
    l.wrap(lambda: (l.ball(0, y, r, "e4f3ff"), l.ball(r*.55, y+4, r*.42, "cfe6fb"), l.ball(r*.6, y+10, r*.27, "3a5a8c"), [l.line([(-r*.8, y-r*q), (r*.8, y-r*q)], 3, "a8cbe8", .7) for q in (.25, .5)]), x)
def sn_mid(l):
    y = l.hills(350, [(34, 1), (18, 2)], "d6ebfb", .8)
    for x in spread(l, 9): pine(l, x, y(x % W) + 22, l.r.uniform(.8, 1.2), l.r.choice(["2f8a72", "3b9b80"]))
    for x in (620, 1660): igloo(l, x, 400, 72)
    l.hills(415, [(14, 1), (10, 3)], "eef8ff", .9)
def sn_near(l):
    for x in spread(l, 6): pine(l, x, 466, l.r.uniform(.6, .85), "2c7f6a")
    def man(): l.ball(0, 440, 30, "ffffff"); l.ball(0, 396, 22, "ffffff"); l.ball(-7, 392, 3.4, "2a2350"); l.ball(8, 392, 3.4, "2a2350"); l.poly([(0, 398), (24, 402), (0, 405)], "ff8a3d"); l.line([(-19, 414), (19, 414)], 8, "e8334a")
    for x in (400, 1420): l.wrap(man, x)
    for x in spread(l, 12): l.wrap(lambda: l.ball(0, 460, 42, "f4fbff", 20), x)
make("snow", "bfe2fb", lambda l: peaks(l, "7fa9d8", "ffffff", 9, (190, 330)), sn_mid, sn_near)
ground("snow", "9cc8ea", "ffffff", pebbles("d5ecfb", 60, 6, 20), 26)

# --- Lighting for the painted digits, blocks and balls
def bevel(mask, width, strength=1.0):
    """Round the edges of a flat shape: returns an overlay of highlights and shade."""
    m = np.asarray(mask, np.float32) / 255; d = ndimage.distance_transform_edt(m > .5)
    h = np.sqrt(np.clip(1 - (1 - np.clip(d / width, 0, 1)) ** 2, 0, 1)) * width; h = ndimage.gaussian_filter(h, 4)
    gy, gx = np.gradient(h); n = np.sqrt(gx**2 + gy**2 + 1); L = np.array([-.5, -.68, .54]); lam = (-gx * L[0] - gy * L[1] + L[2]) / n
    spec = np.clip((-gx * -.36 - gy * -.5 + .79) / n, 0, 1) ** 40; v = (lam - .54) * strength
    a = np.clip(np.where(v > 0, v * .75, -v * .62), 0, .62) ; a = np.maximum(a, spec * .75 * (d < width * 1.05)); w = (v > 0) | (spec > .3)
    o = np.zeros(m.shape + (4,), np.uint8); o[..., :3] = np.where(w[..., None], 255, np.array([28, 16, 66])); o[..., 3] = (a * m * 255).astype(np.uint8)
    return Image.fromarray(o)
for n in list("0123456789") + ["clock"]:
    bevel(Image.open(out / f"mask_{n}.png").split()[3], 46 if n != "clock" else 26, 1 if n != "clock" else .8).save(out / f"gloss_{n}.png")
def solid(shape, c, size=256, width=30):
    l = Layer(size, size); shape(l.c); l.c.set_source_rgb(1, 1, 1); l.c.fill(); m = l.img().split()[3]
    big = m.filter(ImageFilter.MaxFilter(13)); base = Image.new("RGBA", m.size, INK + (0,)); base.putalpha(big)
    f = Image.new("RGBA", m.size, tuple(int(v * 255) for v in rgb(c)) + (255,)); f.putalpha(m); base = Image.alpha_composite(base, f); return Image.alpha_composite(base, bevel(m, width))
def rbox(x, y, w, h, r):
    def f(c):
        for cx, cy, a in ((x+w-r, y+r, -1), (x+w-r, y+h-r, 0), (x+r, y+h-r, 1), (x+r, y+r, 2)): c.arc(cx, cy, r, a*math.pi/2, (a+1)*math.pi/2)
        c.close_path()
    return f
def disc(x, y, r): return lambda c: c.arc(x, y, r, 0, math.tau)
for name, c in (("plus", "1f7bf2"), ("plus_off", "8a8799")): solid(rbox(14, 14, 228, 228, 50), c).save(out / f"{name}.png")
for name, c in (("minus", "f0651a"), ("minus_off", "8a8799")): solid(disc(128, 128, 114), c).save(out / f"{name}.png")
solid(disc(64, 64, 54), "ffffff", 128, 50).save(out / "ball.png"); solid(rbox(10, 10, 108, 108, 16), "ffffff", 128, 14).save(out / "box.png")
for n, c in (("penny", "c8743c"), ("silver", "c3cad6")):
    a = solid(disc(128, 128, 114), c, 256, 12); b = solid(disc(128, 128, 88), c, 256, 6); a.alpha_composite(b); a.save(out / f"{n}.png")
def soft(name, w, h, blur, c, a):
    m = Image.new("L", (w, h), 0); p = Image.new("L", (w - blur * 4, h - blur * 4), 0)
    from PIL import ImageDraw; ImageDraw.Draw(p).ellipse((0, 0, p.width - 1, p.height - 1), fill=a); m.paste(p, (blur * 2, blur * 2)); o = Image.new("RGBA", (w, h), c + (0,)); o.putalpha(m.filter(ImageFilter.GaussianBlur(blur))); o.save(out / f"{name}.png")
soft("shadow", 256, 96, 12, (20, 12, 50), 150); soft("puff", 128, 128, 14, (255, 255, 255), 235)
def gate(name, c):
    l = Layer(280, 400); [l.rr(x, 110, 40, 284, 12, c) for x in (24, 216)]
    for x in (24, 216):
        for y in range(150, 390, 44): l.line([(x + 6, y), (x + 34, y)], 4, dark(c, .5), .35)
        l.ball(x + 20, 108, 28, "ffd23f")
    im = l.img(); m = im.split()[3].point(lambda v: 255 if v > 120 else 0); o = Image.new("RGBA", im.size, INK + (0,)); o.putalpha(m.filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(1))); Image.alpha_composite(o, im).save(out / f"{name}.png")
gate("gate", "9a63e8"); gate("gate_open", "ffc21f")

# --- Monsters and buddies, one per world
def finish(l, name, ring=9):
    im = l.img(); m = im.split()[3].point(lambda v: 255 if v > 110 else 0); o = Image.new("RGBA", im.size, INK + (0,)); o.putalpha(m.filter(ImageFilter.MaxFilter(ring)).filter(ImageFilter.GaussianBlur(1))); Image.alpha_composite(o, im).save(out / f"{name}.png")
def eye(l, x, y, r, look=(-.25, .1)): l.ball(x, y, r, "ffffff"); l.ball(x + look[0]*r, y + look[1]*r, r*.52, "231c4a"); l.c.set_source_rgb(1, 1, 1); l.c.arc(x + look[0]*r - r*.16, y + look[1]*r - r*.2, r*.16, 0, 7); l.c.fill()
MON = dict(meadow="6cc648", ocean="22b5b0", candy="ff74b8", space="8b6cf0", town="f0923a", snow="6fb4ee")
for i, (w, c) in enumerate(MON.items()):
    l = Layer(320, 320, i + 2)
    if w in ("meadow", "town"): [l.poly([(160 + s*44, 84), (160 + s*86, 14), (160 + s*98, 108)], "fff1d0") for s in (-1, 1)]
    if w == "ocean": [l.poly([(160 + s*96, 130), (160 + s*156, 84), (160 + s*146, 176), (160 + s*104, 196)], "ff9a5c") for s in (-1, 1)]; l.poly([(120, 74), (160, 8), (200, 74)], "ff9a5c")
    if w == "space": [(l.line([(160 + s*30, 84), (160 + s*58, 26)], 9, c), l.ball(160 + s*58, 24, 15, "7dffcf")) for s in (-1, 1)]
    if w == "candy": [l.ball(160 + d*30, 66 - (d == 0)*14, 25, q) for d, q in ((-1, "fff0c0"), (1, "b8f0d0"), (0, "ffffff"))]; l.ball(160, 28, 13, "e8334a")
    if w == "snow": [l.poly([(100 + k*30, 84), (115 + k*30, 20 + abs(k-2)*14), (130 + k*30, 84)], "e8f7ff") for k in range(5)]
    for k in range(120):   # fur
        a = math.tau * k / 120; r = 112 + (k % 2) * 13 + l.r.uniform(-4, 4); l.c.line_to(160 + math.cos(a) * r, 184 + math.sin(a) * r * .98)
    l.c.close_path(); col = rgb(c); g = cairo.RadialGradient(118, 126, 12, 160, 184, 132); g.add_color_stop_rgb(0, *lite(col, .45)); g.add_color_stop_rgb(.5, *col); g.add_color_stop_rgb(1, *dark(col, .36)); l.c.set_source(g); l.c.fill()
    for _ in range(170):
        a, q = l.r.uniform(0, 6.28), 100 * math.sqrt(l.r.random()); x, y = 160 + math.cos(a)*q, 184 + math.sin(a)*q; l.line([(x, y), (x + l.r.uniform(-3, 3), y + 10)], 2.5, dark(col, .25) if l.r.random() > .5 else lite(col, .3), .35)
    l.ball(160, 236, 58, lite(col, .5), 44)
    if w in ("space",): eye(l, 160, 146, 46)
    elif w in ("meadow", "candy"): eye(l, 118, 152, 28); eye(l, 202, 152, 28); eye(l, 160, 112, 24)
    else: eye(l, 118, 142, 34); eye(l, 202, 142, 34)
    l.c.new_path(); l.c.move_to(104, 206); l.c.curve_to(120, 262, 200, 262, 216, 206); l.c.curve_to(190, 222, 130, 222, 104, 206); l.c.close_path(); l.c.set_source_rgb(*rgb("5a1838")); l.c.fill()
    l.ball(160, 242, 22, "ff6f8f", 10); [l.poly([(x-9, 216), (x+9, 216), (x, 234)], "ffffff") for x in (130, 190)]
    finish(l, f"monster_{w}", 11)
BUD = dict(meadow="fff4e6", ocean="ff8a5c", candy="ffd23f", space="7ee08a", town="b98a5e", snow="3a4a78")
for i, (w, c) in enumerate(BUD.items()):
    l = Layer(160, 170, i)
    if w == "meadow": [(l.ball(80 + s*20, 34, 13, c, 32), l.ball(80 + s*20, 38, 6, "ffb3c7", 22)) for s in (-1, 1)]
    if w == "ocean": [l.line([(80 + k*18, 118), (80 + k*24, 152)], 15, c) for k in (-2, -1, 0, 1, 2)]
    if w == "candy": [l.ball(80 + s*36, 54, 17, c) for s in (-1, 1)]
    if w == "space": [(l.line([(80 + s*14, 60), (80 + s*28, 22)], 6, c), l.ball(80 + s*28, 20, 9, "ffe066")) for s in (-1, 1)]
    if w == "town": [l.poly([(80 + s*16, 58), (80 + s*44, 28), (80 + s*48, 74)], c) for s in (-1, 1)]
    if w in ("town", "snow"): [l.ball(80 + s*48, 108, 14, dark(c, .15), 28) for s in (-1, 1)]
    if w in ("meadow", "candy", "space", "town", "snow"): [l.ball(80 + s*20, 154, 16, "ff9a3d" if w in ("town", "snow") else c, 10) for s in (-1, 1)]
    l.ball(80, 100, 50, c, 52)
    if w != "ocean": l.ball(80, 116, 32, lite(c, .6), 32)
    if w == "snow": l.ball(80, 92, 38, "ffffff", 30)
    eye(l, 62, 88, 14, (.2, .1)); eye(l, 98, 88, 14, (.2, .1))
    if w in ("town", "snow"): l.poly([(70, 100), (90, 100), (80, 116)], "ff9a3d")
    else: l.line([(70, 110), (76, 115), (84, 115), (90, 110)], 4, "5a2a3a")
    [l.ball(80 + s*34, 104, 7, "ff9db5", 5) for s in (-1, 1)]
    finish(l, f"buddy_{w}", 7)

# --- Puzzle machines
l = Layer(720, 60); l.rr(8, 16, 704, 28, 14, "c98a4b"); [l.line([(x, 24 + (x % 3) * 4), (x + 50, 25 + (x % 3) * 4)], 2, "8a5a2e", .5) for x in range(40, 660, 70)]; [l.ball(x, 30, 15, "ffd23f") for x in (24, 696)]; finish(l, "beam", 9)
l = Layer(200, 420); l.poly([(84, 40), (116, 40), (134, 380), (66, 380)], "8a63d6"); l.rr(14, 372, 172, 34, 14, "6b45b8"); l.ball(100, 44, 30, "ffd23f"); finish(l, "post", 9)
l = Layer(300, 80); l.c.new_path(); l.c.move_to(12, 14); l.c.curve_to(30, 78, 270, 78, 288, 14); l.c.close_path(); l.fill("ffc21f"); l.rr(6, 8, 288, 16, 8, "ffe07a"); finish(l, "pan", 9)
l = Layer(260, 140); l.rr(20, 30, 210, 80, 34, "4a5f8f"); l.rr(196, 20, 40, 100, 14, "ffc21f"); l.rr(70, 26, 18, 88, 8, "ffc21f"); l.ball(34, 70, 36, "3d4f7a"); finish(l, "barrel", 9)
l = Layer(140, 140); l.ball(70, 70, 58, "8a5a3c"); l.ball(70, 70, 42, "c98a4b"); [l.line([(70, 70), (70 + math.cos(a) * 46, 70 + math.sin(a) * 46)], 9, "8a5a3c") for a in [k * math.pi / 3 for k in range(6)]]; l.ball(70, 70, 15, "ffd23f"); finish(l, "wheel", 9)
l = Layer(120, 150); l.ball(60, 62, 48, "ff7a2e", 54); l.poly([(50, 126), (70, 126), (60, 112)], "e8590c"); finish(l, "balloon", 9)

# --- App logo: the number 1 with a backpack, heading down a winding road
from PIL import ImageDraw, ImageFont
N = 1024
def backdrop():
    l = Layer(N, N, 4); g = cairo.LinearGradient(0, 0, 0, 640); g.add_color_stop_rgb(0, *rgb("1e8df0")); g.add_color_stop_rgb(1, *rgb("bdeeff")); l.c.set_source(g); l.c.paint()
    for i in range(12):
        a = math.tau * i / 12 + .1; l.c.new_path(); l.c.move_to(700, 330); l.c.line_to(700 + math.cos(a) * 900, 330 + math.sin(a) * 900); l.c.line_to(700 + math.cos(a + .2) * 900, 330 + math.sin(a + .2) * 900); l.c.close_path(); l.c.set_source_rgba(1, .97, .7, .2); l.c.fill()
    glow(l, 700, 330, 330, "fff3b0", .9); l.ball(700, 330, 112, "ffd83d")
    for x, h, w in ((180, 330, 250), (430, 250, 210), (900, 300, 240)):
        l.poly([(x - w, 640), (x, 640 - h), (x + w, 640)], "6aa5dd"); l.poly([(x - w * .3, 640 - h * .7), (x, 640 - h), (x + w * .3, 640 - h * .7), (x + w * .1, 640 - h * .77), (x - w * .08, 640 - h * .66)], "ffffff")
    for y, c, k in ((560, "8fdc72", 60), (640, "5cc452", 40)):
        l.c.new_path(); l.c.move_to(0, N); [l.c.line_to(x, y - math.sin(x / 190 + y) * k) for x in range(0, N + 9, 8)]; l.c.line_to(N, N); l.c.close_path(); l.fill(c, (0, y - k, N, N))
    # The road winds from the front to the hills
    left, right = [], []
    for i in range(121):
        t = i / 120; y = 1040 - 455 * t ** .8; w = 300 * (1 - t) ** 1.7 + 12; x = 512 + math.sin(t * 7.2) * 190 * (1 - t) ** .5 * t ** .4 + 150 * t; left.append((x - w, y)); right.append((x + w, y))
    for grow, c in ((14, "b9802f"), (0, "ffcf57")):
        l.c.new_path(); [l.c.line_to(x - grow * (1 - i / 125), y) for i, (x, y) in enumerate(left)]; [l.c.line_to(x + grow * (1 - (120 - i) / 125), y) for i, (x, y) in enumerate(reversed(right))]; l.c.close_path(); l.c.set_source_rgb(*rgb(c)); l.c.fill()
    for i in range(3, 112, 10):
        a, b = i, i + 5; p, q = ((left[a][0] + right[a][0]) / 2, left[a][1]), ((left[b][0] + right[b][0]) / 2, left[b][1]); l.line([p, q], max(3, (right[a][0] - left[a][0]) * .035), "ffffff", .95)
    return l.img()
def hero():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); font = ImageFont.truetype(str(root / "fonts/Fredoka-SemiBold.ttf"), 800)
    def glyph(extra):
        m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).text((520, 470), "1", fill=255, font=font, anchor="mm", stroke_width=14 + extra); return m
    m = glyph(0); box = m.getbbox(); x0, y0, x1, y1 = box; stem = x1 - 62
    back = Layer(N, N, 3)
    back.line([(stem - 34, y1 - 30), (stem - 112, y1 + 62), (stem - 134, y1 + 88)], 34, "23204a"); back.line([(stem + 6, y1 - 30), (stem + 62, y1 + 48), (stem + 78, y1 + 92)], 34, "23204a")
    back.ball(stem - 118, y1 + 92, 52, "2e6bff", 36); back.ball(stem + 100, y1 + 92, 52, "2e6bff", 36)
    back.line([(stem - 20, 520), (x0 - 70, 560)], 30, "23204a"); back.ball(x0 - 78, 562, 40, "ffffff")
    back.line([(stem, 520), (x1 + 118, 420)], 30, "23204a"); back.ball(x1 + 126, 410, 40, "ffffff")
    pack = Layer(N, N, 3); pack.rr(x0 - 66, 392, 200, 270, 66, "12a594"); pack.rr(x0 - 90, 520, 130, 118, 34, "0d8f80"); pack.rr(x0 - 40, 356, 120, 60, 28, "ff9f1c"); pack.ball(x0 - 26, 578, 13, "ffd23f")
    def ring(layer, r):
        k = layer.split()[3].point(lambda v: 255 if v > 110 else 0).resize((N // 2, N // 2)).filter(ImageFilter.MaxFilter(r)).resize((N, N), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.5)); o = Image.new("RGBA", (N, N), INK + (0,)); o.putalpha(k); return o
    for part in (pack.img(), back.img()): im = Image.alpha_composite(Image.alpha_composite(im, ring(part, 9)), part)
    e = Image.new("RGBA", (N, N), INK + (0,)); e.putalpha(glyph(20)); im = Image.alpha_composite(im, e)
    f = Image.new("RGBA", (N, N), (255, 74, 84, 255)); f.putalpha(m); im = Image.alpha_composite(im, f); im = Image.alpha_composite(im, bevel(m, 84))
    front = Layer(N, N, 2); front.c.new_path()
    for s in (-1, 1):
        cx, cy = stem - 34 + s * 66, 312; front.ball(cx, cy, 72, "23204a"); front.ball(cx, cy, 62, "ffffff"); front.ball(cx + 16, cy + 4, 33, "231c4a"); front.c.set_source_rgb(1, 1, 1); front.c.arc(cx + 4, cy - 10, 12, 0, 7); front.c.fill()
    front.c.new_path(); front.c.move_to(stem - 72, 398); front.c.curve_to(stem - 52, 446, stem - 6, 446, stem + 14, 398); front.c.close_path(); front.c.set_source_rgb(*rgb("5a1230")); front.c.fill(); front.ball(stem - 29, 424, 18, "ff8fa3", 8)
    im = Image.alpha_composite(im, front.img()); b = im.getbbox(); return im.crop(b)
def place(h, base=None, cx=512, bottom=905):
    H1 = hero(); w = int(H1.width * h / H1.height); c = base or Image.new("RGBA", (N, N), (0, 0, 0, 0)); at = (cx - w // 2, bottom - h)
    if base is not None:
        s = Image.open(out / "shadow.png").resize((int(w * 1.25), 130)); c.alpha_composite(s, (cx - int(w * .625), bottom - 78))
    c.alpha_composite(H1.resize((w, h), Image.LANCZOS), at); return c
bd = backdrop(); full = place(800, bd.copy(), 500, 930)
rm = Image.new("L", (N, N), 0); ImageDraw.Draw(rm).rounded_rectangle((0, 0, N - 1, N - 1), 228, fill=255)
rounded = full.copy(); rounded.putalpha(rm)
rounded.resize((512, 512), Image.LANCZOS).save(out / "icon.png"); rounded.save(root / "docs/logo.png")
# Android trims icons to different shapes, so the character stays inside the middle two thirds
place(600, None, 505, 815).resize((432, 432), Image.LANCZOS).save(out / "icon_fg.png"); bd.convert("RGB").resize((432, 432), Image.LANCZOS).save(out / "icon_bg.png")
sil = Image.new("RGBA", (N, N), (255, 255, 255, 0)); h1 = place(600, None, 505, 815).split()[3]; eyes = Image.new("L", (N, N), 0)
from PIL import ImageChops
hb = h1.getbbox(); hw, hh = hb[2] - hb[0], hb[3] - hb[1]
for fx in (.435, .66): ImageDraw.Draw(eyes).ellipse((hb[0] + hw * fx - 40, hb[1] + hh * .18 - 40, hb[0] + hw * fx + 40, hb[1] + hh * .18 + 40), fill=255)
sil.putalpha(ImageChops.subtract(h1, eyes)); sil.resize((432, 432), Image.LANCZOS).save(out / "icon_mono.png")
