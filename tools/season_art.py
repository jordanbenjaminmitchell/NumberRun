"""The hills of Our Town in spring and fall, cut from the same paper as the meadow, and the snow on its roofs.
Usage: python3 tools/season_art.py -> art/spring_*.png, art/fall_*.png, art/cap_*.png"""
from pathlib import Path
import cv2, numpy as np
A = Path(__file__).resolve().parents[1] / "art"
def load(n): return cv2.imread(str(A / f"{n}.png"), cv2.IMREAD_UNCHANGED)
def save(n, im): cv2.imwrite(str(A / f"{n}.png"), im, [cv2.IMWRITE_PNG_COMPRESSION, 9])
def dye(im, rules):
    """Each rule: hue from, hue to (0-360), new hue, times color, times light, and optionally only darker or lighter paper."""
    hsv = cv2.cvtColor(im[..., :3].astype("f4") / 255, cv2.COLOR_BGR2HSV); out = hsv.copy(); H, S, V = (hsv[..., i] for i in range(3))
    for a, b, h, s, v, *more in rules:
        m = (H >= a) & (H < b) & (S > .16)
        if more: m &= (V >= more[0]) & (V < more[1])
        out[m, 0] = h + (H[m] - (a + b) / 2) * .15; out[m, 1] = np.clip(S[m] * s, 0, 1); out[m, 2] = np.clip(V[m] * v, 0, 1)
    out[..., 0] %= 360; r = im.copy(); r[..., :3] = np.clip(cv2.cvtColor(out, cv2.COLOR_HSV2BGR) * 255, 0, 255); return r
# Spring: the trees bloom, and the fields are fresh and green
def trees(rules, low):
    """The trees stand above row 378, and the hill in front of them starts below it."""
    im = load("meadow_mid"); up, down = dye(im, rules), dye(im, low); up[378:] = down[378:]; return up
FIELD = (38, 58, 88, .7, .84); save("spring_mid", trees([FIELD, (65, 110, 345, .55, 1.45), (110, 190, 335, .5, 2.0)], [FIELD, (65, 190, 108, .8, 1.2)]))
save("spring_near", dye(load("meadow_near"), [(100, 175, 104, .82, 1.25)]))
# Fall: every green leaf turns
save("fall_far", dye(load("meadow_far"), [(60, 180, 38, 1.25, .97)]))
FIELD = (38, 58, 41, .82, .93); save("fall_mid", trees([(65, 110, 27, 1.55, 1.42), (110, 190, 10, 1.75, 1.75), FIELD], [FIELD, (65, 190, 46, 1.1, 1.3)]))
save("fall_near", dye(load("meadow_near"), [(100, 180, 33, .95, 1.28)]))
sky = load("meadow_sky"); save("fall_sky", dye(sky, [(140, 200, 196, .62, 1.06)]))
# Snow lies on whatever can be seen from straight above
rng = np.random.default_rng(4)
for n in "house0 house1 house2 house3 ice bakery fire school post library shop clock".split():
    im = load(f"t_{n}"); a = im[..., 3] > 128; h, w = a.shape; top = np.where(a.any(0), a.argmax(0), h)
    wave = 15 + 5 * np.sin(np.arange(w) / 17 + rng.uniform(0, 6)) + 4 * np.sin(np.arange(w) / 7.3)
    # A ledge far below the roof stays dry
    level = np.where(top < h * .72, 1.0, 0.0); deep = cv2.GaussianBlur((wave * level).astype("f4")[None], (0, 0), 2)[0]
    y = np.arange(h)[:, None]; m = ((y >= top - 5) & (y < top + deep) & (top < h * .72)).astype("f4"); m = cv2.GaussianBlur(cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 5))), (0, 0), .8)
    low = np.clip((y - top - deep * .45) / 9, 0, 1); grain = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype("f4"), (0, 0), sigmaX=6, sigmaY=.8) * 9
    out = np.zeros((h, w, 4), "f4")
    for i, (hi, lo) in enumerate(((240, 222), (247, 214), (250, 200))): out[..., i] = hi + (lo - hi) * low * .8 + grain
    out[..., 3] = m * 255; save(f"cap_{n}", np.clip(out, 0, 255).astype("u1"))
