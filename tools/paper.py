"""A small cut-paper studio. Shapes are cut with scissors (short straight snips), painted with a dry brush,
given paper grain, and laid down with a soft shadow. Needs cairocffi, NumPy, SciPy and Pillow."""
import math, random, zlib
import cairocffi as cairo
import numpy as np
from PIL import Image
from scipy import ndimage

def rgb(h):
    return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], np.float32) if isinstance(h, str) else np.array(h, np.float32)
def mix(a, b, t): return rgb(a) * (1 - t) + rgb(b) * t

_G = 1024
def _tile(seed, blurs):
    r = np.random.default_rng(seed); o = np.zeros((_G, _G), np.float32)
    for (sy, sx), a in blurs:
        n = ndimage.gaussian_filter(r.normal(size=(_G, _G)).astype(np.float32), (sy, sx), mode="wrap"); o += a * n / n.std()
    return o
GRAIN = _tile(1, [((.7, .7), .010), ((1.6, 7), .007), ((8, 2), .005)])          # fibres
BRUSH = [_tile(s, [((2.2, 90), .030), ((9, 200), .030), ((40, 60), .022)]) for s in (2, 3)]   # dry gouache strokes
SPECK = _tile(9, [((1.1, 1.1), 1.0)])

def snip(pts, rng, step=26, wob=1.5):
    """Re-cut a smooth outline as short straight snips that wander a little."""
    p = np.array(pts, np.float64); q = np.vstack([p, p[:1]]); seg = np.hypot(*(q[1:] - q[:-1]).T); L = seg.sum()
    if L < 1: return p
    # Keep true corners, resample the curves
    keep = []
    n = len(p)
    for i in range(n):
        a, b = p[i] - p[i-1], p[(i+1) % n] - p[i]; la, lb = np.hypot(*a), np.hypot(*b)
        if la > 1 and lb > 1 and (a @ b) / (la * lb) < .86: keep.append(i)
    cum = np.concatenate([[0], np.cumsum(seg)]); marks = set(cum[i] for i in keep); s = 0.0; out = []
    grid = []
    while s < L: grid.append(s); s += step * rng.uniform(.6, 1.35)
    grid = sorted([g for g in grid if all(abs(g - m) > step * .4 for m in marks)] + list(marks))
    for g in grid:
        i = min(np.searchsorted(cum, g, "right") - 1, n - 1); t = (g - cum[i]) / max(seg[i], 1e-6); v = q[i] * (1 - t) + q[i+1] * t
        out.append(v + [rng.uniform(-wob, wob), rng.uniform(-wob, wob)])
    return np.array(out)

def oval(x, y, rx, ry=None, n=40, a0=0, a1=math.tau): ry = rx if ry is None else ry; return [(x + math.cos(a0 + (a1 - a0) * i / n) * rx, y + math.sin(a0 + (a1 - a0) * i / n) * ry) for i in range(n if a1 - a0 > 6.2 else n + 1)]
def box(x, y, w, h): return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
def rbox(x, y, w, h, r):
    p = []
    for cx, cy, a in ((x+w-r, y+r, -1), (x+w-r, y+h-r, 0), (x+r, y+h-r, 1), (x+r, y+r, 2)): p += [(cx + math.cos((a + i/6) * math.pi/2) * r, cy + math.sin((a + i/6) * math.pi/2) * r) for i in range(7)]
    return p
def curve(pts, n=14):
    """A smooth closed outline through the points."""
    P = np.array(pts, float); m = len(P); o = []
    for i in range(m):
        a, b, c, d = P[i-1], P[i], P[(i+1) % m], P[(i+2) % m]
        for k in range(n): t = k / n; o.append(.5 * ((2*b) + (c - a)*t + (2*a - 5*b + 4*c - d)*t*t + (3*b - a - 3*c + d)*t**3))
    return o
def ribbon(pts, w0, w1=None):
    """A strip of paper following a line."""
    w1 = w0 if w1 is None else w1; P = np.array(pts, float); d = np.gradient(P, axis=0); d /= np.maximum(np.hypot(*d.T)[:, None], 1e-6); n = np.stack([-d[:, 1], d[:, 0]], 1); w = np.linspace(w0, w1, len(P))[:, None] / 2
    return list(map(tuple, P + n * w)) + list(map(tuple, (P - n * w)[::-1]))
def move(pts, x=0, y=0, k=1, turn=0, flip=1):
    c, s = math.cos(turn), math.sin(turn); return [(x + k * (px * flip * c - py * s), y + k * (px * flip * s + py * c)) for px, py in pts]

class Sheet:
    def __init__(s, w, h, seed=1, wrap=False, bg=None, bgbrush=.9):
        s.w, s.h, s.wrap = w, h, wrap; s.rng = random.Random(seed); s.c = np.zeros((h, w, 3), np.float32); s.a = np.zeros((h, w), np.float32); s.haze = None
        if bg is not None: s.a[:] = 1; s.c[:] = s.paint(bg, 0, 0, w, h, bgbrush)
    def tone(s, c): c = rgb(c); return c if s.haze is None else mix(c, *s.haze)
    def paint(s, color, x0, y0, x1, y1, brush=.6, turn=False):
        c = s.tone(color); w, h = x1 - x0, y1 - y0; ox, oy = s.rng.randrange(_G), s.rng.randrange(_G); B = BRUSH[s.rng.randrange(2)]
        ys, xs = (np.arange(h) + oy) % _G, (np.arange(w) + ox) % _G
        b = B.T[np.ix_(ys, xs)] if turn else B[np.ix_(ys, xs)]; g = GRAIN[np.ix_((np.arange(h) + y0) % _G, (np.arange(w) + x0) % _G)]
        v = 1 + b * brush + g; o = c[None, None] * v[..., None]
        o[..., 0] += b * brush * 20; o[..., 2] -= b * brush * 16   # warm where the paint is thin
        return np.clip(o, 0, 255)
    def mask(s, pts, x0, y0, x1, y1, holes=()):
        f = cairo.ImageSurface(cairo.FORMAT_A8, x1 - x0, y1 - y0); k = cairo.Context(f); k.translate(-x0, -y0); k.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
        for q in (pts, *holes):
            k.new_sub_path(); [k.line_to(*map(float, v)) for v in q]; k.close_path()
        k.set_source_rgba(1, 1, 1, 1); k.fill(); st = f.get_stride(); return np.frombuffer(f.get_data(), np.uint8).reshape(y1 - y0, st)[:, :x1 - x0].astype(np.float32) / 255
    def put(s, m, col, x0, y0, shadow, alpha=1.0, clip=None):
        """Lay a painted piece down, shadow first."""
        h, w = m.shape
        def region(a, dx, dy):
            X0, Y0 = x0 + dx, y0 + dy; ax, ay = max(0, -X0), max(0, -Y0); bx, by = min(w, s.w - X0), min(h, s.h - Y0)
            return None if bx <= ax or by <= ay else (slice(ay, by), slice(ax, bx), slice(Y0 + ay, Y0 + by), slice(X0 + ax, X0 + bx))
        if shadow:
            dx, dy, bl, sa = shadow; pad = int(bl * 3) + 1; sm = ndimage.gaussian_filter(np.pad(m, pad), bl) * sa; hh, ww = sm.shape; X0, Y0 = x0 - pad + dx, y0 - pad + dy; ax, ay = max(0, -X0), max(0, -Y0); bx, by = min(ww, s.w - X0), min(hh, s.h - Y0)
            if bx > ax and by > ay:
                S = sm[ay:by, ax:bx]; T = (slice(Y0 + ay, Y0 + by), slice(X0 + ax, X0 + bx))
                if clip is not None: S = S * clip[T]
                A = s.a[T]; na = S + A * (1 - S); s.c[T] = (np.array([34, 24, 30], np.float32) * S[..., None] + s.c[T] * (A * (1 - S))[..., None]) / np.maximum(na, 1e-5)[..., None]; s.a[T] = na
        r = region(m, 0, 0)
        if r is None: return
        M = m[r[0], r[1]] * alpha; T = (r[2], r[3])
        if clip is not None: M = M * clip[T]
        A = s.a[T]; na = M + A * (1 - M); s.c[T] = (col[r[0], r[1]] * M[..., None] + s.c[T] * (A * (1 - M))[..., None]) / np.maximum(na, 1e-5)[..., None]; s.a[T] = na
    def cut(s, pts, color, shadow=(3, 5, 4, .30), step=26, wob=1.5, brush=.6, turn=False, holes=(), edge=.10, clip=None, snipped=True, alpha=1.0):
        p = snip(pts, s.rng, step, wob) if snipped else np.array(pts, float); hs = [snip(h, s.rng, step * .7, wob * .7) if snipped else h for h in holes]
        for o in ((0, -s.w, s.w) if s.wrap else (0,)):
            q = p + [o, 0]; x0, y0 = np.floor(q.min(0)).astype(int) - 2; x1, y1 = np.ceil(q.max(0)).astype(int) + 2
            if x1 < -40 or x0 > s.w + 40: continue
            cx0, cx1, cy0, cy1 = max(x0, -60), min(x1, s.w + 60), max(y0, -60), min(y1, s.h + 60)
            if cx1 <= cx0 or cy1 <= cy0: continue
            st = s.rng.getstate() if o == 0 else st0
            if o == 0: st0 = st
            else: s.rng.setstate(st)
            m = s.mask(q, cx0, cy0, cx1, cy1, [np.array(h) + [o, 0] for h in hs]); col = s.paint(color, cx0 - o if s.wrap else cx0, cy0, cx1 - o if s.wrap else cx1, cy1, brush, turn)
            if edge:   # the lit thickness of the paper along the top left, and a darker lower right
                e = m - np.roll(np.roll(m, 2, 0), 1, 1); col = np.clip(col * (1 + (np.clip(e, 0, 1) * 1.6 - np.clip(m - np.roll(np.roll(m, -2, 0), -1, 1), 0, 1) * 1.2) [..., None] * edge), 0, 255)
            s.put(m, col, cx0, cy0, shadow, alpha, clip)
        return p
    def crayon(s, pts, w, color, alpha=.9, dry=.35, clip=None):
        """A waxy line that skips over the grain."""
        P = np.array(pts, float); pad = int(w + 4)
        for o in ((0, -s.w, s.w) if s.wrap else (0,)):
            q = P + [o, 0]; x0, y0 = np.floor(q.min(0)).astype(int) - pad; x1, y1 = np.ceil(q.max(0)).astype(int) + pad
            if x1 < 0 or x0 > s.w: continue
            f = cairo.ImageSurface(cairo.FORMAT_A8, x1 - x0, y1 - y0); k = cairo.Context(f); k.translate(-x0, -y0); k.set_line_width(w); k.set_line_cap(cairo.LINE_CAP_ROUND); k.set_line_join(cairo.LINE_JOIN_ROUND); [k.line_to(*v) for v in q]; k.set_source_rgba(1, 1, 1, 1); k.stroke()
            m = np.frombuffer(f.get_data(), np.uint8).reshape(y1 - y0, f.get_stride())[:, :x1 - x0].astype(np.float32) / 255
            n = SPECK[np.ix_((np.arange(y1 - y0) + y0) % _G, (np.arange(x1 - x0) + x0 - o) % _G)]; m = m * (np.clip((n + 1.1 - dry * 2) * 2.2, 0, 1) if dry else 1)
            s.put(m, np.broadcast_to(s.tone(color), (*m.shape, 3)), x0, y0, None, alpha, clip)
    def lay(s, im, x, y):
        """Paste another sheet."""
        a = im.a; s.put(a, im.c, int(x), int(y), None)
    def img(s):
        o = np.zeros((s.h, s.w, 4), np.uint8); o[..., :3] = np.clip(s.c, 0, 255); o[..., 3] = np.clip(s.a * 255, 0, 255); return Image.fromarray(o)
def seed_of(name): return zlib.crc32(name.encode())
