"""Pictures for the K-2 activities: Twemoji recut as layered paper, the same way as Siren City's, into art/e_<name>.png.
Usage: python3 tools/k2icons.py [name ...]"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import icons
SRC = Path(__file__).with_name("twemoji"); OUT = Path(__file__).resolve().parents[1] / "art"
NAMES = dict(pig="1f416", cow="1f404", sheep="1f411", rooster="1f413", hen="1f414", chick="1f424", turtle="1f422", rabbit="1f407", duck="1f986", dog="1f415", cat="1f408", mouse="1f401", horse="1f40e", lion="1f981", tiger="1f405", monkey="1f412", giraffe="1f992", zebra="1f993",
  squirrel="1f43f", hedgehog="1f994", frog="1f438", fish="1f41f", bluefish="1f420", whale="1f433", crab="1f980", ladybug="1f41e", butterfly="1f98b", bee="1f41d", snail="1f40c", ant="1f41c", worm="1fab1", panda="1f43c", koala="1f428", elephant="1f418", goat="1f410", dino="1f995", trex="1f996",
  apple="1f34e", orange="1f34a", banana="1f34c", carrot="1f955", strawberry="1f353", cookie="1f36a", cupcake="1f9c1", donut="1f369", icecream="1f366", pizza="1f355", candy="1f36c", lolly="1f36d", bread="1f35e", corn="1f33d", grapes="1f347", juice="1f9c3", pancake="1f95e",
  balloon="1f388", book="1f4d5", soccer="26bd", basketball="1f3c0", baseball="26be", car="1f697", bus="1f68c", truck="1f69a", firetruck="1f692", train="1f682", plane="2708", rocket="1f680", sailboat="26f5", kite="1fa81", teddy="1f9f8", robot="1f916", puzzle="1f9e9", dice="1f3b2", drum="1f941", yoyo="1fa80",
  shell="1f41a", egg="1f95a", nest="1fab9", sunflower="1f33b", tulip="1f337", daisy="1f33c", rose="1f339", mushroom="1f344", maple="1f341", pumpkin="1f383", snowman="26c4", sock="1f9e6", cap="1f9e2", crayon="1f58d", pencil="270f", coin="1fa99", gem="1f48e", star="2b50", acorn="1f330", chair="1fa91", couch="1f6cb",
  tree="1f333", pine="1f332", house="1f3e0", barnhouse="1f3da", basket="1f9fa", bed="1f6cf", bucket="1faa3", gift="1f381", mirrorball="1faa9", ghost="1f47b", key="1f511", bell="1f514", boot="1f97e", scissors="2702", rock="1faa8", cactus="1f335", hatching="1f423", brick="1f9f1", note="1f3b5")
def one(n):
    try: icons.OUT = OUT; icons.icon(SRC / f"{NAMES[n]}.svg"); (OUT / f"{NAMES[n]}.png").rename(OUT / f"e_{n}.png"); return ""
    except Exception as e: return f"{n}: {e}"
if __name__ == "__main__":
    with ProcessPoolExecutor(2) as ex: print([r for r in ex.map(one, sys.argv[1:] or NAMES) if r], len(NAMES))
