"""Cuts the crew out as avatars. Usage: python3 tools/avatars.py old_lemur.png"""
import sys
from pathlib import Path
from PIL import Image
import numpy as np
root = Path(__file__).resolve().parents[1]; crew = root / "blocky/assets/art"
for n, f in enumerate([crew / "pilot_0.png", crew / "pilot_1.png", crew / "pilot_2.png", crew / "pilot_3.png", crew / "pilot_4.png", crew / "pilot_5.png", None, Path(sys.argv[1])], 1):
    if f is None: continue
    im = Image.open(f).convert("RGBA"); a = np.array(im); h = a.shape[0]
    # The painted shadow goes, because every screen draws its own
    low = np.arange(h)[:, None] > h * .78
    a[..., 3] = np.where(low & (a[..., 3] < 175) & (a[..., :3].max(2) < 90), 0, a[..., 3])
    im = Image.fromarray(a); im = im.crop(im.getchannel("A").point(lambda v: 255 * (v > 60)).getbbox())
    if im.height > 440: im = im.resize((round(im.width * 440 / im.height), 440), Image.LANCZOS)
    im.save(root / f"art/av_{n}.png"); print(n, im.size)
