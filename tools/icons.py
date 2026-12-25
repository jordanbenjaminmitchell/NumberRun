"""Recuts the Twemoji pictures in siren/tools/twemoji as layered paper, into siren/art. Usage: python3 tools/icons.py [code ...]
Needs rsvg-convert, OpenCV and everything paper.py needs."""
import copy, io, math, subprocess, sys
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import cv2
import numpy as np
from PIL import Image
from scipy import ndimage
from paper import Sheet, seed_of
ROOT = Path(__file__).resolve().parents[1]; SRC = ROOT / "siren/tools/twemoji"; OUT = ROOT / "siren/art"
NS = "http://www.w3.org/2000/svg"; ET.register_namespace("", NS)
SHEETS = "2a2622 3d4350 59606e 8d867b b9b0a0 d8cfbd fbf3e0 c4472d a63a2a b0476a e4848e d9692a e07a2f e9b23b f6d68a 4e7f4b 3f6b4c 6f9a55 8fbf7a 2a7f7a 57879a 2f5d8a 2f6f8f 8fc0c4 b4d6cc 7a3e5d 4a4e8a 8d78a8 8a5a3a 6b4430 a8703f d3b083".split()
def lab(c):
    c = np.asarray(c, float) / 255; c = np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)
    l = np.cbrt(np.array([[.4122, .5363, .0515], [.2119, .6807, .1074], [.0883, .2817, .6300]]) @ c); return np.array([[.2105, .7936, -.0041], [1.9780, -2.4286, .4506], [.0259, .7828, -.8087]]) @ l
BOX = [(np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float), ) for h in SHEETS]; BOX = [(c[0], lab(c[0])) for c in BOX]
def tone(c, k=.62):
    me = lab(c); best = min(BOX, key=lambda q: ((me - q[1]) ** 2 * [1, 1.6, 1.6]).sum())[0]; return np.asarray(c, float) * (1 - k) + best * k
S = 4; N = 192    # work at four times the size
def render(root):
    return np.array(Image.open(io.BytesIO(subprocess.run(["rsvg-convert", "-w", str(N * S), "-h", str(N * S)], input=ET.tostring(root), capture_output=True, check=True).stdout)).convert("RGBA"))
def layers(path):
    root = ET.parse(path).getroot(); leaves = [e for e in root.iter() if e.tag.split("}")[1] in ("path", "circle", "ellipse", "rect", "polygon")]
    for i in range(len(leaves)):
        r = copy.deepcopy(root); mine = [e for e in r.iter() if e.tag.split("}")[1] in ("path", "circle", "ellipse", "rect", "polygon")]; keep = mine[i]
        for p in r.iter():
            for c in list(p):
                if c in mine and c is not keep: p.remove(c)
        yield render(r)
def snipped(alpha):
    """The same shape, cut with straight snips of the scissors."""
    m = (alpha > 110).astype(np.uint8); cs, h = cv2.findContours(m, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); out = np.zeros_like(alpha)
    for j, c in enumerate(cs):
        if cv2.contourArea(c) < 40: continue
        q = cv2.approxPolyDP(c, 1.1 * S if cv2.contourArea(c) > 9000 else .6 * S, True)
        cv2.fillPoly(out, [q], 255 if h[0][j][3] < 0 else 0, cv2.LINE_AA)
    return out
def shrink(a, k=.86):
    n = int(N * k); o = np.zeros((N, N), np.float32); d = (N - n) // 2; o[d-2:d-2+n, d:d+n] = cv2.resize(a.astype(np.float32) / 255, (n, n), interpolation=cv2.INTER_AREA); return o
def icon(path):
    s = Sheet(N, N, seed_of(path.stem)); parts = []
    for px in layers(path):
        a = px[..., 3]
        if a.max() < 40: continue
        solid = px[a > a.max() * .9][:, :3]; k = a.max() / 255
        m = shrink(snipped((a / k).clip(0, 255).astype(np.uint8)))
        if m.max() > .2: parts.append((m, tone(np.median(solid, 0)), k))
    whole = np.max([p[0] for p in parts], 0); r = 6; yy, xx = np.mgrid[-r:r+1, -r:r+1]
    rim = ndimage.gaussian_filter(ndimage.grey_dilation(whole, footprint=xx**2 + yy**2 <= r * r), .9); rim = np.clip((rim - .3) * 2.2, 0, 1)
    s.put(rim, s.paint("fdf6e6", 0, 0, N, N, .15), 0, 0, (2, 4, 3, .38))
    for i, (m, c, k) in enumerate(parts):
        col = s.paint(tuple(c), 0, 0, N, N, .5); e = m - np.roll(np.roll(m, 1, 0), 1, 1); col = np.clip(col * (1 + np.clip(e, 0, 1)[..., None] * .16), 0, 255)
        s.put(m, col, 0, 0, (1, 2, 1.6, .24) if i and m.sum() > 90 else None, k)
    s.img().save(OUT / f"{path.stem}.png")
if __name__ == "__main__":
    todo = [SRC / f"{n}.svg" for n in sys.argv[1:]] or sorted(SRC.glob("[0-9]*.svg"))
    with ThreadPoolExecutor(3) as ex: list(ex.map(icon, todo))
    print(len(todo), "icons")
