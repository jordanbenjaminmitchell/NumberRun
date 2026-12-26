"""Block designs for Blocky Blaster and the family stickers, cut from art the games already have.
Usage: python3 tools/world.py"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math, random
R = Path(__file__).resolve().parents[1]
CREAM = (251, 243, 224)
def pic(p, box):
    im = Image.open(R / p).convert("RGBA"); im = im.crop(im.getchannel("A").getbbox())
    k = min(box[0] / im.width, box[1] / im.height); return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
def mid(base, im, x, y): base.alpha_composite(im, (round(x - im.width / 2), round(y - im.height / 2)))
def die_cut(im, grow=7):
    "A cream edge and a small shadow, like a real sticker."
    a = im.getchannel("A").filter(ImageFilter.MaxFilter(grow * 2 + 1)).filter(ImageFilter.GaussianBlur(1.2))
    out = Image.new("RGBA", im.size); sh = Image.new("RGBA", im.size, (34, 24, 30, 0)); sh.putalpha(ImageChops.offset(a, 2, 4).point(lambda v: v * .3)); out.alpha_composite(sh)
    e = Image.new("RGBA", im.size, CREAM + (0,)); e.putalpha(a); out.alpha_composite(e); out.alpha_composite(im); return out
def star(d, x, y, r, fill, inner=.5):
    d.polygon([(x + math.cos(math.tau * i / 10 - math.pi / 2) * (r if i % 2 == 0 else r * inner), y + math.sin(math.tau * i / 10 - math.pi / 2) * (r if i % 2 == 0 else r * inner)) for i in range(10)], fill=fill)
def heart(d, x, y, r, fill):
    d.polygon([(x + 16 * math.sin(t) ** 3 * r / 17, y - (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) * r / 17) for t in [math.tau * i / 60 for i in range(60)]], fill=fill)
def sets():
    out = R / "blocky/assets/art/sets"; out.mkdir(exist_ok=True); N = 512; ink = CREAM + (190,)
    def flat(name, paint):
        im = Image.new("RGBA", (N, N)); paint(ImageDraw.Draw(im)); im = im.resize((128, 128), Image.LANCZOS)
        im.save(out / f"{name}.png")
    flat("dots", lambda d: [d.ellipse([x - 44, y - 44, x + 44, y + 44], fill=ink) for x, y in [(128, 128), (384, 128), (256, 256), (128, 384), (384, 384)]])
    flat("stripes", lambda d: [d.polygon([(x, 0), (x + 74, 0), (x + 74 - 512, 512), (x - 512, 512)], fill=ink) for x in range(60, 1100, 170)])
    flat("stars", lambda d: star(d, 256, 262, 176, ink))
    flat("hearts", lambda d: heart(d, 256, 250, 165, ink))
    flat("checks", lambda d: [d.rectangle([x * 128, y * 128, x * 128 + 127, y * 128 + 127], fill=CREAM + (120,)) for x in range(4) for y in range(4) if (x + y) % 2])
    for c in range(4):
        m = Image.open(R / f"art/mask_{c + 1}.png").convert("RGBA").getchannel("A"); m = m.crop(m.getbbox()); im = Image.new("RGBA", (128, 128)); k = 96 / m.height; m = m.resize((round(m.width * k), 96), Image.LANCZOS)
        n = Image.new("RGBA", m.size, CREAM + (0,)); n.putalpha(m); mid(im, n, 64, 64); im.save(out / f"numbers_{c}.png")
        for name, files in dict(beasts=["art/buddy_meadow.png", "art/buddy_farm.png", "art/buddy_ocean.png", "art/buddy_snow.png"], trucks=["siren/art/fire_truck.png", "siren/art/bulldozer.png", "siren/art/dump_truck.png", "siren/art/police_car.png"]).items():
            im = Image.new("RGBA", (128, 128)); mid(im, pic(files[c], (98, 98)), 64, 64); die_cut(im, 4).save(out / f"{name}_{c}.png")
def badge(name, color, parts, points=0):
    S = 300; big = S * 3; im = Image.new("RGBA", (big, big)); d = ImageDraw.Draw(im); rnd = random.Random(name); n = points or 30
    p = [(big / 2 + math.cos(math.tau * i / n) * big * (.43 if not points or i % 2 == 0 else .38) * (1 + rnd.uniform(-.008, .008)), big / 2 + math.sin(math.tau * i / n) * big * (.43 if not points or i % 2 == 0 else .38)) for i in range(n)]
    d.polygon(p, fill=tuple(int(color[i:i + 2], 16) for i in (0, 2, 4)) + (255,)); im = im.resize((S, S), Image.LANCZOS)
    g = Image.open(R / "siren/art/grain.png").convert("L").resize((S, S)); g = g.point(lambda v: max(0, min(255, int(128 + (v - 128) * .5)))); rgb = ImageChops.overlay(im.convert("RGB"), Image.merge("RGB", [g] * 3)); a = im.getchannel("A"); im = rgb.convert("RGBA"); im.putalpha(a)
    for q in parts:
        t = pic(q[0], q[1]); l = Image.new("RGBA", (S, S)); mid(l, t, q[2], q[3]); im.alpha_composite(die_cut(l, 3))
    die_cut(im, 8).save(R / f"art/sticker_{name}.png")
def stickers():
    T, B, A = "siren/art/", "blocky/assets/art/", "art/"
    badge("fam_trio", "2f5d8a", [(T + "fire_truck.png", (120, 90), 96, 190), (B + "block_1.png", (74, 90), 214, 196), (A + "buddy_meadow.png", (110, 116), 150, 98)])
    badge("fam_trips", "4e7f4b", [(A + "sticker_trophy.png", (150, 150), 150, 140), (T + "128205.png" if (R / T / "128205.png").exists() else A + "sticker_star.png", (70, 70), 214, 214)], 28)
    badge("fam_math", "c4472d", [(T + "fire_truck.png", (170, 130), 150, 176), ("blocky/assets/art/sets/numbers_0.png", (60, 66), 88, 90), ("blocky/assets/art/sets/numbers_1.png", (60, 66), 150, 78), ("blocky/assets/art/sets/numbers_2.png", (60, 66), 212, 90)])
    badge("fam_mathpro", "7a3e5d", [(A + "medal_gold.png", (130, 150), 150, 128), (T + "police_car.png", (120, 84), 150, 222)], 28)
    badge("fam_read", "2f6f8f", [(T + "fire_truck.png", (170, 130), 150, 178), (A + "w_book.png", (150, 110), 150, 92)])
    badge("fam_words", "8a5a3a", [(A + "w_book.png", (180, 150), 150, 180), (A + "sticker_star.png", (100, 100), 150, 84)], 28)
    badge("fam_shop", "e9b23b", [(A + "hat_crown.png", (120, 100), 150, 92), (B + "block_0.png", (72, 88), 92, 196), (T + "helicopter.png", (118, 92), 200, 194)])
    badge("fam_stars", "4a4e8a", [(A + "sticker_star.png", (150, 150), 150, 138), (A + "sticker_star.png", (72, 72), 84, 214), (A + "sticker_star.png", (72, 72), 218, 214)])
    badge("fam_book", "2a7f7a", [(A + "w_book.png", (170, 150), 150, 168), (A + "sticker_rainbow.png", (110, 96), 150, 84)])
    badge("fam_crew", "e07a2f", [(B + "pilot_0.png", (100, 130), 96, 160), (B + "pilot_1.png", (100, 130), 204, 160), (A + "buddy_space.png", (74, 80), 150, 82)])
    badge("fam_town", "b0476a", [(A + "t_house1.png", (128, 150), 92, 158), (A + "t_fire.png", (140, 140), 206, 160), (A + "sticker_star.png", (70, 70), 150, 72)])
    badge("fam_jobs", "2a7f7a", [(A + "e_pie.png", (110, 100), 92, 108), (A + "e_mail.png", (110, 90), 206, 112), (A + "hat_fire.png", (150, 110), 150, 206)])
if __name__ == "__main__": sets(); stickers()
