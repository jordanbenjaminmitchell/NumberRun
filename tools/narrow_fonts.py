"""Narrow cuts of the two family fonts, for the small print of Pocket Science. The names change, as the font licenses ask.
Usage: python3 tools/narrow_fonts.py"""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
R = Path(__file__).resolve().parents[1]
def cut(src, name, k, family):
    f = TTFont(R / "fonts" / src); gs = f.getGlyphSet(); new = {}
    for g in f.getGlyphOrder():
        p = TTGlyphPen(None); d = DecomposingRecordingPen(gs); gs[g].draw(d); d.replay(TransformPen(p, (k, 0, 0, 1, 0, 0))); new[g] = p.glyph()
    for g in new: f["glyf"][g] = new[g]
    for g, (w, l) in list(f["hmtx"].metrics.items()): f["hmtx"].metrics[g] = (round(w * k), round(l * k))
    for t in ("GPOS", "GSUB", "GDEF", "kern", "gvar", "fvar", "avar", "HVAR", "STAT", "MVAR", "cvar", "fpgm", "prep", "cvt ", "gasp", "Silf", "Glat", "Gloc", "Feat", "Sill", "DSIG", "hdmx", "VDMX", "LTSH", "MATH", "morx"):
        if t in f: del f[t]
    for n in f["name"].names:
        if n.nameID in (1, 3, 4, 6, 16): n.string = family.replace(" ", "") if n.nameID == 6 else family
    f.save(R / "pocket/fonts" / name); print(name, k)
cut("Andika-Bold.ttf", "read.ttf", .88, "Fam Read Narrow"); cut("Andika-Bold.ttf", "read_card.ttf", .78, "Fam Read Card")
cut("Grandstander-Black.ttf", "round.ttf", .86, "Fam Round Narrow"); cut("Grandstander-Black.ttf", "round_card.ttf", .76, "Fam Round Card")
