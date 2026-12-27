"""What the driver sees: one cab for every vehicle, cut from paper.
Each cab has a dash (1600 by 380, its foot at the foot of the screen), a frame around the glass, and sometimes a part of the
vehicle seen through the glass, in white so that the game can give it the color of the vehicle. Everything that moves is
written down in siren/data/cabs.json: wheels, sticks, needles, screens and lamps."""
import json, math, pathlib, sys, zlib
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
from paper import Sheet, box
from picbox import Bench, INK, CREAM, RED, BLUE, ORANGE, YELLOW, GREEN, PLUM, TEAL, PINK, SKY, BROWN, DARK, TAN, GREY, PALE, SLATE, STEEL
ROOT = pathlib.Path(__file__).parents[1]; OUT = ROOT / "siren/art/cabs"; W, H, FH = 1600, 380, 800
COAL, LEAD, SMOKE, SHINE = "33363f", "4a4f5b", "6b717d", "c3cbd0"
class Cab(Bench):
    def __init__(p, name, w=W, h=H): p.s = Sheet(w, h, zlib.crc32(name.encode()) % 9999); p.T = lambda q: q; p.k = 1.0; p.has = dict(dials=[], sticks=[], screens=[], lamps=[], wheel=[], charm=[])
    def dash(p, c, lip, top=200, sag=26, low=None):
        """The dash itself, a little higher in the middle, with a soft edge on top."""
        up = [(x, top + sag * ((x - 800) / 800) ** 2) for x in range(-20, 1621, 164)]
        p.f(up + [(1620, 400), (-20, 400)], c, size=60, brush=.8); p.f(up + [(x, y + 26) for x, y in up[::-1]], lip, 0, size=60)
        if low: p.f([(x, y + 104) for x, y in up] + [(1620, 400), (-20, 400)], low, 1, size=60)
    def dial(p, x, y, r, c=CREAM, rim=INK, red=True):
        p.o(x, y, r + 7, r + 7, rim); p.o(x, y, r, r, c, 0)
        for i in range(9):
            a = math.radians(-220 + i * 32.5); p.l([(x + math.cos(a) * r * .74, y + math.sin(a) * r * .74), (x + math.cos(a) * r * .92, y + math.sin(a) * r * .92)], 5 if i % 2 == 0 else 3, RED if red and i > 6 else INK, sh=0, bend=False)
        p.has["dials"].append([x, y, r])
    def screen(p, x, y, w, h, kind, rim=INK): p.b(x - 12, y - 12, w + 24, h + 24, rim, r=9); p.b(x, y, w, h, "1f3a44", sh=0); p.has["screens"].append([x, y, w, h, kind])
    def lamp(p, x, y, r, c): p.o(x, y, r + 4, r + 4, INK); p.o(x, y, r, r, c, 0); p.has["lamps"].append([x, y, r, c])
    def switches(p, x, y, cols, w=44, back=COAL):
        p.b(x, y, len(cols) * (w + 8) + 14, 70, back, r=6)
        for i, c in enumerate(cols): p.b(x + 11 + i * (w + 8), y + 11, w, 48, c, r=5); p.b(x + 15 + i * (w + 8), y + (16 if i % 2 else 34), w - 8, 17, "ffffff", 0, sh=0, alpha=.42)
    def radio(p, x, y, c=COAL):
        p.b(x, y, 176, 72, c, r=6); p.b(x + 12, y + 12, 92, 27, "e9a23b", sh=0); [p.kr([(x + 20 + i * 19, y + 19), (x + 20 + i * 19, y + 32)], 5, "6b3f12") for i in range(4)]
        [p.b(x + 13 + i * 24, y + 47, 18, 14, PALE, r=3, sh=0) for i in range(4)]; p.o(x + 138, y + 36, 21, 21, SMOKE); p.l([(x + 138, y + 36), (x + 146, y + 21)], 5, CREAM, sh=0)
        # The microphone hangs next to it on a curly cord
        cord = [(x + 176 + 12 * math.sin(i * 1.3) + i * 2.2, y + 60 + i * 5.4 - (i * i) * .23) for i in range(15)]; p.kr(cord, 6, INK); p.b(x + 194, y - 6, 42, 60, INK, r=11); [p.kr([(x + 203, y + 7 + i * 9), (x + 227, y + 7 + i * 9)], 3, SMOKE) for i in range(3)]
    def vent(p, x, y, w=120, c=COAL): p.b(x, y, w, 46, c, r=7); [p.b(x + 8, y + 8 + i * 12, w - 16, 5, SMOKE, sh=0) for i in range(3)]
    def glove(p, x, y, w, h, c): p.b(x, y, w, h, c, r=10); p.b(x + w / 2 - 22, y + 14, 44, 13, INK, r=5)
    def cup(p, x, y, c=CREAM): p.f([(x - 27, y - 78), (x + 27, y - 78), (x + 20, y), (x - 20, y)], c); p.f([(x - 25, y - 54), (x + 25, y - 54), (x + 22, y - 22), (x - 22, y - 22)], BROWN, 0); p.b(x - 31, y - 90, 62, 15, INK, r=5)
    def papers(p, x, y, turn=-6):
        with p.at(x, y, turn): p.b(-58, -76, 116, 146, BROWN, r=5); p.b(-49, -62, 98, 124, CREAM, sh=0); p.b(-20, -84, 40, 20, STEEL, r=4); [p.kr([(-38, -38 + i * 21), (36 - (i % 2) * 18, -38 + i * 21)], 5, SMOKE) for i in range(5)]
    def stick(p, kind, x, y, k=1.0, boot=True):
        if boot: p.o(x, y, 46 * k, 20 * k, INK); p.o(x, y - 4, 36 * k, 14 * k, LEAD, 0)
        p.has["sticks"].append([kind, x, y, k])
    def wheel_at(p, kind, x, y, d): p.has["wheel"] = [kind, x, y, d]
    def binnacle(p, x, y, w, c=COAL): p.cv([(x - w / 2, y + 100), (x - w / 2 + 6, y - 20), (x - w / 4, y - 56), (x, y - 62), (x + w / 4, y - 56), (x + w / 2 - 6, y - 20), (x + w / 2, y + 100)], c)
    def hat(p, x, y, c, crest=None):
        p.cv([(x - 82, y), (x - 66, y - 62), (x, y - 92), (x + 66, y - 62), (x + 82, y)], c); p.l([(x, y - 90), (x, y - 14)], 13, c); p.cv([(x - 112, y + 4), (x, y - 20), (x + 112, y + 4), (x, y + 17)], c, 1)
        if crest: p.f([(x - 25, y - 62), (x, y - 74), (x + 25, y - 62), (x + 19, y - 26), (x, y - 14), (x - 19, y - 26)], crest)
    def specs(p, x, y):
        for q in (-1, 1): p.b(x + q * 34 - 25, y - 66, 50, 70, INK, r=11); p.b(x + q * 34 - 29, y - 14, 58, 21, LEAD, r=7); p.o(x + q * 34, y - 62, 22, 9, SKY, 0)
        p.b(x - 12, y - 52, 24, 26, LEAD)

CABS = {}
def cab(name, frame, **kw):
    def deco(f): CABS[name] = (f, frame, kw); return f
    return deco
def police_wheelspot(p, x=440): p.binnacle(x, 218, 350); p.dial(x - 96, 236, 46); p.dial(x + 4, 214, 54); p.dial(x + 104, 236, 46, red=False)

@cab("police_car", "patrol", hood="patrol")
def police_car(p):
    p.dash(COAL, LEAD, low="3b3f4a"); p.vent(110, 246); police_wheelspot(p); p.wheel_at("badge", 440, 386, 330)
    p.b(652, 172, 96, 50, INK, r=6); p.b(662, 182, 76, 28, "5c1f1c", sh=0); [p.kr([(676 + i * 22, 188), (676 + i * 22, 204)], 7, "ff6a4d") for i in range(3)]
    p.l([(856, 300), (856, 196)], 26, SMOKE); p.screen(750, 40, 214, 128, "map"); p.f([(738, 186), (976, 186), (1000, 226), (714, 226)], LEAD); [p.b(746 + j * 9 + i * 22 - j * 5, 192 + j * 11, 17, 7, SHINE, sh=0) for j in range(3) for i in range(10)]
    p.switches(730, 252, [RED, BLUE, RED, BLUE, YELLOW]); p.radio(1052, 246); p.cup(1322, 344); p.glove(1366, 262, 210, 86, LEAD); p.vent(1360, 218, 150)
@cab("fire_truck", "wide")
def fire_truck(p):
    p.dash(COAL, LEAD, top=214, sag=12, low=RED); p.binnacle(430, 240, 420); p.dial(300, 262, 42); p.dial(398, 234, 50); p.dial(504, 240, 50); p.dial(588, 276, 34); p.wheel_at("big", 430, 420, 400)
    p.b(700, 230, 330, 128, SHINE, r=8); p.dial(766, 292, 46, c="f6d68a"); p.dial(880, 292, 46, c="f6d68a"); p.lamp(966, 262, 15, RED); p.lamp(966, 316, 15, GREEN); [p.o(x, y, 5, 5, SMOKE, 0) for x in (712, 1018) for y in (242, 346)]
    p.switches(1052, 238, [RED, YELLOW, BLUE, RED, YELLOW]); p.radio(1054, 316); p.hat(1450, 226, RED, YELLOW)
@cab("ambulance", "van", hood="snub")
def ambulance(p):
    p.dash(PALE, CREAM, low="d8cfbd"); p.vent(120, 250, c=SMOKE); p.binnacle(440, 220, 330, SMOKE); p.dial(352, 238, 44); p.dial(446, 216, 52); p.dial(540, 238, 44, red=False); p.wheel_at("plain", 440, 386, 330)
    p.screen(706, 104, 216, 122, "heart", rim=SLATE); p.switches(694, 262, [RED, RED, YELLOW, SKY, GREEN], back=SMOKE); p.radio(1000, 256)
    p.f([(1284, 210), (1284, 110), (1520, 110), (1520, 210)], RED); p.l([(1350, 112), (1366, 78), (1438, 78), (1454, 112)], 13, "8d3350"); p.b(1284, 146, 236, 11, CREAM, sh=0)
    p.cv([(1402, 200), (1372, 172), (1374, 150), (1390, 146), (1402, 158), (1414, 146), (1430, 150), (1432, 172)], CREAM); p.b(1010, 150, 118, 66, SKY, r=5); p.o(1069, 152, 32, 9, "2f6f8f", 0); p.cv([(1050, 152), (1042, 108), (1056, 104), (1062, 130), (1066, 96), (1078, 96), (1078, 130), (1088, 106), (1098, 112), (1088, 152)], "b4d6e4"); p.glove(1310, 268, 220, 84, PALE)
@cab("mail_truck", "boxy")
def mail_truck(p):
    p.dash(PALE, CREAM, top=206, sag=6, low=BLUE); p.b(-10, 296, 1620, 9, RED, sh=0); p.binnacle(1160, 226, 250, SMOKE); p.dial(1160, 228, 56); p.wheel_at("plain", 1160, 392, 330)
    # The driver sits on the right, next to the mailboxes, and the mail is in trays on the left
    for i, (x, c) in enumerate(((60, "e6dfcf"), (400, "e6dfcf"))):
        for j in range(9):
            q = x + 24 + j * 30; t = 92 + (j * 37 % 26); p.f([(q, t), (q + 62, t - 7), (q + 66, 250), (q + 4, 250)], [CREAM, "f6e3b8", SKY, CREAM, PINK][j % 5]); p.b(q + 42, t + 6, 13, 16, [RED, GREEN, BLUE][j % 3], sh=0)
        p.f([(x, 172), (x + 316, 172), (x + 300, 318), (x + 16, 318)], c); p.b(x + 112, 206, 92, 26, SMOKE, r=10)
    p.b(742, 118, 142, 116, TAN); p.b(804, 118, 18, 116, "e9d9a8", sh=0); p.b(768, 78, 92, 42, "b98a52"); p.b(808, 78, 11, 42, "e9d9a8", sh=0)
    p.l([(960, 214), (960, 156)], 10, SMOKE); p.o(960, 122, 48, 48, SMOKE); p.o(960, 122, 41, 41, CREAM, 0); [p.cv([(960, 122), (960 + 36 * math.cos(a), 122 + 36 * math.sin(a)), (960 + 36 * math.cos(a + .8), 122 + 36 * math.sin(a + .8))], SLATE, 0) for a in (0, 2.1, 4.2)]; p.o(960, 122, 9, 9, RED, 0)
    p.lamp(1380, 268, 15, YELLOW); p.lamp(1430, 268, 15, GREEN); p.vent(1470, 244, 110, SMOKE)
@cab("tow_truck", "car", hood="truck")
def tow_truck(p):
    p.dash("355650", "456b63", low="2c4742"); p.vent(100, 250); police_wheelspot(p); p.wheel_at("big", 440, 402, 370)
    p.switches(850, 246, [YELLOW, YELLOW, ORANGE, RED]); p.radio(1094, 246); p.b(646, 312, 184, 70, "2f3a38", r=8); p.stick("lever_red", 694, 350, .66); p.stick("lever_black", 782, 350, .66)
    [p.l([(1236 + i * 30, 204 - (i % 2) * 7), (1258 + i * 30, 204 - (i % 2) * 7)], 17, STEEL if i % 2 else SMOKE) for i in range(7)]; p.l([(1452, 200), (1482, 176), (1520, 182), (1522, 212), (1490, 216)], 17, STEEL); p.cup(1364, 350, YELLOW); p.glove(1412, 266, 170, 82, "2c4742")
@cab("excavator", "tall", hood="digger")
def excavator(p):
    for x, q in ((330, 1), (1270, -1)): p.b(x - 170, 254, 340, 150, COAL, r=20); p.b(x - 158, 242, 316, 36, LEAD, r=12); p.stick("joystick", x + q * 40, 258, 1.0); p.lamp(x - q * 96, 300, 13, YELLOW); p.lamp(x - q * 52, 300, 13, GREEN); p.b(x - 40, 318, 140, 32, INK, r=6)
    p.b(610, 338, 380, 60, SMOKE, r=8)
    for x in (712, 888): p.l([(x, 372), (x, 256)], 17, SHINE); p.b(x - 30, 232, 60, 42, YELLOW, r=9); p.b(x - 46, 342, 92, 34, INK, r=6)
    p.l([(1480, 270), (1480, 170)], 21, SMOKE); p.screen(1392, 76, 172, 116, "bars")
@cab("bulldozer", "tall", hood="dozer")
def bulldozer(p):
    p.dash("4b4a42", "66645a", top=236, sag=10); p.b(560, 170, 480, 180, COAL, r=16); [p.dial(626 + i * 116, 250, 44, c=[CREAM, "f6d68a", CREAM, "f6d68a"][i]) for i in range(4)]; [p.lamp(672 + i * 84, 326, 11, [RED, YELLOW, GREEN, YELLOW][i]) for i in range(4)]
    p.b(160, 268, 300, 130, COAL, r=20); p.stick("joystick", 330, 276, 1.0); p.b(1130, 268, 330, 130, COAL, r=20); p.stick("lever_black", 1218, 280, .95); p.stick("lever_red", 1350, 280, .95); p.hat(1500, 246, YELLOW)
@cab("dump_truck", "truck", hood="truck")
def dump_truck(p):
    p.dash("5a5148", "746a5e", low="463f38"); police_wheelspot(p, 420); p.wheel_at("big", 420, 410, 390); p.dial(730, 280, 38, c="f6d68a"); p.dial(828, 280, 38, c="f6d68a")
    p.radio(1000, 246); p.b(876, 326, 110, 66, INK, r=16); p.stick("gear", 930, 350, .8); p.b(1256, 256, 160, 126, YELLOW, r=10); p.f([(1306, 268), (1338, 306), (1318, 306), (1318, 336), (1294, 336), (1294, 306), (1274, 306)], INK, 0); p.stick("lever_red", 1380, 344, .8); p.hat(1484, 220, ORANGE); p.vent(100, 252)
@cab("crane", "tall", hood="hook")
def crane(p):
    p.dash("4d5560", "6b7480", top=250, sag=8); p.screen(690, 128, 220, 130, "bars"); p.dial(626, 322, 40); p.dial(974, 322, 40, c="f6d68a")
    for i, x in enumerate((180, 316, 452, 1148, 1284, 1420)): p.stick(["lever_red", "lever_yellow", "lever_black"][i % 3], x, 316, .95)
    p.lamp(740, 318, 15, GREEN); p.lamp(800, 318, 15, YELLOW); p.lamp(860, 318, 15, RED)
def heli(p, c, lip, extra):
    """A flight panel in the middle, windows down to the floor on both sides, and the stick between the knees."""
    p.f([(430, 400), (470, 196), (520, 164), (1080, 164), (1130, 196), (1170, 400)], c, size=60); p.f([(470, 196), (520, 164), (1080, 164), (1130, 196), (1124, 212), (476, 212)], lip, 0, size=60)
    p.dial(552, 262, 42); p.dial(652, 262, 42, red=False); p.dial(552, 350, 34, c="f6d68a"); p.dial(642, 350, 34, c="f6d68a"); p.screen(724, 222, 128, 96, "horizon"); extra(p)
    p.b(330, 330, 60, 70, INK, r=10); p.b(1210, 330, 60, 70, INK, r=10); p.stick("cyclic", 1330, 372, 1.15); p.stick("collective", 210, 372, 1.0); [p.lamp(730 + i * 38, 344, 11, [RED, YELLOW, GREEN, SKY][i]) for i in range(4)]
@cab("fire_helicopter", "bubble")
def fire_helicopter(p):
    def x(p): p.b(890, 222, 214, 150, RED, r=10); p.o(960, 296, 46, 46, INK); p.o(960, 292, 38, 38, SKY); p.cv([(960, 262), (982, 296), (960, 316), (938, 296)], BLUE, 0); p.b(1040, 238, 44, 118, INK, r=8); p.b(1048, 246, 28, 102, CREAM, sh=0); p.b(1048, 290, 28, 58, "57a0c4", sh=0)
    heli(p, COAL, LEAD, x)
@cab("police_helicopter", "bubble")
def police_helicopter(p):
    def x(p): p.screen(894, 222, 196, 112, "map"); p.b(894, 346, 196, 28, INK, r=6); [p.b(904 + i * 37, 351, 28, 17, c, r=4, sh=0) for i, c in enumerate((RED, BLUE, RED, BLUE, YELLOW))]
    heli(p, "35405f", "4a5880", x)
@cab("medevac_helicopter", "bubble")
def medevac_helicopter(p):
    def x(p): p.screen(894, 222, 196, 112, "heart"); p.b(894, 346, 196, 28, SMOKE, r=6); [p.b(904 + i * 37, 351, 28, 17, c, r=4, sh=0) for i, c in enumerate((RED, YELLOW, GREEN, SKY, CREAM))]
    heli(p, PALE, CREAM, x)
@cab("sar_helicopter", "bubble")
def sar_helicopter(p):
    def x(p): p.screen(894, 222, 120, 104, "sonar"); p.b(1032, 222, 66, 152, YELLOW, r=8); p.f([(1065, 232), (1088, 264), (1042, 264)], INK, 0); p.f([(1065, 364), (1088, 332), (1042, 332)], INK, 0); p.b(1046, 288, 38, 20, RED, r=4); p.specs(980, 164)
    heli(p, "6b4430", ORANGE, x); p.o(1500, 236, 86, 86, ORANGE, holes=[[(1500 + 44 * math.cos(a / 5), 236 + 44 * math.sin(a / 5)) for a in range(31)]]); [p.l([(1500 + 45 * math.cos(a), 236 + 45 * math.sin(a)), (1500 + 86 * math.cos(a), 236 + 86 * math.sin(a))], 26, CREAM, sh=0) for a in (.78, 2.36, 3.93, 5.5)]
@cab("skycrane_helicopter", "bubble", hood="hook2")
def skycrane_helicopter(p):
    def x(p): p.screen(894, 222, 120, 104, "bars"); p.b(1032, 222, 66, 152, COAL, r=8); p.lamp(1065, 256, 17, GREEN); p.lamp(1065, 304, 17, RED); p.lamp(1065, 350, 13, YELLOW)
    heli(p, "8a6a24", YELLOW, x)
@cab("helicopter", "bubble")
def helicopter(p):
    def x(p): p.screen(894, 222, 196, 112, "map"); p.b(894, 346, 196, 28, INK, r=6); p.b(904, 352, 120, 15, "e9a23b", sh=0)
    heli(p, "2c5a57", TEAL, x); p.papers(1500, 300, 8)
@cab("space_shuttle", "shuttle")
def space_shuttle(p):
    p.dash("7b8088", SHINE, top=172, sag=18, low=LEAD)
    for x, kind in ((210, "bars"), (440, "sonar"), (690, "horizon"), (960, "map"), (1190, "bars")): p.screen(x, 206, 190 if x != 690 else 220, 98, kind)
    [p.b(60 + i * 38, 338 + (i % 2) * 4, 24, 22, [RED, YELLOW, SKY, GREEN, CREAM, ORANGE][i % 6], r=4) for i in range(8)]; [p.b(1240 + i * 38, 338 + (i % 2) * 4, 24, 22, [SKY, CREAM, RED, YELLOW, GREEN, ORANGE][i % 6], r=4) for i in range(8)]; [p.lamp(500 + i * 40, 350, 10, [GREEN, YELLOW, RED][i % 3]) for i in range(4)]; [p.lamp(980 + i * 40, 350, 10, [GREEN, SKY, YELLOW][i % 3]) for i in range(4)]
    [p.b(70 + (i % 2) * 58, 214 + i // 2 * 34, 44, 22, [ORANGE, SKY, GREEN, RED, CREAM, YELLOW][i], r=4) for i in range(6)]; [p.b(1424 + (i % 2) * 58, 214 + i // 2 * 34, 44, 22, [SKY, RED, YELLOW, GREEN, ORANGE, CREAM][i], r=4) for i in range(6)]; p.stick("cyclic", 936, 384, .8)
@cab("moon_rover", "open")
def moon_rover(p):
    p.b(500, 226, 600, 180, SHINE, r=14); p.b(516, 242, 568, 150, "d8cfbd", sh=0); p.dial(590, 306, 46); p.dial(1010, 306, 46, c="f6d68a"); p.b(676, 256, 248, 66, INK, r=8); [p.lamp(708 + i * 46, 289, 13, [RED, YELLOW, GREEN, SKY, ORANGE][i]) for i in range(5)]; p.stick("handle", 800, 384, 1.0)
    p.l([(300, 400), (300, 180)], 13, STEEL); p.f([(306, 60), (440, 60), (440, 146), (306, 146)], TEAL); p.o(372, 103, 27, 27, YELLOW); p.l([(300, 200), (300, 50)], 11, STEEL)
    p.b(1210, 214, 180, 110, YELLOW, r=8); p.o(1266, 268, 38, 38, INK); p.o(1266, 268, 26, 26, SKY, 0); p.b(1330, 234, 40, 26, INK, r=5); p.l([(1300, 400), (1300, 320)], 17, STEEL)
@cab("safari_jeep", "jeep", hood="jeep")
def safari_jeep(p):
    p.dash("8f8456", "a89c68", top=226, sag=6); p.dial(330, 300, 44); p.dial(560, 300, 44, c="f6d68a"); p.wheel_at("thin", 445, 392, 330); p.b(700, 274, 180, 96, "75693f", r=8); p.o(790, 322, 38, 38, YELLOW); p.o(790, 322, 30, 30, CREAM, 0); p.has["dials"].append([790, 322, 30])
    p.specs(1010, 230); p.f([(1130, 236), (1180, 150), (1440, 138), (1490, 226)], "ead6a4"); p.kr([(1200, 210), (1250, 176), (1310, 196), (1372, 164), (1420, 186)], 6, RED); p.kr([(1406, 176), (1434, 196)], 7, RED); p.kr([(1434, 176), (1406, 196)], 7, RED); p.cv([(1216, 176), (1238, 160), (1262, 166), (1240, 182)], GREEN, 0); p.f([(1340, 212), (1356, 184), (1372, 212)], BROWN, 0); p.l([(1090, 330), (1290, 330)], 15, INK); p.cup(1420, 340, GREEN)
@cab("custom_truck", "car", hood="truck")
def custom_truck(p):
    p.dash("4a4e8a", "6a6eb0", low="3a3d70"); police_wheelspot(p); p.wheel_at("fun", 440, 396, 350); p.screen(700, 96, 210, 126, "map", rim=YELLOW)
    for i in range(10): p.o(728 + i % 5 * 62, 280 + i // 5 * 58, 25, 25, INK); p.o(728 + i % 5 * 62, 275 + i // 5 * 58, 21, 21, [RED, YELLOW, GREEN, SKY, PINK, ORANGE, "8d78a8", RED, YELLOW, GREEN][i])
    p.b(1090, 244, 420, 90, YELLOW, r=12); p.has["name"] = [1300, 288, 380]; [p.star(x, 176, 27) for x in (1120, 1480)]; p.star(1040, 184, 21, PINK); p.vent(110, 250)

# ---- The part of the vehicle in front of the glass. White takes the color of the vehicle, and the rest is a picture of its own.
def hood(p, kind):
    w = "f1eee6"
    if kind == "patrol": p.cv([(150, 420), (240, 210), (520, 150), (800, 138), (1080, 150), (1360, 210), (1450, 420)], w, n=9); [p.kr([(q, 160), (800 + (q - 800) * 1.4, 380)], 7, "c9c4b8") for q in (560, 1040)]
    if kind == "snub": p.cv([(120, 420), (200, 214), (800, 172), (1400, 214), (1480, 420)], w, n=9)
    if kind == "truck": p.cv([(250, 420), (330, 176), (560, 120), (800, 110), (1040, 120), (1270, 176), (1350, 420)], w, n=9); [p.kr([(q, 126), (800 + (q - 800) * 1.4, 380)], 9, "c9c4b8") for q in (640, 960)]
    if kind == "jeep": p.f([(330, 420), (420, 170), (1180, 170), (1270, 420)], w); p.kr([(800, 176), (800, 380)], 7, "c9c4b8")
    if kind == "dozer": p.f([(560, 420), (610, 130), (990, 130), (1040, 420)], w); [p.kr([(q, 150), (q, 380)], 7, "c9c4b8") for q in (700, 800, 900)]
def front(p, kind):
    if kind == "patrol": [p.l([(q, 170), (q, 96)], 21, INK) for q in (620, 980)]; p.l([(590, 100), (1010, 100)], 21, INK)
    if kind == "truck": p.b(784, 78, 32, 38, STEEL, r=6)
    if kind == "jeep": p.o(800, 268, 108, 62, INK); p.o(800, 262, 64, 34, SHINE, 0); p.o(800, 262, 26, 13, SMOKE, 0)
    if kind == "dozer": p.b(180, 96, 1240, 62, SHINE, r=8); p.b(180, 90, 1240, 16, SMOKE, r=5); p.l([(690, 190), (690, 6)], 31, INK); p.b(670, 0, 46, 21, SMOKE, r=5)
def arm(p, kind):
    """Tall things: the arm of the digger, and the hook on its cable."""
    w = "f1eee6"
    if kind == "digger": p.l([(1080, 800), (1010, 420), (900, 210)], 110, w, 84); p.l([(900, 220), (770, 420)], 76, w, 56)
def arm_front(p, kind):
    if kind == "digger": p.o(902, 214, 33, 33, SMOKE); p.o(772, 418, 25, 25, SMOKE); p.l([(1096, 620), (984, 320)], 25, STEEL); p.f([(700, 410), (822, 420), (836, 500), (780, 552), (690, 520)], COAL); [p.f([(696 + i * 34, 520 + i * 9), (722 + i * 34, 527 + i * 9), (704 + i * 34, 566 + i * 7)], STEEL) for i in range(4)]
    if kind == "hook2":
        with p.at(190, -60): arm_front(p, "hook")
    if kind == "hook": p.l([(790, 0), (790, 300)], 7, INK); p.l([(812, 0), (812, 300)], 7, INK); p.b(756, 280, 90, 78, YELLOW, r=10); p.o(801, 319, 22, 22, INK); p.l([(801, 356), (801, 392), (836, 418), (826, 458), (790, 464), (768, 436)], 21, STEEL)

# ---- The edge of the glass
def frame(p, kind):
    def panes(c, holes, lip=None): p.cut(box(-20, -20, 1640, 860), c, 2, holes=holes, size=60)
    def mirror(x=800, y=66, back=None):
        p.l([(x, 0), (x, y - 20)], 17, INK); p.b(x - 128, y - 32, 256, 66, INK, r=22); p.b(x - 117, y - 22, 234, 46, "9fc3d4", r=16, sh=0)
        if back == "cage": [p.kr([(x - 100 + i * 25, y - 20), (x - 100 + i * 25, y + 21)], 3, COAL) for i in range(9)]; p.kr([(x - 112, y), (x + 112, y)], 3, COAL)
    def outside(x, y, w=84, h=150): p.l([(x + w / 2, y + 20), (0 if x < 800 else 1600, y + 46)], 13, INK); p.b(x, y, w, h, INK, r=12); p.b(x + 9, y + 9, w - 18, h - 18, "9fc3d4", r=8, sh=0); p.f([(x + 9, y + h * .62), (x + w - 9, y + h * .55), (x + w - 9, y + h - 12), (x + 9, y + h - 12)], "6f9a55", 0)
    if kind in ("car", "patrol"): panes(LEAD, [[(118, 26), (1482, 26), (1564, 760), (1560, 860), (40, 860), (36, 760)]]); p.b(160, -10, 520, 52, SMOKE, r=12); p.b(920, -10, 520, 52, SMOKE, r=12)
    if kind == "van": panes("8d929b", [[(110, 30), (1490, 30), (1566, 780), (1560, 860), (40, 860), (34, 780)]]); p.b(170, -10, 480, 58, PALE, r=12); p.b(950, -10, 480, 58, PALE, r=12); outside(66, 240)
    if kind == "wide":
        panes(COAL, [[(64, 34), (786, 34), (786, 860), (20, 860), (22, 760)], [(814, 34), (1536, 34), (1578, 760), (1580, 860), (814, 860)]]); outside(48, 210, 92, 190); outside(1460, 210, 92, 190)
        # The cord of the air horn, and two headsets
        p.l([(500, 20), (500, 150)], 6, INK); p.b(474, 146, 52, 25, YELLOW, r=9)
        for x in (930, 1090): p.kr([(x - 34, 96), (x - 30, 44), (x, 28), (x + 30, 44), (x + 34, 96)], 9, INK); p.b(x - 50, 84, 28, 50, RED, r=11); p.b(x + 22, 84, 28, 50, RED, r=11); p.kr([(x - 36, 132), (x - 26, 154), (x - 6, 160)], 5, INK)
    if kind == "boxy": panes("dfe3e2", [[(130, 60), (1330, 60), (1352, 860), (106, 860)], [(1412, 60), (1576, 60), (1586, 860), (1430, 860)]]); outside(150, 200, 78, 120); p.l([(1290, 290), (1340, 310)], 11, INK); p.o(1262, 280, 47, 47, INK); p.o(1262, 280, 38, 38, "9fc3d4", 0)
    if kind == "truck": panes("4f4a44", [[(84, 30), (1516, 30), (1572, 760), (1570, 860), (30, 860), (28, 760)]]); outside(60, 170, 96, 230); outside(1444, 170, 96, 230); p.b(180, -10, 500, 52, "746a5e", r=12); p.b(920, -10, 500, 52, "746a5e", r=12)
    if kind == "tall": panes(COAL, [[(70, 40), (1530, 40), (1530, 150), (70, 150)], [(70, 172), (1530, 172), (1530, 860), (70, 860)]]); outside(96, 230, 76, 130)
    if kind == "bubble": panes(LEAD, [[(796, 26), (420, 34), (180, 110), (60, 300), (24, 860), (700, 860), (784, 420)], [(804, 26), (1180, 34), (1420, 110), (1540, 300), (1576, 860), (900, 860), (816, 420)]]); p.o(800, 74, 45, 45, INK); p.o(800, 74, 36, 36, CREAM, 0); p.f([(800, 46), (811, 76), (789, 76)], RED, 0); p.f([(800, 102), (811, 76), (789, 76)], SMOKE, 0); [p.b(600 + i * 42 + (80 if i > 2 else 0), 2, 28, 20, [RED, YELLOW, GREEN, SKY, CREAM, ORANGE, YELLOW][i], r=4) for i in range(7)]
    if kind == "shuttle":
        panes("5d646e", [[(150, 130), (500, 96), (510, 470), (120, 540)], [(552, 92), (1048, 92), (1040, 460), (560, 460)], [(1100, 96), (1450, 130), (1480, 540), (1090, 470)]])
        [p.b(330 + (i % 14) * 68, 12 + i // 14 * 34, 40, 22, [CREAM, SKY, RED, CREAM, YELLOW, GREEN][(i * 5) % 6], r=4) for i in range(28)]
    if kind == "open": panes(SHINE, [[(46, 40), (1554, 40), (1572, 860), (28, 860)]])
    if kind == "jeep": panes("75693f", [[(90, 60), (786, 60), (786, 860), (60, 860)], [(814, 60), (1510, 60), (1540, 860), (814, 860)]]); [p.o(x, y, 8, 8, INK, 0) for x in (40, 800, 1560) for y in (30, 260, 520)]
    if kind in ("car", "patrol", "truck"): mirror(back="cage" if kind == "patrol" else None)
    if kind in ("van", "jeep"): mirror()

# ---- What the hands hold, 400 by 400 for a wheel and 200 by 320 for a stick, with the foot at 100, 290
WHEELS = {}
def ring(p, c, wide=31, r=180): p.o(200, 200, r, r, c, holes=[[(200 + (r - wide) * math.cos(a / 8), 200 + (r - wide) * math.sin(a / 8)) for a in range(50)]])
def wheels(p, kind):
    if kind in ("plain", "badge"):
        ring(p, INK, 33); p.f([(48, 178), (352, 178), (330, 232), (240, 246), (228, 354), (172, 354), (160, 246), (70, 232)], COAL); p.cv([(124, 200), (142, 152), (200, 140), (258, 152), (276, 200), (250, 250), (200, 262), (150, 250)], LEAD)
        if kind == "badge": p.star(200, 202, 45, YELLOW); p.o(200, 202, 15, 15, CREAM)
        else: p.o(200, 202, 29, 29, SMOKE)
    if kind == "big": ring(p, INK, 23, 186); [p.l([(200, 200), (200 + 172 * math.cos(a), 200 + 172 * math.sin(a))], 25, SMOKE, 18) for a in (.42, 2.72, -math.pi / 2)]; p.o(200, 200, 54, 54, COAL); p.o(200, 200, 30, 30, RED)
    if kind == "thin": ring(p, BROWN, 17, 182); [p.l([(200, 200), (200 + 172 * math.cos(a), 200 + 172 * math.sin(a))], 15, SHINE) for a in (.52, 2.62, -math.pi / 2)]; p.o(200, 200, 34, 34, INK); p.o(200, 200, 21, 21, SHINE, 0)
    if kind == "fun":
        ring(p, RED, 36); [p.o(200 + 162 * math.cos(i * math.tau / 12), 200 + 162 * math.sin(i * math.tau / 12), 11, 11, CREAM, 0) for i in range(12)]; [p.l([(200, 200), (200 + 150 * math.cos(a), 200 + 150 * math.sin(a))], 29, YELLOW) for a in (0, math.pi, math.pi / 2)]; p.o(200, 200, 56, 56, BLUE); p.star(200, 200, 40, YELLOW)
def sticks(p, kind):
    if kind == "joystick": p.l([(100, 290), (100, 190)], 23, SMOKE); p.cv([(74, 210), (70, 120), (80, 70), (112, 60), (134, 84), (130, 130), (124, 210)], INK); p.o(98, 84, 14, 11, RED); p.b(124, 100, 13, 32, YELLOW, r=5)
    if kind.startswith("lever"): p.l([(100, 290), (100, 100)], 15, SHINE); p.o(100, 76, 36, 38, {"red": RED, "black": INK, "yellow": YELLOW}[kind[6:]]); p.o(88, 64, 9, 9, CREAM, 0, alpha=.6)
    if kind == "gear": p.l([(100, 290), (96, 120)], 17, SHINE); p.o(96, 92, 39, 39, INK); p.kr([(80, 78), (80, 106)], 5, CREAM); p.kr([(96, 78), (96, 106)], 5, CREAM); p.kr([(112, 78), (112, 92)], 5, CREAM); p.kr([(80, 92), (112, 92)], 5, CREAM)
    if kind == "cyclic": p.l([(100, 290), (92, 200), (104, 150)], 21, SMOKE); p.cv([(82, 176), (74, 84), (86, 44), (118, 38), (138, 66), (128, 176)], INK); p.o(104, 62, 13, 11, RED); p.o(122, 86, 9, 9, YELLOW)
    if kind == "collective": p.l([(100, 290), (138, 120)], 25, SMOKE); p.l([(128, 170), (150, 66)], 37, INK); p.o(150, 62, 15, 11, YELLOW)
    if kind == "handle": p.l([(100, 290), (100, 120)], 25, SMOKE); p.b(24, 88, 152, 44, INK, r=15); p.b(82, 70, 36, 30, RED, r=8)

def save(p, name, lossy=True): p.s.img().save(OUT / f"{name}.png")
def out(job):
    what, name = job
    if what == "cab":
        p = Cab(name); CABS[name][0](p); save(p, "dash_" + name); d = {k: v for k, v in p.has.items() if v}; d["frame"] = CABS[name][1]; d.update(CABS[name][2]); return name, d
    size = {"wheel": (400, 400), "stick": (200, 320), "frame": (W, FH), "hood": (W, H), "front": (W, H), "arm": (W, FH), "armf": (W, FH)}[what]; p = Cab(name + what, *size)
    dict(wheel=wheels, stick=sticks, frame=frame, hood=hood, front=front, arm=arm, armf=arm_front)[what](p, name); save(p, {"arm": "hood_", "armf": "front_"}.get(what, what + "_") + name); return None, None
JOBS = [("cab", n) for n in CABS] + [("wheel", n) for n in ("plain", "badge", "big", "thin", "fun")] + [("stick", n) for n in ("joystick", "lever_red", "lever_black", "lever_yellow", "gear", "cyclic", "collective", "handle")] + [("frame", n) for n in ("car", "patrol", "van", "wide", "boxy", "truck", "tall", "bubble", "shuttle", "open", "jeep")] + [("hood", n) for n in ("patrol", "snub", "truck", "jeep", "dozer")] + [("front", n) for n in ("patrol", "truck", "jeep", "dozer")] + [("arm", "digger"), ("armf", "digger"), ("armf", "hook"), ("armf", "hook2")]
if __name__ == "__main__":
    OUT.mkdir(exist_ok=True); want = sys.argv[1:]; jobs = [j for j in JOBS if not want or j[1] in want]; at = ROOT / "siren/data/cabs.json"; at.parent.mkdir(exist_ok=True)
    book = json.loads(at.read_text()) if at.exists() else {}
    with ProcessPoolExecutor(2) as ex:
        for n, d in ex.map(out, jobs):
            if n: book[n] = d
    at.write_text(json.dumps(book, separators=(",", ":"), sort_keys=True)); print(len(jobs), "sheets")
