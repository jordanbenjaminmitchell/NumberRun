"""Draw the paintable digits, the clock face and the app icon. Needs Pillow."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import json
root = Path(__file__).resolve().parents[1]
S = 512
boxes = {}

def save(name, draw_shape):
    mask = Image.new("L", (S * 2, S * 2), 0)
    draw_shape(ImageDraw.Draw(mask), 0)
    big = Image.new("L", (S * 2, S * 2), 0)
    draw_shape(ImageDraw.Draw(big), 20)
    mask = mask.resize((S, S), Image.LANCZOS)
    big = big.resize((S, S), Image.LANCZOS)
    white = Image.new("RGBA", (S, S), (255, 255, 255, 255))
    white.putalpha(mask)
    white.save(root / f"art/mask_{name}.png")
    # Dark border only: outside shape minus inside shape
    ring = Image.composite(Image.new("L", (S, S), 0), big, mask)
    edge = Image.new("RGBA", (S, S), (35, 32, 74, 255))
    edge.putalpha(ring)
    edge.save(root / f"art/edge_{name}.png")
    boxes[name] = list(big.point(lambda v: 255 if v > 8 else 0).getbbox())

font = ImageFont.truetype(str(root / "fonts/Fredoka-SemiBold.ttf"), 1160)
for d in "0123456789":
    save(d, lambda dr, extra, d=d: dr.text((S, S), d, fill=255, font=font, anchor="mm", stroke_width=2 + extra))
save("clock", lambda dr, e: dr.ellipse((70 - e, 70 - e, S * 2 - 70 + e, S * 2 - 70 + e), fill=255))
(root / "art/boxes.json").write_text(json.dumps(boxes))

def icon(size, pad, bg=True):
    im = Image.new("RGBA", (1024, 1024), (255, 201, 60, 255) if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(str(root / "fonts/Fredoka-Bold.ttf"), 1024 - pad * 2)
    for x, t, c in ((400, "1", (255, 92, 92)), (650, "2", (46, 134, 255))):
        d.text((x, 520), t, font=f, anchor="mm", fill=c, stroke_width=26, stroke_fill=(35, 32, 74))
    for x in (445, 565):
        d.ellipse((x - 58, 330, x + 58, 446), fill="white", outline=(35, 32, 74), width=12)
        d.ellipse((x - 10, 366, x + 40, 416), fill=(35, 32, 74))
    return im.resize((size, size), Image.LANCZOS)
icon(512, 130).save(root / "art/icon.png")
icon(432, 210, False).save(root / "art/icon_fg.png")
Image.new("RGBA", (432, 432), (255, 201, 60, 255)).save(root / "art/icon_bg.png")
