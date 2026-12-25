"""Makes siren/art/grain.png, the paper texture on everything in Siren City. Usage: python3 tools/grain.py"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
N = 512; r = np.random.default_rng(7)
def blur(a, x, y):
    f = np.fft.fft2(a); u = np.fft.fftfreq(N)[None, :]; v = np.fft.fftfreq(N)[:, None]
    a = np.fft.ifft2(f * np.exp(-2 * np.pi ** 2 * ((u * x) ** 2 + (v * y) ** 2))).real; return (a - a.mean()) / a.std()
# long brushed fibers, short specks and a soft cloud. Everything wraps around at the edges.
g = blur(r.normal(size=(N, N)), 26, 1.1) * .5 + blur(r.normal(size=(N, N)), 1.2, 1.2) * .35 + blur(r.normal(size=(N, N)), 40, 34) * .3
g = np.clip(.62 + g / g.std() * .12, 0, 1)
Image.fromarray((g * 255).astype("uint8")).save(Path(__file__).resolve().parents[1] / "siren/art/grain.png")
