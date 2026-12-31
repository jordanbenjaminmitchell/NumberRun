"""Lizzy the great white shark, cut from the wood and cloth of the old crew pictures, and glasses for Mako.
Reads the pictures as they were before (commit BASE). Usage: python3 tools/lizzy_shark.py"""
import io, subprocess, re, math
from pathlib import Path
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFilter
ROOT = Path(__file__).resolve().parents[1]; BASE = "8d0de57f"
def raw(p): return subprocess.run(["git", "-C", str(ROOT), "show", f"{BASE}:{p}"], capture_output=True).stdout
def old(p): return Image.open(io.BytesIO(raw(p))).convert("RGBA")
L = "blocky/crew/Lizzy/"; M = "blocky/crew/Mako/"
GRAY = np.array([112, 128, 141.]); WHITE = np.array([243, 240, 232.]); COAT = np.array([240, 240, 238.])
def lum(a): return a[..., :3] @ np.array([.3, .59, .11])
def tint(l, mean, c, power=1.0): return np.clip(c * ((np.clip(l, 1, 255) / mean)[..., None] ** power), 0, 255)

def fins(name):
    """Blue wood turns gray, the light side turns white, and orange cloth becomes a sleeve of the lab coat."""
    a = np.asarray(old(M + name)).astype(float); l = lum(a); r, g, b = a[..., 0], a[..., 1], a[..., 2]; on = a[..., 3] > 40
    blue = b > r + 8; red = (r - g > 62) & on
    red = cv2.morphologyEx(red.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))) > 0
    if "Arm" in name:
        # Everything above the end of the cuff is cloth
        n, lab, st, _ = cv2.connectedComponentsWithStats(red.astype(np.uint8)); red = lab == 1 + st[1:, 4].argmax()
        red = cv2.dilate(red.astype(np.uint8), np.ones((5, 5))) > 0
    else: red &= False
    soft = lambda m: cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.1)[..., None]
    out = tint(l, 208, WHITE, .8)
    out = out * (1 - soft(blue & ~red)) + tint(l, l[blue & on & ~red].mean(), GRAY) * soft(blue & ~red)
    if red.any(): out = out * (1 - soft(red)) + tint(l, np.percentile(l[red & on], 62), COAT, .55) * soft(red)
    return Image.fromarray(np.dstack([out, a[..., 3]]).round().clip(0, 255).astype(np.uint8))

def head():
    src = old(L + "Head.png"); a = np.asarray(src).astype(np.uint8).copy(); h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    # The round wooden head without the horns and the wings of the ray
    cx, cy, rx, ry = 356.5, 281.5, 217.0, 190.5
    egg = (np.abs((xx - cx) / rx) ** 2.12 + np.abs((yy - cy) / ry) ** 2.12)
    # Only the light and dark of the wood stays. The light half of the old face is clean, so it is the wood for all of the head
    l = lum(a.astype(float)); light = ((a[..., :3].min(2) > 120) & (egg < 1.0) & (yy > 268)).astype(np.float32)
    blur = lambda q, s: cv2.GaussianBlur(q.astype(np.float32), (0, 0), s)
    d = np.where(light > 0, l / np.maximum(blur(l * light, 26) / np.maximum(blur(light, 26), .02), 1), 1.0)
    d8 = d.copy(); fold = 272
    for y in range(fold): d8[y] = d[min(h - 1, 2 * fold - y)][::-1]
    d8[fold - 6:fold + 6] = cv2.GaussianBlur(d8[fold - 14:fold + 14].astype(np.float32), (0, 0), 1.5)[8:20]
    hole = ((d8 == 1.0) & (egg < 1)).astype(np.uint8)
    d8 = cv2.inpaint((np.clip(d8, .5, 1.5) * 127).astype(np.uint8), cv2.dilate(hole, np.ones((3, 3))), 5, cv2.INPAINT_TELEA) / 127.
    # Round light: from above left, darker at the rim
    nx, ny = (xx - cx) / rx, (yy - cy) / ry; nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1))
    shade = .74 + .36 * np.clip(nz * .8 - ny * .32 - nx * .14, 0, 1.1)
    # The edge of a great white: high over the nose, low at the cheeks, and ragged
    e = np.interp(np.abs(xx - cx), [0, 40, 78, 112, 150, 185, 217], [308, 312, 328, 350, 366, 374, 380])
    e += 5.5 * np.sin(xx * .115 + 1) + 4 * np.sin(xx * .23 + 2.2) + 2.2 * np.sin(xx * .51)
    up = 1 / (1 + np.exp((yy - e) / 1.3)); up = up[..., None]
    sh2 = shade * up[..., 0] + (shade ** .55) * (1 - up[..., 0]); col = (GRAY * up + WHITE * (1 - up)) * (np.clip(d8, .6, 1.35) ** 1.5 * sh2)[..., None]
    col *= (1 - .3 * np.exp(-((yy - e) / 2.2) ** 2))[..., None]
    al = np.clip((1 - egg) * 70, 0, 1) * 255
    H = Image.fromarray(np.dstack([np.clip(col, 0, 255), al]).astype(np.uint8))
    big = Image.new("RGBA", (w * 4, h * 4)); q = ImageDraw.Draw(big)
    # Gills, carved like Mako's
    for s in (-1, 1):
        for i in range(3):
            x0, y0 = cx + s * (201 - i * 2), 290 + i * 20; pts = [(4 * (x0 - s * t * 36), 4 * (y0 + t * 15 - 4 * math.sin(t * math.pi))) for t in np.linspace(0, 1, 12)]
            q.line([(x + 3, y + 6) for x, y in pts], fill=(214, 224, 230, 130), width=16, joint="curve"); q.line(pts, fill=(45, 55, 65, 255), width=18, joint="curve")
    # Her stars stay: the constellation she had on her head
    st = [(281, 160), (311, 143), (367, 118), (393, 152), (435, 161)]
    q.line([(x * 4, y * 4) for x, y in st], fill=(236, 240, 242, 235), width=9)
    for x, y, r in [(281, 160, 8), (311, 143, 5.5), (393, 152, 5.5)]: q.ellipse([(x - r) * 4, (y - r) * 4, (x + r) * 4, (y + r) * 4], fill=(243, 246, 247, 255))
    for x, y, r in [(367, 118, 20), (435, 161, 15)]: q.polygon([((x + math.sin(k * math.pi / 8) * r * (1 if k % 4 == 0 else .52 if k % 2 == 0 else .2)) * 4, (y - math.cos(k * math.pi / 8) * r * (1 if k % 4 == 0 else .52 if k % 2 == 0 else .2)) * 4) for k in range(16)], fill=(246, 248, 249, 255))
    big = big.resize((w, h), Image.LANCZOS)
    # A tall fin on top, from Mako's
    f = np.asarray(old(M + "Head.png").crop((226, 0, 350, 92))).astype(float); fl = lum(f); blue = (f[..., 2] > f[..., 0] + 10)
    fa = f[..., 3] * (cv2.morphologyEx(blue.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))) > 0)
    fin = Image.fromarray(np.dstack([tint(fl, fl[blue & (fa > 100)].mean(), GRAY), fa]).clip(0, 255).astype(np.uint8)); fin = fin.crop(fin.getbbox())
    fw = 168; fin = fin.resize((fw, round(fin.height * fw / fin.width * 1.34)), Image.LANCZOS)
    pad = 46; out = Image.new("RGBA", (w, h + pad * 2))        # the same middle as before, so nothing else has to move
    out.alpha_composite(fin, (round(cx - fw / 2), 8)); 
    sh = Image.new("RGBA", out.size); m = H.getchannel("A").filter(ImageFilter.GaussianBlur(7)); sh.paste((25, 35, 44, 150), (0, pad - 5), m.point(lambda v: v * 150 // 255))
    fa2 = Image.new("L", out.size); fa2.paste(out.getchannel("A")); sh.putalpha(Image.composite(sh.getchannel("A"), Image.new("L", out.size), fa2)); out.alpha_composite(sh)
    out.alpha_composite(H, (0, pad)); out.alpha_composite(big, (0, pad))
    x0, x1 = 120, 593                                            # cut evenly around the middle of the picture
    return out.crop((round(w / 2 - 240), 0, round(w / 2 + 240), h + pad * 2))

def mouth(n):
    """Little shark teeth. Along the top of every open mouth."""
    im = old(L + f"M_{n}.png"); k = 4; a = np.asarray(im); w, h = im.size
    big = im.resize((w * k, h * k), Image.LANCZOS); q = ImageDraw.Draw(big)
    solid = a[..., 3] > 128; xs = np.where(solid.any(0))[0]
    if n in ("excited", "laughing", "celebrating", "surprised"):
        m = max(3, round((xs[-1] - xs[0]) / 13)); step = (xs[-1] - xs[0]) / m; lay = Image.new("RGBA", big.size); q = ImageDraw.Draw(lay)
        for i in range(m):
            x = xs[0] + (i + .5) * step; t = np.where(solid[:, round(x)])[0]
            if len(t) < 8: continue
            y = t.min(); deep = min(11, len(t) * .5); q.polygon([((x - step * .46) * k, (y - 1) * k), ((x + step * .46) * k, (y - 1) * k), (x * k, (y + deep) * k)], fill=(255, 255, 252, 255))
        lay.putalpha(Image.composite(lay.getchannel("A"), Image.new("L", big.size), big.getchannel("A"))); big.alpha_composite(lay)
        return big.resize((w, h), Image.LANCZOS)
    return im

def piece(out, pts, col, lt, k=4, rim=16, seams=(), thread=(240, 214, 176), blur=6, dark=.58):
    """One piece of cloth or leather: soft round light, a shadow on what is under it, and stitches."""
    W, Hh = out.size; m = Image.new("L", (W * k, Hh * k)); ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in pts], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: 255 if v > 127 else 0).resize((W, Hh), Image.LANCZOS); al = np.asarray(m); far = cv2.distanceTransform((al > 128).astype(np.uint8), cv2.DIST_L2, 5)
    yy = np.mgrid[0:Hh, 0:W][0]; ys = np.where(al.any(1))[0]; f = (dark + (1.02 - dark) * np.clip(far / rim, 0, 1) ** .7) * (1.13 - .28 * (yy - ys[0]) / max(1, ys[-1] - ys[0])) * lt
    im = Image.fromarray(np.dstack([np.clip(np.array(col)[None, None] * f[..., None], 0, 255), al]).astype(np.uint8)); big = Image.new("RGBA", (W * k, Hh * k)); q = ImageDraw.Draw(big)
    for a in seams:
        a = smooth(a); d = np.r_[0, np.cumsum(np.hypot(*np.diff(a, axis=0).T))]; x = 3
        while x + 10 < d[-1]:
            z = [(np.interp(x + e, d, a[:, 0]) * k, np.interp(x + e, d, a[:, 1]) * k) for e in (0, 5, 10)]; q.line([(u, v + 5) for u, v in z], fill=(50, 24, 14, 150), width=13, joint="curve"); q.line(z, fill=thread + (255,), width=12, joint="curve"); x += 17
    im.alpha_composite(big.resize((W, Hh), Image.LANCZOS)); sh = Image.new("RGBA", (W, Hh)); sh.paste((34, 16, 10, 130), (0, 4), m.filter(ImageFilter.GaussianBlur(4)).point(lambda v: v * 130 // 255))
    sh.putalpha(Image.composite(sh.getchannel("A"), Image.new("L", (W, Hh)), out.getchannel("A"))); out.alpha_composite(sh); out.alpha_composite(im); return out

def grain(img, box, W, Hh, sig=6):
    """Only the light and dark of a bit of cloth, as a tile."""
    c = np.asarray(img.crop(box)).astype(float); c = np.concatenate([c, c[:, ::-1]], 1); c = np.concatenate([c, c[::-1]], 0); lt = lum(np.tile(c, (Hh // c.shape[0] + 1, W // c.shape[1] + 1, 1))[:Hh, :W])
    return np.clip(lt / cv2.GaussianBlur(lt.astype(np.float32), (0, 0), sig), .8, 1.2)

def fuzz(W, Hh, seed, fine, patch):
    """Grain that never repeats: threads both ways and soft worn spots."""
    r = np.random.default_rng(seed); n = lambda sx, sy: (lambda q: q / q.std())(cv2.GaussianBlur(r.normal(0, 1, (Hh, W)).astype(np.float32), (0, 0), sigmaX=sx, sigmaY=sy))
    return np.clip(1 + fine * (n(2.6, .6) + n(.6, 2.6)) * .7 + fine * .7 * n(1.2, 1.2) + patch * n(11, 8), .72, 1.25)

def cap(im):
    """His flying cap without the goggles: a leather crown with seams, and the band around his face."""
    w, h = im.size; lt = fuzz(w, h, 2, .045, .045)
    crown = smooth([(50, 262), (60, 208), (96, 156), (152, 118), (220, 97), (285, 91), (350, 97), (418, 118), (474, 156), (510, 208), (522, 262)]); inner = [(56, 312), (68, 282), (102, 240), (150, 212), (214, 197), (288, 192), (362, 197), (424, 212), (472, 242), (504, 282), (518, 312)]; inner = smooth(inner)
    n = np.gradient(inner, axis=0); n = np.stack([n[:, 1], -n[:, 0]], 1) / np.hypot(*n.T)[:, None]; edge = lambda t: inner + n * np.interp(np.linspace(0, 1, 200), [0, .1, .9, 1], [t * .4, t, t, t * .4])[:, None]
    out = Image.new("RGBA", (w, h)); fin = im.crop((226, 0, 352, 77)); a = np.asarray(fin).copy(); a[..., 3] = a[..., 3] * (cv2.morphologyEx((a[..., 2] > a[..., 0].astype(int) + 10).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))) > 0); out.alpha_composite(Image.fromarray(a).resize((126, 106), Image.LANCZOS), (226, 0))
    below = np.asarray(im).copy(); yy, xx = np.mgrid[0:h, 0:w]; keep = np.zeros((h, w), np.uint8); cv2.fillPoly(keep, [np.r_[inner, [[w, 312], [w, h], [0, h], [0, 312]]].round().astype(np.int32)], 1); keep[(yy > 245) & ((xx < 60) | (xx > 512))] = 1
    below[..., 3] = below[..., 3] * keep; out.alpha_composite(Image.fromarray(below))
    piece(out, crown.tolist() + edge(6)[::-1].tolist(), (132, 78, 52), lt, rim=34, blur=5, seams=[[(278, 98), (277, 130), (277, 164)], [(293, 98), (294, 130), (294, 164)], [(172, 118), (146, 150), (134, 192)], [(400, 118), (426, 150), (438, 192)]])
    piece(out, inner.tolist() + edge(27)[::-1].tolist(), (146, 84, 54), lt, rim=9, blur=5, seams=[edge(16)[8:-8].tolist()]); return out

def clipboard():
    """For her visits: a wooden board with a gold clip, a brain that smiles, and a list with checks."""
    k = 4; W, Hh = 176, 216; out = Image.new("RGBA", (W, Hh)); lt = grain(old(L + "Pack.png"), (30, 60, 70, 100), W, Hh, 8); lt = 1 + (lt - 1) * .5
    rr = lambda x0, y0, x1, y1, r: [(cx + r * math.cos(a), cy + r * math.sin(a)) for cx, cy, b in ((x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180), (x1 - r, y0 + r, 270)) for a in np.radians(np.linspace(b, b + 90, 9))]
    piece(out, rr(14, 20, 162, 208, 12), (178, 122, 74), lt, rim=5, blur=2, dark=.66); piece(out, rr(24, 36, 152, 198, 4), (250, 246, 234), np.ones((Hh, W)), rim=2, blur=1, dark=.86)
    big = Image.new("RGBA", (W * k, Hh * k)); q = ImageDraw.Draw(big); P = lambda x, y: (x * k, y * k); ink = (120, 48, 66, 255); pink = (242, 158, 168, 255)
    bumps = [(66, 84, 15), (76, 70, 15), (92, 66, 15), (107, 74, 14), (113, 90, 14), (102, 100, 14), (84, 101, 14), (69, 97, 12)]
    for g, c in ((2.6, ink), (0, pink)):
        for x, y, r in bumps: q.ellipse([*P(x - r - g, y - r - g), *P(x + r + g, y + r + g)], fill=c)
        q.polygon([P(98, 106 - g), P(112 + g, 106 - g), P(108 + g, 122 + g), P(100 - g, 122 + g)], fill=c)
    q.ellipse([*P(64, 72), *P(110, 106)], fill=pink)
    for a in ([(90, 55), (86, 64), (92, 72)], [(62, 76), (70, 74), (74, 80)], [(118, 82), (110, 80), (106, 74)], [(104, 60), (102, 68), (108, 71)], [(72, 63), (76, 68), (82, 66)]): q.line([P(*t) for t in smooth(a, 40)], fill=ink, width=8, joint="curve")
    for x in (80, 100): q.ellipse([*P(x - 3.4, 84), *P(x + 3.4, 92)], fill=(48, 22, 26, 255)); q.ellipse([*P(x - 2, 85), *P(x + .4, 87.6)], fill=(255, 255, 255, 255))
    q.arc([*P(82, 88), *P(98, 101)], 20, 160, fill=(48, 22, 26, 255), width=9)
    for i, y in enumerate((138, 157, 176)):
        q.rounded_rectangle([*P(36, y - 6), *P(48, y + 6)], 8, outline=(110, 122, 132, 255), width=7); q.line([P(58, y), P(138 - 16 * (i % 2), y)], fill=(150, 160, 168, 255), width=14)
        q.line([P(37, y - 1), P(42, y + 4), P(52, y - 9)], fill=(66, 148, 88, 255), width=14, joint="curve")
    out.alpha_composite(big.resize((W, Hh), Image.LANCZOS)); one = np.ones((Hh, W))
    piece(out, rr(56, 16, 120, 40, 6), (214, 164, 66), one, rim=6, blur=3, dark=.6); piece(out, rr(74, 4, 102, 26, 9), (226, 178, 78), one, rim=6, blur=3, dark=.6)
    q = Image.new("RGBA", (W * k, Hh * k)); ImageDraw.Draw(q).ellipse([*P(83, 9), *P(93, 19)], fill=(96, 62, 24, 255)); out.alpha_composite(q.resize((W, Hh), Image.LANCZOS)); return out

def beard():
    """Mako's head with a light brown beard and a mustache of wool. The mouth stays free."""
    im = cap(old(M + "Head.png")); w, h = im.size; pad = 40; k = 3; rng = np.random.default_rng(7)
    a = np.asarray(im).astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; yy, xx = np.mgrid[0:h, 0:w].astype(float); cx = 285.0
    # The face: blue or light wood inside the cap
    face = ((np.abs((xx - cx) / 229) ** 2.2 + np.abs((yy - 356) / 166) ** 2.2) < 1) & (yy > 300)
    skin = face & (((b > r + 8)) | ((r > 150) & (r - b < 105) & (g > 125))); skin = cv2.morphologyEx(skin.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((21, 21))); skin[(np.abs(xx - cx) < 165) & (yy > 300)] = 1
    big = lambda: Image.new("RGBA", (w * k, (h + 2 * pad) * k))
    P = lambda x, y: (x * k, (y + pad) * k)
    # How high the beard comes at every distance from the middle, and how far it hangs down
    top = lambda dx: float(np.interp(abs(dx), [0, 66, 98, 150, 185, 215], [419, 398, 372, 364, 368, 380]))
    low = lambda dx: 356 + 166 * (max(0.0, 1 - (abs(dx) / 229) ** 2.2)) ** (1 / 2.2) + float(np.interp(abs(dx), [0, 90, 170, 215], [30, 22, 7, 0]))
    browns = [(140, 95, 58), (166, 117, 74), (188, 138, 90), (205, 157, 108), (221, 178, 130)]
    lay = big(); q = ImageDraw.Draw(lay)
    base = [P(cx + dx, top(dx) + 5) for dx in range(-205, 206, 5)] + [P(cx + dx, low(dx) - 9) for dx in range(205, -206, -5)]
    q.polygon(base, fill=(158, 112, 70, 255))
    hairs = []
    for _ in range(5600):
        dx = rng.uniform(-207, 207); t0, t1 = top(dx), low(dx); u = rng.random(); y = t0 + u * (t1 - t0 - 14)
        hairs.append((y, dx, u))
    for y, dx, u in sorted(hairs, reverse=True):         # from below to above, like tiles on a roof
        ang = math.pi / 2 - dx / 229 * .62 * (.4 + u) + rng.normal(0, .11); ln = rng.uniform(24, 42); bend = rng.normal(0, .34)
        pts = [(cx + dx + math.cos(ang + bend * t) * ln * t, y + math.sin(ang + bend * t) * ln * t) for t in (0, .33, .66, 1)]
        c = browns[int(np.clip(rng.normal(2.6 - 1.7 * abs(dx) / 229 - 1.0 * u + .5, .9), 0, 4))]
        q.line([P(*p) for p in pts], fill=c + (255,), width=round(rng.uniform(1.5, 3.1) * k), joint="curve")
    # Around the mouth it is open
    cut = Image.new("L", lay.size, 255); ImageDraw.Draw(cut).ellipse((*P(cx - 62, 352), *P(cx + 62, 424)), fill=0); cut = cut.filter(ImageFilter.GaussianBlur(3))
    lay.putalpha(Image.composite(lay.getchannel("A"), Image.new("L", lay.size), cut))
    # The mustache: two wings that begin under the nose
    mus = big(); q = ImageDraw.Draw(mus)
    for s in (-1, 1):
        arc = lambda t: (cx + s * (108 * t - 1), 357 - 13 * math.sin(t * math.pi * .8) + 40 * t ** 2.2); fat = lambda t: 22 * (math.sin(min(1, t * 1.25 + .28) * math.pi * .5)) * (1 - t ** 3.2) + 2
        ts = np.linspace(0, 1, 40); q.polygon([P(arc(t)[0], arc(t)[1] - fat(t)) for t in ts] + [P(arc(t)[0], arc(t)[1] + fat(t)) for t in ts[::-1]], fill=(134, 90, 54, 255))
        for _ in range(900):
            t = rng.random() ** .9; v = rng.uniform(-1, 1); x, y = arc(t); x2, y2 = arc(min(1.06, t + rng.uniform(.13, .24)))
            f, f2 = fat(t) * v * .92, fat(min(1, t + .2)) * v * .9
            c = browns[int(np.clip(rng.normal(1.7 - v * 1.2, .75), 0, 4))]; q.line([P(x, y + f), P((x + x2) / 2, (y + y2) / 2 + (f + f2) / 2 - 1), P(x2, y2 + f2)], fill=c + (255,), width=round(rng.uniform(1.4, 2.8) * k), joint="curve")
    H = Image.new("RGBA", (w, h + 2 * pad)); H.alpha_composite(im, (0, pad)); size = H.size
    # The cap and its flaps lie on top of the beard
    over = H.copy(); capm = ((a[..., 3] > 30) & (skin == 0) & (yy > 300)).astype(np.uint8) * 255; capm = cv2.morphologyEx(capm, cv2.MORPH_OPEN, np.ones((11, 11))); cm = Image.new("L", size); cm.paste(Image.fromarray(capm), (0, pad)); cm = cm.filter(ImageFilter.GaussianBlur(.8)); over.putalpha(Image.composite(H.getchannel("A"), Image.new("L", size), cm))
    for q2 in (lay, mus):
        s2 = q2.resize(size, Image.LANCZOS); sh = Image.new("RGBA", size); sh.paste((60, 32, 14, 120), (0, 5), s2.getchannel("A").filter(ImageFilter.GaussianBlur(4)).point(lambda v: v * 120 // 255))
        on = Image.new("L", size); on.paste(im.getchannel("A"), (0, pad)); sh.putalpha(Image.composite(sh.getchannel("A"), Image.new("L", size), on)); H.alpha_composite(sh); H.alpha_composite(s2)
    H.alpha_composite(over); return H

def smooth(pts, n=200):
    """A soft line through the points."""
    p = np.array(pts, float); d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; t = np.linspace(0, d[-1], n); q = np.stack([np.interp(t, d, p[:, i]) for i in (0, 1)], 1)
    k = np.hanning(31); k /= k.sum(); r = np.stack([np.convolve(np.pad(q[:, i], 15, mode="reflect", reflect_type="odd"), k, "valid") for i in (0, 1)], 1); return r

HAIR = [(118, 66, 42), (158, 94, 60), (192, 124, 80), (216, 152, 102), (234, 180, 130), (247, 208, 162)]     # strawberry blond, with brown in the deep parts
def hair(size, mid, groups, seed):
    """Long hair in locks. A group is (inside line, outside line, how many locks, how much it waves)."""
    W, Hh = size; k = 3; rng = np.random.default_rng(seed); out = Image.new("RGBA", size)
    for inner, outer, n, wave in groups:
        A, B = smooth(inner), smooth(outer); locks = []
        for i in range(n): locks.append(((i + .5) / n, 1.0 - .13 * rng.random() - .05 * (i % 2)))
        for i in sorted(range(n), key=lambda i: (i % 2 == 0, i)):         # every second lock lies on top
            v0, end = locks[i]; half = .86 / n; ph = v0 * 2.2 + rng.normal(0, .25); lay = Image.new("RGBA", (W * k, Hh * k)); q = ImageDraw.Draw(lay)
            def at(v, t):
                f = min(max(t, 0), 1) * 199; a = int(f); b = min(a + 1, 199); u = f - a
                P = (A[a] * (1 - u) + A[b] * u) * (1 - v) + (B[a] * (1 - u) + B[b] * u) * v; w = wave * min(1, max(0, t - .22) * 2.2) * math.sin(t * 15 + ph); return ((mid[0] + P[0] + w) * k, (mid[1] + P[1]) * k)
            fat = lambda t: half * (1 - max(0, (t / end - .66) / .34) ** 2.4) if t < end else 0
            ts = np.linspace(0, end, 70); q.polygon([at(v0 - fat(t), t) for t in ts] + [at(v0 + fat(t), t) for t in ts[::-1]], fill=HAIR[1] + (255,))
            for _ in range(330):
                u = rng.uniform(-1, 1); t0 = rng.uniform(-.1, .92) * end; t1 = min(end, t0 + rng.uniform(.14, .4)); t0 = max(0, t0); tt = np.linspace(t0, t1, 12); m = (t0 + t1) / 2
                shine = 1.5 * math.exp(-((m - .24) / .09) ** 2) + .8 * math.exp(-((m - .66) / .08) ** 2); c = HAIR[int(np.clip(rng.normal(3.0 - 2.4 * abs(u) ** 2.2 + shine - .5 * (i % 2), .75), 0, 5))]
                q.line([at(v0 + fat(t) * u * .97, t) for t in tt], fill=c + (255,), width=round(rng.uniform(1.0, 2.5) * k), joint="curve")
            l2 = lay.resize(size, Image.LANCZOS); sh = Image.new("RGBA", size); sh.paste((58, 24, 12, 120), (0, 3), l2.getchannel("A").filter(ImageFilter.GaussianBlur(3.5)).point(lambda v: v * 110 // 255))
            sh.putalpha(Image.composite(sh.getchannel("A"), Image.new("L", size), out.getchannel("A"))); out.alpha_composite(sh); out.alpha_composite(l2)
    return out

def both(inner, outer, n, wave): return [([(s * x, y) for x, y in inner], [(s * x, y) for x, y in outer], n, wave * s) for s in (-1, 1)]
HW, HT, HB = 640, 440, 330          # size of the hair pictures: the width, and how far above and below the neck
def hair_front():
    """Parted in the middle, in front of the fin. Her stars, eyes and cheeks stay free."""
    return hair((HW, HT + HB), (HW / 2 + 4, HT), both([(-8, -334), (52, -318), (104, -284), (142, -236), (165, -185), (180, -120), (186, -60), (180, 0), (164, 60), (146, 140)], [(-8, -362), (80, -368), (164, -326), (216, -256), (242, -170), (254, -90), (258, -10), (256, 60), (244, 130), (214, 208)], 4, 15), 3)
def hair_back():
    return hair((HW, HT + HB), (HW / 2 + 4, HT), both([(0, -300), (0, -200), (0, -100), (0, 0), (0, 80), (0, 160), (4, 250)], [(120, -320), (210, -240), (250, -140), (268, -40), (276, 60), (270, 150), (246, 268)], 6, 17), 5)

def leg(side):
    """One of Mako's legs, folded: the knee is out, the shin goes to the other side, and a flipper sticks out of the cuff."""
    k = 4; W, Hh = 380, 210; lt = fuzz(W, Hh, 4 + side, .06, .03); out = Image.new("RGBA", (W, Hh))
    def put(im, at):
        lay = Image.new("RGBA", (W, Hh)); lay.alpha_composite(im, at) if im.size != (W, Hh) else lay.alpha_composite(im); sh = Image.new("RGBA", (W, Hh)); sh.paste((40, 16, 8, 120), (0, 5), lay.getchannel("A").filter(ImageFilter.GaussianBlur(4)).point(lambda v: v * 120 // 255))
        sh.putalpha(Image.composite(sh.getchannel("A"), Image.new("L", (W, Hh)), out.getchannel("A"))); out.alpha_composite(sh); out.alpha_composite(lay)
    def cloth(pts, col, seams=()):
        m = Image.new("L", (W * k, Hh * k)); ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in pts], fill=255); m = m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: 255 if v > 127 else 0).resize((W, Hh), Image.LANCZOS); al = np.asarray(m)
        far = cv2.distanceTransform((al > 128).astype(np.uint8), cv2.DIST_L2, 5); yy = np.mgrid[0:Hh, 0:W][0]; ys = np.where(al.any(1))[0]; f = (.6 + .42 * np.clip(far / 20, 0, 1) ** .7) * (1.12 - .3 * (yy - ys[0]) / (ys[-1] - ys[0])) * lt ** 1.3
        im = Image.fromarray(np.dstack([np.clip(np.array(col)[None, None] * f[..., None], 0, 255), al]).astype(np.uint8)); big = Image.new("RGBA", (W * k, Hh * k)); q = ImageDraw.Draw(big)
        for a in seams:
            a = smooth(a); d = np.r_[0, np.cumsum(np.hypot(*np.diff(a, axis=0).T))]; x = 4
            while x + 9 < d[-1]:
                z = [(np.interp(x + e, d, a[:, 0]) * k, np.interp(x + e, d, a[:, 1]) * k) for e in (0, 4.5, 9)]; q.line([(u, v + 5) for u, v in z], fill=(110, 40, 20, 150), width=13, joint="curve"); q.line(z, fill=(243, 222, 186, 255), width=13, joint="curve"); x += 15
        im.alpha_composite(big.resize((W, Hh), Image.LANCZOS)); put(im, (0, 0))
    # The flipper is one of his fins, wider
    f = old(M + "ArmR.png"); a = np.asarray(f).copy().astype(float); r, g, b = a[..., 0], a[..., 1], a[..., 2]; red = cv2.morphologyEx(((r - g > 62) & (a[..., 3] > 40)).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9))); n8, lab, st, _ = cv2.connectedComponentsWithStats(red); red = cv2.dilate((lab == 1 + st[1:, 4].argmax()).astype(np.uint8), np.ones((5, 5)))
    a[..., 3] *= 1 - red; f = Image.fromarray(a.astype(np.uint8)).rotate(47, Image.BICUBIC, expand=True); f = f.crop(f.getbbox()); f = f.resize((round(f.width * .86), round(f.height * 1.0)), Image.LANCZOS).rotate(-12, Image.BICUBIC, expand=True)
    put(f, (196, 128 - f.height // 2 + 14))
    top = [(20, 74), (38, 34), (82, 20), (130, 36), (180, 66), (226, 92)]; bot = [(226, 92), (222, 124), (206, 152), (150, 146), (96, 138), (46, 122), (20, 74)]
    cloth(smooth(top).tolist() + smooth(bot).tolist(), (222, 92, 54), [[(50, 104), (100, 118), (150, 126), (196, 132)]])
    cloth([(204, 84), (222, 80), (238, 92), (234, 126), (218, 158), (202, 162), (190, 150), (198, 118)], (232, 104, 64), [[(220, 92), (216, 124), (204, 152)]])
    return out if side < 0 else out.transpose(Image.FLIP_LEFT_RIGHT)

def lashes(side):
    """Her eyes, with three long lashes at the outer corner. They close together with the eye."""
    e = old(L + ("EyeL" if side < 0 else "EyeR") + ".png"); W, Hh, k = 121, 104, 4; big = Image.new("RGBA", (W * k, Hh * k)); q = ImageDraw.Draw(big); cx, cy = W / 2, Hh / 2
    for deg, ln, up in ((20, 21, 7), (43, 23, 7), (66, 20, 6)):
        a = math.radians(deg); x, y = cx + side * math.cos(a) * 21, cy - math.sin(a) * 28; pts = []
        for t in np.linspace(0, 1, 16): pts.append((x + side * math.cos(a * .75) * ln * t, y - math.sin(a * .75) * ln * t - up * t * t))
        for n in range(15): r = 3.5 * (1 - n / 15) + .9; q.line([(pts[n][0] * k, pts[n][1] * k), (pts[n + 1][0] * k, pts[n + 1][1] * k)], fill=(38, 20, 18, 255), width=round(r * 2 * k / 1.6)); q.ellipse([(pts[n][0] - r / 1.6) * k, (pts[n][1] - r / 1.6) * k, (pts[n][0] + r / 1.6) * k, (pts[n][1] + r / 1.6) * k], fill=(38, 20, 18, 255))
    # a line along the top lid
    q.arc([(cx - 23.5) * k, (cy - 30.5) * k, (cx + 23.5) * k, (cy + 30.5) * k], 180 if side > 0 else 195, 345 if side > 0 else 360, fill=(38, 20, 18, 255), width=18)
    big = big.resize((W, Hh), Image.LANCZOS); big.alpha_composite(e, ((W - e.width) // 2, (Hh - e.height) // 2)); return big

def brow(side):
    """Thin and arched."""
    W, Hh, k = 73, 28, 4; big = Image.new("RGBA", (W * k, Hh * k)); q = ImageDraw.Draw(big)
    for t in np.linspace(0, 1, 90):
        x = W / 2 + side * (t - .5) * 54; y = 20 - 12 * math.sin((t ** .8) * math.pi * .78); r = 2.9 * math.sin(math.pi * min(1, .22 + t * .62)) * (1 - .35 * t); q.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=(70, 42, 48, 255))
    return big.resize((W, Hh), Image.LANCZOS)

def coat():
    """The lab coat with a waist, and a hem that swings out."""
    a = np.asarray(old(L + "Suit.png")).astype(np.float32); h, w = a.shape[:2]; a[..., :3] *= a[..., 3:] / 255; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    f = np.interp(np.arange(h), [0, 70, 165, 215, 300, 330, h], [.97, .95, .80, .80, 1.0, .97, .86]); f = np.convolve(np.pad(f, 24, mode="edge"), np.hanning(49) / np.hanning(49).sum(), "valid").reshape(-1, 1)
    r = cv2.remap(a, ((xx - w / 2) / f.astype(np.float32) + w / 2).astype(np.float32), yy, cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT); al = r[..., 3:].clip(0, 255); r[..., :3] = np.where(al > 0, r[..., :3] * 255 / np.maximum(al, 1), 0)
    return Image.fromarray(np.dstack([r[..., :3], al]).clip(0, 255).astype(np.uint8))

def dress_up(H):
    """Rosy cheeks."""
    mid = H.width / 2 + 4; y0 = H.height / 2 + 194.75; lay = Image.new("RGBA", H.size); q = ImageDraw.Draw(lay)
    for s in (-1, 1): q.ellipse([mid + s * 137 - 33, y0 - 104 - 19, mid + s * 137 + 33, y0 - 104 + 19], fill=(236, 122, 138, 135))
    lay = lay.filter(ImageFilter.GaussianBlur(8)); a = np.asarray(lay).copy(); a[..., :3] = (236, 122, 138); lay = Image.fromarray(a); lay.putalpha(Image.composite(lay.getchannel("A"), Image.new("L", H.size), H.getchannel("A"))); H.alpha_composite(lay)
    return H

for n, side in (("L", -1), ("R", 1)):
    lashes(side).save(ROOT / L / f"Eye{n}.png"); brow(side).save(ROOT / L / f"Brow{n}.png")
coat().save(ROOT / L / "Suit.png")
H = dress_up(head()); H.save(ROOT / L / "Head.png")
beard().save(ROOT / M / "Head.png"); clipboard().save(ROOT / L / "Clipboard.png")
hair_back().save(ROOT / L / "Hair.png")
fr = hair_front(); sh = Image.new("RGBA", fr.size); sh.paste((40, 26, 26, 120), (0, 6), fr.getchannel("A").filter(ImageFilter.GaussianBlur(6)).point(lambda v: v * 120 // 255))
hm = Image.new("L", fr.size); hm.paste(H.getchannel("A"), (HW // 2 - H.width // 2, round(HT - 194.75 - H.height / 2))); sh.putalpha(Image.composite(sh.getchannel("A"), Image.new("L", fr.size), hm)); sh.alpha_composite(fr); sh.save(ROOT / L / "Locks.png")
for n, side in (("L", -1), ("R", 1)): leg(side).save(ROOT / M / f"Boot{n}.png")
for n in ("ArmL", "ArmR", "Tail"): fins(n + ".png").save(ROOT / L / (n + ".png"))
for n in "neutral happy excited laughing concentrating surprised worried sad determined sleeping blinking celebrating".split(): mouth(n).save(ROOT / L / f"M_{n}.png")
old(L + "Specs.png").save(ROOT / M / "Specs.png")
for f in ("Specs.png", "WingL.png", "WingR.png"):
    for e in ("", ".import"): (ROOT / L / (f + e)).unlink(missing_ok=True)

# ---- the scenes
ms = raw(M + "Mako.tscn").decode(); s = raw(L + "Lizzy.tscn").decode()
s = re.sub(r'\[ext_resource[^\n]*Specs[^\n]*\n', '', s); s = re.sub(r'\[node name="Specs".*?(?=\[node name="AnimationPlayer")', '', s, flags=re.S)
s = s.replace("Wing", "Arm")
for n in ("ArmL", "ArmR", "Tail"):       # hung on like Mako's
    pick = lambda t: re.search(r'\[node name="%s".*?(?=\[node)' % n, t, re.S).group(0)
    s = s.replace(pick(s), pick(ms))
s = s.replace("position = Vector2(118, 40)", "position = Vector2(112, 34)")
for e in "LR": s = re.sub(r'(name="Eye%s".*?position = Vector2\((-?)87.5, )-143' % e, r"\1-150", s, flags=re.S, count=1)
for e in "LR": s = re.sub(r'(name="Brow%s".*?position = Vector2\((-?)87.5, )-193' % e, r"\1-198", s, flags=re.S, count=1)
s = s.replace("position = Vector2(0, -59)", "position = Vector2(0, -62)")
s = re.sub(r'(\[ext_resource[^\n]*id="M_celebrating"\]\n)', r'\1[ext_resource type="Texture2D" path="res://blocky/crew/Lizzy/Hair.png" id="Hair"]\n[ext_resource type="Texture2D" path="res://blocky/crew/Lizzy/Locks.png" id="Locks"]\n[ext_resource type="Texture2D" path="res://blocky/crew/Lizzy/Clipboard.png" id="Clipboard"]\n', s)
part = lambda n, z: f"""[node name="{n}" type="Sprite2D" parent="Rig/Body/Head"]
texture = ExtResource("{n}")
position = Vector2(0, 0)
offset = Vector2(0, {(HB - HT) // 2})
rotation = 0
z_as_relative = false
z_index = {z}
visible = true
"""
s = s.replace('[node name="EyeL"', part("Hair", 1) + part("Locks", 7) + '[node name="EyeL"')
s = s.replace('[node name="ArmR"', """[node name="Clipboard" type="Sprite2D" parent="Rig/Body/ArmL"]
texture = ExtResource("Clipboard")
position = Vector2(-28, 200)
offset = Vector2(0, 0)
rotation = -0.1
z_as_relative = false
z_index = 4
visible = true
[node name="ArmR\"""")
(ROOT / L / "Lizzy.tscn").write_text(s)
(ROOT / L / "Motion.tres").write_text(raw(L + "Motion.tres").decode().replace("Rig/Body/Wing", "Rig/Body/Arm"))
ms = ms.replace('[node name="Rig" type', '[ext_resource type="Texture2D" path="res://blocky/crew/Mako/Specs.png" id="Specs"]\n[node name="Rig" type', 1) if False else re.sub(r'(\[ext_resource[^\n]*id="M_celebrating"\]\n)', r'\1[ext_resource type="Texture2D" path="res://blocky/crew/Mako/Specs.png" id="Specs"]\n', ms)
ms = ms.replace('[node name="AnimationPlayer"', '''[node name="Specs" type="Sprite2D" parent="Rig/Body/Head"]
texture = ExtResource("Specs")
position = Vector2(0, -192)
scale = Vector2(1.03, 1.0)
offset = Vector2(0, 0)
rotation = 0
z_as_relative = false
z_index = 24
visible = true
[node name="AnimationPlayer"''')
for e, x in (("L", -1), ("R", 1)):        # cross-legged: hung on at the knee
    ms = re.sub(r'(\[node name="Boot%s".*?)position = [^\n]*\nscale = [^\n]*\noffset = [^\n]*\nrotation = [^\n]*' % e, lambda m: m[1] + f"position = Vector2({x * 128}, -186)\nscale = Vector2(0.94, 0.94)\noffset = Vector2({-x * 128}, 32)\nrotation = 0", ms, count=1, flags=re.S)
ms = ms.replace("position = Vector2(0, -96)\noffset", "position = Vector2(0, -87)\noffset")      # below the mustache
(ROOT / M / "Mako.tscn").write_text(ms)

# ---- the still pictures for the shop, the town and the avatars, in the same place and size as before
def figure(n):
    W, Hh, ox, oy = 1100, 1100, 520, 1000; t = (ROOT / f"blocky/crew/{n}/{n}.tscn").read_text(); im = Image.new("RGBA", (W, Hh)); ab = {".": (0, 0)}; lay = []
    for m in re.finditer(r'\[node name="(\w+)" type="(\w+)"(?: parent="([^"]+)")?\](.*?)(?=\n?\[node|\Z)', t, re.S):
        a, ty, par, b = m.groups()
        if par is None: continue
        v = lambda k, d=(0, 0): (lambda q: tuple(float(x) for x in q[1].split(",")) if q else d)(re.search(r"\n" + k + r" = Vector2\(([^)]*)\)", b))
        base = ab["."] if par == "." else ab[par]; po = v("position"); p = (base[0] + po[0], base[1] + po[1]); ab[a if par == "." else par + "/" + a] = p
        if ty != "Sprite2D" or (a.startswith("M_") and a != "M_happy") or (not a.startswith("M_") and "visible = false" in b): continue
        ro = re.search(r"\nrotation = ([-\d.]+)", b); lay.append((int(re.search(r"z_index = (\d+)", b)[1]), a, p, v("offset"), float(ro[1]) if ro else 0, v("scale", (1, 1))))
    for z, f, p, o, ro, sc in sorted(lay, key=lambda q: q[0]):
        a = Image.open(ROOT / f"blocky/crew/{n}/{f}.png").convert("RGBA"); a = a.resize((round(a.width * sc[0]), round(a.height * sc[1])), Image.LANCZOS)
        x0, y0 = o[0] * sc[0], o[1] * sc[1]; x = p[0] + x0 * math.cos(ro) - y0 * math.sin(ro); y = p[1] + x0 * math.sin(ro) + y0 * math.cos(ro)
        a = a.rotate(-math.degrees(ro), Image.BICUBIC, expand=True); im.alpha_composite(a, (round(ox + x - a.width / 2), round(oy + y - a.height / 2)))
    return im
for n, i in (("Mako", 2), ("Lizzy", 5)):
    was = old(f"blocky/assets/art/pilot_{i}.png"); a = np.asarray(was); low = np.arange(512)[:, None] > 400
    dark = low & (a[..., 3] < 175) & (a[..., :3].max(2) < 90)
    n8, lab, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx(dark.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5)))); dark = cv2.dilate((lab == 1 + st[1:, 4].argmax()).astype(np.uint8), np.ones((5, 5))).astype(bool) & dark; shadow = Image.fromarray(np.where(dark[..., None], a, 0).astype(np.uint8))
    solid = np.where(dark, 0, a[..., 3]) > 60; ys = np.where(solid.any(1))[0]; xs = np.where(solid.any(0))[0]
    f = figure(n); fb = f.getchannel("A").point(lambda v: 255 * (v > 60)).getbbox(); z = (ys[-1] - max(6, ys[0] - (0 if n == "Mako" else 6))) / (fb[3] - fb[1])
    f = f.resize((round(f.width * z), round(f.height * z)), Image.LANCZOS); mid = (dark.any(0).nonzero()[0][[0, -1]].mean()) if dark.any() else xs.mean()
    out = shadow.copy(); lay = Image.new("RGBA", (1024, 1024)); lay.alpha_composite(f, (round(256 + mid - 520 * z), round(256 + ys[-1] + 1 - fb[3] * z))); out.alpha_composite(lay.crop((256, 256, 768, 768)))
    out.save(ROOT / f"blocky/assets/art/pilot_{i}.png")
    a = np.array(out); a[..., 3] = np.where(low & (a[..., 3] < 175) & (a[..., :3].max(2) < 90), 0, a[..., 3]); im = Image.fromarray(a); bb = im.getchannel("A").point(lambda v: 255 * (v > 60)).getbbox(); im = im.crop(bb)
    q = 1.0
    if im.height > 440: q = 440 / im.height; im = im.resize((round(im.width * q), 440), Image.LANCZOS)
    im.save(ROOT / f"art/av_{i + 1}.png")
    # where the middle, the eyes and the head are, for hats and glasses (Art.CREW)
    ey = {"Mako": -252 - 170 - 187, "Lizzy": -215 - 170 - 150}[n]; hw = {"Mako": 570, "Lizzy": 436}[n]; tp = {"Mako": -252 - 170 - 400, "Lizzy": -215 - 170 - 370}[n]
    print(n, im.size, "middle", round((mid - bb[0]) * q), "eyes", round((ys[-1] + 1 - (fb[3] - 1000 - ey) * z - bb[1]) * q), "hat", round((ys[-1] + 1 - (fb[3] - 1000 - tp) * z - bb[1]) * q), "head", round(hw * z * q))
