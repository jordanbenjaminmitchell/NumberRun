"""Cut and paint all the art in the game. Usage: python3 tools/art.py [part ...]
Parts: digits ui things fractions measure worlds monsters buddies stickers wear logo. No parts means everything."""
import json, sys
from pathlib import Path
from paper import *
from PIL import ImageDraw, ImageFont, ImageFilter, ImageChops
ROOT = Path(__file__).resolve().parents[1]; OUT = ROOT / "art"; FONT = str(ROOT / "fonts/Grandstander-Black.ttf")
INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM = "2a2622", "fbf3e0", "c4472d", "2f5d8a", "e07a2f", "e9b23b", "4e7f4b", "7a3e5d"
want = set(sys.argv[1:]); doing = lambda n: not want or n in want
def save(im, name): (im.img() if isinstance(im, Sheet) else im).save(OUT / f"{name}.png")
SOFT = (2, 3, 2.5, .3)
def dot(l, x, y, r, c, sh=None): l.cut(oval(x, y, r, n=14), c, step=max(5, r * .8), wob=min(.8, r * .08), shadow=sh, edge=.05 if r > 8 else 0)
def eye(l, x, y, r=13, look=(.18, .08), white=CREAM): l.cut(oval(x, y, r, r * 1.12, n=20), white, step=r * .8, wob=.5, shadow=(1, 2, 1.5, .3)); l.cut(oval(x + look[0] * r, y + look[1] * r, r * .48, r * .58, n=12), INK, step=r * .5, wob=.3, shadow=None, edge=0)
def smile(l, x, y, w, h, c=INK, t=4): l.crayon([(x - w + 2 * w * i / 10, y + h * math.sin(math.pi * i / 10)) for i in range(11)], t, c, 1, 0)

# ------------------------------------------------------------------ letters, digits, clock
def glyph(t, size, W=512, H=512, f=FONT):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).text((W / 2, H / 2), t, font=ImageFont.truetype(f, size), fill=255, anchor="mm"); return m
def grow(m, r):
    a = np.asarray(m, np.float32) / 255; d = ndimage.distance_transform_edt(a < .5); return np.clip(r + .5 - d, 0, 1) * (a < .5) + (a >= .5)
def cutout(m, color, border=10, brush=1.0, seed=1, back=CREAM, shadow=(3, 5, 4, .35)):
    """A painted letter on a paper border."""
    s = Sheet(m.width, m.height, seed); A = np.asarray(m, np.float32) / 255
    if border: s.put(ndimage.gaussian_filter(grow(m, border), .7), s.paint(back, 0, 0, m.width, m.height, .25), 0, 0, shadow)
    s.put(A, s.paint(color, 0, 0, m.width, m.height, brush), 0, 0, None if border else shadow); return s
if doing("digits"):
    boxes = {}
    for d in [*"0123456789", "clock", *"ABC"]:
        m = glyph(d, 640) if d != "clock" else None
        if d != "clock":
            b = m.getbbox(); k = 438 / (b[3] - b[1]); m = glyph(d, int(640 * k)); b = m.getbbox(); c = Image.new("L", (512, 512), 0); c.paste(m.crop(b), ((512 - b[2] + b[0]) // 2, (506 - b[3] + b[1]) // 2)); m = c
        else:
            q = Sheet(512, 512, 7); q.cut(oval(254, 252, 222, n=60), "ffffff", step=44, wob=2, shadow=None, edge=0); m = q.img().split()[3]
        w = Image.new("RGBA", (512, 512), (255, 255, 255, 255)); w.putalpha(m); save(w, f"mask_{d}")
        s = Sheet(512, 512, 3); A = np.asarray(m, np.float32) / 255; rim = ndimage.gaussian_filter(grow(m, 13), .8); s.put(rim, s.paint(CREAM if d != "clock" else YELLOW, 0, 0, 512, 512, .25), 0, 0, (4, 6, 5, .4)); s.a *= 1 - A
        save(s, f"edge_{d}"); vb = Image.fromarray((rim * 255).astype(np.uint8)).point(lambda v: 255 if v > 20 else 0).getbbox(); boxes[d] = list(vb)
        # Grain that sits over any paint: dark and light fibres, a few dry strokes, a lit top edge
        g = GRAIN[:512, :512] * 3 + BRUSH[0][:512, 300:812] * (.8 if d != "clock" else .25); e = A - np.roll(np.roll(A, 3, 0), 1, 1); e2 = A - np.roll(np.roll(A, -3, 0), -1, 1); v = g + np.clip(e, 0, 1) * .30 - np.clip(e2, 0, 1) * .22
        o = np.zeros((512, 512, 4), np.uint8); o[..., :3] = np.where(v[..., None] > 0, 255, 25); o[..., 3] = np.clip(np.abs(v) * 1.6, 0, .4) * A * 255; Image.fromarray(o).save(OUT / f"gloss_{d}.png")
    (OUT / "boxes.json").write_text(json.dumps(boxes))

# ------------------------------------------------------------------ interface
if doing("ui"):
    s = Sheet(192, 192, 4); s.cut(rbox(14, 12, 160, 160, 9), "ffffff", step=42, wob=1.3, shadow=(2, 5, 4, .34), brush=.28); save(s, "card")
    s = Sheet(192, 192, 4); s.cut(rbox(14, 12, 160, 160, 9), "ffffff", step=42, wob=1.3, shadow=None, brush=.28); save(s, "card_flat")
    s = Sheet(1600, 900, 8, bg="e8d9b5")
    for i in range(26): x, y = s.rng.uniform(0, 1600), s.rng.uniform(0, 900); s.crayon([(x, y), (x + s.rng.uniform(-50, 50), y + s.rng.uniform(-12, 12))], 2, "b79f6d", .35)
    for x, y, t, c in ((90, 800, .3, RED), (1500, 110, -.5, BLUE), (1530, 830, .9, YELLOW), (60, 140, -1.1, GREEN)):
        s.cut(move(box(-70, -9, 120, 18), x, y, 1, t), c, step=60, wob=1, shadow=SOFT); s.cut(move([(50, -9), (76, 0), (50, 9)], x, y, 1, t), "e6c99a", step=60, wob=.5, shadow=SOFT); s.cut(move([(66, -3.5), (76, 0), (66, 3.5)], x, y, 1, t), INK, step=60, wob=.2, shadow=None)
    s.img().convert("RGB").save(OUT / "desk.png")
    # The title is cut out letter by letter
    T = Sheet(1700, 300, 12); pal = [RED, BLUE, GREEN, ORANGE, PLUM, "2a7f7a", "b0476a", YELLOW]; F = ImageFont.truetype(FONT, 168); x = 34; r = random.Random(5)
    for i, ch in enumerate("ABC 123 Journey"):
        if ch == " ": x += 46; continue
        m = Image.new("L", (240, 300), 0); ImageDraw.Draw(m).text((120, 178), ch, font=F, fill=255, anchor="ms"); b = m.getbbox(); m = m.rotate(r.uniform(-6, 6), Image.BICUBIC, center=(120, 130)); q = cutout(m, pal[i % 8], 10, 1.1, i); T.lay(q, x - b[0], 30 + r.uniform(-9, 9)); x += b[2] - b[0] + 9
    im = T.img(); save(im.crop(im.getbbox()), "title")

# ------------------------------------------------------------------ things on and near the track
def thing(w, h, seed=1): return Sheet(w, h, seed)
if doing("things"):
    for n, c in (("plus", BLUE), ("plus_off", "8d867b")): s = thing(256, 256, 5); s.cut(rbox(16, 14, 220, 218, 12), c, step=80, wob=2.6, shadow=(4, 8, 6, .38)); s.cut(rbox(28, 26, 196, 194, 8), mix(c, "ffffff", .10), step=80, wob=2, shadow=None, edge=.05); save(s, n)
    for n, c in (("minus", ORANGE), ("minus_off", "8d867b")): s = thing(256, 256, 5); s.cut(oval(126, 124, 112, n=48), c, step=46, wob=2.4, shadow=(4, 8, 6, .38)); s.cut(oval(126, 124, 98, n=48), mix(c, "ffffff", .12), step=42, wob=2, shadow=None, edge=.05); save(s, n)
    s = thing(128, 128, 6); s.cut(oval(63, 61, 54, n=30), "ffffff", step=22, wob=1.4, shadow=(2, 5, 3, .36)); s.cut([*oval(63, 61, 52, a0=-.5, a1=2.4, n=20), *move(oval(0, 0, 60, 50, a0=2.2, a1=-.3, n=20), 50, 46)], "e4ddd2", step=20, wob=1, shadow=None, edge=0); save(s, "ball")
    s = thing(128, 128, 7); s.cut(box(9, 8, 108, 108), "ffffff", step=70, wob=1.6, shadow=(3, 6, 4, .36)); [s.crayon([(14, 24 + i * 14), (112, 24 + i * 14)], 2.4, "b9ad9b", .55) for i in range(7)]; s.cut(box(52, 8, 20, 108), "efe6d6", step=60, wob=1, shadow=(1, 1, 1, .2)); save(s, "box")
    for n, c, l in (("penny", "b9683a", "8c4a26"), ("silver", "b8b7ac", "87867c")): s = thing(256, 256, 8); s.cut(oval(126, 124, 112, n=60), c, step=30, wob=1.2, shadow=(4, 7, 5, .38)); s.crayon(oval(126, 124, 97, n=60) + [(223, 124)], 5, l, .8); [s.crayon([(126 + math.cos(a) * 104, 124 + math.sin(a) * 104), (126 + math.cos(a) * 110, 124 + math.sin(a) * 110)], 3, l, .8) for a in np.arange(0, 6.28, .16)]; save(s, n)
    im = Image.new("L", (256, 96), 0); ImageDraw.Draw(im).ellipse((26, 26, 229, 69), fill=120); o = Image.new("RGBA", (256, 96), (34, 24, 30, 0)); o.putalpha(im.filter(ImageFilter.GaussianBlur(9))); save(o, "shadow")
    s = thing(128, 128, 3); s.cut(move(curve([(-48, 6), (-34, -30), (2, -46), (36, -28), (50, 8), (26, 40), (-22, 38)]), 64, 62), CREAM, step=17, wob=2, shadow=(2, 3, 2, .2)); save(s, "puff")
    s = thing(96, 64, 3); s.cut(move(curve([(-34, 14), (-34, -8), (-8, -20), (8, -8), (36, -2), (38, 14)], 6), 46, 34), "ffffff", step=15, wob=1, shadow=(2, 4, 3, .34)); s.crayon([(16, 47), (80, 47)], 4, "6b5f52", .7); save(s, "shoe")
    s = thing(80, 80, 3); s.cut(oval(39, 37, 27, 30, n=24), CREAM, step=14, wob=.8, shadow=(2, 3, 2, .34)); s.cut(oval(44, 40, 13, 16, n=16), INK, step=9, wob=.4, shadow=None, edge=0); save(s, "eye")
    s = thing(80, 80, 3); s.cut(oval(39, 37, 27, 30, n=24), CREAM, step=14, wob=.8, shadow=(2, 3, 2, .34)); s.crayon([(24 + i * 3, 44 - 13 * math.sin(math.pi * i / 10)) for i in range(11)], 7, INK, 1, 0); save(s, "eye_happy")
    s = thing(64, 64, 3); s.cut(oval(31, 29, 22, n=18), CREAM, step=12, wob=1, shadow=(2, 3, 2, .34)); save(s, "mitt")
    for n, c, c2 in (("gate", PLUM, "a5678a"), ("gate_open", GREEN, "8fb36a")):
        s = thing(280, 400, 4)
        for x in (26, 214): s.cut(box(x, 96, 38, 300), c, step=90, wob=2, shadow=(4, 4, 5, .35), turn=True); [s.cut([(x, y), (x + 38, y - 16), (x + 38, y - 1), (x, y + 15)], CREAM, step=60, wob=1, shadow=None, edge=.05) for y in range(150, 400, 58)]
        for i in range(8): x = 58 + i * 21; s.cut([(x, 214 + 14 * math.sin(i / 7 * math.pi)), (x + 19, 214 + 14 * math.sin((i + 1) / 7 * math.pi)), (x + 9, 240 + 14 * math.sin(i / 7 * math.pi))], [RED, YELLOW, BLUE][i % 3], step=60, wob=.8, shadow=SOFT)
        [s.cut(oval(x + 19, 88, 25, n=20), YELLOW, step=16, wob=1.2, shadow=(3, 4, 3, .35)) for x in (26, 214)]; save(s, n)
    s = thing(720, 60, 4); s.cut(box(10, 16, 700, 28), "a8703f", step=120, wob=1.8, shadow=(2, 5, 4, .35)); [s.crayon([(x, 25 + x % 9), (x + 70, 26 + x % 7)], 2.4, "6f4526", .6) for x in range(30, 660, 84)]; [s.cut(oval(x, 30, 16, n=16), YELLOW, step=12, wob=.8, shadow=SOFT) for x in (26, 694)]; save(s, "beam")
    s = thing(200, 420, 4); s.cut([(86, 40), (114, 40), (130, 384), (70, 384)], "2a7f7a", step=90, wob=2, shadow=(4, 5, 5, .35), turn=True); [s.cut([(88 - i * 2.6, 70 + i * 62), (112 + i * 2.6, 70 + i * 62), (113 + i * 2.6, 84 + i * 62), (87 - i * 2.6, 84 + i * 62)], CREAM, step=60, wob=1, shadow=None) for i in range(5)]; s.cut(rbox(18, 372, 164, 34, 6), "1f5e5a", step=60, wob=1.6, shadow=(3, 4, 4, .35)); save(s, "post")
    s = thing(300, 80, 4); s.cut([(8, 14), (292, 14), (270, 40), (222, 62), (78, 62), (30, 40)], RED, step=70, wob=1.6, shadow=(3, 5, 4, .35)); s.cut(rbox(4, 6, 292, 17, 3), YELLOW, step=90, wob=1.2, shadow=SOFT); [s.crayon([(60 + i * 45, 30), (68 + i * 40, 54)], 4, CREAM, .7) for i in range(5)]; save(s, "pan")
    s = thing(260, 140, 4); s.cut([(24, 34), (222, 42), (222, 100), (24, 108)], "35506b", step=80, wob=2, shadow=(3, 5, 4, .35)); [s.cut(box(x, 30 + x * .02, w, 82 - x * .04), YELLOW, step=60, wob=1.4, shadow=SOFT) for x, w in ((60, 16), (198, 30))]; s.cut(oval(30, 71, 30, 38, n=20), "263b50", step=20, wob=1.4, shadow=SOFT); save(s, "barrel")
    s = thing(140, 140, 4); s.cut(oval(69, 67, 60, n=40), "6f4526", step=24, wob=1.4, shadow=(3, 5, 4, .35)); s.cut(oval(69, 67, 45, n=34), "c28f58", step=22, wob=1.2, shadow=None); [s.cut(ribbon([(69 - math.cos(a) * 45, 67 - math.sin(a) * 45), (69 + math.cos(a) * 45, 67 + math.sin(a) * 45)], 10), "6f4526", step=60, wob=1, shadow=None) for a in (0, math.pi / 3, 2 * math.pi / 3)]; s.cut(oval(69, 67, 13, n=14), YELLOW, step=10, wob=.8, shadow=SOFT); save(s, "wheel")
    s = thing(120, 150, 4); s.cut(curve([(12, 58), (26, 18), (60, 6), (94, 18), (108, 58), (88, 98), (60, 114), (32, 98)]), ORANGE, step=24, wob=1.4, shadow=(3, 5, 4, .35)); s.cut([(60, 112), (72, 128), (48, 128)], "b55a1c", step=40, wob=.8, shadow=SOFT); s.crayon([(34, 34), (28, 56)], 7, CREAM, .6); save(s, "balloon")
    # Times table world
    s = thing(96, 110, 4); s.cut(curve([(16, 66), (24, 34), (47, 12), (70, 34), (78, 66), (62, 90), (32, 90)]), "f6e3c2", step=17, wob=1, shadow=(2, 5, 3, .36)); [s.cut(oval(x, y, r, n=8), "c69a63", step=6, wob=.5, shadow=None, edge=0) for x, y, r in ((36, 46, 3.4), (56, 40, 2.6), (62, 62, 3.6), (42, 72, 2.6), (30, 62, 2.4))]; save(s, "egg")
    s = thing(300, 190, 4); s.cut([(10, 60), (290, 60), (258, 172), (42, 172)], "b98147", step=80, wob=2, shadow=(4, 7, 5, .38))
    for r in range(4): [s.cut(box(26 + r * 6 + i * 42 + (r % 2) * 14, 72 + r * 24, 30, 15), ["d8a869", "95622f"][(i + r) % 2], step=50, wob=1, shadow=None, edge=.05) for i in range(6 - (r > 2)) if 26 + r * 6 + i * 42 + (r % 2) * 14 + 30 < 282 - r * 9]
    s.cut(rbox(2, 46, 296, 26, 6), "d8a869", step=60, wob=1.8, shadow=(2, 4, 3, .35)); save(s, "basket")
    s = thing(120, 130, 4); [s.cut(move(curve([(0, 0), (-9, -26), (0, -56), (9, -26)], 5), 60, 62, 1, t), g, step=14, wob=1, shadow=SOFT) for t, g in ((-.75, "3f6b4c"), (.75, "3f6b4c"), (-.3, "5d8a50"), (.35, "5d8a50"))]; s.cut(curve([(38, 66), (60, 56), (82, 66), (74, 96), (60, 122), (47, 96)]), ORANGE, step=18, wob=1.2, shadow=(2, 4, 3, .36)); [s.crayon([(48 + i % 2 * 8, 74 + i * 11), (60 + i % 2 * 6, 75 + i * 11)], 2.6, "9c4a16", .7) for i in range(4)]; save(s, "carrot")
    s = thing(120, 120, 5); s.cut(move(curve([(-46, 4), (-36, -34), (4, -46), (42, -30), (48, 10), (22, 42), (-24, 40)], 8), 60, 60), "7c4f31", step=20, wob=2, shadow=(1, 3, 2, .3)); [s.crayon([(28 + i * 5, 46 + i * 15), (92 - i * 6, 44 + i * 15)], 4, "55341e", .7) for i in range(3)]; save(s, "soil")
    s = thing(220, 180, 5)
    for q in (-1, 1): s.cut(move(curve([(0, 0), (34, -30), (62, 6), (50, 30), (74, 40), (20, 42)], 7), 110 + q * 18, 118, 1, 0, q), "4e7f4b", step=20, wob=1.6, shadow=SOFT)
    s.cut(curve([(44, 104), (60, 58), (110, 42), (160, 58), (176, 104), (150, 146), (110, 154), (70, 146)]), "6e9b57", step=26, wob=1.6, shadow=(3, 5, 4, .36)); s.cut(curve([(70, 122), (110, 104), (150, 122), (140, 146), (110, 152), (80, 146)]), "dfe3a6", step=22, wob=1.2, shadow=None); [s.cut(oval(110 + q * 32, 50, 21, n=18), "6e9b57", step=16, wob=1, shadow=SOFT) for q in (-1, 1)]; [eye(s, 110 + q * 32, 49, 13) for q in (-1, 1)]; smile(s, 110, 88, 30, 11); save(s, "frog")

# ------------------------------------------------------------------ shapes and fractions, and the beast battles
if doing("fractions"):
    s = Sheet(512, 512, 4, bg="f4f4f4", bgbrush=.9); s.img().convert("RGB").save(OUT / "paper.png")
    s = thing(512, 512, 11); s.cut(oval(256, 256, 250, n=64), "c98a45", step=34, wob=1.5, shadow=None); [s.crayon([(256 + math.cos(a) * 236, 256 + math.sin(a) * 236), (256 + math.cos(a + .1) * 240, 256 + math.sin(a + .1) * 240)], 9, "a8692c", .55) for a in np.arange(0, 6.28, .23)]
    s.cut(oval(256, 256, 216, n=60), "c4472d", step=28, wob=2.4, shadow=None); s.cut(oval(256, 256, 203, n=60), "f0c25a", step=24, wob=3.4, shadow=(1, 2, 2, .25))
    for i in range(34): a, r = s.rng.uniform(0, 6.28), math.sqrt(s.rng.random()) * 186; s.cut(oval(256 + math.cos(a) * r, 256 + math.sin(a) * r, s.rng.uniform(10, 24), s.rng.uniform(8, 16), n=12), s.rng.choice(["f7d785", "e8b244"]), step=9, wob=1.4, shadow=None, edge=.04)
    for k, (n, r) in enumerate(((8, 150), (8, 92))):
        for i in range(n): a = (i + .5) * math.tau / n - math.pi / 2 + (k * .0); x, y = 256 + math.cos(a) * r, 256 + math.sin(a) * r; (s.cut(oval(x, y, 23, n=20), "b23a2a", step=11, wob=1, shadow=SOFT), [s.cut(oval(x + dx, y + dy, 3.6, n=8), "8d2a1e", step=5, wob=.4, shadow=None, edge=0) for dx, dy in ((-8, -5), (6, -8), (2, 8))]) if k == 0 else s.cut(move(curve([(0, 0), (-8, -12), (0, -28), (8, -12)], 4), x, y + 8, 1, a), GREEN, step=9, wob=.8, shadow=SOFT)
    save(s, "food_pizza")
    s = thing(512, 512, 12); s.cut(oval(256, 256, 250, n=64), "c98f4a", step=22, wob=3, shadow=None); [s.crayon([(256 + math.cos(a) * 222, 256 + math.sin(a) * 222), (256 + math.cos(a) * 246, 256 + math.sin(a) * 246)], 6, "8f5a2a", .6) for a in np.arange(0, 6.28, .157)]; s.cut(oval(256, 256, 212, n=56), "8f2f3a", step=26, wob=2, shadow=None)
    for i in range(70): a, r = s.rng.uniform(0, 6.28), math.sqrt(s.rng.random()) * 194; s.cut(oval(256 + math.cos(a) * r, 256 + math.sin(a) * r, 17, n=14), s.rng.choice(["a83a48", "7a2430", "c2525c"]), step=9, wob=.8, shadow=SOFT)
    save(s, "food_pie")
    s = thing(720, 260, 13); s.cut(rbox(2, 2, 716, 256, 10), "5a3322", step=90, wob=1.4, shadow=None)
    for r in range(3):
        for c in range(12): s.cut(box(12 + c * 58.4, 10 + r * 81, 53, 76), "744531", step=90, wob=.8, shadow=(1, 3, 2, .45)); s.cut(box(21 + c * 58.4, 19 + r * 81, 35, 58), "8b5940", step=90, wob=.6, shadow=None)
    save(s, "food_choc")
    s = thing(720, 260, 14); s.cut(rbox(2, 2, 716, 256, 12), "e9b7a8", step=90, wob=1.6, shadow=None); s.cut(rbox(14, 14, 692, 232, 10), "e4848e", step=60, wob=2.6, shadow=None); [s.cut(move(box(-9, -3, 18, 6), s.rng.uniform(30, 690), s.rng.uniform(28, 232), 1, s.rng.uniform(0, 3)), s.rng.choice([CREAM, YELLOW, "2a7f7a", BLUE, RED]), step=20, wob=.4, shadow=SOFT) for _ in range(110)]; save(s, "food_cake")
    s = thing(360, 360, 5); s.cut(oval(178, 176, 166, n=56), "f3ede0", step=30, wob=1.4, shadow=(4, 8, 7, .36)); s.cut(oval(178, 176, 128, n=50), "e6ddca", step=26, wob=1.2, shadow=None); s.crayon(oval(178, 176, 150, n=60) + [(328, 176)], 4, "2a7f7a", .7); save(s, "plate")
    # The cage that holds a friend, front and back
    s = thing(220, 260, 6); s.cut(oval(108, 236, 92, 16, n=26), "6f4526", step=20, wob=1.4, shadow=(3, 5, 4, .35)); save(s, "cage_back")
    s = thing(220, 260, 6); [s.cut(ribbon([(108 + q * 84, 234), (108 + q * 84, 90), (108 + q * 50, 44), (108, 26)], 8, 7), YELLOW, step=24, wob=.8, shadow=SOFT) for q in (-1, -.5, 0, .5, 1)]; s.cut(rbox(18, 222, 180, 24, 6), "8a5a3a", step=40, wob=1.4, shadow=SOFT); s.cut(oval(108, 24, 15, n=14), RED, step=9, wob=.8, shadow=SOFT); save(s, "cage")
    # A paper splat for hits, and a burst behind the big moments
    s = thing(256, 256, 7); s.cut([(128 + math.cos(i * math.pi / 14) * (118 if i % 2 == 0 else 72 + (i % 3) * 8), 128 + math.sin(i * math.pi / 14) * (118 if i % 2 == 0 else 72 + (i % 3) * 8)) for i in range(28)], YELLOW, step=60, wob=1.4, shadow=(3, 5, 4, .35)); s.cut([(128 + math.cos(i * math.pi / 14 + .1) * (84 if i % 2 == 0 else 52), 128 + math.sin(i * math.pi / 14 + .1) * (84 if i % 2 == 0 else 52)) for i in range(28)], CREAM, step=60, wob=1.2, shadow=None); save(s, "burst")
    for n, c, c2 in (("bronze", "b9683a", "d08a5c"), ("silver", "a9aaa4", "cfcfc6"), ("gold", "e0a52e", "f0cf7a")):
        s = thing(160, 200, 8); [s.cut([(80 + q * 6, 90), (80 + q * 44, 8), (80 + q * 12, 8), (80 - q * 12, 74)], [BLUE, RED][q > 0], step=40, wob=1, shadow=SOFT) for q in (-1, 1)]; s.cut(oval(79, 130, 56, n=34), c, step=20, wob=1.2, shadow=(3, 5, 4, .36)); s.cut(oval(79, 130, 43, n=30), c2, step=18, wob=1, shadow=None); s.cut([(79 + math.cos(i * math.pi / 5 - math.pi / 2) * (28 if i % 2 == 0 else 13), 130 + math.sin(i * math.pi / 5 - math.pi / 2) * (28 if i % 2 == 0 else 13)) for i in range(10)], c, step=30, wob=.7, shadow=SOFT); save(s, "medal_" + n)

# ------------------------------------------------------------------ worlds: far, mid and near strips that repeat, a sky and the ground
W, H = 2048, 460
def strip(seed, haze=None): s = Sheet(W, H, seed, wrap=True); s.haze = haze; return s
def hills(s, y, waves, c, shadow=(0, -4, 7, .26), step=40):
    ph = [s.rng.uniform(0, 6.3) for _ in waves]; f = lambda x: y - sum(a * math.sin(math.tau * x * m / W + p) for (a, m), p in zip(waves, ph))
    pts = [(x, f(x)) for x in np.arange(0, W + 1, 32)]; s.wrap = False; p = snip(pts + [(W, H + 60), (0, H + 60)], random.Random(3), step, 2.2)
    pts = [(x, f(x) + s.rng.uniform(-2, 2)) for x in np.arange(0, W, 32)]; s.cut([(q[0] - W, q[1]) for q in pts[-6:]] + pts + [(q[0] + W, q[1]) for q in pts[:6]] + [(W + 180, H + 60), (-180, H + 60)], c, shadow=shadow, snipped=False); s.wrap = True; return f
def along(s, n, j=.3): return [(i + .5 + s.rng.uniform(-j, j)) * W / n for i in range(n)]
def tree(s, x, y, k, c, tr="6b4a34"):
    s.cut(move([(-7, 4), (-5, -70), (5, -72), (9, 4)], x, y, k), tr, step=30); f = s.rng.choice([curve([(-44, -60), (-52, -110), (-22, -158), (16, -164), (50, -118), (44, -62), (2, -46)]), curve([(-56, -70), (-40, -122), (4, -140), (48, -120), (58, -72), (0, -52)]), curve([(-30, -56), (-36, -120), (0, -186), (36, -118), (30, -56)])])
    s.cut(move(f, x, y, k), c, step=22, wob=2); s.crayon(move([(0, -50), (2, -90), (0, -124)], x, y, k), 4 * k, tr, .8); s.crayon(move([(1, -76), (18, -98)], x, y, k), 3 * k, tr, .8); s.crayon(move([(1, -90), (-18, -110)], x, y, k), 3 * k, tr, .8)
def fir(s, x, y, k, c, snow=None):
    s.cut(move(box(-6, -34, 12, 38), x, y, k), "5a3d2b", step=30)
    for i, (w, b, t) in enumerate(((46, -22, -92), (36, -66, -132), (25, -108, -170))):
        s.cut(move([(-w, b), (0, t), (w, b), (w * .4, b + 5), (-w * .3, b + 3)], x, y, k), mix(c, "ffffff", i * .05), step=40, wob=2, shadow=(1, 4, 3, .3))
        if snow: s.cut(move([(-w * .5, (b + t) / 2), (0, t), (w * .5, (b + t) / 2), (w * .2, (b + t) / 2 - 6), (0, (b + t) / 2 + 6), (-w * .22, (b + t) / 2 - 5)], x, y, k), snow, step=30, wob=1.4, shadow=None)
def peak(s, x, w, h, c, cap=None, base=H):
    j = s.rng.uniform(-.15, .15) * w; s.cut([(x - w, base + 30), (x - w * .45, base - h * .55), (x + j, base - h), (x + w * .42, base - h * .5), (x + w, base + 30)], c, step=60, wob=4)
    s.cut([(x + j, base - h), (x + w * .42, base - h * .5), (x + w, base + 30), (x + w * .1, base + 30), (x + w * .16, base - h * .45)], mix(c, INK, .14), step=60, wob=3, shadow=None)
    if cap: s.cut([(x + j - w * .2, base - h * .77), (x + j, base - h - 2), (x + j + (w * .42 - j) * .5, base - h * .74), (x + j + w * .08, base - h * .8), (x + j, base - h * .7), (x + j - w * .1, base - h * .79)], cap, step=40, wob=2, shadow=SOFT)
def cloud(s, x, y, k, c=CREAM): s.cut(move(curve([(-112, 20), (-108, -4), (-78, -24), (-48, -18), (-30, -54), (12, -60), (36, -30), (64, -38), (98, -14), (112, 20)], 10), x, y, k), c, step=28 * k + 6, wob=2, shadow=(4, 7, 6, .24))
def flower(s, x, y, h, c, stem="2f5a3c", mid="6d452c"):
    s.crayon([(x, y), (x + 3, y - h)], 3.5, stem); [s.cut(oval(x + 3 + math.cos(a) * 6.5, y - h + math.sin(a) * 6.5, 5.5, n=10), c, step=7, wob=.5, shadow=None, edge=0) for a in np.arange(5) * math.tau / 5]; s.cut(oval(x + 3, y - h, 4, n=8), mid, step=6, wob=.4, shadow=None, edge=0)
def verge(s, c, teeth=18, up=16, y=452):
    """A fringe of snipped paper where the scenery meets the track."""
    p = []; x = 0
    while x < W: p += [(x, y), (x + teeth * .5, y - up + s.rng.uniform(-6, 6))]; x += teeth
    s.wrap = False; s.cut([(a - W, b) for a, b in p[-8:]] + p + [(a + W, b) for a, b in p[:8]] + [(W + 90, H + 30), (-90, H + 30)], c, snipped=False, shadow=(1, -2, 3, .25)); s.wrap = True
def ground(name, earth, top, bits, drip=9, extra=None):
    s = Sheet(W, 300, seed_of(name), wrap=False, bg=earth); s.wrap = True
    for i in range(5): y = 90 + i * 46; s.crayon([(x, y + 7 * math.sin(math.tau * x * (i + 2) / W + i)) for x in range(0, W + 1, 32)], 3, mix(earth, INK, .25), .3, .5)
    if extra: extra(s)
    for i in range(70): s.cut(move(curve([(-10, 3), (-6, -6), (6, -7), (11, 2), (3, 7)], 5), s.rng.uniform(0, W), s.rng.uniform(62, 290), s.rng.uniform(.6, 1.6)), s.rng.choice(bits), step=12, wob=1, shadow=(1, 2, 1.5, .25))
    s.wrap = False; s.cut([(-40, -20), (W + 40, -20)] + [(x, 26 + drip * math.sin(math.tau * x * 9 / W) + drip * .5 * math.sin(math.tau * x * 23 / W)) for x in range(W + 32, -40, -16)], top, step=30, wob=0, snipped=False, shadow=(1, 5, 4, .36)); s.img().convert("RGB").save(OUT / f"{name}_ground.png")
def sky(name, c, fn): s = Sheet(1600, 900, seed_of(name), bg=c, bgbrush=.5); fn(s); s.img().convert("RGB").save(OUT / f"{name}_sky.png")
def world(name, haze, far, mid, near):
    for part, fn, hz in (("far", far, .38), ("mid", mid, .10), ("near", near, 0)): s = strip(seed_of(name + part), (haze, hz) if hz else None); fn(s); save(s, f"{name}_{part}")
def sun(s, x, y, r, c, rays=12):
    s.cut(oval(x, y, r, n=50), c, step=30, wob=2, shadow=(4, 6, 6, .25))
    for i in range(rays): a = i / rays * math.tau + .13; q = r * 1.8 + (i % 2) * 14; s.cut(ribbon([(x + math.cos(a) * r * 1.26, y + math.sin(a) * r * 1.26), (x + math.cos(a) * q, y + math.sin(a) * q)], 13, 7), c, step=60, wob=1, shadow=(3, 4, 3, .2))
def w_meadow():
    sky("meadow", "a3cdc3", lambda s: (sun(s, 1180, 200, 76, "f0b53a"), [cloud(s, *v) for v in ((230, 150, 1.1), (690, 260, .75), (870, 110, .9), (1470, 330, .8))]))
    def far(s): f = hills(s, 330, [(34, 1), (18, 3)], "c9d08f"); [s.cut(move(curve([(-20, 6), (-14, -22), (14, -24), (22, 6)], 5), x, f(x % W) + 6, s.rng.uniform(.6, 1.1)), "8aa765", step=14) for x in along(s, 22)]; hills(s, 400, [(20, 2), (10, 3)], "a9bd74")
    def mid(s):
        f = hills(s, 330, [(30, 1), (14, 2)], "e2b13c")
        for x0 in (120, 860, 1500): [s.crayon([(x0 + i * 24 + j * 12, f((x0 + i * 24 + j * 12) % W) + 14 + j * 9) for j in range(11)], 4, "b57f22", .55) for i in range(9)]
        for x in (420, 700, 1300, 1420, 1900): tree(s, x, f(x) + 12, s.rng.uniform(.7, 1), s.rng.choice(["4f7f5a", "7c9a4b", "3f6b4c"]))
        x, y = 1080, f(1080) + 18; s.cut(move([(-74, 0), (-74, -84), (74, -84), (74, 0)], x, y), RED, step=60); s.cut(move([(-92, -78), (-46, -136), (46, -136), (92, -78)], x, y), "6d2f2a", step=50); s.cut(move(box(-24, -56, 48, 56), x, y), CREAM, step=40, wob=1); s.crayon(move([(-24, -56), (24, 0)], x, y), 5, RED); s.crayon(move([(24, -56), (-24, 0)], x, y), 5, RED); [s.crayon(move([(q, -80), (q, -4)], x, y), 2.5, "8f2f1e", .6) for q in (-64, -46, -34, 34, 46, 64)]
        hills(s, 408, [(16, 2), (9, 3)], "5d8a50")
    def near(s):
        for x in along(s, 7): s.cut(move(curve([(-54, 8), (-42, -34), (-6, -50), (36, -38), (56, 8)], 8), x, 456, s.rng.uniform(.8, 1.2)), s.rng.choice(["3f6b4c", "356050"]), step=18, wob=2.4)
        for x in (300, 1260): [s.cut(move(box(-7 + i * 44, -58, 14, 62), x, 458), "d9c39a", step=40, wob=1.4) for i in range(5)]; [s.cut(move(box(-22, y, 224, 11), x, 458), "cbb283", step=90, wob=1.4) for y in (-48, -26)]
        for x in along(s, 24): flower(s, x, 458, s.rng.uniform(26, 48), s.rng.choice([CREAM, "e4576b", "f0b53a", "8f6aa0"]))
        verge(s, "3f6b4c")
    world("meadow", "a3cdc3", far, mid, near); ground("meadow", "8a5a3a", "3f6b4c", ["a87650", "6d452c", "c39a6a"])
def w_ocean():
    def sk(s):
        for i, c in enumerate(("1f7480", "19636f", "14525f", "10434f")): s.cut([(-40, 190 + i * 170)] + [(x, 190 + i * 170 + 26 * math.sin(x / 130 + i * 2)) for x in range(-40, 1660, 40)] + [(1660, 960), (-40, 960)], c, step=60, wob=2, shadow=(0, -5, 8, .25))
        for x in (260, 760, 1240): s.cut([(x, -20), (x + 90, -20), (x - 40, 760), (x - 220, 760)], "7fc0b4", step=200, wob=2, shadow=None, alpha=.13)
        for x, y, k, f in ((420, 250, 1, 1), (520, 300, .7, 1), (1050, 160, 1.1, -1), (1330, 330, .8, 1)): s.cut(move(curve([(-40, 0), (-10, -20), (30, -8), (38, 0), (30, 8), (-10, 20)], 6), x, y, k, 0, f), "4d9d98", step=18); s.cut(move([(-34, 0), (-62, -18), (-56, 0), (-62, 18)], x, y, k, 0, f), "4d9d98", step=20)
    sky("ocean", "2b8c92", sk)
    def weed(s, x, y, h, c, w=15): p = s.rng.uniform(0, 6); s.cut(ribbon([(x + math.sin(i * .62 + p) * 15 * i / 8, y - h * i / 12) for i in range(13)], w, 4), c, step=18, wob=1.6)
    def fan(s, x, y, k, c):
        def br(px, py, a, n, t):
            q = (px + math.cos(a) * n, py + math.sin(a) * n); s.cut(ribbon([(px, py), ((px + q[0]) / 2, (py + q[1]) / 2), q], t, t * .75), c, step=16, wob=1.2, shadow=SOFT); s.cut(oval(*q, t * .55, n=10), mix(c, "ffffff", .15), step=8, wob=.6, shadow=None)
            if t > 8 * k: br(*q, a - .55, n * .74, t * .72); br(*q, a + .5, n * .74, t * .72)
        br(x, y, -math.pi / 2, 44 * k, 20 * k)
    def far(s): [peak(s, x, s.rng.uniform(130, 210), s.rng.uniform(130, 260), "1d6470") for x in along(s, 7)]; [weed(s, x, 470, s.rng.uniform(170, 320), "2f8580", 24) for x in along(s, 11)]
    def mid(s):
        f = hills(s, 366, [(26, 1), (14, 2)], "2f7f80"); x, y = 1130, 382
        s.cut([(x - 150, y - 62), (x + 170, y - 92), (x + 118, y + 14), (x - 104, y + 18)], "7b4d33", step=70, wob=3); [s.crayon([(x - 138 + i * 5, y - 44 + i * 18), (x + 156 - i * 10, y - 72 + i * 21)], 3, "4a2d1e", .7) for i in range(4)]; s.cut(ribbon([(x - 6, y - 70), (x - 22, y - 236)], 13, 9), "5f3a26", step=60); s.cut([(x - 16, y - 226), (x + 86, y - 166), (x - 8, y - 112)], "e8d9b5", step=36, wob=3); [s.cut(oval(x - 70 + i * 64, y - 42 - i * 6, 14, n=14), "143c4a", step=12, wob=1, shadow=None) for i in range(3)]
        for q in along(s, 7): fan(s, q, f(q % W) + 26, s.rng.uniform(.9, 1.35), s.rng.choice(["d9603b", "c98a9a", "d9a441"]))
        hills(s, 418, [(12, 2), (8, 3)], "478f88")
    def near(s):
        for x in along(s, 15): weed(s, x, 462, s.rng.uniform(70, 160), s.rng.choice(["3d7a55", "5b9a5f", "2c6350"]))
        for x in along(s, 6): fan(s, x, 462, s.rng.uniform(.6, .95), s.rng.choice(["e8684a", "e9b23b", "a8506e"]))
        for x in along(s, 9): s.cut(move(curve([(-28, 8), (-18, -16), (12, -18), (30, 8)], 6), x, 456, s.rng.uniform(.8, 1.3)), s.rng.choice(["55707a", "6d8388"]), step=15)
        for x in (520, 1610): s.cut([(x + math.cos(a) * (24 if i % 2 == 0 else 10), 440 + math.sin(a) * (24 if i % 2 == 0 else 10)) for i, a in enumerate(np.arange(10) * math.pi / 5 - 1.57)], "e8684a", step=20, wob=1)
    world("ocean", "1f7480", far, mid, near); ground("ocean", "d9b678", "efd9a4", ["f6e7c4", "b8925a", "e8a07a"], 6)
def w_candy():
    sky("candy", "f3cdb9", lambda s: [cloud(s, x, y, k, c) for x, y, k, c in ((250, 170, 1.2, CREAM), (720, 290, .85, "f7e2d2"), (1060, 140, 1.0, CREAM), (1420, 320, .9, "f7e2d2"))])
    def cake(s, x, k):
        y = 470
        for i, (w, h) in enumerate(((150, 120), (112, 100), (74, 80))):
            c = ["e9a0a6", "f4dcae", "c4d3a0"][(i + int(x)) % 3]; s.cut(box(x - w * k, y - h * k, 2 * w * k, h * k + 6), c, step=60, wob=2.4); n = 9 - i * 2; p = [(x - w * k - 6, y - h * k - 10), (x + w * k + 6, y - h * k - 10)]
            for j in range(n * 2, -1, -1): p.append((x - w * k - 6 + (2 * w * k + 12) * j / (n * 2), y - h * k + (26 if j % 2 else 8) * k))
            s.cut(curve(p, 3), CREAM, step=16, wob=1.2, shadow=SOFT); y -= h * k
        s.cut(oval(x, y - 18 * k, 18 * k, n=16), RED, step=13); s.crayon([(x, y - 34 * k), (x + 12 * k, y - 56 * k)], 4, "4a6b3a")
    def lolly(s, x, y, k, c):
        s.cut(box(x - 5 * k, y - 132 * k, 10 * k, 136 * k), CREAM, step=60, wob=1); s.cut(oval(x, y - 160 * k, 46 * k, n=40), c, step=22, wob=1.6)
        for i in range(6): a = i * math.tau / 6; s.cut([(x, y - 160 * k)] + [(x + math.cos(a + q * .5 + r * .5) * 43 * k * r, y - 160 * k + math.sin(a + q * .5 + r * .5) * 43 * k * r) for q, r in ((0, .5), (0, 1), (.5, 1), (1, 1), (1, .5))], CREAM, step=20, wob=.8, shadow=None, alpha=.9)
    def far(s): [cake(s, x, s.rng.uniform(.7, 1.05)) for x in along(s, 6, .15)]
    def mid(s): f = hills(s, 350, [(28, 1), (14, 2)], "d9828a"); [lolly(s, x, f(x % W) + 30, s.rng.uniform(.75, 1.15), s.rng.choice([RED, "2a7f7a", ORANGE, PLUM])) for x in along(s, 9)]; hills(s, 408, [(14, 2), (9, 3)], "a8c08a")
    def near(s):
        for x in along(s, 13): r = s.rng.uniform(18, 34); s.cut(curve([(x - r, 460), (x - r * .8, 460 - r * .9), (x, 460 - r * 1.5), (x + r * .8, 460 - r * .9), (x + r, 460)], 6), s.rng.choice([RED, YELLOW, "2a7f7a", PLUM, ORANGE]), step=14); [s.cut(oval(x + s.rng.uniform(-.5, .5) * r, 460 - s.rng.uniform(.2, 1) * r, 2, n=6), CREAM, step=4, wob=.2, shadow=None, edge=0) for _ in range(7)]
        for x in along(s, 6):
            k = s.rng.uniform(.9, 1.2); p = [(x, 464), (x, 464 - 92 * k)] + [(x + 22 * k - math.cos(a) * 22 * k, 464 - 92 * k - math.sin(a) * 22 * k) for a in np.linspace(0, math.pi, 8)] + [(x + 44 * k, 464 - 78 * k)]; P = np.array(p); L = np.concatenate([[0], np.cumsum(np.hypot(*(P[1:] - P[:-1]).T))]); at = lambda d: (np.interp(d, L, P[:, 0]), np.interp(d, L, P[:, 1])); s.cut(ribbon([at(d) for d in np.linspace(0, L[-1], 26)], 17 * k), CREAM, step=30, wob=.8)
            for d in np.arange(6, L[-1] - 6, 24): s.cut(ribbon([at(d), at(d + 5), at(d + 10)], 17.5 * k), RED, step=30, wob=.6, shadow=None)
    world("candy", "f3cdb9", far, mid, near); ground("candy", "6b3e2e", "e9a0a6", ["f4dcae", "a8c08a", "8f5a43", CREAM], 13)
def w_space():
    def sk(s):
        for r, c in ((520, "242b52"), (380, "2b345f"), (240, "35406e")): s.cut(oval(1130, 330, r, n=60), c, step=60, wob=4, shadow=(0, 0, 14, .3))
        for _ in range(130):
            x, y, r = s.rng.uniform(0, 1600), s.rng.uniform(0, 860), s.rng.choice([2, 2.6, 3.4]); s.cut([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], s.rng.choice([CREAM, YELLOW, CREAM]), step=20, wob=.4, shadow=None, edge=0)
        for x, y, r in ((300, 190, 16), (720, 330, 12), (1430, 160, 18), (900, 120, 12)): s.cut([(x + math.cos(a) * (r if i % 2 == 0 else r * .42), y + math.sin(a) * (r if i % 2 == 0 else r * .42)) for i, a in enumerate(np.arange(10) * math.pi / 5 - 1.57)], YELLOW, step=30, wob=.8, shadow=SOFT)
        s.cut(oval(1130, 330, 92, n=50), "d9603b", step=32, wob=2, shadow=(5, 7, 8, .4)); [s.cut(ribbon([(1130 - math.sqrt(max(0, 88 ** 2 - q * q)), 330 + q), (1130, 330 + q + 7), (1130 + math.sqrt(max(0, 88 ** 2 - q * q)), 330 + q)], w), c, step=30, wob=1.6, shadow=None) for q, w, c in ((-40, 14, "e58a5a"), (-4, 20, "b9462a"), (40, 13, "e9a273"))]
        s.cut(move(oval(0, 0, 170, 34, n=60), 1130, 334, 1, -.24), "e8d9b5", step=34, wob=1.4, shadow=SOFT, holes=[move(oval(0, 0, 136, 21, n=50), 1130, 334, 1, -.24)], clip=None)
        s.cut([p for p in oval(1130, 330, 92, a0=math.pi + .1, a1=math.tau - .4, n=30)], "d9603b", step=32, wob=1, shadow=None)
        s.cut(oval(360, 440, 42, n=30), "8fb7a8", step=22, shadow=(4, 5, 5, .4))
    sky("space", "1d2342", sk)
    def rocket(s, x, y, k): [s.cut(move([(q * 20, -40), (q * 56, 4), (q * 16, -4)], x, y, k), RED, step=30) for q in (-1, 1)]; s.cut(move(curve([(-28, -6), (-40, -80), (-24, -140), (0, -182), (24, -140), (40, -80), (28, -6)], 7), x, y, k), CREAM, step=24, wob=1.4); s.cut(move([(-22, -142), (0, -186), (22, -142)], x, y, k), RED, step=30); s.cut(move(oval(0, -98, 18, n=18), x, y, k), BLUE, step=13); s.cut(move(box(-33, -44, 66, 10), x, y, k), YELLOW, step=40)
    def dome(s, x, y, r): s.cut(oval(x, y, r, a0=math.pi, a1=math.tau, n=24), "8fb7a8", step=22); s.crayon([(x - r * .62, y - r * .4), (x - r * .4, y - r * .66)], 6, CREAM, .7); s.cut(box(x - r * 1.15, y - 4, r * 2.3, 22), "c9c2ae", step=60); [s.cut(oval(x + q * r * .6, y + 7, 6, n=8), YELLOW, step=6, shadow=None) for q in (-1, 0, 1)]
    def far(s): [peak(s, x, s.rng.uniform(130, 200), s.rng.uniform(100, 210), "4b5482") for x in along(s, 9)]
    def mid(s):
        f = hills(s, 362, [(24, 1), (14, 2)], "8d8a96"); rocket(s, 330, 384, 1); rocket(s, 1560, 390, .85); [dome(s, x, 388, s.rng.uniform(46, 66)) for x in (780, 1090, 1880)]
        s.crayon([(1300, 386), (1300, 270)], 5, CREAM, 1, 0); s.cut([(1303, 268), (1366, 282), (1303, 306)], RED, step=30); hills(s, 414, [(12, 2), (9, 3)], "a8a4a0")
    def near(s):
        for x in along(s, 8): [s.cut([(x + d - w, 462), (x + d - w * .7, 462 - h * .7), (x + d, 462 - h), (x + d + w * .8, 462 - h * .66), (x + d + w, 462)], c, step=30, wob=1.4) for d, w, h, c in ((-17, 11, s.rng.uniform(36, 56), "2a7f7a"), (17, 11, s.rng.uniform(34, 50), "2a7f7a"), (0, 14, s.rng.uniform(62, 90), "57a69a"))]
        for x in along(s, 11): s.cut(move(curve([(-28, 8), (-20, -16), (8, -20), (30, 8)], 6), x, 456, s.rng.uniform(.7, 1.3)), s.rng.choice(["77736f", "bdb7a8"]), step=15)
    def craters(s): [(s.cut(oval(x, y, r, r * .36, n=26), "8c8578", step=20, shadow=None), s.cut(oval(x + 3, y + r * .07, r * .8, r * .24, n=22), "6f6960", step=16, shadow=None)) for x, y, r in [(s.rng.uniform(0, W), s.rng.uniform(80, 280), s.rng.uniform(18, 48)) for _ in range(24)]]
    world("space", "2b345f", far, mid, near); ground("space", "a59d8c", "d3ccb8", ["8c8578", "c9c2ae"], 5, craters)
def w_town():
    sky("town", "eaa765", lambda s: (s.cut(oval(1080, 560, 100, n=50), "f6d68a", step=34, wob=2, shadow=(0, 0, 14, .2)), [cloud(s, *v) for v in ((260, 200, 1.1, "f3cfa2"), (760, 130, .8, "f3cfa2"), (1350, 260, 1.0, "f0bd8c"))], [s.crayon([(x - 13, y + 5), (x - 6, y - 3), (x, y + 4), (x + 6, y - 3), (x + 13, y + 5)], 4, INK, .8, 0) for x, y in ((560, 330), (610, 300), (668, 345))]))
    def house(s, x, y, w, h, c, roof, kind):
        s.cut(box(x - w / 2, y - h, w, h + 6), c, step=70, wob=2.4); rp = {0: [(x - w/2 - 12, y - h + 4), (x, y - h - w * .52), (x + w/2 + 12, y - h + 4)], 1: [(x - w/2 - 10, y - h + 4), (x - w * .3, y - h - w * .3), (x + w * .3, y - h - w * .3), (x + w/2 + 10, y - h + 4)], 2: [(x - w/2 - 4, y - h + 4)] + [(x - w/2 - 4 + (w + 8) * i / 5, y - h - (18 if i in (1, 4) else 40 if i in (2, 3) else 0)) for i in range(6)] + [(x + w/2 + 4, y - h + 4)]}[kind]
        if kind != 2 and s.rng.random() < .7: s.cut(box(x + w * .2, y - h - w * .44, 17, w * .36), "6d3a32", step=40)
        s.cut(rp, roof, step=60, wob=2)
        n = 2 if w < 125 else 3
        for r in range(int((h - 52) // 48)):
            for i in range(n): wx = x - w/2 + w * (i + .5) / n; s.cut(box(wx - 11, y - h + 18 + r * 48, 22, 28), s.rng.choice(["fbd46b", "fbd46b", "44606e"]), step=40, wob=.9, shadow=None); s.crayon([(wx, y - h + 18 + r * 48), (wx, y - h + 46 + r * 48)], 2.4, c, 1, 0)
        s.cut([(x - 13, y + 5), (x - 13, y - 30), (x, y - 40), (x + 13, y - 30), (x + 13, y + 5)], s.rng.choice(["5b2f2a", "2f5d5a", "35506b"]), step=30, wob=1); dot(s, x + 7, y - 14, 2, "fbd46b")
    def far(s): [(s.cut([(x - w/2, 480), (x - w/2, 480 - h), (x - w * .1, 480 - h - (30 if i % 3 == 0 else 0)), (x + w/2, 480 - h), (x + w/2, 480)], s.rng.choice(["a1604f", "8f5550"]), step=70, wob=2), [s.cut(box(x + q * w * .22 - 5, 494 - h + r * 32, 10, 14), "f6d68a", step=30, wob=.6, shadow=None) for r in range(int(h // 36)) for q in (-1, 1) if s.rng.random() < .5]) for i, (x, w, h) in enumerate([(x, s.rng.uniform(62, 110), s.rng.uniform(150, 330)) for x in along(s, 21, .2)])]
    def mid(s):
        cs = ["e9d3a7", "d98a5f", "8aa29a", "c9705a", "d9b45f", "b98aa0"]; r = ["7b3b3b", "44505e", "5b4a3a"]
        for i, x in enumerate(along(s, 13, .1)):
            if i != 6: house(s, x, 430, s.rng.uniform(104, 146), s.rng.uniform(112, 190), cs[i % 6], r[i % 3], i % 3)
        x = along(Sheet(8, 8, 1), 13, 0)[6]; s.cut(box(x - 46, 150, 92, 290), "d9c39a", step=80, wob=2); s.cut([(x - 62, 156), (x, 36), (x + 62, 156)], "44505e", step=60); s.crayon([(x, 40), (x, 10)], 4, INK, 1, 0); s.cut(oval(x, 208, 36, n=34), CREAM, step=20); s.crayon([(x, 208), (x, 184)], 6, INK, 1, 0); s.crayon([(x, 208), (x + 17, 216)], 6, RED, 1, 0); [s.crayon([(x + math.cos(a) * 28, 208 + math.sin(a) * 28), (x + math.cos(a) * 32, 208 + math.sin(a) * 32)], 3, INK, 1, 0) for a in np.arange(12) * math.pi / 6]; [s.crayon([(x - 40, y), (x + 40, y + 2)], 2.5, "a98f62", .6) for y in range(270, 430, 22)]
    def near(s):
        for x in along(s, 6, .1): s.cut(ribbon([(x, 464), (x, 400), (x, 340)], 9, 7), INK, step=60, wob=.8); s.cut([(x - 13, 338), (x - 18, 306), (x + 18, 306), (x + 13, 338)], "fbd46b", step=40); s.cut([(x - 22, 308), (x, 288), (x + 22, 308)], INK, step=40, wob=.8)
        for x in along(s, 9): s.cut(move(curve([(-40, 8), (-36, -26), (0, -32), (38, -26), (42, 8)], 7), x, 456, s.rng.uniform(.8, 1.1)), s.rng.choice(["4e6b4b", "3d5a45"]), step=17, wob=2.4)
    def cob(s):
        for r in range(8): [s.cut(rbox((i + (r % 2) * .5) * W / 40 - 22, 30 + r * 35, 45, 30, 8), s.rng.choice(["8d7f78", "7c6f6a", "9d9088"]), step=24, wob=1.6, shadow=(1, 2, 1.5, .3)) for i in range(40)]
    world("town", "eaa765", far, mid, near); ground("town", "5a4d4a", "b8a896", ["8d7f78"], 4, cob)
def w_snow():
    def sk(s):
        for i, c in enumerate(("9db9bd", "b4cbc9", "c9d9d2")): s.cut([(-40, 130 + i * 120)] + [(x, 130 + i * 120 + 34 * math.sin(x / 210 + i * 1.7)) for x in range(-40, 1660, 40)] + [(1660, 960), (-40, 960)], c, step=70, wob=2, shadow=(0, -3, 8, .16))
        s.cut(oval(1210, 200, 58, n=40), CREAM, step=30, wob=2, shadow=(3, 5, 6, .2))
    sky("snow", "86a7af", sk)
    def far(s): [peak(s, x, s.rng.uniform(170, 240), s.rng.uniform(230, 370), "5f7f93", CREAM) for x in along(s, 8, .2)]
    def mid(s):
        f = hills(s, 352, [(28, 1), (14, 2)], "dfe8e4"); [fir(s, x, f(x % W) + 20, s.rng.uniform(.8, 1.2), s.rng.choice(["2f5a50", "3d6b5a"]), CREAM) for x in along(s, 9)]
        x, y = 640, 408; s.cut(box(x - 62, y - 66, 124, 72), "7b4d33", step=60); [s.crayon([(x - 58, y - 54 + i * 16), (x + 58, y - 53 + i * 16)], 3, "4a2d1e", .7) for i in range(4)]; s.cut([(x - 82, y - 58), (x, y - 128), (x + 82, y - 58), (x + 66, y - 52), (x, y - 100), (x - 66, y - 52)], CREAM, step=34, wob=2.4); s.cut([(x - 64, y - 62), (x, y - 110), (x + 64, y - 62)], "5f3a26", step=50, shadow=None); s.cut([(x - 82, y - 58), (x, y - 128), (x + 82, y - 58), (x + 60, y - 60), (x, y - 106), (x - 60, y - 60)], CREAM, step=34, wob=2); s.cut(box(x - 12, y - 40, 24, 46), RED, step=40); s.cut(box(x + 24, y - 42, 22, 22), "fbd46b", step=30, shadow=None)
        hills(s, 416, [(12, 2), (8, 3)], "f3f1e8")
    def near(s):
        for x in along(s, 5): fir(s, x, 464, s.rng.uniform(.6, .82), "2c5549", CREAM)
        for x in (330, 1380): dot(s, x, 436, 29, CREAM, SOFT); dot(s, x + 1, 394, 21, CREAM, SOFT); s.cut([(x + 2, 394), (x + 24, 398), (x + 2, 402)], ORANGE, step=30, wob=.6, shadow=SOFT); dot(s, x - 5, 387, 2.6, INK); dot(s, x + 9, 387, 2.6, INK); s.cut(ribbon([(x - 20, 411), (x, 416), (x + 20, 411)], 9), RED, step=18); s.cut([(x + 8, 414), (x + 20, 414), (x + 18, 440), (x + 10, 440)], RED, step=30, shadow=SOFT); s.crayon([(x - 26, 430), (x - 54, 408)], 4, "5a3d2b", 1, 0); s.crayon([(x + 26, 430), (x + 52, 402)], 4, "5a3d2b", 1, 0)
        for x in along(s, 9): s.cut(move(curve([(-62, 12), (-40, -12), (6, -20), (48, -10), (66, 12)], 7), x, 458, s.rng.uniform(.8, 1.2)), "f6f3ea", step=22)
    world("snow", "b4cbc9", far, mid, near); ground("snow", "9db9bd", "f6f3ea", ["c9d9d2", "86a7af", CREAM], 12)
def w_farm():
    sky("farm", "f2cf7d", lambda s: (s.cut(oval(420, 300, 92, n=50), "e58a3a", step=34, wob=2, shadow=(3, 5, 8, .2)), [cloud(s, *v) for v in ((820, 170, 1.1, CREAM), (1330, 260, .85, "f8e6bd"), (160, 130, .7, "f8e6bd"))]))
    def far(s): hills(s, 340, [(22, 1), (12, 3)], "b9b86a"); [s.cut(move(curve([(-14, 6), (-11, -44), (0, -64), (11, -44), (14, 6)], 5), x, 372, s.rng.uniform(.8, 1.2)), "6f7f4a", step=16) for x in along(s, 26)]; hills(s, 404, [(12, 2), (8, 3)], "c9a24a")
    def mid(s):
        f = hills(s, 340, [(20, 1), (10, 2)], "8fa554")
        for x0 in (40, 720, 1400):
            for i in range(9): p = [(x0 + i * 40 + j * 7 * (i - 4) * .35, f((x0 + i * 40) % W) + 12 + j * 13) for j in range(8)]; s.cut(ribbon(p, 7, 17), "6b4a2c", step=26, wob=1.2, shadow=None, edge=.05); [s.cut(oval(q[0], q[1] - 4, 5 + j, n=8), "4e7f4b", step=8, wob=1, shadow=None, edge=.05) for j, q in enumerate(p) if j % 2]
        x, y = 560, f(560) + 26; s.cut(box(x - 34, y - 150, 68, 156), "d9c9a8", step=60); [s.crayon([(x - 32, y - 130 + i * 24), (x + 32, y - 128 + i * 24)], 3, "a08d66", .7) for i in range(6)]; s.cut(oval(x, y - 148, 36, 34, a0=math.pi, a1=math.tau, n=16), RED, step=18)
        x, y = 1240, f(1240) + 20; s.cut([(x - 13, y), (x - 8, y - 122), (x + 8, y - 122), (x + 13, y)], "7b4d33", step=60); [s.cut(move([(-7, 0), (-12, -70), (12, -70), (7, 0)], x, y - 122, 1, a + .35), CREAM, step=40, wob=1.2) for a in np.arange(4) * math.pi / 2]; dot(s, x, y - 122, 9, RED, SOFT)
        hills(s, 414, [(10, 2), (7, 3)], "6e8f45")
    def near(s):
        for x in along(s, 6): s.cut(oval(x, 430, 36, n=30), "d9a441", step=20, wob=1.6); [s.crayon(oval(x, 430, r, a0=.4, a1=5.6, n=24), 3.4, "9c6f22", .7) for r in (26, 17, 8)]
        for x in along(s, 7): h = s.rng.uniform(90, 130); s.cut(ribbon([(x, 464), (x + 3, 464 - h)], 7, 5), "4e7f4b", step=40, wob=1); [s.cut(move(oval(0, -21, 6.5, 14, n=10), x + 3, 464 - h, 1, a), YELLOW, step=9, wob=.6, shadow=None) for a in np.arange(11) * math.tau / 11]; dot(s, x + 3, 464 - h, 13, "5f3a26", SOFT); s.cut(move(curve([(0, 0), (16, -16), (36, -6), (16, 6)], 5), x + 1, 464 - h * .45), "5d8a50", step=12)
        verge(s, "5d7f3c")
    world("farm", "f2cf7d", far, mid, near); ground("farm", "7c4f31", "5d7f3c", ["a87650", "5d3a22", "c39a6a"])
if doing("worlds") or want & {"meadow", "ocean", "candy", "space", "town", "snow", "farm"}:
    for n in ("meadow", "ocean", "candy", "space", "town", "snow", "farm"):
        if doing("worlds") or n in want: globals()["w_" + n]()

# ------------------------------------------------------------------ monsters: every world has its own kind of beast
def fringe(s, x0, x1, y, up, c, teeth=16, bow=0, shadow=(1, 4, 3, .32)):
    """A torn strip of paper fur."""
    n = max(3, int((x1 - x0) / teeth)); top = [(x0 + (x1 - x0) * i / 10, y - up - bow * math.sin(math.pi * i / 10)) for i in range(11)]; low = []
    for i in range(n, -1, -1): x = x0 + (x1 - x0) * i / n; b = bow * math.sin(math.pi * i / n); low += [(x, y - b + s.rng.uniform(-4, 6))]; low += [(x - (x1 - x0) / n / 2, y - b - 15 + s.rng.uniform(-4, 4))] if i else []
    s.cut(top + low, c, step=30, wob=1.2, shadow=shadow)
DIZZY = False
def swap(l, real, silly):
    """Draw the usual face, or put the silly one in the very same place. Everything else on the beast stays exactly as it was."""
    if not DIZZY: return real()
    a, c = l.a.copy(), l.c.copy(); real(); st = l.rng.getstate(); l.a[:], l.c[:] = a, c; l.rng.seed(5); silly(); l.rng.setstate(st)
def whirl(l, x, y, r, way=1, white=CREAM, c=INK, cut=True):
    """An eye that has gone all swirly."""
    if cut: l.cut(oval(x, y, r, r * 1.04, n=22), white, step=r * .7, wob=.5, shadow=(1, 2, 1.5, .3))
    l.crayon([(x + way * math.cos(t) * r * .78 * t / 14.5, y + math.sin(t) * r * .78 * t / 14.5) for t in np.linspace(.6, 14.5, 60)], max(2.6, r * .15), c, 1, 0)
def woozy(l, x, y, w, c=INK, tongue="e4848e", t=6):
    """A wobbly line of a mouth with the tongue hanging out."""
    l.cut(curve([(x + w * .15, y), (x + w * .62, y - 1), (x + w * .6, y + w * .5), (x + w * .38, y + w * .66), (x + w * .17, y + w * .48)], 5), tongue, step=9, wob=.7, shadow=SOFT)
    l.crayon([(x - w + 2 * w * i / 24, y + 5 * math.sin(i * 1.05)) for i in range(25)], t, c, 1, 0)
def m_meadow():   # Bramble, a walking hedge
    s = Sheet(420, 420, 3)
    for q in (-1, 1): s.cut(ribbon([(210 + q * 62, 330), (210 + q * 66, 400)], 26, 22), "5a3d2b", step=30); s.cut(curve([(210 + q * 66 - 32, 408), (210 + q * 66 - 24, 390), (210 + q * 66 + 10, 386), (210 + q * 66 + 34, 408)], 5), "5a3d2b", step=14, shadow=SOFT); s.cut(ribbon([(210 + q * 130, 220), (210 + q * 172, 280), (210 + q * 166, 330)], 20, 14), "5a3d2b", step=24); [s.cut(ribbon([(210 + q * 166, 326), (210 + q * 166 + d, 352)], 8, 4), "5a3d2b", step=20, shadow=SOFT) for d in (-13, 0, 13)]
    for q in (-1, 1): s.cut(ribbon([(210 + q * 52, 110), (210 + q * 76, 58), (210 + q * 70, 20)], 13, 7), "7b5236", step=20); s.cut(ribbon([(210 + q * 74, 62), (210 + q * 108, 40)], 9, 5), "7b5236", step=20, shadow=SOFT)
    s.cut(curve([(48, 330), (40, 210), (84, 118), (210, 84), (336, 118), (380, 210), (372, 330), (210, 356)]), "3f6b4c", step=28, wob=3)
    for i in range(120):
        a, r = s.rng.uniform(0, 6.28), math.sqrt(s.rng.random()); x, y = 210 + math.cos(a) * r * 158, 224 + math.sin(a) * r * 124
        if (x - 210) ** 2 / 92 ** 2 + (y - 212) ** 2 / 62 ** 2 < 1: continue
        s.cut(move(curve([(0, 0), (-9, -14), (0, -32), (9, -14)], 4), x, y + 12, s.rng.uniform(.8, 1.25), a + 1.57 if r > .5 else s.rng.uniform(-1, 1)), s.rng.choice(["3f6b4c", "5d8a50", "7c9a4b", "356050", "8aa765"]), step=10, wob=.8, shadow=(1, 2, 2, .32))
    s.cut(curve([(120, 212), (150, 164), (210, 150), (270, 164), (300, 212), (262, 262), (210, 270), (158, 262)]), "26392c", step=24, wob=2, shadow=None)
    def real():
        for q in (-1, 1): eye(s, 210 + q * 38, 204, 20, (q * -.1, .12), "f6d68a"); s.cut([(210 + q * 14, 188), (210 + q * 64, 172), (210 + q * 64, 184), (210 + q * 16, 200)], "5d8a50", step=20, wob=1, shadow=SOFT)
        smile(s, 210, 236, 30, 10, "f6d68a", 5)
    swap(s, real, lambda: (whirl(s, 172, 200, 25, 1, "f6d68a"), whirl(s, 248, 200, 25, -1, "f6d68a"), woozy(s, 210, 240, 28, "f6d68a", t=5)))
    [dot(s, x, y, 9, RED, SOFT) for x, y in ((96, 150), (118, 138), (330, 260), (318, 278), (300, 120))]; return s
def m_ocean():    # Old Crab
    s = Sheet(420, 420, 4)
    for q in (-1, 1):
        for i in range(3): a = .5 + i * .42; k = (210 + q * (96 + i * 12), 296 - i * 22); s.cut(ribbon([k, (k[0] + q * 52, k[1] - 14 + i * 4), (k[0] + q * (60 + i * 8), 404)], 17, 8), "b9462a", step=24)
        s.cut(ribbon([(210 + q * 110, 230), (210 + q * 160, 190), (210 + q * 148, 140)], 22, 18), "c9553a", step=24); s.cut(move(curve([(0, 40), (-44, 10), (-42, -48), (-16, -70), (-10, -26), (2, -12), (14, -30), (24, -66), (44, -34), (40, 14)], 7), 210 + q * 146, 104, 1, q * .15, q), "d9603b", step=20, wob=1.6)
        s.cut(ribbon([(210 + q * 40, 190), (210 + q * 46, 130)], 12, 10), "c9553a", step=24); swap(s, lambda: eye(s, 210 + q * 47, 116, 24, (-q * .2, .16)), lambda: whirl(s, 210 + q * 47, 114, 29, q))
    s.cut(curve([(70, 262), (92, 200), (160, 168), (260, 168), (328, 200), (350, 262), (310, 326), (210, 346), (110, 326)]), "d9603b", step=30, wob=2.4); s.cut(curve([(112, 296), (210, 282), (308, 296), (280, 326), (210, 338), (140, 326)]), "f0c9a0", step=26, wob=1.6, shadow=None)
    for x, y, r in ((130, 226, 11), (160, 204, 8), (290, 222, 12), (262, 200, 7), (116, 254, 6), (308, 252, 7)): dot(s, x, y, r, "a83c22")
    swap(s, lambda: (s.crayon([(168, 256), (188, 264), (210, 258), (232, 264), (252, 256)], 6, INK, 1, 0), s.cut([(190, 262), (202, 262), (196, 276)], CREAM, step=30, wob=.5, shadow=None)), lambda: woozy(s, 210, 254, 42))
    [s.cut(oval(x, y, 9, n=10), "e8d9b5", step=8, shadow=SOFT) for x, y in ((206, 182), (222, 188), (212, 196))]; return s
def m_candy():    # Cake Grump
    s = Sheet(420, 420, 5)
    for q in (-1, 1): s.cut(box(210 + q * 60 - 18, 340, 36, 56), "8f5a43", step=30); s.cut(curve([(210 + q * 64 - 34, 408), (210 + q * 64 - 26, 386), (210 + q * 64 + 26, 386), (210 + q * 64 + 34, 408)], 5), "6b3e2e", step=14, shadow=SOFT); s.cut(ribbon([(210 + q * 140, 250), (210 + q * 178, 292), (210 + q * 150, 326)], 18, 14), "8f5a43", step=22); dot(s, 210 + q * 148, 330, 15, CREAM, SOFT)
    for x, h, c in ((136, 62, BLUE), (210, 78, RED), (284, 62, "2a7f7a")): s.cut(box(x - 9, 122 - h, 18, h + 10), CREAM, step=40, wob=1); [s.cut([(x - 9, 122 - h + j * 20), (x + 9, 112 - h + j * 20), (x + 9, 120 - h + j * 20), (x - 9, 130 - h + j * 20)], c, step=30, wob=.6, shadow=None) for j in range(4) if 130 - h + j * 20 < 124]; s.cut(move(curve([(0, 10), (-9, -4), (0, -24), (9, -4)], 5), x, 112 - h), YELLOW, step=9, wob=.6, shadow=SOFT); s.cut(move(curve([(0, 7), (-4, -1), (0, -12), (4, -1)], 5), x, 112 - h), ORANGE, step=7, wob=.4, shadow=None)
    s.cut([(66, 130), (354, 130), (346, 356), (74, 356)], "b9785a", step=60, wob=2.6); [s.cut(box(72, y, 276, 17), "f0cfd0", step=60, wob=2, shadow=None) for y in (222, 296)]
    p = [(52, 112), (368, 112)]; n = 8
    for i in range(n * 2 + 1): p.append((368 - 316 * i / (n * 2), (212 if i % 4 == 1 else 190) if i % 2 else 158))
    s.cut(curve(p, 6), "e4848e", step=20, wob=1.8); [s.cut(move(box(-8, -2.5, 16, 5), s.rng.uniform(76, 344), s.rng.uniform(122, 150), 1, s.rng.uniform(0, 3)), s.rng.choice([CREAM, YELLOW, "2a7f7a", BLUE]), step=20, wob=.4, shadow=None) for _ in range(22)]
    def real():
        for q in (-1, 1): eye(s, 210 + q * 50, 236, 25, (-q * .15, .18)); s.cut([(210 + q * 18, 226), (210 + q * 86, 196), (210 + q * 88, 212), (210 + q * 22, 242)], "6b3e2e", step=24, wob=1, shadow=SOFT)
        s.crayon([(172 + i * 7.6, 298 - 13 * math.sin(math.pi * i / 10)) for i in range(11)], 7, "4a2a1f", 1, 0)
    swap(s, real, lambda: (whirl(s, 158, 236, 33, 1), whirl(s, 262, 236, 33, -1), woozy(s, 210, 296, 44, "4a2a1f", CREAM, 7))); return s
def m_space():    # Longshanks, one eye and three legs
    s = Sheet(420, 420, 6); c, d = "7f9a4e", "5f7a3c"
    for x, k in ((150, -34), (210, 0), (270, 34)): s.cut(ribbon([(200 + (x - 210) * .4, 250), (x, 320), (x + k * .5, 400)], 19, 14), d, step=24); s.cut(oval(x + k * .5, 402, 25, 12, n=16), d, step=11, shadow=SOFT)
    for q in (-1, 1): s.cut(ribbon([(210 + q * 50, 190), (210 + q * 110, 226), (210 + q * 134, 296)], 15, 11), d, step=22); [s.cut(ribbon([(210 + q * 134, 292), (210 + q * 134 + e, 322)], 9, 7), d, step=18, shadow=SOFT) for e in (-14, 0, 14)]
    s.cut(ribbon([(210, 60), (224, 28), (212, 8)], 9, 6), d, step=16); dot(s, 211, 12, 13, "d9603b", SOFT)
    s.cut(curve([(144, 262), (136, 170), (150, 88), (210, 48), (270, 88), (284, 170), (276, 262), (210, 292)]), c, step=26, wob=2); [s.cut(oval(x, y, r, r * .8, n=14), d, step=10, shadow=None) for x, y, r in ((164, 214, 13), (252, 236, 15), (184, 262, 9), (262, 186, 8), (222, 270, 7))]
    def real():
        s.cut(oval(210, 130, 50, 48, n=34), CREAM, step=20, shadow=SOFT); s.cut(oval(212, 136, 27, n=24), "d9603b", step=14, shadow=None); s.cut(oval(212, 138, 13, 16, n=14), INK, step=9, shadow=None); dot(s, 203, 126, 6, CREAM); s.cut(curve([(158, 108), (180, 80), (210, 72), (240, 80), (262, 108), (238, 102), (210, 98), (182, 102)]), d, step=18, wob=1, shadow=SOFT)
        s.crayon([(178 + i * 6.4, 204 + 12 * math.sin(math.pi * i / 10)) for i in range(11)], 6, INK, 1, 0); s.cut([(196, 213), (208, 215), (202, 226)], CREAM, step=30, wob=.4, shadow=None)
    swap(s, real, lambda: (whirl(s, 210, 128, 56, 1), woozy(s, 212, 212, 36))); return s
def m_town():     # Old Tick-Tock, a wind-up strongbox
    s = Sheet(420, 420, 7)
    s.cut(ribbon([(330, 220), (372, 220)], 14), "87867c", step=30); s.cut(move(curve([(0, 0), (6, -34), (34, -40), (40, -14), (22, 0), (40, 14), (34, 40), (6, 34)], 6), 366, 220), YELLOW, step=16, holes=[oval(390, 199, 9, n=12), oval(390, 241, 9, n=12)])
    for q in (-1, 1): s.cut(box(210 + q * 62 - 17, 330, 34, 60), "87867c", step=30); [s.crayon([(210 + q * 62 - 14, y), (210 + q * 62 + 14, y)], 3, INK, .7) for y in (344, 358, 372)]; s.cut(rbox(210 + q * 66 - 36, 384, 72, 24, 7), "44505e", step=24, shadow=SOFT)
    s.cut(ribbon([(88, 236), (46, 268), (56, 320)], 15), "87867c", step=20); s.cut(curve([(40, 316), (72, 316), (76, 344), (62, 336), (56, 350), (48, 336), (36, 344)], 4), "44505e", step=12, shadow=SOFT)
    s.cut(rbox(82, 104, 256, 238, 16), "c9705a", step=60, wob=2.4); s.cut(rbox(98, 120, 224, 206, 10), "d98a5f", step=60, wob=2, shadow=None); [dot(s, x, y, 6.5, YELLOW, SOFT) for x in (108, 312) for y in (130, 316)]
    s.cut(box(226, 262, 74, 44), "e9d3a7", step=30, shadow=SOFT); [s.crayon([(230 + i * 11, 262), (230 + i * 11, 268)], 2.4, "8a6a45", 1, 0) for i in range(7)]; s.cut(box(118, 72, 184, 34), "44505e", step=50); s.cut([(196, 74), (224, 74), (216, 34), (204, 34)], "44505e", step=30); dot(s, 210, 30, 12, RED, SOFT)
    def real():
        for q, r in ((-1, 41), (1, 33)): x = 210 + q * 50; s.cut(oval(x, 188, r, n=30), YELLOW, step=16, shadow=SOFT); s.cut(oval(x, 188, r - 9, n=26), CREAM, step=14, shadow=None); s.cut(oval(x + 4, 190, r * .34, n=14), INK, step=9, shadow=None, edge=0)
        [s.crayon([(160 + math.cos(a) * 25, 188 + math.sin(a) * 25), (160 + math.cos(a) * 30, 188 + math.sin(a) * 30)], 3, INK, 1, 0) for a in np.arange(12) * math.pi / 6]
    def silly():
        for q, r in ((-1, 45), (1, 37)): x = 210 + q * 50; s.cut(oval(x, 188, r, n=30), YELLOW, step=16, shadow=SOFT); whirl(s, x, 188, r - 9, q)
        s.crayon([(130, 120), (150, 126), (172, 118), (190, 128)], 5, "5b2f2a", 1, 0)
    swap(s, real, silly)
    s.cut(rbox(126, 252, 84, 44, 5), "5b2f2a", step=30, shadow=None); [s.cut(box(130 + i * 13.4, 256, 10.4, 36), CREAM, step=30, wob=.7, shadow=None) for i in range(6)]; s.crayon([(128, 274), (208, 274)], 4, "5b2f2a", 1, 0); return s
def m_snow():     # Shag, the yeti
    s = Sheet(420, 420, 8); a, b, c = "f6f3ea", "dfe8e4", "c3d3d3"
    for q in (-1, 1): s.cut(curve([(210 + q * 62 - 46, 410), (210 + q * 62 - 38, 376), (210 + q * 62 + 30, 372), (210 + q * 62 + 48, 410)], 5), "5f7f93", step=16); s.cut(move([(0, 0), (-12, -42), (10, -70), (22, -30)], 210 + q * 74, 96, 1, 0, q), "b98a5e", step=24)
    s.cut(curve([(66, 386), (58, 250), (92, 118), (150, 64), (210, 50), (270, 64), (328, 118), (362, 250), (354, 386), (210, 396)]), c, step=30, wob=3)
    for i, y in enumerate((398, 356, 314, 272, 230)): w = 158 - i * 5; fringe(s, 210 - w, 210 + w, y, 62, (b, a, c)[i % 3], 19, -6)
    for q in (-1, 1):
        s.cut(curve([(210 + q * 112, 168), (210 + q * 168, 214), (210 + q * 186, 300), (210 + q * 150, 330), (210 + q * 122, 250)], 8), b, step=26, wob=2); [fringe(s, min(210 + q * 124, 210 + q * 184) + 0, max(210 + q * 124, 210 + q * 184), y, 40, (a, c)[k % 2], 17) for k, y in enumerate((326, 286, 246))]; s.cut(curve([(210 + q * 166 - 24, 322), (210 + q * 166 - 20, 352), (210 + q * 166, 360), (210 + q * 166 + 20, 350), (210 + q * 166 + 22, 322)], 5), "5f7f93", step=13, shadow=SOFT)
    s.cut(curve([(136, 172), (150, 116), (210, 98), (270, 116), (284, 172), (262, 222), (210, 236), (158, 222)]), "5f7f93", step=24, wob=1.6, shadow=SOFT); fringe(s, 128, 292, 126, 48, a, 18, 14)
    swap(s, lambda: [eye(s, 210 + q * 34, 158, 17, (-q * .1, .1)) for q in (-1, 1)], lambda: [whirl(s, 210 + q * 35, 152, 24, q) for q in (-1, 1)])
    s.cut(curve([(194, 178), (210, 172), (226, 178), (210, 190)], 5), "35506b", step=9, shadow=None); swap(s, lambda: (s.crayon([(172 + i * 7.6, 204 + 8 * math.sin(math.pi * i / 10)) for i in range(11)], 6, "263b50", 1, 0), [s.cut([(210 + q * 26 - 7, 207), (210 + q * 26 + 7, 207), (210 + q * 26, 188)], CREAM, step=30, wob=.5, shadow=None) for q in (-1, 1)]), lambda: woozy(s, 210, 204, 34, "263b50")); return s
def m_farm():     # Corvin the crow
    s = Sheet(420, 420, 9); k, k2 = "2e3140", "444a5e"
    for q in (-1, 1): s.cut(ribbon([(210 + q * 34, 320), (210 + q * 38, 398)], 11, 9), ORANGE, step=30); [s.cut(ribbon([(210 + q * 38, 396), (210 + q * 38 + d, 410)], 8, 4), ORANGE, step=20, shadow=SOFT) for d in (-30, 0, 30)]
    [s.cut(ribbon([(250, 290), (322 + i * 8, 344 + i * 14 - 20)], 40, 13), (k, k2)[i % 2], step=30) for i in range(3)]
    s.cut(curve([(108, 262), (118, 176), (170, 116), (232, 114), (290, 168), (304, 262), (262, 334), (180, 342), (126, 316)]), k, step=28, wob=2.2)
    for i in range(5): s.cut(ribbon([(262 - i * 4, 190 + i * 20), (316 - i * 6, 236 + i * 23)], 34, 11), (k2, "383c4e")[i % 2], step=26, shadow=SOFT)
    fringe(s, 132, 236, 262, 34, k2, 17, -6, SOFT); fringe(s, 140, 230, 232, 30, "383c4e", 17, -6, SOFT)
    s.cut([(122, 176), (32, 196), (118, 212)], ORANGE, step=40, wob=1.4); s.cut([(120, 206), (54, 206), (118, 226)], "b55a1c", step=40, wob=1.2, shadow=SOFT)
    swap(s, lambda: (eye(s, 164, 172, 25, (-.2, .08)), s.cut([(134, 150), (196, 142), (196, 156), (136, 164)], k2, step=24, wob=.8, shadow=SOFT)), lambda: (whirl(s, 166, 170, 33, 1), s.cut(curve([(60, 204), (84, 206), (82, 238), (68, 246), (58, 232)], 5), "e4848e", step=9, wob=.7, shadow=SOFT)))
    s.cut(oval(196, 112, 108, 22, n=44), "d9a441", step=26, wob=1.8); s.cut(curve([(132, 108), (144, 42), (196, 26), (250, 44), (260, 108), (196, 118)]), "e6bb62", step=24, wob=1.6, shadow=SOFT); s.cut([(133, 84), (258, 84), (261, 106), (131, 106)], RED, step=40, shadow=None); [s.crayon([(140 + i * 22, 52), (136 + i * 23, 80)], 2.6, "a87a28", .7) for i in range(6)]; [s.cut(ribbon([(300, 112), (326 + i * 10, 100 + i * 14)], 5, 2), "d9a441", step=20, shadow=None) for i in range(3)]; return s
MONSTERS = ("meadow", "ocean", "candy", "space", "town", "snow", "farm")
if doing("monsters"):
    for n in MONSTERS:
        DIZZY = False; save(globals()["m_" + n](), f"monster_{n}")
        DIZZY = True; save(globals()["m_" + n](), f"monster_{n}_dizzy")

# ------------------------------------------------------------------ buddies
def face(s, x, y, d, r=9, cheeks="d98a7a"):
    for q in (-1, 1): s.cut(oval(x + q * d, y, r * .72, r, n=12), INK, step=r * .7, wob=.3, shadow=None, edge=0); dot(s, x + q * d - r * .2, y - r * .35, r * .26, CREAM); (cheeks and s.cut(oval(x + q * d * 1.75, y + r * 1.5, r * .9, r * .6, n=10), cheeks, step=6, wob=.4, shadow=None, edge=0))
def b_meadow():
    s = Sheet(200, 220, 2); [(s.cut(move(curve([(-15, 0), (-20, -52), (0, -88), (18, -52), (13, 0)], 6), 100 + q * 26, 98, 1, q * .16), "f3e6d0", step=16), s.cut(move(curve([(-7, -8), (-9, -48), (0, -70), (8, -48), (6, -8)], 6), 100 + q * 26, 98, 1, q * .16), "e4a79c", step=14, shadow=None)) for q in (-1, 1)]
    s.cut(oval(152, 186, 17, n=14), CREAM, step=9); s.cut(curve([(50, 206), (46, 160), (72, 128), (128, 128), (154, 160), (150, 206)]), "f3e6d0", step=20); s.cut(oval(100, 116, 48, 42, n=30), "f3e6d0", step=20); face(s, 100, 112, 19); s.cut([(94, 124), (106, 124), (100, 131)], "d98a7a", step=20, wob=.3, shadow=None); s.cut(curve([(72, 206), (76, 170), (100, 158), (124, 170), (128, 206)]), CREAM, step=18, shadow=None); [s.cut(oval(100 + q * 28, 206, 20, 10, n=14), "f3e6d0", step=9, shadow=SOFT) for q in (-1, 1)]; s.cut([(62, 146), (138, 146), (128, 160), (72, 160)], RED, step=24, shadow=SOFT); return s
def b_ocean():
    s = Sheet(200, 220, 3); [s.cut(ribbon([(100 + i * 17, 140), (100 + i * 27, 176), (100 + i * 31 + (8 if i % 2 else -8), 206)], 21, 11), "e8684a" if i % 2 else "d95b3e", step=16) for i in (-2, 2, -1, 1, 0)]; s.cut(curve([(38, 120), (46, 62), (100, 34), (154, 62), (162, 120), (140, 152), (100, 158), (60, 152)]), "e8684a", step=22); [dot(s, x, y, r, "f2a184") for x, y, r in ((66, 74, 8), (82, 58, 6), (132, 66, 7))]; face(s, 100, 112, 22, 10, "b9462a"); smile(s, 100, 126, 10, 6, t=4); return s
def b_candy():
    s = Sheet(200, 220, 4); [(s.cut(oval(100 + q * 38, 62, 21, n=18), "d9a441", step=12), s.cut(oval(100 + q * 38, 63, 11, n=12), "f0cf8a", step=8, shadow=None)) for q in (-1, 1)]; [s.cut(oval(100 + q * 30, 200, 24, 15, n=16), "c98f30", step=11) for q in (-1, 1)]; [s.cut(move(oval(0, 0, 13, 25, n=16), 100 + q * 54, 158, 1, -q * .5), "d9a441", step=11) for q in (-1, 1)]; s.cut(oval(100, 164, 46, 42, n=30), "d9a441", step=20); s.cut(oval(100, 170, 27, 27, n=22), "f0cf8a", step=15, shadow=None); s.cut(oval(100, 94, 50, 43, n=30), "d9a441", step=20); s.cut(oval(100, 108, 20, 15, n=16), "f0cf8a", step=11, shadow=None); face(s, 100, 88, 22, 8, None); s.cut(oval(100, 102, 7, 5, n=10), INK, step=6, wob=.3, shadow=None); smile(s, 100, 110, 7, 4, t=3); s.cut([(100, 140), (78, 130), (78, 152)], RED, step=20, shadow=SOFT); s.cut([(100, 140), (122, 130), (122, 152)], RED, step=20, shadow=SOFT); return s
def b_space():
    s = Sheet(200, 220, 5); [(s.cut(ribbon([(100 + q * 14, 70), (100 + q * 30, 30)], 6, 5), "57a69a", step=16), dot(s, 100 + q * 31, 26, 9, YELLOW, SOFT)) for q in (-1, 1)]; [s.cut(ribbon([(100 + q * 38, 150), (100 + q * 64, 134)], 12, 9), "57a69a", step=14) for q in (-1, 1)]; s.cut(curve([(58, 206), (52, 140), (62, 84), (100, 58), (138, 84), (148, 140), (142, 206), (120, 196), (100, 208), (80, 196)]), "57a69a", step=18); s.cut(oval(100, 168, 24, 20, n=18), "a9d3c4", step=12, shadow=None); [(s.cut(oval(100 + x, y, r, r * 1.2, n=14), CREAM, step=8, wob=.4, shadow=SOFT), s.cut(oval(101 + x, y + 2, r * .5, r * .62, n=10), INK, step=6, wob=.2, shadow=None, edge=0)) for x, y, r in ((-24, 114, 11), (24, 114, 11), (0, 96, 11))]; smile(s, 100, 134, 11, 6, t=4); return s
def b_town():
    s = Sheet(200, 220, 6); [s.cut(move([(-16, 10), (-12, -34), (18, 4)], 100 + q * 40, 62, 1, 0, q), "7b5236", step=20) for q in (-1, 1)]; s.cut(curve([(42, 200), (34, 120), (54, 62), (100, 48), (146, 62), (166, 120), (158, 200), (100, 212)]), "8a5f3f", step=22); s.cut(curve([(66, 204), (62, 148), (100, 130), (138, 148), (134, 204), (100, 210)]), "e6c99a", step=20, shadow=None); [s.crayon([(80 + (r % 2) * 9 + i * 18 - 5, 156 + r * 14), (80 + (r % 2) * 9 + i * 18, 161 + r * 14), (80 + (r % 2) * 9 + i * 18 + 5, 156 + r * 14)], 3, "8a5f3f", .9, 0) for r in range(4) for i in range(3 - r % 2)]; [s.cut(move(curve([(0, -40), (-18, 0), (-8, 44), (10, 30), (14, -10)], 5), 100 + q * 56, 142, 1, 0, -q), "6f4a30", step=16) for q in (-1, 1)]
    for q in (-1, 1): s.cut(oval(100 + q * 25, 96, 25, n=22), "e6c99a", step=14, shadow=SOFT); s.cut(oval(100 + q * 25, 96, 16, n=18), YELLOW, step=10, shadow=None); s.cut(oval(100 + q * 25, 97, 9, 10, n=14), INK, step=7, wob=.2, shadow=None); dot(s, 100 + q * 25 - 3, 93, 2.6, CREAM)
    s.cut([(90, 108), (110, 108), (100, 126)], ORANGE, step=20, wob=.6, shadow=SOFT); [s.cut(oval(100 + q * 20, 210, 12, 6, n=10), ORANGE, step=7, shadow=SOFT) for q in (-1, 1)]; return s
def b_snow():
    s = Sheet(200, 220, 7); [s.cut(move(curve([(0, -34), (-16, 0), (-10, 36), (6, 30), (10, -8)], 5), 100 + q * 52, 142, 1, q * -.25, -q), "2e3a4e", step=14) for q in (-1, 1)]; [s.cut(oval(100 + q * 24, 208, 21, 9, n=14), ORANGE, step=9) for q in (-1, 1)]; s.cut(curve([(50, 200), (42, 130), (60, 68), (100, 48), (140, 68), (158, 130), (150, 200), (100, 212)]), "35445c", step=22); s.cut(curve([(64, 198), (60, 146), (72, 118), (100, 124), (128, 118), (140, 146), (136, 198), (100, 208)]), CREAM, step=20, shadow=None); s.cut(curve([(62, 104), (72, 76), (94, 82), (100, 92), (106, 82), (128, 76), (138, 104), (124, 126), (100, 130), (76, 126)]), CREAM, step=16, shadow=None); face(s, 100, 100, 18, 8); s.cut([(90, 108), (110, 108), (100, 121)], ORANGE, step=20, wob=.6, shadow=SOFT); s.cut([(54, 134), (146, 134), (142, 150), (58, 150)], RED, step=24, shadow=SOFT); s.cut([(120, 146), (138, 146), (136, 182), (122, 182)], RED, step=24, shadow=SOFT); return s
def b_farm():
    s = Sheet(200, 220, 8); [s.cut(ribbon([(100 + q * 18, 184), (100 + q * 20, 208)], 6), ORANGE, step=16) for q in (-1, 1)]; [s.cut(ribbon([(100 + q * 20, 206), (100 + q * 20 + d, 214)], 5, 3), ORANGE, step=10, shadow=None) for q in (-1, 1) for d in (-12, 0, 12)]; s.cut(oval(100, 146, 52, 46, n=30), "efc046", step=20); [s.cut(move(curve([(0, -14), (30, 0), (6, 24), (-10, 8)], 5), 100 + q * 42, 142, 1, 0, q), "dba52c", step=12, shadow=SOFT) for q in (-1, 1)]; s.cut(oval(100, 92, 39, 37, n=26), "efc046", step=17); [s.cut(move(curve([(0, 0), (-5, -14), (0, -28), (6, -14)], 4), 100, 60, 1, a), "dba52c", step=8, shadow=SOFT) for a in (-.45, 0, .45)]; face(s, 100, 88, 17, 8, "e58a4a"); s.cut([(89, 97), (111, 97), (100, 111)], ORANGE, step=20, wob=.6, shadow=SOFT); return s
if doing("buddies"):
    for n in MONSTERS: save(globals()["b_" + n](), f"buddy_{n}")

# ------------------------------------------------------------------ things to measure
def tight(s, name):
    """Cut the picture down to the thing itself, so its ends are exactly the ends of the picture."""
    im = s.img(); m = np.asarray(im)[..., 3] > 215; ys, xs = np.where(m); im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)).save(OUT / f"{name}.png")
if doing("measure"):
    N = None
    # Long things, lying flat, left end to right end. No shadows: the game draws those.
    s = thing(640, 90, 3); s.cut([(8, 20), (60, 20), (60, 70), (8, 70)], "e4848e", step=60, wob=1, shadow=N); s.cut(box(58, 18, 28, 54), "b8b7ac", step=60, wob=1, shadow=N); s.cut(box(84, 20, 440, 50), YELLOW, step=90, wob=1.2, shadow=N); s.cut(box(84, 36, 440, 17), "d99a2b", step=90, wob=1, shadow=N); s.cut([(522, 20), (630, 45), (522, 70)], "e6c99a", step=60, wob=.8, shadow=N); s.cut([(594, 36), (632, 45), (594, 54)], INK, step=60, wob=.4, shadow=N); tight(s, "long_pencil")
    s = thing(640, 120, 4); s.cut([(8, 22), (520, 22), (520, 98), (8, 98)], BLUE, step=80, wob=1.4, shadow=N); s.cut(box(60, 22, 420, 76), "4f7dac", step=80, wob=1.2, shadow=N); [s.cut(box(x, 22, 12, 76), INK, step=60, wob=.8, shadow=N) for x in (84, 444)]; s.cut([(518, 34), (600, 48), (630, 52), (630, 68), (600, 72), (518, 86)], BLUE, step=40, wob=1, shadow=N); tight(s, "long_crayon")
    s = thing(640, 120, 5); s.cut(curve([(8, 60), (60, 26), (330, 14), (560, 24), (632, 60), (560, 96), (330, 106), (60, 94)]), "8fb36a", step=26, wob=1.6, shadow=N); [s.cut(oval(90 + k * 88, 60, 13, 40, n=16), "5d8a50", step=12, wob=1, shadow=N) for k in range(6)]; eye(s, 588, 48, 11); tight(s, "long_worm")
    s = thing(640, 160, 6); s.cut(curve([(10, 80), (140, 24), (420, 20), (560, 78), (420, 140), (140, 136)]), ORANGE, step=26, wob=1.6, shadow=N); s.cut([(470, 80), (632, 14), (606, 80), (632, 146)], "d9692a", step=40, wob=1.4, shadow=N); [s.cut(ribbon([(x, 80 - h), (x + 12, 80), (x, 80 + h)], 18), CREAM, step=20, wob=1, shadow=N) for x, h in ((190, 46), (300, 52), (400, 48))]; eye(s, 88, 66, 13, (-.2, .1)); tight(s, "long_fish")
    s = thing(640, 110, 7); s.cut(curve([(8, 55), (30, 12), (120, 8), (160, 55), (120, 102), (30, 98)]), "b8b7ac", step=22, wob=1.2, shadow=N); s.cut(curve([(30, 55), (46, 26), (110, 24), (136, 55), (110, 86), (46, 84)]), "9a9a90", step=20, wob=1, shadow=N); s.cut([(150, 46), (560, 40), (630, 48), (630, 62), (560, 70), (150, 64)], "b8b7ac", step=80, wob=1, shadow=N); tight(s, "long_spoon")
    s = thing(640, 130, 8); s.cut(box(8, 44, 480, 38), "2a7f7a", step=90, wob=1.2, shadow=N); s.cut(rbox(470, 36, 162, 54, 10), "57a69a", step=50, wob=1.2, shadow=N); [s.cut(box(490 + k * 24, 6, 17, 34), CREAM if k % 2 else "a9d3c4", step=40, wob=.9, shadow=N) for k in range(6)]; tight(s, "long_brush")
    s = thing(640, 150, 9); s.cut(curve([(10, 100), (40, 60), (150, 34), (330, 20), (540, 26), (632, 62), (540, 104), (330, 126), (150, 122)]), "e9d3a7", step=28, wob=2, shadow=N); s.crayon([(10, 98), (200, 76), (420, 64), (610, 62)], 6, "8a5a3a", 1, 0); [s.crayon([(x, 74 - (x - 300) * .03), (x + 46, 74 + d)], 4, "b98147", .9, 0) for x in range(130, 560, 48) for d in (-44, 40)]; tight(s, "long_feather")
    s = thing(900, 200, 10); s.cut(curve([(10, 120), (120, 60), (320, 40), (560, 46), (700, 70), (892, 96), (892, 118), (700, 128), (540, 150), (300, 156), (120, 140)]), "4e7f4b", step=34, wob=2, shadow=N); [s.cut([(190 + k * 44, 52), (212 + k * 44, 22), (234 + k * 44, 52)], "3f6b4c", step=40, wob=1, shadow=N) for k in range(9)]; [s.cut(rbox(x, 136, 58, 46, 8), "3f6b4c", step=30, wob=1.2, shadow=N) for x in (250, 470)]; eye(s, 720, 66, 16); [s.cut([(740 + k * 24, 112), (752 + k * 24, 132), (764 + k * 24, 113)], CREAM, step=30, wob=.6, shadow=N) for k in range(6)]; tight(s, "long_croc")
    s = thing(900, 170, 11); s.cut(curve([(10, 40), (110, 74), (440, 88), (790, 74), (890, 40), (800, 140), (440, 158), (100, 140)]), "b0476a", step=34, wob=1.6, shadow=N); s.cut(curve([(50, 78), (440, 104), (850, 78), (800, 112), (440, 126), (100, 112)]), YELLOW, step=40, wob=1.2, shadow=N); tight(s, "long_canoe")
    s = thing(900, 110, 12); s.cut(box(8, 30, 884, 52), "c98a45", step=120, wob=1.6, shadow=N); [s.crayon([(30, 44 + k * 14), (870, 46 + k * 14)], 3, "8f5a2a", .7) for k in range(3)]; [s.cut(oval(x, 56, 9, n=10), "87867c", step=7, wob=.6, shadow=N) for x in (40, 860)]; tight(s, "long_board")
    # Things to weigh, each on a 220 square
    def w(name, fn): s = thing(220, 220, 5); fn(s); save(s, "w_" + name)
    w("feather", lambda s: (s.cut(move(curve([(-86, 10), (-40, -26), (30, -34), (86, -8), (40, 24), (-30, 26)], 8), 110, 120, 1, -.5), "a9d3c4", step=18, wob=1.6, shadow=SOFT), s.crayon([(36, 168), (110, 120), (180, 78)], 5, "2a7f7a", 1, 0)))
    w("rock", lambda s: (s.cut(curve([(24, 176), (32, 108), (78, 56), (140, 50), (190, 100), (200, 176)], 4), "87867c", step=34, wob=2.4), s.cut([(78, 60), (140, 54), (120, 110), (60, 120)], "a5a499", step=40, wob=2, shadow=None)))
    w("pumpkin", lambda s: ([s.cut(oval(110 + k * 33, 128, 40 - abs(k) * 4, 60 - abs(k) * 5, n=26), c, step=18, wob=1.4, shadow=SOFT) for k, c in ((-2, "c9601f"), (2, "c9601f"), (-1, "d9692a"), (1, "d9692a"), (0, ORANGE))], s.cut([(98, 76), (94, 40), (118, 34), (122, 76)], "4e7f4b", step=30, shadow=SOFT)))
    w("melon", lambda s: (s.cut(oval(110, 126, 88, 60, n=40), "4e7f4b", step=24, wob=1.4), [s.cut(ribbon([(110 + k * 34 - 6, 74 + abs(k) * 6), (110 + k * 40, 126), (110 + k * 34 - 6, 178 - abs(k) * 6)], 12, 12), "2f5a3c", step=18, wob=2.4, shadow=None) for k in (-1.8, -.9, 0, .9, 1.8)]))
    w("book", lambda s: (s.cut(box(34, 70, 152, 108), BLUE, step=80, wob=1.4), s.cut(box(44, 160, 140, 14), CREAM, step=80, wob=1, shadow=None), s.cut(box(34, 70, 18, 108), "233f60", step=80, wob=1, shadow=None), s.cut([(112 + math.cos(a) * (28 if k % 2 == 0 else 13), 114 + math.sin(a) * (28 if k % 2 == 0 else 13)) for k, a in enumerate(np.arange(10) * math.pi / 5 - math.pi / 2)], YELLOW, step=30, shadow=SOFT)))
    w("berry", lambda s: (s.cut(curve([(70, 96), (110, 84), (150, 96), (146, 138), (110, 180), (74, 138)]), RED, step=16, wob=1.4), [dot(s, x, y, 3.4, "f6d68a") for x, y in ((92, 112), (118, 108), (134, 122), (100, 136), (122, 140), (110, 160))], [s.cut(move(curve([(0, 0), (-9, -14), (0, -30), (9, -14)], 4), 110, 98, 1, a), "4e7f4b", step=10, wob=.8, shadow=SOFT) for a in (-1.2, -.6, 0, .6, 1.2)]))
    w("bread", lambda s: (s.cut(curve([(30, 178), (24, 112), (54, 78), (166, 78), (196, 112), (190, 178)], 6), "c98a45", step=24, wob=1.6), s.cut(curve([(42, 168), (38, 116), (60, 90), (160, 90), (182, 116), (178, 168)], 6), "e6c99a", step=22, wob=1.4, shadow=None)))
    w("brick", lambda s: (s.cut(box(26, 92, 168, 82), "b5503a", step=80, wob=1.8), [s.cut(oval(x, 132, 15, 19, n=16), "8d3a28", step=12, wob=1, shadow=None) for x in (68, 110, 152)]))
    w("mallow", lambda s: (s.cut(rbox(66, 92, 88, 82, 20), CREAM, step=22, wob=1.4), s.cut(oval(110, 96, 42, 14, n=22), "fffaf0", step=14, wob=1, shadow=SOFT)))
    w("bowl", lambda s: (dot(s, 110, 124, 62, "35506b", (3, 5, 4, .3)), [dot(s, x, y, 7, INK) for x, y in ((100, 92), (124, 92), (112, 112))], s.cut(oval(82, 100, 13, 8, n=12), "5b7a99", step=8, shadow=None)))
    w("elephant", lambda s: ([s.cut(rbox(x, 140, 32, 52, 8), "7d8a99", step=24, shadow=SOFT) for x in (52, 92, 128)], s.cut(curve([(30, 150), (34, 90), (90, 62), (150, 76), (168, 140), (110, 164)]), "8f9dad", step=26, wob=2), s.cut(oval(162, 92, 36, 34, n=24), "8f9dad", step=18), s.cut(ribbon([(188, 98), (204, 140), (194, 176)], 20, 11), "8f9dad", step=18, shadow=SOFT), s.cut(oval(140, 90, 24, 32, n=22), "7d8a99", step=16, shadow=SOFT), eye(s, 176, 82, 7)))
    w("truck", lambda s: (s.cut(box(18, 78, 116, 82), RED, step=70, wob=1.6), s.cut([(134, 98), (176, 98), (202, 130), (202, 160), (134, 160)], "e0a52e", step=50, wob=1.4), s.cut([(146, 106), (172, 106), (188, 130), (146, 130)], "a9d3c4", step=40, shadow=None), [(dot(s, x, 164, 20, INK, SOFT), dot(s, x, 164, 9, "b8b7ac")) for x in (52, 164)]))
    w("cat", lambda s: (s.cut(curve([(56, 190), (52, 130), (80, 100), (140, 100), (168, 130), (164, 190)]), "d9a441", step=22), s.cut(ribbon([(160, 180), (196, 150), (188, 108)], 15, 11), "d9a441", step=18, shadow=SOFT), [s.cut([(110 + q * 44, 84), (110 + q * 38, 38), (110 + q * 12, 58)], "d9a441", step=30, shadow=SOFT) for q in (-1, 1)], s.cut(oval(110, 88, 48, 40, n=28), "d9a441", step=18), face(s, 110, 84, 18, 8), s.cut([(105, 96), (115, 96), (110, 102)], "b0476a", step=20, wob=.3, shadow=None)))
    # Tools
    def t(name, fn): s = thing(240, 240, 6); fn(s); save(s, "tool_" + name)
    t("ruler", lambda s: (s.cut(move(box(-108, -26, 216, 52), 118, 118, 1, -.6), YELLOW, step=90, wob=1.4), [s.crayon(move([(-96 + k * 16, -24), (-96 + k * 16, -24 + (22 if k % 2 == 0 else 13))], 118, 118, 1, -.6), 4, INK, 1, 0) for k in range(13)]))
    t("scale", lambda s: (s.cut(rbox(44, 96, 150, 116, 14), RED, step=40, wob=1.6), s.cut(box(28, 62, 182, 18), "b8b7ac", step=80, wob=1.2, shadow=SOFT), s.cut(box(104, 78, 30, 22), "87867c", step=40, shadow=SOFT), dot(s, 119, 154, 44, CREAM, SOFT), [s.crayon([(119 + math.cos(a) * 34, 154 + math.sin(a) * 34), (119 + math.cos(a) * 40, 154 + math.sin(a) * 40)], 4, INK, 1, 0) for a in np.arange(12) * math.pi / 6], s.crayon([(119, 154), (140, 128)], 6, RED, 1, 0), dot(s, 119, 154, 6, INK)))
    t("cup", lambda s: (s.crayon(oval(182, 128, 30, 38, n=26), 14, "a9c9cf", 1, 0), s.cut([(44, 52), (182, 52), (168, 206), (58, 206)], "cfe3e2", step=70, wob=1.4), s.cut([(52, 124), (175, 124), (167, 200), (60, 200)], "5b9fc0", step=70, wob=1.2, shadow=None), [s.crayon([(62, y), (96, y)], 5, RED, 1, 0) for y in (92, 124, 156)]))
    t("thermo", lambda s: (s.cut(rbox(94, 22, 48, 158, 22), CREAM, step=30, wob=1.2), dot(s, 118, 184, 38, CREAM, SOFT), dot(s, 118, 184, 27, RED), s.cut(box(109, 88, 18, 92), RED, step=60, wob=.8, shadow=None), [s.crayon([(146, y), (164, y)], 5, INK, 1, 0) for y in (48, 76, 104, 132)]))
    # The body of the dial scale, and one brass weight
    s = thing(420, 400, 7); s.cut(rbox(40, 90, 336, 290, 26), "2a7f7a", step=70, wob=2, shadow=(4, 8, 6, .36)); s.cut(rbox(54, 104, 308, 262, 20), "57a69a", step=70, wob=1.6, shadow=None); s.cut(box(178, 56, 60, 44), "87867c", step=50, wob=1.2, shadow=SOFT); s.cut(rbox(14, 28, 388, 34, 12), "b8b7ac", step=90, wob=1.4, shadow=(3, 6, 5, .34)); save(s, "dial")
    s = thing(160, 160, 7); s.cut(ribbon([(80, 44), (80, 18)], 26, 34), "c98f30", step=20, wob=1, shadow=SOFT); s.cut([(38, 48), (122, 48), (140, 146), (20, 146)], "e0a52e", step=50, wob=1.6, shadow=(3, 5, 4, .36)); s.cut([(46, 56), (114, 56), (129, 138), (31, 138)], "efc05a", step=50, wob=1.2, shadow=None); save(s, "weight")

# ------------------------------------------------------------------ stickers, all with a cream border
def star_pts(x, y, r, q=.44, n=5): return [(x + math.cos(a) * (r if i % 2 == 0 else r * q), y + math.sin(a) * (r if i % 2 == 0 else r * q)) for i, a in enumerate(np.arange(n * 2) * math.pi / n - math.pi / 2)]
def st_sun(s): sun(s, 128, 128, 48, "f0b53a", 12); face(s, 128, 124, 16, 7, "e07a2f"); smile(s, 128, 138, 12, 6)
def st_moon(s): s.cut([*oval(128, 128, 84, a0=.9, a1=5.4, n=34), *oval(166, 118, 62, a0=4.9, a1=1.5, n=26)], "f0cf7a", step=20); s.cut(star_pts(182, 92, 22), YELLOW, step=30, shadow=SOFT); s.cut(oval(84, 128, 5, n=8), INK, step=5, shadow=None)
def st_star(s): s.cut(star_pts(128, 134, 92, .5), YELLOW, step=40, wob=1.6); face(s, 128, 130, 15, 8, "e07a2f"); smile(s, 128, 146, 11, 6)
def st_rocket(s): [s.cut([(128 + q * 20, 170), (128 + q * 62, 214), (128 + q * 16, 204)], RED, step=30) for q in (-1, 1)]; s.cut(curve([(98, 204), (86, 126), (104, 62), (128, 24), (152, 62), (170, 126), (158, 204)], 7), CREAM, step=24); s.cut([(103, 66), (128, 22), (153, 66)], RED, step=30); dot(s, 128, 108, 20, BLUE, SOFT); s.cut(box(91, 158, 74, 12), YELLOW, step=40); s.cut(curve([(110, 206), (128, 246), (146, 206)], 5), ORANGE, step=14)
def st_barn(s): s.cut([(52, 214), (52, 118), (204, 118), (204, 214)], RED, step=60); s.cut([(32, 124), (82, 58), (174, 58), (224, 124)], "6d2f2a", step=50); s.cut(box(102, 152, 52, 62), CREAM, step=40); s.crayon([(102, 152), (154, 214)], 6, RED); s.crayon([(154, 152), (102, 214)], 6, RED)
def st_tree(s): s.cut(move([(-10, 4), (-7, -80), (7, -80), (12, 4)], 128, 226), "6b4a34", step=30); s.cut(curve([(60, 142), (62, 70), (118, 28), (180, 60), (200, 134), (152, 170), (92, 168)]), GREEN, step=24, wob=2); [dot(s, x, y, 10, RED, SOFT) for x, y in ((96, 94), (150, 76), (166, 126), (112, 138))]
def st_boat(s): s.cut([(40, 168), (216, 168), (184, 214), (74, 214)], RED, step=50); s.cut(box(122, 36, 11, 136), "6f4526", step=50); s.cut([(140, 44), (206, 150), (140, 150)], CREAM, step=36); s.cut([(116, 62), (60, 150), (116, 150)], YELLOW, step=36); s.cut([(30, 206)] + [(30 + i * 14, 204 + (10 if i % 2 else 0)) for i in range(15)] + [(226, 236), (30, 236)], BLUE, step=60, snipped=False)
def st_kite(s): s.cut([(128, 24), (190, 92), (128, 178), (66, 92)], BLUE, step=50); s.cut([(128, 24), (190, 92), (128, 92)], YELLOW, step=50, shadow=None); s.cut([(128, 92), (128, 178), (66, 92)], RED, step=50, shadow=None); s.crayon([(128, 178), (142, 200), (122, 220), (138, 240)], 4, INK, 1, 0); [s.cut([(x, y), (x - 14, y - 9), (x - 14, y + 9)], ORANGE, step=20, shadow=SOFT) or None for x, y in ()]; [(s.cut([(x, y), (x - 15, y - 9), (x - 15, y + 9)], c, step=20, shadow=SOFT), s.cut([(x, y), (x + 15, y - 9), (x + 15, y + 9)], c, step=20, shadow=SOFT)) for x, y, c in ((140, 200, GREEN), (124, 222, ORANGE))]
def st_lolly(s):
    s.cut(box(122, 130, 13, 108), CREAM, step=60); s.cut(oval(128, 96, 66, n=44), "2a7f7a", step=24)
    for i in range(7): a = i * math.tau / 7; s.cut([(128, 96)] + [(128 + math.cos(a + q * .45 + r * .5) * 62 * r, 96 + math.sin(a + q * .45 + r * .5) * 62 * r) for q, r in ((0, .5), (0, 1), (.5, 1), (1, 1), (1, .5))], CREAM, step=20, wob=.8, shadow=None)
def st_snowman(s): dot(s, 128, 178, 54, CREAM, SOFT); dot(s, 128, 100, 38, CREAM, SOFT); s.cut(box(94, 54, 68, 11), INK, step=40); s.cut(box(106, 18, 44, 40), INK, step=40); s.cut(box(106, 44, 44, 9), RED, step=40, shadow=None); s.cut([(128, 100), (172, 108), (128, 114)], ORANGE, step=30, shadow=SOFT); dot(s, 115, 90, 5, INK); dot(s, 142, 90, 5, INK); s.cut(ribbon([(94, 130), (128, 140), (162, 130)], 14), RED, step=20); [dot(s, 128, y, 5, INK) for y in (164, 184, 204)]
def st_clock(s): dot(s, 128, 128, 92, RED, SOFT); dot(s, 128, 128, 74, CREAM); [s.crayon([(128 + math.cos(a) * 58, 128 + math.sin(a) * 58), (128 + math.cos(a) * 66, 128 + math.sin(a) * 66)], 6, INK, 1, 0) for a in np.arange(12) * math.pi / 6]; s.crayon([(128, 128), (128, 76)], 9, BLUE, 1, 0); s.crayon([(128, 128), (164, 146)], 10, RED, 1, 0); dot(s, 128, 128, 8, INK)
def st_flower(s): s.cut(ribbon([(128, 240), (131, 120)], 11, 8), GREEN, step=40); s.cut(move(curve([(0, 0), (30, -34), (66, -14), (28, 14)], 6), 128, 206), "5d8a50", step=16); [s.cut(move(oval(0, -48, 15, 31, n=14), 131, 100, 1, a), YELLOW, step=14, wob=1, shadow=SOFT) for a in np.arange(11) * math.tau / 11]; dot(s, 131, 100, 31, "5f3a26", SOFT)
def st_fish(s): s.cut([(74, 128), (26, 84), (36, 128), (26, 174)], ORANGE, step=30); s.cut(curve([(58, 128), (100, 78), (166, 74), (224, 124), (168, 180), (100, 178)]), ORANGE, step=22); [s.cut(ribbon([(x, 128 - h), (x + 9, 128), (x, 128 + h)], 13), CREAM, step=20, shadow=None) for x, h in ((104, 44), (146, 49))]; eye(s, 184, 116, 13)
def st_apple(s): s.cut(curve([(128, 78), (84, 62), (44, 104), (58, 180), (104, 222), (128, 212), (152, 222), (198, 180), (212, 104), (172, 62)]), RED, step=22); s.cut(ribbon([(128, 84), (134, 56), (148, 36)], 10, 7), "6f4526", step=20); s.cut(move(curve([(0, 0), (26, -30), (62, -18), (30, 10)], 6), 138, 58), GREEN, step=13, shadow=SOFT); s.crayon([(76, 104), (68, 132)], 9, CREAM, .7)
def st_cactus(s): [s.cut(ribbon(p, 34, 30), GREEN, step=26, wob=1.4) for p in ([(128, 206), (128, 60)], [(128, 160), (76, 156), (74, 104)], [(128, 138), (182, 134), (184, 84)])]; [s.crayon([(x, y), (x + 5, y + 8)], 3, CREAM, .9, 0) for x, y in ((120, 80), (134, 104), (118, 130), (134, 160), (72, 118), (184, 100))]; s.cut(curve([(112, 60), (128, 34), (144, 60)], 5), "e4576b", step=12); s.cut([(82, 196), (174, 196), (162, 240), (94, 240)], ORANGE, step=40)
def st_pizza(s): s.cut([(128, 232), (36, 70), (220, 70)], "f0c25a", step=60, wob=1.6); s.cut(curve([(26, 76), (40, 38), (128, 22), (216, 38), (230, 76), (128, 60)], 6), "c98a45", step=22); [(dot(s, x, y, 17, "b23a2a", SOFT)) for x, y in ((98, 104), (156, 110), (128, 160))]; s.cut(move(curve([(0, 0), (-7, -10), (0, -24), (7, -10)], 4), 128, 118), GREEN, step=8, shadow=SOFT)
def st_donut(s): dot(s, 128, 128, 92, "d9a441", SOFT); s.cut(curve([(128, 48), (186, 62), (208, 122), (186, 184), (128, 206), (66, 188), (46, 124), (72, 62)]), "e4848e", step=18, wob=2, shadow=SOFT); [s.cut(move(box(-8, -2.5, 16, 5), 128 + math.cos(a) * 62, 128 + math.sin(a) * 62, 1, a * 3), [CREAM, YELLOW, BLUE, "2a7f7a"][i % 4], step=20, wob=.4, shadow=None) for i, a in enumerate(np.arange(16) * math.tau / 16)]; dot(s, 128, 128, 30, "fdf9ee", SOFT)
def st_rainbow(s): [s.cut([*oval(128, 190, 104 - i * 17, a0=math.pi, a1=math.tau, n=26), *oval(128, 190, 88 - i * 17, a0=math.tau, a1=math.pi, n=26)], c, step=24, wob=1, shadow=SOFT) for i, c in enumerate((RED, ORANGE, YELLOW, GREEN, BLUE))]; [cloud(s, 128 + q * 78, 200, .42) for q in (-1, 1)]
def st_crown(s): s.cut([(40, 196), (30, 82), (82, 132), (128, 52), (174, 132), (226, 82), (216, 196)], YELLOW, step=50, wob=1.6); s.cut(box(40, 172, 176, 26), "d99a2b", step=60, shadow=SOFT); [dot(s, x, y, r, c, SOFT) for x, y, r, c in ((128, 148, 14, RED), (76, 158, 10, BLUE), (180, 158, 10, BLUE), (128, 48, 11, RED), (30, 80, 10, RED), (226, 80, 10, RED))]
def st_butterfly(s): [(s.cut(curve([(128, 118), (128 + q * 34, 48), (128 + q * 98, 44), (128 + q * 96, 112), (128 + q * 50, 132)], 7), ORANGE, step=20), s.cut(curve([(128, 128), (128 + q * 60, 140), (128 + q * 78, 186), (128 + q * 40, 210), (128 + q * 10, 170)], 7), "b0476a", step=18), dot(s, 128 + q * 66, 84, 14, YELLOW), dot(s, 128 + q * 48, 172, 10, YELLOW), s.crayon([(128, 76), (128 + q * 20, 40)], 5, INK, 1, 0)) for q in (-1, 1)]; s.cut(curve([(128, 66), (140, 100), (134, 190), (128, 204), (122, 190), (116, 100)], 6), "4a3328", step=18)
def st_trophy(s): [s.crayon(oval(128 + q * 58, 92, 26, 30, n=26), 13, "d99a2b", 1, 0) for q in (-1, 1)]; s.cut(curve([(66, 40), (190, 40), (182, 112), (146, 150), (110, 150), (74, 112)], 3), YELLOW, step=26); s.cut(box(117, 146, 22, 44), "d99a2b", step=30); s.cut(rbox(78, 186, 100, 34, 6), "6f4526", step=40); s.cut(star_pts(128, 92, 30, .5), CREAM, step=30, shadow=SOFT)
THINGS = ("pizza", "donut", "rainbow", "crown", "butterfly", "trophy", "sun", "moon", "star", "rocket", "barn", "tree", "boat", "kite", "lolly", "snowman", "clock", "flower", "fish", "apple", "cactus")
def diecut(im, name, size=224, rim=9):
    b = im.getbbox(); im = im.crop(b); k = (size - 40) / max(im.size); im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS); c = Image.new("RGBA", (size, size)); c.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2)); m = c.split()[3].point(lambda v: 255 if v > 150 else 0)
    s = Sheet(size, size, 2); rimm = ndimage.gaussian_filter(grow(m, rim), 1.0); s.put(np.clip((rimm - .3) * 2.2, 0, 1), s.paint("fdf9ee", 0, 0, size, size, .15), 0, 0, (2, 4, 3, .4)); o = s.img(); o.alpha_composite(c); save(o, f"sticker_{name}")
if doing("stickers"):
    for n in THINGS: s = Sheet(256, 256, seed_of(n)); globals()["st_" + n](s); diecut(s.img(), n)
    for n in MONSTERS: diecut(Image.open(OUT / f"monster_{n}.png"), "m_" + n); diecut(Image.open(OUT / f"buddy_{n}.png"), "b_" + n)
    diecut(Image.open(OUT / "frog.png"), "frog")

# ------------------------------------------------------------------ things to wear, from the star shop
# Hats sit on (100, 160). Faces are centered on the eyes at (90, 50), with the eyes 23 either side. Back things join at (200, 120).
SH = (2, 4, 3, .32)
def hat_cap(s): s.cut(curve([(46, 162), (50, 112), (98, 88), (148, 114), (152, 162)]), BLUE, step=22, shadow=SH); s.cut([(120, 146), (196, 154), (192, 170), (118, 166)], "23466a", step=30, shadow=SH); dot(s, 98, 90, 7, YELLOW)
def hat_bow(s): [s.cut([(100, 140), (100 + q * 62, 104), (100 + q * 54, 140), (100 + q * 62, 176)], RED, step=30, shadow=SH) for q in (-1, 1)]; s.cut(box(87, 126, 26, 30), "8f2f1e", step=18, shadow=SH)
def hat_party(s): s.cut([(56, 164), (100, 46), (144, 164)], "b0476a", step=40, shadow=SH); [dot(s, x, y, 8, CREAM) for x, y in ((82, 142), (112, 118), (118, 150), (96, 92))]; s.cut(star_pts(100, 44, 22), YELLOW, step=30, shadow=SOFT)
def hat_wizard(s): s.cut([(56, 154), (88, 80), (138, 34), (122, 84), (144, 154)], "4a4e8a", step=40, shadow=SH); s.cut(oval(100, 158, 80, 15, n=30), "353866", step=22, shadow=SH); [s.cut(star_pts(x, y, r), YELLOW, step=30, shadow=None) for x, y, r in ((98, 128, 15), (112, 88, 10))]
def hat_crown(s): s.cut([(42, 164), (36, 98), (68, 128), (100, 78), (132, 128), (164, 98), (158, 164)], YELLOW, step=40, shadow=SH); [s.cut([(x - 8, 146), (x, 136), (x + 8, 146), (x, 156)], c, step=30, wob=.4, shadow=None) for x, c in ((66, RED), (100, BLUE), (134, RED))]
def hat_beanie(s): s.cut(curve([(48, 152), (54, 104), (100, 78), (146, 104), (152, 152)]), GREEN, step=20, shadow=SH); [s.crayon([(x, 96 + abs(x - 100) * .3), (x + (x - 100) * .12, 146)], 4, "3a6338", .8, .2) for x in (70, 85, 100, 115, 130)]; s.cut(rbox(42, 142, 116, 26, 6), CREAM, step=22, shadow=SH); s.cut(oval(100, 72, 19, n=18), CREAM, step=9, wob=2.4, shadow=SH)
def hat_tophat(s): s.cut([(62, 156), (56, 62), (144, 62), (138, 156)], INK, step=50, shadow=SH); s.cut([(61, 128), (139, 128), (138, 150), (62, 150)], RED, step=40, shadow=None); s.cut(oval(100, 160, 72, 13, n=28), INK, step=22, shadow=SH)
def hat_cowboy(s): s.cut(curve([(58, 154), (62, 98), (84, 78), (100, 90), (116, 78), (138, 98), (142, 154)]), "a8703f", step=20, shadow=SH); s.cut(curve([(10, 142), (50, 156), (100, 160), (150, 156), (190, 142), (160, 172), (100, 178), (40, 172)]), "8a5a3a", step=22, shadow=SH); s.cut([(60, 136), (140, 136), (141, 150), (59, 150)], CREAM, step=30, shadow=None)
def hat_chef(s): [s.cut(oval(x, y, r, n=20), "fdf9ee", step=14, shadow=SH) for x, y, r in ((66, 92, 30), (134, 92, 30), (100, 78, 34))]; s.cut(box(58, 104, 84, 60), "fdf9ee", step=40, shadow=SH); [s.crayon([(x, 112), (x, 156)], 3, "c9bfa8", .8) for x in (76, 92, 108, 124)]
def hat_pirate(s): s.cut(curve([(20, 156), (46, 104), (100, 66), (154, 104), (180, 156), (100, 172)]), INK, step=24, shadow=SH); s.cut(oval(100, 116, 18, 16, n=16), CREAM, step=10, shadow=None); s.cut(box(92, 128, 16, 10), CREAM, step=20, wob=.6, shadow=None); [dot(s, 100 + q * 7, 116, 4.4, INK) for q in (-1, 1)]; [s.cut(ribbon([(100 - q * 28, 142), (100 + q * 28, 156)], 6), CREAM, step=30, wob=.6, shadow=None) for q in (-1, 1)]
def hat_viking(s): [s.cut(move(curve([(0, 0), (30, -14), (40, -58), (52, -20), (28, 20), (4, 24)], 6), 100 + q * 46, 132, 1, 0, q), CREAM, step=14, shadow=SH) for q in (-1, 1)]; s.cut(curve([(46, 164), (52, 108), (100, 80), (148, 108), (154, 164)]), "87867c", step=20, shadow=SH); s.cut(box(44, 146, 112, 20), "b98147", step=40, shadow=SOFT); s.cut(box(92, 84, 16, 64), "b98147", step=40, shadow=None); [dot(s, x, 156, 5, YELLOW) for x in (58, 86, 114, 142)]
def hat_straw(s): s.cut(curve([(58, 154), (66, 98), (100, 86), (134, 98), (142, 154)]), "e6bb62", step=20, shadow=SH); s.cut([(60, 134), (140, 134), (142, 154), (58, 154)], RED, step=40, shadow=None); s.cut(oval(100, 160, 84, 15, n=32), "d9a441", step=20, wob=2, shadow=SH); [s.crayon([(x, 100), (x + (x - 100) * .1, 130)], 2.6, "a87a28", .7) for x in (76, 92, 108, 124)]
def hat_flowers(s): s.cut(ribbon([(44, 156), (70, 140), (100, 134), (130, 140), (156, 156)], 10), GREEN, step=16, shadow=SH); [([s.cut(oval(x + math.cos(a) * r * .72, y + math.sin(a) * r * .72, r * .52, n=10), c, step=7, wob=.5, shadow=SOFT) for a in np.arange(5) * math.tau / 5], dot(s, x, y, r * .4, YELLOW)) for x, y, r, c in ((50, 148, 17, "e4576b"), (76, 132, 17, CREAM), (102, 126, 20, "e07a2f"), (128, 132, 17, CREAM), (152, 148, 17, "8f6aa0"))]
def hat_propeller(s): c = (RED, YELLOW, BLUE, GREEN); [s.cut([(50 + i * 25, 160), (50 + i * 25 + (100 - 50 - i * 25) * .35, 104), (100, 88), (75 + i * 25 + (100 - 75 - i * 25) * .35, 104), (75 + i * 25, 160)], c[i], step=24, shadow=SH if i == 0 else None) for i in range(4)]; s.cut(box(44, 154, 112, 14), INK, step=40, shadow=SOFT); s.cut(box(97, 66, 6, 24), INK, step=20, shadow=None); [s.cut(move(curve([(0, 0), (22, -10), (46, -4), (44, 8), (18, 8)], 5), 100, 66, 1, 0, q), YELLOW, step=12, shadow=SH) for q in (-1, 1)]
def hat_ears(s): [(s.cut(move(curve([(-16, 0), (-20, -56), (2, -100), (20, -56), (14, 0)], 6), 100 + q * 30, 164, 1, q * .16), "f3e6d0", step=15, shadow=SH), s.cut(move(curve([(-8, -10), (-9, -52), (2, -80), (10, -52), (7, -10)], 6), 100 + q * 30, 164, 1, q * .16), "e4a79c", step=13, shadow=None)) for q in (-1, 1)]
def hat_grad(s): s.cut([(60, 128), (140, 128), (136, 164), (64, 164)], "2e3140", step=40, shadow=SH); s.cut([(100, 84), (186, 116), (100, 146), (14, 116)], "2e3140", step=50, shadow=SH); s.crayon([(100, 114), (158, 122), (164, 152)], 4, YELLOW, 1, 0); s.cut([(158, 148), (170, 148), (173, 172), (155, 172)], YELLOW, step=20, shadow=SOFT)
def hat_astro(s): s.cut(oval(100, 116, 66, 58, n=36), "fdf9ee", step=22, shadow=SH); s.cut(curve([(56, 118), (72, 88), (112, 80), (146, 96), (152, 122), (120, 142), (76, 140)]), "35506b", step=16, shadow=SOFT); s.crayon([(76, 108), (92, 94)], 7, CREAM, .8); s.cut(box(46, 156, 108, 15), RED, step=40, shadow=SOFT); s.cut(box(150, 54, 5, 30), INK, step=20, shadow=None); dot(s, 152, 52, 8, RED, SOFT)
def hat_fire(s): s.cut(curve([(52, 156), (58, 104), (100, 78), (142, 104), (148, 156)]), RED, step=20, shadow=SH); s.cut(oval(100, 160, 78, 13, n=30), "8f2f1e", step=20, shadow=SH); s.cut([(78, 100), (122, 100), (124, 128), (100, 148), (76, 128)], YELLOW, step=20, shadow=SOFT); s.cut(star_pts(100, 120, 13), RED, step=30, shadow=None); s.cut(ribbon([(100, 80), (100, 98)], 12), "8f2f1e", step=20, shadow=None)
HATS = ("cap", "bow", "party", "wizard", "crown", "beanie", "tophat", "cowboy", "chef", "pirate", "viking", "straw", "flowers", "propeller", "ears", "grad", "astro", "fire")
def rims(s, f, c, glass=None): [(glass and s.put(np.asarray(s.mask(f(q), 0, 0, 180, 110)), s.paint(glass, 0, 0, 180, 110, .2), 0, 0, None, .55), s.crayon(list(f(q)) + [f(q)[0]], 6, c, 1, 0)) for q in (-1, 1)]
def face_glasses(s): rims(s, lambda q: oval(90 + q * 25, 50, 23, n=26), RED); s.crayon([(65 + 23, 47), (92, 47)], 5, RED, 1, 0)
def face_shades(s): [s.cut([(90 + q * 3, 34), (90 + q * 54, 32), (90 + q * 48, 64), (90 + q * 14, 66)], INK, step=30, wob=1, shadow=SOFT) for q in (-1, 1)]; s.cut(box(80, 34, 20, 7), INK, step=20, shadow=None); [s.crayon([(90 + q * 25 - 10, 56), (90 + q * 25 + 4, 40)], 4, "8d867b", .9) for q in (-1, 1)]
def face_stars(s): [s.cut(star_pts(90 + q * 29, 52, 33, .56), YELLOW, step=40, wob=.8, shadow=SOFT, holes=[oval(90 + q * 27, 53, 17, n=18)]) for q in (-1, 1)]
def heart(x, y, r): return [(x + 16 * math.sin(a) ** 3 * r / 17, y - (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) * r / 17) for a in np.arange(40) * math.tau / 40]
def face_hearts(s): [s.cut(heart(90 + q * 28, 50, 31), "b0476a", step=11, wob=.6, shadow=SOFT, holes=[oval(90 + q * 27, 49, 16, n=18)]) for q in (-1, 1)]
def face_mustache(s): [s.cut(move(curve([(0, -4), (18, -12), (40, -2), (56, -16), (50, 10), (26, 16), (4, 10)], 6), 90, 88, 1, 0, q), "4a2d1e", step=10, wob=.8, shadow=SOFT) for q in (-1, 1)]
def face_nose(s): dot(s, 90, 74, 15, RED, SOFT); s.crayon([(83, 69), (87, 66)], 4, CREAM, .9, 0)
def face_patch(s): s.crayon([(22, 20), (158, 62)], 5, INK, 1, 0); s.cut(curve([(94, 34), (136, 34), (134, 62), (115, 74), (96, 62)], 6), INK, step=11, shadow=SOFT)
def face_monocle(s): s.crayon(oval(114, 50, 24, n=30) + [(138, 50)], 6, YELLOW, 1, 0); s.crayon([(134, 66), (146, 86), (140, 106)], 3, YELLOW, 1, 0)
def face_goggles(s): s.cut(box(14, 42, 152, 14), "6d452c", step=40, shadow=SOFT); [(s.cut(oval(90 + q * 27, 50, 28, n=24), "b98147", step=14, shadow=SOFT, holes=[oval(90 + q * 27, 50, 17, n=18)])) for q in (-1, 1)]
def face_mask(s): s.cut(curve([(30, 40), (60, 26), (90, 36), (120, 26), (150, 40), (142, 70), (112, 74), (90, 62), (68, 74), (38, 70)]), BLUE, step=16, shadow=SOFT, holes=[oval(65, 51, 16, 15, n=16), oval(115, 51, 16, 15, n=16)])
FACES = ("glasses", "shades", "stars", "hearts", "mustache", "nose", "patch", "monocle", "goggles", "mask")
def back_pack(s): s.cut(rbox(96, 64, 104, 128, 24), GREEN, step=30, shadow=SH); s.cut(rbox(86, 128, 76, 54, 12), "3f6b4c", step=26, shadow=SOFT); s.cut(rbox(108, 48, 72, 26, 9), ORANGE, step=24, shadow=SOFT); s.cut(box(114, 126, 18, 16), YELLOW, step=20, shadow=SOFT)
def back_cape(s): s.cut(curve([(212, 66), (150, 78), (84, 132), (22, 214), (74, 206), (98, 222), (134, 204), (170, 218), (214, 190)], 7), RED, step=24, wob=2, shadow=SH); [s.crayon([(190, 92), (120, 150), (80, 204)], 4, "8f2f1e", .6), s.crayon([(200, 110), (156, 160), (140, 202)], 4, "8f2f1e", .6)]
def back_wings(s): s.cut(curve([(204, 118), (150, 28), (70, 16), (50, 76), (110, 126)]), "e07a2f", step=22, shadow=SH); s.cut(curve([(204, 126), (120, 126), (78, 176), (112, 218), (176, 190)]), YELLOW, step=22, shadow=SH); [dot(s, x, y, r, c) for x, y, r, c in ((92, 56, 15, CREAM), (134, 78, 10, RED), (120, 172, 12, RED), (150, 152, 7, CREAM))]
def back_dragon(s): s.cut([(206, 128), (150, 40), (20, 30), (58, 84), (30, 126), (84, 128), (82, 176), (128, 152), (166, 178)], "2a7f7a", step=50, wob=2, shadow=SH); [s.crayon([(196, 122), p], 5, "1f5e5a", .9, .1) for p in ((40, 38), (48, 118), (92, 160))]
def back_jet(s): [(s.cut(rbox(x, 60, 46, 118, 18), "87867c", step=26, shadow=SH), s.cut([(x + 2, 74), (x + 23, 32), (x + 44, 74)], RED, step=30, shadow=SOFT), s.cut(box(x, 110, 46, 12), YELLOW, step=30, shadow=None), s.cut(curve([(x + 6, 182), (x + 23, 236), (x + 40, 182)], 5), ORANGE, step=12, shadow=SOFT), s.cut(curve([(x + 14, 182), (x + 23, 212), (x + 32, 182)], 5), YELLOW, step=9, shadow=None)) for x in (98, 150)]
def back_guitar(s): s.cut(ribbon([(150, 140), (44, 34)], 15), "5f3a26", step=40, shadow=SH); s.cut(move(box(-17, -12, 34, 24), 38, 28, 1, .78), "3d261a", step=20, shadow=SOFT); s.cut(move(curve([(-54, 0), (-36, -34), (-4, -26), (34, -42), (62, 0), (34, 42), (-4, 26), (-36, 34)], 7), 150, 146, 1, .78), "c98a4b", step=18, shadow=SH); dot(s, 144, 140, 15, INK); [s.crayon([(172 + d, 168 - d), (46 + d, 38 - d)], 1.8, CREAM, .9, 0) for d in (-4, 0, 4)]
def back_shell(s): s.cut(curve([(206, 60), (150, 40), (88, 74), (70, 132), (96, 188), (160, 206), (208, 186)]), "5d8a50", step=22, shadow=SH); [s.cut(curve([(x + math.cos(a) * r, y + math.sin(a) * r) for a in np.arange(6) * math.tau / 6], 3), "3f6b4c", step=16, shadow=None) for x, y, r in ((142, 122, 27), (106, 96, 15), (102, 148, 16), (150, 72, 15), (146, 176, 16))]
def back_balloons(s): [(s.crayon([(196, 158), (x, y + 32)], 3, INK, .9, 0), s.cut(oval(x, y, 30, 36, n=22), c, step=15, shadow=SH), s.crayon([(x - 13, y - 12), (x - 16, y + 2)], 5, CREAM, .7)) for x, y, c in ((62, 74, RED), (112, 48, YELLOW), (152, 80, BLUE))]
def back_flag(s): s.cut(ribbon([(196, 214), (120, 20)], 9), "6f4526", step=60, shadow=SH); s.cut([(122, 22), (18, 48), (44, 78), (32, 112), (150, 96)], ORANGE, step=40, wob=2, shadow=SH); s.cut(star_pts(86, 68, 22), CREAM, step=30, shadow=None)
def back_umbrella(s): s.cut(ribbon([(196, 190), (108, 104)], 7), INK, step=60, shadow=SH); c = (RED, CREAM, RED, CREAM); [s.cut(move([(0, 0)] + [(math.cos(a) * 92, math.sin(a) * 92) for a in np.linspace(math.pi + i * math.pi / 4, math.pi + (i + 1) * math.pi / 4, 6)], 108, 104, 1, -.69), c[i], step=24, shadow=SOFT if i == 0 else None) for i in range(4)]
BACKS = ("pack", "cape", "wings", "dragon", "jet", "guitar", "shell", "balloons", "flag", "umbrella")
# Shoes are 96 by 64 like the plain pair, toe to the right
def shoe_boots(s): s.cut(curve([(14, 6), (46, 6), (48, 30), (82, 36), (86, 52), (12, 52)], 5), YELLOW, step=16, shadow=SOFT); s.cut(box(10, 48, 78, 7), INK, step=30, wob=.6, shadow=None); s.cut(box(12, 6, 36, 8), "b98147", step=30, wob=.6, shadow=None)
def shoe_skates(s): s.cut(curve([(14, 8), (44, 8), (48, 24), (80, 30), (82, 42), (12, 42)], 5), "b0476a", step=15, shadow=SOFT); s.cut(box(12, 38, 70, 5), CREAM, step=30, wob=.4, shadow=None); [dot(s, x, 50, 7, INK) for x in (24, 44, 64, 80)]
def shoe_flippers(s): s.cut(curve([(10, 30), (32, 22), (62, 36), (84, 42), (84, 54), (12, 52)], 5), ORANGE, step=14, shadow=SOFT); [s.crayon([(44, 38 + i * 5), (78, 44 + i * 4)], 2.4, "a8501a", .8) for i in range(2)]
def shoe_slippers(s): s.cut(curve([(10, 34), (30, 22), (62, 26), (86, 40), (84, 54), (12, 54)], 5), "f3e6d0", step=12, wob=2, shadow=SOFT); [s.cut(move(curve([(-5, 0), (-6, -18), (0, -26), (6, -18), (5, 0)], 4), 54 + i * 12, 30, 1, -.4), "f3e6d0", step=8, shadow=SOFT) for i in range(2)]; dot(s, 74, 40, 3, INK); dot(s, 86, 46, 4, "e4a79c")
def shoe_cowboy(s): s.cut(curve([(12, 2), (30, 10), (46, 2), (46, 30), (84, 42), (88, 52), (34, 52), (30, 46), (24, 54), (12, 54)], 5), "8a5a3a", step=12, shadow=SOFT); s.crayon([(20, 18), (30, 30), (40, 18)], 3, YELLOW, .9, 0)
def shoe_rocket(s): s.cut(curve([(20, 22), (54, 20), (90, 40), (86, 52), (18, 52)], 5), "87867c", step=14, shadow=SOFT); s.cut([(74, 28), (94, 42), (78, 52)], RED, step=20, shadow=None); s.cut(curve([(20, 28), (0, 40), (20, 50)], 5), ORANGE, step=9, shadow=SOFT); s.cut(box(38, 24, 8, 26), YELLOW, step=20, shadow=None)
BOOTS = ("boots", "skates", "flippers", "slippers", "cowboy", "rocket")
if doing("wear"):
    for group, names, w, h in (("hat", HATS, 200, 190), ("face", FACES, 180, 110), ("back", BACKS, 240, 240), ("shoe", BOOTS, 96, 64)):
        for n in names: s = Sheet(w, h, seed_of(group + n)); globals()[f"{group}_{n}"](s); save(s, f"{group}_{n}")

# ------------------------------------------------------------------ app logo: the number 1 sets off down the road
def logo_ground(N=1024):
    s = Sheet(N, N, 21, bg="a3cdc3", bgbrush=.5); sun(s, 752, 268, 104, "f0b53a", 14); cloud(s, 214, 214, 1.25)
    f = lambda y, a, w, p: [(x, y - a * math.sin(x / w + p)) for x in range(-60, N + 90, 40)] + [(N + 90, N + 60), (-60, N + 60)]
    s.cut(f(560, 46, 210, .4), "c9d08f", step=60, wob=3, shadow=(0, -6, 10, .26)); s.cut(f(640, 40, 250, 2.6), "e2b13c", step=60, wob=3, shadow=(0, -6, 10, .28)); s.cut(f(742, 34, 280, .9), "5d8a50", step=60, wob=3, shadow=(0, -7, 11, .3))
    mid = lambda t: (560 + math.sin(t * 6.6 + .4) * 170 * (1 - t) ** .7 * min(1, t * 3 + .35) + 130 * t, N + 30 - (N + 30 - 716) * t ** .75); pts = [mid(i / 40) for i in range(41)]
    L = [(x - (250 * (1 - i / 40) ** 1.5 + 8), y) for i, (x, y) in enumerate(pts)]; R = [(x + (250 * (1 - i / 40) ** 1.5 + 8), y) for i, (x, y) in enumerate(pts)]; s.cut(L + R[::-1], "f3e2bd", step=50, wob=2.4, shadow=(3, 5, 6, .3))
    for i in range(1, 34, 4): (x0, y0), (x1, y1) = pts[i], pts[i + 2]; w = 26 * (1 - i / 40) ** 1.4 + 3; s.cut(ribbon([(x0, y0), (x1, y1)], w, w * .8), "c9a45c", step=60, wob=1, shadow=None)
    for x, y, k in ((120, 812, 1.7), (930, 800, 1.35)): tree(s, x, y, k, "3f6b4c")
    return s
def logo_hero():
    N = 1024; s = Sheet(N, N, 22); bk = lambda x, y, w, h, r, c, sh=(5, 8, 7, .36): s.cut(rbox(x, y, w, h, r), c, step=46, wob=2.4, shadow=sh)
    for q, sx in ((-1, 440), (1, 592)): s.cut(ribbon([(520 + q * 40, 660), (sx + q * 10, 872)], 30, 26), INK, step=60, wob=1.4); s.cut(move(curve([(-74, 26), (-72, -22), (-14, -44), (26, -14), (82, 0), (86, 28)], 7), sx + q * 12 + 8, 888), BLUE, step=26, wob=1.6, shadow=(4, 7, 6, .36))
    bk(250, 392, 210, 300, 46, GREEN); bk(228, 552, 150, 122, 24, "3f6b4c"); bk(292, 356, 130, 58, 20, ORANGE); s.cut(box(286, 552, 34, 30), YELLOW, step=30, shadow=SOFT)
    s.cut(ribbon([(560, 560), (690, 520), (752, 420)], 32, 26), INK, step=50, wob=1.4); s.cut(oval(760, 398, 42, n=22), CREAM, step=24, wob=1.6, shadow=(4, 6, 5, .36))
    m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).text((540, 478), "1", font=ImageFont.truetype(FONT, 820), fill=255, anchor="mm"); s.lay(cutout(m, RED, 24, 1.0, 4, shadow=(7, 12, 10, .4)), 0, 0)
    b = m.getbbox(); cx = b[2] - 128
    for q in (-1, 1): s.cut(oval(cx + q * 62, 300, 50, 56, n=30), CREAM, step=24, wob=1.2, shadow=(3, 5, 4, .36)); s.cut(oval(cx + q * 62 + 10, 306, 23, 28, n=20), INK, step=14, wob=.6, shadow=None, edge=0); dot(s, cx + q * 62 + 2, 294, 8, CREAM)
    s.crayon([(cx - 44 + i * 8.8, 388 + 28 * math.sin(math.pi * i / 10)) for i in range(11)], 13, INK, 1, 0); return s.img()
# ------------------------------------------------------------------ Mitchell Fam Games: a number, some blocks and a fire truck
def fam_blocks(s, x, y, k):
    for gx, gy, c in ((0, 2, YELLOW), (1, 2, BLUE), (2, 2, GREEN), (0, 1, GREEN), (1, 1, "e07a2f"), (0, 0, BLUE)):
        X, Y = x + gx * k, y + gy * k; s.cut(box(X, Y, k - 3, k + 2), c, step=60, wob=1.4, shadow=(5, 8, 7, .34))
def fam_truck(s, x, y):
    R = lambda a, b, w, h, r, c, sh=(5, 8, 7, .36): s.cut(rbox(x + a, y + b, w, h, r), c, step=40, wob=2.2, shadow=sh)
    R(0, 70, 420, 170, 24, RED); R(290, 10, 150, 230, 30, RED); R(322, 44, 98, 84, 16, "bfe0ea", SOFT); R(14, 128, 262, 26, 8, CREAM, SOFT)
    R(338, -26, 62, 40, 14, BLUE); R(404, 196, 48, 26, 8, YELLOW, SOFT)
    for cx in (96, 344): s.cut(oval(x + cx, y + 246, 56, n=26), INK, step=24, wob=1.6, shadow=(4, 7, 6, .36)); s.cut(oval(x + cx, y + 246, 25, n=16), CREAM, step=14, wob=1, shadow=SOFT)
if doing("fam"):
    N = 1024; bg = logo_ground().img(); h = logo_hero(); h = h.crop(h.getbbox()); f = Sheet(N, N, 31); fam_truck(f, 500, 590); fam_blocks(f, 506, 386, 92); g = f.img()
    w = int(h.width * 660 / h.height); g.alpha_composite(h.resize((w, 660), Image.LANCZOS), (292 - w // 2, 236)); full = bg.copy(); full.alpha_composite(g)
    m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, N - 1, N - 1), 220, fill=255); full.putalpha(m); full.save(ROOT / "docs/fam-logo.png"); full.resize((512, 512), Image.LANCZOS).save(OUT / "icon.png")
    b = g.getbbox(); g = g.crop(b); k = 700 / max(g.size); g = g.resize((int(g.width * k), int(g.height * k)), Image.LANCZOS); fg = Image.new("RGBA", (N, N)); fg.alpha_composite(g, ((N - g.width) // 2, (N - g.height) // 2)); fg.resize((432, 432), Image.LANCZOS).save(OUT / "icon_fg.png"); bg.convert("RGB").resize((432, 432), Image.LANCZOS).save(OUT / "icon_bg.png")
    w = Image.new("RGBA", (N, N), (255, 255, 255, 0)); w.putalpha(fg.split()[3].point(lambda v: 255 if v > 200 else 0).filter(ImageFilter.GaussianBlur(2))); w.resize((432, 432), Image.LANCZOS).save(OUT / "icon_mono.png")
if doing("logo"):
    N = 1024; bg = logo_ground().img(); h = logo_hero(); bb = h.getbbox(); h = h.crop(bb)
    def put(base, height, cx, bottom): w = int(h.width * height / h.height); base.alpha_composite(h.resize((w, height), Image.LANCZOS), (cx - w // 2, bottom - height)); return base
    full = put(bg.copy(), 800, 500, 930); m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, N - 1, N - 1), 220, fill=255); full.putalpha(m); full.save(ROOT / "docs/logo.png"); full.resize((512, 512), Image.LANCZOS).save(OUT / "icon.png")
    # Android trims icons to circles and squares, so the character stays in the middle two thirds
    fg = put(Image.new("RGBA", (N, N)), 610, 505, 818); fg.resize((432, 432), Image.LANCZOS).save(OUT / "icon_fg.png"); bg.convert("RGB").resize((432, 432), Image.LANCZOS).save(OUT / "icon_bg.png")
    a = fg.split()[3].point(lambda v: 255 if v > 200 else 0).filter(ImageFilter.GaussianBlur(2)); eyes = Image.new("L", (N, N), 0); k = 610 / h.height; ox, oy = 505 - int(h.width * k) // 2 - bb[0] * k, 208 - bb[1] * k
    mm = Image.new("L", (N, N), 0); ImageDraw.Draw(mm).text((540, 478), "1", font=ImageFont.truetype(FONT, 820), fill=255, anchor="mm"); cx = mm.getbbox()[2] - 128
    for q in (-1, 1): X, Y = ox + (cx + q * 62) * k, oy + 300 * k; ImageDraw.Draw(eyes).ellipse((X - 31, Y - 35, X + 31, Y + 35), fill=255)
    w = Image.new("RGBA", (N, N), (255, 255, 255, 0)); w.putalpha(ImageChops.subtract(a, eyes)); w.resize((432, 432), Image.LANCZOS).save(OUT / "icon_mono.png")
