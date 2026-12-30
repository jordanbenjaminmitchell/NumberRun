"""A little kit for cutting buildings out of paper. x is right, y is up, z is toward the street. Units are meters.
Every corner of a color can be: 1.0 = paper, 0.5 = lit up at night, below 0.4 = window glass (the number picks which rooms are awake)."""
import json, math, random, struct
import numpy as np
import bpy
from mathutils import Vector
from mathutils.geometry import tessellate_polygon

CREAM, WHITE, INK, GOLD = "f3e8d0", "fbf3e0", "3a332e", "e9b23b"
GLASS = "8fc0c8"

def hexa(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def mix(a, b, k): return "".join("%02x" % round(255 * v) for v in hexa(a) * (1 - k) + hexa(b) * k)
def dark(c, k=0.25): return mix(c, "2a2622", k)
def light(c, k=0.3): return mix(c, "fff7e4", k)

def move(x=0, y=0, z=0):
    m = np.eye(4); m[:3, 3] = (x, y, z); return m
def spin(ax=0, ay=0, az=0):
    m = np.eye(4)
    for a, (i, j) in ((ax, (1, 2)), (ay, (2, 0)), (az, (0, 1))):
        a = math.radians(a); r = np.eye(4); r[i, i] = r[j, j] = math.cos(a); r[i, j] = -math.sin(a); r[j, i] = math.sin(a); m = m @ r
    return m

class Paper:
    def __init__(self, seed=1):
        self.v, self.n, self.c, self.stack, self.rng = [], [], [], [np.eye(4)], random.Random(seed)
    # -- where things go
    def __call__(self, *m):
        kit = self
        class At:
            def __enter__(s):
                t = kit.stack[-1]
                for q in m: t = t @ q
                kit.stack.append(t)
            def __exit__(s, *a): kit.stack.pop()
        return At()
    def tri(self, pts, col, a=1.0):
        m = self.stack[-1]; p = [(m @ np.append(np.asarray(q, float), 1))[:3] for q in pts]
        n = np.cross(p[1] - p[0], p[2] - p[0]); l = np.linalg.norm(n)
        if l < 1e-9: return
        rgb = hexa(col)
        for q in p: self.v.append(q); self.n.append(n / l); self.c.append((*rgb, a))
    def quad(self, a, b, c, d, col, al=1.0): self.tri((a, b, c), col, al); self.tri((a, c, d), col, al)
    # -- shapes. Every cut edge shows the pale inside of the paper
    def sheet(self, poly, depth, col, edge=None, bev=0.035, al=1.0, z=0.0, back=False):
        """A flat shape cut out of card, standing up and facing z."""
        pts = [np.array(q, float) for q in poly]
        if sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts))) < 0: pts.reverse()
        n = len(pts); inn = []
        size = min(max(p[0] for p in pts) - min(p[0] for p in pts), max(p[1] for p in pts) - min(p[1] for p in pts))
        b = min(bev, size * 0.16, depth * 0.5)
        for i in range(n):
            e0 = pts[i] - pts[i - 1]; e1 = pts[(i + 1) % n] - pts[i]
            e0 /= np.linalg.norm(e0) + 1e-9; e1 /= np.linalg.norm(e1) + 1e-9
            q = np.array([-e0[1] - e1[1], e0[0] + e1[0]]); l = np.linalg.norm(q)
            q = q / l if l > 1e-6 else np.array([-e0[1], e0[0]])
            k = max(0.45, q @ np.array([-e0[1], e0[0]]))
            inn.append(pts[i] + q * b / k)
        edge = edge or light(col, 0.5)
        f = z + depth
        faces = tessellate_polygon([[Vector((*p, 0)) for p in inn]])
        for t in faces:
            t = [inn[i] for i in t]
            if (t[1][0] - t[0][0]) * (t[2][1] - t[0][1]) - (t[2][0] - t[0][0]) * (t[1][1] - t[0][1]) < 0: t.reverse()
            self.tri([(*p, f) for p in t], col, al)
        if back:
            for t in tessellate_polygon([[Vector((*p, 0)) for p in pts]]):
                t = [pts[i] for i in t]
                if (t[1][0] - t[0][0]) * (t[2][1] - t[0][1]) - (t[2][0] - t[0][0]) * (t[1][1] - t[0][1]) > 0: t.reverse()
                self.tri([(*p, z) for p in t], dark(col, 0.1))
        for i in range(n):
            j = (i + 1) % n
            if bev <= 0: continue
            self.quad((*pts[i], f - b), (*pts[j], f - b), (*inn[j], f), (*inn[i], f), edge, al)
            if depth - b < 0.02: continue
            self.quad((*pts[i], z), (*pts[j], z), (*pts[j], f - b), (*pts[i], f - b), col, al)
    def box(self, x, y, z, w, h, d, col, edge=None, bev=0.05, al=1.0, floor=False):
        """x and z are the middle, y is the bottom."""
        b = min(bev, w * 0.2, h * 0.2, d * 0.2); edge = edge or light(col, 0.45)
        hw, hh, hd = w / 2, h / 2, d / 2; cx, cy, cz = x, y + hh, z
        def P(sx, sy, sz, k):
            q = [sx * hw, sy * hh, sz * hd]; bs = [sx * b, sy * b, sz * b]
            for i in range(3):
                if i != k: q[i] -= bs[i]
            return (cx + q[0], cy + q[1], cz + q[2])
        S = ((1, 1), (-1, 1), (-1, -1), (1, -1))
        if bev <= 0.02 or min(w, h, d) < 0.085: # too small to see its edges
            q = lambda a, b, c: (cx + a * hw, cy + b * hh, cz + c * hd)
            self.quad(q(-1, 1, 1), q(1, 1, 1), q(1, 1, -1), q(-1, 1, -1), col, al); self.quad(q(-1, -1, 1), q(1, -1, 1), q(1, 1, 1), q(-1, 1, 1), col, al)
            self.quad(q(1, -1, 1), q(1, -1, -1), q(1, 1, -1), q(1, 1, 1), col, al); self.quad(q(-1, -1, -1), q(-1, -1, 1), q(-1, 1, 1), q(-1, 1, -1), col, al)
            return
        def put(k, s, u, v):
            r = [0, 0, 0]; r[k] = s; i, j = [q for q in range(3) if q != k]; r[i] = u; r[j] = v; return r
        def face(ps, out, c):
            a = np.cross(np.subtract(ps[1], ps[0]), np.subtract(ps[2], ps[0]))
            if a @ np.array(out) < 0: ps = ps[::-1]
            if len(ps) == 4: self.quad(*ps, c, al)
            else: self.tri(ps, c, al)
        for k in range(3):
            for s in (1, -1):
                if k == 1 and s < 0 and not floor: continue
                o = [0, 0, 0]; o[k] = s
                face([P(*put(k, s, u, v), k) for u, v in S], o, col)
        for k in range(3):
            i, j = [q for q in range(3) if q != k]
            for u in (1, -1):
                for v in (1, -1):
                    r = [0, 0, 0]; r[i] = u; r[j] = v
                    lo, hi = list(r), list(r); lo[k] = -1; hi[k] = 1
                    face([P(*lo, i), P(*hi, i), P(*hi, j), P(*lo, j)], r, edge)
        for u in (1, -1):
            for v in (1, -1):
                for t in (1, -1): face([P(u, v, t, 0), P(u, v, t, 1), P(u, v, t, 2)], (u, v, t), edge)
    def cyl(self, x, y, z, r, h, col, top=None, n=18, cap=None, al=1.0, edge=None):
        r2 = r if top is None else top; cap = cap or col; edge = edge or light(col, 0.45); b = min(0.05, h * 0.2, r * 0.2)
        a = [(math.cos(i * math.tau / n), math.sin(i * math.tau / n)) for i in range(n + 1)]
        for i in range(n):
            (c0, s0), (c1, s1) = a[i], a[i + 1]
            q = lambda c, s, rr, yy: (x + c * rr, y + yy, z + s * rr)
            if r2 > 0.02:
                self.quad(q(c1, s1, r, 0), q(c0, s0, r, 0), q(c0, s0, r2, h - b), q(c1, s1, r2, h - b), col, al)
                self.quad(q(c1, s1, r2, h - b), q(c0, s0, r2, h - b), q(c0, s0, r2 - b, h), q(c1, s1, r2 - b, h), edge, al)
                self.tri((q(c1, s1, r2 - b, h), q(c0, s0, r2 - b, h), (x, y + h, z)), cap, al)
            else: self.tri((q(c1, s1, r, 0), q(c0, s0, r, 0), (x, y + h, z)), col if i % 2 else light(col, 0.12), al)
    def ball(self, x, y, z, r, col, n=14, rows=7, squash=1.0, half=False, al=1.0, two=None):
        lo = 0.0 if half else -math.pi / 2
        for j in range(rows):
            a0, a1 = lo + (math.pi / 2 - lo) * j / rows, lo + (math.pi / 2 - lo) * (j + 1) / rows
            for i in range(n):
                t0, t1 = i * math.tau / n, (i + 1) * math.tau / n
                q = lambda a, t: (x + math.cos(a) * math.cos(t) * r, y + math.sin(a) * r * squash, z + math.cos(a) * math.sin(t) * r)
                c = two if two and i % 2 else col
                if j == rows - 1: self.tri((q(a0, t1), q(a0, t0), (x, y + r * squash, z)), c, al)
                elif j == 0 and not half: continue # the underside of a ball
                else: self.quad(q(a0, t1), q(a0, t0), q(a1, t0), q(a1, t1), c, al)
    # -- roofs
    def shingles(self, w, run, col, rows=None, tabs=None, thick=0.09):
        """A sloped sheet of paper shingles. It starts at the ridge (0,0,0) and runs down toward z."""
        rows = rows or max(3, round(run / 0.62)); tabs = tabs or max(3, round(w / 0.7)); tall = run / rows
        self.quad((-w / 2, -0.10, 0), (-w / 2, -0.10, run), (w / 2, -0.10, run), (w / 2, -0.10, 0), dark(col, 0.2))
        for r in range(rows):
            c = mix(col, "2a2622" if r % 2 else "fff7e4", 0.05 + 0.05 * self.rng.random()); tw = w / tabs
            low = [(-w / 2, 0.02)]
            for t in range(tabs):
                x = -w / 2 + t * tw
                for k in range(4): low.append((x + tw * (0.06 + 0.88 * k / 3), -tall * (0.92 + 0.26 * math.sin(math.pi * k / 3))))
            low.append((w / 2, 0))
            with self(move(0, 0.03, r * tall), spin(-90 + 2.6)): self.sheet(low, thick, c, light(c, 0.34), bev=0.03, z=-0.05)
    def gable(self, x, y, z, w, d, rise, col, over=0.28, wall=None, wallz=None):
        """Ridge runs along x."""
        run = math.hypot(d / 2 + over, rise * (d / 2 + over) / (d / 2)); a = math.degrees(math.atan2(rise, d / 2))
        for s in (0, 180):
            with self(move(x, y + rise + 0.06, z), spin(0, s), spin(a)): self.shingles(w + over * 2, run, col)
        self.box(x, y + rise + 0.03, z, w + over * 2 + 0.06, 0.16, 0.26, light(col, 0.25))
        if wall:
            for s in (90, -90):
                with self(move(x, y, z), spin(0, s), move(0, 0, w / 2 - 0.12)): self.sheet([(-d / 2, 0), (d / 2, 0), (0, rise)], 0.12, wall)
        for s in (90, -90):
            for k in (-1, 1):
                with self(move(x, y + rise + 0.02, z), spin(0, s), move(0, 0, w / 2 + over - 0.03), spin(0, 0, k * -a)):
                    self.box(k * run / 2, -0.17, 0, run, 0.22, 0.1, CREAM)
    def front_gable(self, x, y, z, w, d, rise, col, wall, over=0.24):
        """Ridge runs toward the street, with the pointed wall in front."""
        with self(move(x, y, z), spin(0, 90)): self.gable(0, 0, 0, d, w, rise, col, over, wall)
    def hip(self, x, y, z, w, d, rise, col, over=0.25, flat=0.0):
        """Four slopes that meet in a line (or a small deck)."""
        W, D = w / 2 + over, d / 2 + over; k = min(W, D); tw, td = W - k * (1 - flat), D - k * (1 - flat)
        rows = max(3, round(k * (1 - flat) / 0.55)); lift = -over * rise / (min(w, d) / 2)
        y0 = y + lift; H = rise - lift
        for r in range(rows):
            a, b = r / rows, (r + 1) / rows; c = mix(col, "2a2622" if r % 2 else "fff7e4", 0.06)
            g = lambda t: (W + (tw - W) * t, D + (td - D) * t, y0 + H * t)
            (x0, z0, h0), (x1, z1, h1) = g(a), g(b); t = 0.07
            for (p, q) in (((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (-1, -1)), ((-1, -1), (-1, 1))):
                A = (x + p[0] * x0, h0 + t, z + p[1] * z0); B = (x + q[0] * x0, h0 + t, z + q[1] * z0)
                C = (x + q[0] * x1, h1 + 0.01, z + q[1] * z1); E = (x + p[0] * x1, h1 + 0.01, z + p[1] * z1)
                self.quad(A, B, C, E, c)
                lo = lambda q: (q[0], q[1] - t - 0.02, q[2])
                self.quad(lo(A), lo(B), B, A, light(c, 0.4))
        if tw > 0.05 or td > 0.05: self.box(x, y0 + H - 0.04, z, max(0.2, tw * 2 + 0.1), 0.16, max(0.2, td * 2 + 0.1), light(col, 0.25))
    def flat(self, x, y, z, w, d, col, rim=CREAM, high=0.42, thick=0.26):
        """A flat roof with a wall round it."""
        self.quad((x - w / 2, y + 0.1, z + d / 2), (x + w / 2, y + 0.1, z + d / 2), (x + w / 2, y + 0.1, z - d / 2), (x - w / 2, y + 0.1, z - d / 2), col)
        for s in (-1, 1):
            self.box(x, y - 0.12, z + s * (d / 2 - thick / 2 + 0.08), w + 0.16, high + 0.12, thick, rim)
            self.box(x + s * (w / 2 - thick / 2 + 0.08), y - 0.12, z, thick, high + 0.12, d - thick * 2 + 0.18, rim)
    # -- walls and what is on them
    def walls(self, x, y, z, w, h, d, col, trim=CREAM, base=None, corners=True):
        self.box(x, y, z, w, h, d, col, bev=0.03)
        self.box(x, y, z, w + 0.16, 0.34, d + 0.16, base or dark(mix(trim, "8d867b", 0.6), 0.1))
        self.box(x, y + h - 0.2, z, w + 0.2, 0.24, d + 0.2, trim)
        if corners:
            for a in (-1, 1):
                for b in (-1, 1): self.box(x + a * (w / 2 - 0.1), y + 0.3, z + b * (d / 2 - 0.1), 0.3, h - 0.45, 0.3, trim, bev=0.03)
    def bricks(self, w, h, col, n=16, y=0.5):
        for i in range(n):
            c = dark(col, 0.16) if i % 2 else light(col, 0.18)
            self.box(self.rng.uniform(-w / 2 + 0.4, w / 2 - 0.4), y + self.rng.random() * (h - y - 0.4), 0.0, 0.32, 0.13, 0.05, c, bev=0.012)
    def arch(self, w, h, n=8):
        r = w / 2; return [(-r, 0), (r, 0)] + [(r * math.cos(math.pi * i / n), h - r + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    def rect(self, w, h): return [(-w / 2, 0), (w / 2, 0), (w / 2, h), (-w / 2, h)]
    def win(self, x, y, w, h, arch=False, frame=WHITE, shut=None, box=None, bars=(2, 2), glass=GLASS):
        who = self.rng.random() * 0.36
        shape = self.arch if arch else self.rect
        with self(move(x, y)):
            with self(move(0, -0.09)): self.sheet(shape(w + 0.2, h + 0.19), 0.09, frame)
            self.sheet(shape(w, h), 0.105, glass, light(glass, 0.3), al=who, bev=0.02)
            with self(move(-w * 0.18, h * 0.12)): self.sheet([(0, 0), (w * 0.14, 0), (w * 0.4, h * 0.62), (w * 0.26, h * 0.62)], 0.112, light(glass, 0.35), light(glass, 0.35), al=who, bev=0.0)
            for i in range(1, bars[0]): self.box(-w / 2 + w * i / bars[0], 0, 0.1, 0.055, h - (w * 0.12 if arch else 0), 0.06, frame, bev=0.01)
            for i in range(1, bars[1]): self.box(0, h * i / bars[1] - 0.03, 0.1, w, 0.055, 0.06, frame, bev=0.01)
            self.box(0, -0.17, 0.09, w + 0.34, 0.11, 0.24, frame, bev=0.02)
            if shut:
                for s in (-1, 1):
                    self.box(s * (w / 2 + 0.1 + w * 0.2), -0.03, 0.05, w * 0.36, h + 0.06, 0.08, shut, bev=0.02)
                    for k in range(3): self.box(s * (w / 2 + 0.1 + w * 0.2), h * (0.18 + 0.28 * k), 0.09, w * 0.26, 0.05, 0.05, dark(shut, 0.2), bev=0.008)
            if box: self.flowers(0, -0.42, 0.2, w + 0.3, box)
    def flowers(self, x, y, z, w, cols, pot="a8602f"):
        self.box(x, y, z, w, 0.24, 0.3, pot, bev=0.03)
        n = max(3, round(w / 0.24))
        for i in range(n):
            q = x - w / 2 + w * (i + 0.5) / n
            self.ball(q, y + 0.2, z, 0.17, "4e7f4b" if i % 2 else "6f9a55", 5, 2, half=True)
            self.ball(q + 0.03, y + 0.34 + 0.05 * (i % 2), z + 0.06, 0.1, cols[i % len(cols)], 5, 2, half=True)
    def door(self, x, w, h, col, arch=False, frame=WHITE, two=False, glass=True, steps=1):
        who = self.rng.random() * 0.3
        shape = self.arch if arch else self.rect
        with self(move(x, 0.12 * steps)):
            self.sheet(shape(w + 0.26, h + 0.13), 0.1, frame)
            self.sheet(shape(w, h), 0.13, col)
            for s in ((-1, 1) if two else (0,)):
                pw = w * (0.36 if two else 0.62)
                if glass:
                    with self(move(s * w * 0.24, h * 0.46)): self.sheet(self.arch(pw, h * 0.42) if arch else self.rect(pw, h * 0.42), 0.15, GLASS, al=who, bev=0.02)
                with self(move(s * w * 0.24, h * 0.1)): self.sheet(self.rect(pw, h * 0.26), 0.15, dark(col, 0.18), bev=0.02)
                self.ball(s * w * 0.07 + (0 if two else w * 0.36), h * 0.42, 0.17, 0.06, GOLD, 6, 4)
            if two: self.box(0, 0, 0.13, 0.05, h * (0.9 if arch else 1), 0.05, dark(col, 0.3), bev=0.01)
        for k in range(steps): self.box(x, 0.12 * (steps - 1 - k), 0.2 + 0.26 * k, w + 0.5 + 0.2 * k, 0.12, 0.42 + 0.3 * k if k else 0.5, "cfc3ab", bev=0.03)
    def awning(self, x, y, w, col, other=WHITE, out=0.95, drop=0.5, n=None):
        n = n or max(4, round(w / 0.5)); n += 1 - n % 2; tw = w / n; a = math.degrees(math.atan2(drop, out)); run = math.hypot(out, drop)
        for i in range(n):
            c = col if i % 2 == 0 else other; q = x - w / 2 + tw * (i + 0.5)
            with self(move(q, y, 0.04), spin(-90 + a)): self.sheet([(-tw / 2, 0), (tw / 2, 0), (tw / 2, -run), (-tw / 2, -run)], 0.05, c, light(c, 0.3), bev=0.015, back=True)
            with self(move(q, y - drop + 0.02, out)): self.sheet([(-tw / 2, 0)] + [(-tw / 2 * math.cos(math.pi * k / 5), -0.16 - 0.14 * math.sin(math.pi * k / 5)) for k in range(6)] + [(tw / 2, 0)], 0.05, c, light(c, 0.3), bev=0.015, back=True)
    def text(self, s, size, col, depth=0.06, al=0.5, wide=None):
        """Letters cut from card, standing on y=0 in the middle."""
        cu = bpy.data.curves.new("t", "FONT"); cu.body = s; cu.font = FONT(); cu.size = 1.0; cu.align_x = "CENTER"; cu.resolution_u = 3
        ob = bpy.data.objects.new("t", cu); me = bpy.data.meshes.new_from_object(ob); me.calc_loop_triangles()
        P = np.array([v.co[:2] for v in me.vertices]); lo, hi = P.min(0), P.max(0); k = size / (hi[1] - lo[1])
        if wide: k = min(k, wide / (hi[0] - lo[0]))
        P = (P - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2]) * k
        edges = {}
        for t in me.loop_triangles:
            i = list(t.vertices); a, b, c = P[i[0]], P[i[1]], P[i[2]]
            if (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1]) < 0: i.reverse()
            self.tri([(*P[q], depth) for q in i], col, al)
            for u, v in ((i[0], i[1]), (i[1], i[2]), (i[2], i[0])): edges[(u, v)] = 1
        for (u, v) in edges:
            if (v, u) not in edges: self.quad((*P[u], 0), (*P[v], 0), (*P[v], depth), (*P[u], depth), dark(col, 0.25), al)
        bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)
    def sign(self, x, y, z, s, col, w=None, h=0.95, ink=WHITE, tilt=38, rim=WHITE, posts=True):
        """A board on the edge of the roof, leaning back so that it reads from above and from the street."""
        w = w or 0.62 * len(s) + 0.9; r = 0.24
        def shape(w, h, r): return [(sx * (w / 2 - r) + r * math.cos(a), sy * (h / 2 - r) + r * math.sin(a)) for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)) for a in [math.radians(a0 + k * 30) for k in range(4)]]
        if posts:
            for k in (-1, 1): self.box(x + k * w * 0.32, y - 0.1, z - 0.42, 0.14, h * 0.45, 0.14, dark(col, 0.35))
        with self(move(x, y + 0.12, z), spin(-tilt), move(0, h / 2)):
            self.sheet(shape(w + 0.2, h + 0.2, r + 0.08), 0.12, rim, z=-0.12, back=True)
            self.sheet(shape(w, h, r), 0.05, col)
            with self(move(0, 0, 0.05)): self.text(s, h * 0.6, ink, wide=w - 0.36)
    def chimney(self, x, y, z, h=1.3, col="a8502f", w=0.72):
        self.box(x, y, z, w, h, w, col)
        for k in range(3): self.box(x + (0.12 if k % 2 else -0.14), y + 0.2 + k * h * 0.28, z + w / 2, 0.26, 0.1, 0.04, light(col, 0.25), bev=0.01)
        self.box(x, y + h - 0.02, z, w + 0.2, 0.16, w + 0.2, "8d867b"); self.cyl(x, y + h + 0.12, z, 0.17, 0.26, "8a5a3a", n=10, cap=INK)
    def bush(self, x, z, r=0.42, y=0.0, col="4e7f4b"):
        self.ball(x, y + r * 0.7, z, r, col, 9, 5); self.ball(x + r * 0.5, y + r * 0.95, z + r * 0.3, r * 0.55, light(col, 0.14), 8, 4)
    def flag(self, x, y, z, h, col):
        self.cyl(x, y, z, 0.05, h, "d8cfbd", n=8); self.ball(x, y + h, z, 0.1, GOLD, 8, 5)
        with self(move(x + 0.05, y + h - 0.72, z - 0.03)): self.sheet([(0, 0), (0.42, 0.06), (0.95, 0), (0.95, 0.62), (0.42, 0.68), (0, 0.62)], 0.05, col, back=True)
    def bulbs(self, a, b, n=8, sag=0.35):
        for i in range(n + 1):
            t = i / n; p = [a[k] + (b[k] - a[k]) * t for k in range(3)]; self.ball(p[0], p[1] - sag * math.sin(math.pi * t), p[2], 0.09, "f6d68a", 7, 4, al=0.5)
    def parasol(self, x, y, z, r, col):
        self.cyl(x, y, z, 0.05, 1.5, "8a5a3a", n=8)
        n = 12
        for i in range(n):
            a, b = i * math.tau / n, (i + 1) * math.tau / n; c = col if i % 2 else WHITE
            p = lambda t, rr, yy: (x + math.cos(t) * rr, yy, z + math.sin(t) * rr)
            self.tri((p(b, r, y + 1.28), p(a, r, y + 1.28), (x, y + 1.72, z)), c); self.quad(p(b, r, y + 1.14), p(a, r, y + 1.14), p(a, r, y + 1.28), p(b, r, y + 1.28), light(c, 0.3))
        self.cyl(x + 0.0, y, z + 0.0, 0.4, 0.62, "c98a55", n=12)
        for k in range(3): self.cyl(x + math.cos(k * 2.1 + 0.4) * 0.72, y, z + math.sin(k * 2.1 + 0.4) * 0.72, 0.2, 0.36, col, n=8)
    # -- out
    def save(self, path):
        v = np.array(self.v, "<f4"); n = np.array(self.n, "<f4"); c = np.clip(np.array(self.c) * 255 + 0.5, 0, 255).astype("u1")
        # Corners that are the same are kept once
        key = np.concatenate([np.round(v * 2000).astype("<i4"), np.round(n * 200).astype("<i4"), c.astype("<i4")], 1)
        _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); back = back.reshape(-1)
        v, n, c = v[first], n[first], c[first]; big = len(v) > 65535; i = back.astype("<u4" if big else "<u2")
        parts = [v.tobytes(), n.tobytes(), c.tobytes(), i.tobytes()]; off, views, blob = 0, [], b""
        for k, p in enumerate(parts):
            p += b"\0" * (-len(p) % 4); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(parts[k]), "target": 34963 if k == 3 else 34962}); blob += p
        j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "house"}],
            "materials": [{"name": "paper", "pbrMetallicRoughness": {"roughnessFactor": 1, "metallicFactor": 0}}],
            "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
            "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(v), "type": "VEC3", "min": v.min(0).tolist(), "max": v.max(0).tolist()},
                {"bufferView": 1, "componentType": 5126, "count": len(v), "type": "VEC3"}, {"bufferView": 2, "componentType": 5121, "normalized": True, "count": len(v), "type": "VEC4"},
                {"bufferView": 3, "componentType": 5125 if big else 5123, "count": len(i), "type": "SCALAR"}],
            "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
        t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
        open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)
        return len(i) // 3, v.min(0), v.max(0)

_font = None
def FONT():
    global _font
    if _font is None:
        import os
        _font = bpy.data.fonts.load(os.path.join(os.path.dirname(__file__), "..", "..", "fonts", "Grandstander-Black.ttf"))
    return _font
