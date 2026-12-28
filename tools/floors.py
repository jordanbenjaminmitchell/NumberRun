"""The floors of the small boards for Kids Adventure. The shapes are in blocky/scripts/core/BoardGeo.gd. Writes blocky/assets/art/baked/grid_20.png and up."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
root = Path(__file__).resolve().parents[1] / "blocky/assets/art/baked"
S = 512
SHAPES = {20: (8, lambda x, y: True), 21: (9, lambda x, y: y >= 4 or abs(x - 4) <= y + 1), 22: (9, lambda x, y: (y > 0 or x not in (0, 4, 8)) and abs(x - 4) <= max(0, 9 - y) and (y < 8 or abs(x - 4) <= 1)), 23: (9, lambda x, y: 2 <= x <= 6 or 2 <= y <= 6), 24: (9, lambda x, y: True)}
ref = np.asarray(Image.open(root / "grid_2.png").convert("RGB")).astype(float)
light, dark = np.median(ref[400:500, 200:300].reshape(-1, 3), 0), np.median(ref[60:200, 10:90].reshape(-1, 3), 0)
for k, (n, inside) in SHAPES.items():
    r = np.random.default_rng(k); c = S / n
    wave = (np.sin(np.arange(S) * 2 * np.pi / 10.5) * 3.2)[None, :, None]; noise = np.asarray(Image.fromarray((r.random((S, S)) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.8))).astype(float)[..., None] / 255 - 0.5
    m = Image.new("L", (S, S), 0); d = ImageDraw.Draw(m)
    for y in range(n):
        for x in range(n):
            if inside(x, y): d.rectangle([x * c, y * c, (x + 1) * c, (y + 1) * c], fill=255)
    a = np.asarray(m).astype(float)[..., None] / 255
    im = Image.fromarray(np.clip(dark + (light - dark) * a + wave + noise * 34, 0, 255).astype("uint8")); d = ImageDraw.Draw(im, "RGBA")
    # Lines drawn by hand, around every square
    for y in range(n):
        for x in range(n):
            if not inside(x, y): continue
            for p, q in [((x, y), (x + 1, y)), ((x, y), (x, y + 1)), ((x + 1, y), (x + 1, y + 1)), ((x, y + 1), (x + 1, y + 1))]:
                j = lambda v, o: min(S - 2, max(1, v * c + o)); h = hash((min(p, q), k)) % 5 - 2; s = 1 if p[1] == q[1] else 0
                mid = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
                d.line([(j(p[0], 0), j(p[1], 0)), (j(mid[0], 0 if s else h * 0.5), j(mid[1], h * 0.5 if s else 0)), (j(q[0], 0), j(q[1], 0))], fill=(70, 48, 28, 150), width=2)
    im.save(root / ("grid_%d.png" % k)); print(k, sum(inside(x, y) for x in range(n) for y in range(n)))
    print("\n".join("".join("#" if inside(x, y) else "." for x in range(n)) for y in range(n)))
