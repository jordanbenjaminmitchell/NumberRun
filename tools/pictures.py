"""Cuts every small picture in the app: words, animals, people, food, buildings, vehicles and the signs on buttons.
All of them are drawn here by hand, piece by piece. Names go to art/e_<name>.png (256 wide), numbers to siren/art/<number>.png (192 wide).
Usage: python3 tools/pictures.py [name or number ...]"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from PIL import Image
import picbox, pics_animals, pics_people, pics_food, pics_things, pics_town, pics_season, pics_music, pics_wash
ROOT = Path(__file__).resolve().parents[1]
def out(n):
    im = picbox.make(n)
    if isinstance(n, int): im.resize((192, 192), Image.LANCZOS).save(ROOT / f"siren/art/{n}.png")
    else: im.save(ROOT / f"art/e_{n}.png")
    return n
if __name__ == "__main__":
    want = [int(a) if a.isdigit() else a for a in sys.argv[1:]] or list(picbox.PICS)
    with ProcessPoolExecutor(2) as ex: print(len(list(ex.map(out, want))), "pictures")
