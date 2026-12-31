"""The symbol of the whole app, cut from paper. Usage: python3 tools/app_icon.py [city|letter|crew]
Without a name it only draws the three ideas side by side. With one it writes the icons for the phone and the computer."""
import sys, math
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from paper import *
from PIL import ImageDraw, ImageFont, ImageFilter
ROOT = Path(__file__).resolve().parents[1]; FONT = str(ROOT / "fonts/Grandstander-Black.ttf"); N = 1024
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL, PINK = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d", "2a7f7a", "b0476a"
DEEP = (7, 11, 9, .4); SOFT = (4, 6, 5, .34)
def disc(s, x, y, r, c, sh=None, ry=None): s.cut(oval(x, y, r, ry, n=60), c, step=min(38, max(8, r * .42)), wob=min(2, r * .04), shadow=sh)
def eye(s, x, y, r): disc(s, x, y, r, CREAM, SOFT, r * 1.12); s.cut(oval(x + r * .16, y + r * .1, r * .5, r * .58, n=24), INK, step=r * .35, wob=.6, shadow=None, edge=0); s.cut(oval(x + r * .02, y - r * .14, r * .17, n=14), CREAM, step=8, wob=.3, shadow=None, edge=0)
def smile(s, x, y, w, h, t=15): s.crayon([(x - w + 2 * w * i / 12, y + h * math.sin(math.pi * i / 12)) for i in range(13)], t, INK, 1, 0)
def rays(s, x, y, c, n=14, turn=0.0):
    for i in range(n): a = math.tau * i / n + turn; s.cut([(x, y), (x + math.cos(a - .1) * 1100, y + math.sin(a - .1) * 1100), (x + math.cos(a + .1) * 1100, y + math.sin(a + .1) * 1100)], c, step=90, wob=2.4, shadow=None)
def ground(s, y, a, c, p=0.0, w=240): s.cut([(x, y - a * math.sin(x / w + p)) for x in range(-60, N + 90, 40)] + [(N + 90, N + 60), (-60, N + 60)], c, step=60, wob=3, shadow=(0, -7, 11, .3))
def windows(s, x, y, cols, rows, w, h, dx, dy, on="f8dc8e", off="f8dc8e"):
    for i in range(cols):
        for j in range(rows): s.cut(box(x + i * dx, y + j * dy, w, h), on if (i * 2 + j) % 3 else off, step=40, wob=1.2, shadow=None)
def siren(s, x, y, k=1.0, beams=True):
    """The red light, with paper beams to both sides."""
    if beams:
        for q in (-1, 1):
            for a, l in ((-.46, 215), (0, 250), (.46, 215)): d = (math.cos(a) * q, math.sin(a)); n = (-d[1], d[0]); p = lambda t, w: (x + d[0] * t * k + n[0] * w * k, y - 46 * k + d[1] * t * k + n[1] * w * k); s.cut([p(112, -9), p(l, -21), p(l, 21), p(112, 9)], "ffd25e", step=60, wob=1.4, shadow=SOFT)
    s.cut(curve([(x - 72 * k, y), (x - 70 * k, y - 62 * k), (x - 40 * k, y - 112 * k), (x, y - 122 * k), (x + 40 * k, y - 112 * k), (x + 70 * k, y - 62 * k), (x + 72 * k, y)], 8), "e23b2e", step=24, wob=1.4, shadow=DEEP)
    s.cut(curve([(x - 44 * k, y - 30 * k), (x - 44 * k, y - 66 * k), (x - 22 * k, y - 94 * k), (x - 16 * k, y - 88 * k), (x - 26 * k, y - 62 * k), (x - 28 * k, y - 30 * k)], 6), "ff9c86", step=18, wob=.8, shadow=None)
    s.cut(rbox(x - 98 * k, y - 10 * k, 196 * k, 42 * k, 12 * k), "3b3a48", step=50, wob=1.4, shadow=DEEP)

def city(layer="all"):
    """A house of the city that is somebody: it smiles, and it has a siren for a hat."""
    b = Sheet(N, N, 51, bg="9fcfc8", bgbrush=.5); rays(b, 512, 560, "b3dad2", 12, .13)
    b.cut(oval(806, 232, 118, n=40), "f8e6b0", step=40, wob=2, shadow=SOFT); [disc(b, 806 + x, 232 + y, r, "e8cf8c") for x, y, r in ((-42, -28, 24), (34, 22, 30), (-18, 52, 15))]
    s = Sheet(N, N, 52); R = lambda x, y, w, h, c, sh=DEEP: s.cut(box(x, y, w, h), c, step=70, wob=2.6, shadow=sh)
    # Neighbors
    R(64, 470, 190, 420, BLUE); windows(s, 92, 510, 2, 4, 50, 52, 84, 84); s.cut([(44, 476), (159, 372), (274, 476)], PLUM, step=70, wob=2.4, shadow=DEEP)
    R(772, 420, 196, 470, GREEN); windows(s, 800, 462, 2, 5, 52, 50, 86, 82); s.cut(box(754, 396, 232, 40), "3b623a", step=60, wob=2, shadow=DEEP)
    # The one in the middle
    s.cut(rbox(262, 330, 500, 600, 34), RED, step=80, wob=3, shadow=(9, 14, 12, .46)); s.cut(box(236, 312, 552, 54), "9d3522", step=80, wob=2.4, shadow=DEEP)
    for q in (-1, 1): eye(s, 512 + q * 104, 500, 78)
    smile(s, 512, 610, 78, 46, 20); [disc(s, 512 + q * 196, 600, 30, "e0705a", None, 22) for q in (-1, 1)]
    s.cut(rbox(426, 712, 172, 230, 80), CREAM, step=50, wob=2, shadow=SOFT); s.cut(rbox(446, 734, 132, 210, 62), BLUE, step=50, wob=1.8, shadow=None); disc(s, 552, 846, 12, YELLOW, SOFT)
    for x in (300, 634): s.cut(box(x, 734, 92, 92), CREAM, step=50, wob=1.6, shadow=SOFT); s.cut(box(x + 11, 745, 70, 70), "f8dc8e", step=40, wob=1.2, shadow=None)
    siren(s, 512, 316, 1.12)
    g = Sheet(N, N, 53); ground(g, 926, 14, "5d8a50", .6)
    return b, [s, g]

def letter():
    """M is for Mitchell. The same kind of friend as A and 1, on the way to help."""
    b = Sheet(N, N, 61, bg="f0c255", bgbrush=.6); rays(b, 512, 600, "f7d57e", 12, .05); ground(b, 868, 22, "5d8a50", .3)
    s = Sheet(N, N, 62)
    for q in (-1, 1): s.cut(ribbon([(512 + q * 170, 760), (512 + q * 190, 900)], 42, 36), INK, step=60, wob=1.4); s.cut(move(curve([(-84, 28), (-82, -26), (-18, -50), (30, -16), (94, 0), (98, 32)], 7), 512 + q * 196 + 6, 914, 1.05), BLUE, step=28, wob=1.8, shadow=SOFT)
    for q in (-1, 1): s.cut(ribbon([(512 + q * 270, 590), (512 + q * 372, 560 if q < 0 else 500), (512 + q * 398, 640 if q < 0 else 392)], 40, 32), INK, step=50, wob=1.4); disc(s, 512 + q * 400, 660 if q < 0 else 372, 50, CREAM, SOFT)
    m = Image.new("L", (N, N), 0); f = ImageFont.truetype(FONT, 720); ImageDraw.Draw(m).text((512, 560), "M", font=f, fill=255, anchor="mm")
    from scipy import ndimage as nd
    a = np.asarray(m, np.float32) / 255; d = nd.distance_transform_edt(a < .5); rim = np.clip(28 - d, 0, 1) * (a < .5) + (a >= .5)
    s.put(nd.gaussian_filter(rim, .7), s.paint(CREAM, 0, 0, N, N, .25), 0, 0, (8, 13, 11, .45)); s.put(a, s.paint(RED, 0, 0, N, N, 1.0), 0, 0, None)
    bb = m.getbbox(); top = bb[1]
    for q in (-1, 1): eye(s, 512 + q * 122, top + 196, 82)
    smile(s, 512, top + 330, 66, 38, 19); siren(s, 512, top + 22, 1.1); return b, [s]

def crew():
    """Liam and Ezra look out over the city."""
    b = Sheet(N, N, 71, bg="3c67a0", bgbrush=.6); rays(b, 512, 620, "4b78b2", 14, .1); disc(b, 512, 520, 392, "f8dc8e", SOFT); disc(b, 512, 520, 346, "f3c95c")
    ims = []
    for f, h, x, y in (("av_2", 900, 716, 236), ("av_1", 860, 330, 262)):
        a = Image.open(ROOT / f"art/{f}.png").convert("RGBA")
        if f == "av_1": a = a.crop((62, 0, 240, a.height))
        a = a.resize((round(a.width * h / a.height), h), Image.LANCZOS); lay = Image.new("RGBA", (N, N)); sh = Image.new("RGBA", (N, N)); k = Image.new("RGBA", a.size, (20, 22, 40, 120)); k.putalpha(a.getchannel("A").point(lambda v: v * 120 // 255)); sh.paste(k, (x - a.width // 2 + 10, y + 16), k); lay.alpha_composite(sh.filter(ImageFilter.GaussianBlur(12))); lay.paste(a, (x - a.width // 2, y), a) if y >= 0 else None
        lay2 = Image.new("RGBA", (N, N)); lay2.alpha_composite(sh.filter(ImageFilter.GaussianBlur(12))); lay2.alpha_composite(a, (max(0, x - a.width // 2), y), (max(0, a.width // 2 - x), 0)); ims.append(lay2)
    s = Sheet(N, N, 72); R = lambda x, y, w, h, c: s.cut(box(x, y, w, h), c, step=70, wob=2.6, shadow=(4, -4, 10, .4))
    R(-30, 770, 190, 300, RED); R(130, 830, 170, 250, GREEN); R(276, 760, 170, 320, ORANGE); R(430, 836, 176, 250, PLUM); R(590, 784, 168, 300, TEAL); R(744, 836, 160, 250, YELLOW); R(884, 760, 190, 320, BLUE)
    for x, y, c, r in ((8, 806, 2, 2), (160, 866, 2, 2), (306, 800, 2, 3), (462, 872, 2, 2), (620, 824, 2, 2), (770, 872, 2, 2), (912, 800, 2, 3)): windows(s, x, y, c, r, 40, 44, 66, 74, "fdf0c4", "fdf0c4")
    return b, ims + [s]

IDEAS = dict(city=city, letter=letter, crew=crew); img = lambda q: q.img() if isinstance(q, Sheet) else q
def full(n):
    b, L = IDEAS[n](); o = img(b).convert("RGBA")
    for q in L: o.alpha_composite(img(q))
    return o
def rounded(o, r=220): m = Image.new("L", (N * 2, N * 2), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, N * 2 - 1, N * 2 - 1), r * 2, fill=255); o = o.copy(); o.putalpha(m.resize((N, N), Image.LANCZOS)); return o
if __name__ == "__main__" and len(sys.argv) < 2:
    W = Image.new("RGB", (1980, 900), "#e8e4dc")
    for i, n in enumerate(IDEAS):
        o = rounded(full(n)); o.save(f"/tmp/icon_{n}.png"); q = o.resize((580, 580), Image.LANCZOS); W.paste(q, (50 + i * 640, 40), q)
        for k, x in ((180, 50), (110, 270), (64, 420), (36, 520)): t = o.resize((k, k), Image.LANCZOS); W.paste(t, (50 + i * 640 + x - 50, 660), t)
    W.save("/tmp/h.png")
