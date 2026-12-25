"""Cuts the vehicle photographs out as paper stickers. Usage: python3 tools/vehicles.py folder"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
from paper import Sheet, seed_of
W, H = 540, 400
for f in sorted(Path(sys.argv[1]).glob("*.png")):
    im = Image.open(f).convert("RGBA"); im = im.crop(im.split()[3].point(lambda a: 255 if a > 20 else 0).getbbox()); k = min((W - 40) / im.width, (H - 44) / im.height); im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    o = Image.new("RGBA", (W, H)); o.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2 - 2)); a = np.array(o)[..., 3].astype(np.float32) / 255; r = 11; y, x = np.mgrid[-r:r+1, -r:r+1]
    rim = ndimage.grey_dilation(a, footprint=x * x + y * y <= r * r); rim = ndimage.binary_fill_holes(rim > .5).astype(np.float32); rim = np.clip((ndimage.gaussian_filter(rim, 1.6) - .3) * 2.4, 0, 1)
    s = Sheet(W, H, seed_of(f.stem)); s.put(rim, s.paint("fdf6e6", 0, 0, W, H, .15), 0, 0, (4, 8, 6, .38)); c = s.img(); c.alpha_composite(o); c.save(Path(__file__).resolve().parents[1] / f"siren/art/{f.name}")
