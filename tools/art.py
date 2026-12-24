"""Draw the paintable digits and the clock face. Needs Pillow. Run worlds.py after this."""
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
