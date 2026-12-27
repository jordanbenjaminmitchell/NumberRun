"""The pictures of Color by Number. A picture is a stack of paper shapes, each with one of eleven paints. Every part that can be seen
becomes a piece to paint. art/color/<name>.png holds the lines, and data/color.json which piece is where and where it writes its number."""
import base64, io, json, math, pathlib, sys, zlib
from concurrent.futures import ProcessPoolExecutor
import cairocffi as cairo, numpy as np
from PIL import Image
from scipy import ndimage
from paper import oval, box, rbox, curve, ribbon
ROOT = pathlib.Path(__file__).parents[1]; W, H, K, S = 1000, 750, 1.4, 2
RED, ORA, YEL, GRE, BLU, PUR, PIN, BRO, BLA, GRA, WHI = "red orange yellow green blue purple pink brown black gray white".split()
PAGES, GRIDS = {}, {}
def page(name, title):
    def deco(f): PAGES[name] = (title, f); return f
    return deco
class Page:
    def __init__(p): p.shapes, p.ink = [], []
    def f(p, pts, c): p.shapes.append((pts, c))                       # straight edges
    def s(p, pts, c): p.f(curve(pts, 12), c)                          # a smooth outline
    def o(p, x, y, rx, c, ry=None, turn=0):
        a = math.radians(turn); p.f([(x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)) for u, v in oval(0, 0, rx, ry or rx, 60)], c)
    def b(p, x, y, w, h, c, r=0): p.f(rbox(x, y, w, h, r) if r else box(x, y, w, h), c)
    def l(p, pts, w, c, w1=None): p.f(ribbon(p.bend(pts), w, w1), c)
    def bend(p, P, n=12):
        P = [P[0]] + list(P) + [P[-1]]; o = []
        for i in range(1, len(P) - 2):
            a, b, c, d = (np.array(P[j], float) for j in (i - 1, i, i + 1, i + 2)); o += [tuple(.5 * ((2*b) + (c - a)*t + (2*a - 5*b + 4*c - d)*t*t + (3*b - a - 3*c + d)*t**3)) for t in (k / n for k in range(n))]
        return o + [tuple(P[-1])]
    # Ink that is always there: eyes, smiles, little lines
    def dot(p, x, y, r, ry=None, c="2a2622"): p.ink.append(("dot", x, y, r, ry or r, c))
    def line(p, pts, w=6, c="2a2622"): p.ink.append(("line", p.bend(pts), w, c))
    def eye(p, x, y, r=13, ry=None): p.dot(x, y, r, ry); p.dot(x - r * .3, y - r * .38, r * .32, None, "fffaf0")
    def eyes(p, x, y, gap, r=13): p.eye(x - gap, y, r); p.eye(x + gap, y, r)
    def smile(p, x, y, w=30, h=18, t=7): p.line([(x - w, y), (x - w * .5, y + h * .8), (x, y + h), (x + w * .5, y + h * .8), (x + w, y)], t)
    # Places
    def sky(p, c): p.b(-5, -5, W + 10, H + 10, c)
    def hill(p, y0, y1, y2, c, foot=760): p.s([(-60, y0), (240, (y0 + y1) / 2 - 14), (500, y1), (760, (y1 + y2) / 2 + 10), (1060, y2), (1080, foot + 60), (-80, foot + 60)], c)
    def cloud(p, x, y, k=1.0, c=WHI): p.s([(x - 105 * k, y + 28 * k), (x - 98 * k, y - 14 * k), (x - 52 * k, y - 26 * k), (x - 18 * k, y - 62 * k), (x + 38 * k, y - 46 * k), (x + 58 * k, y - 16 * k), (x + 104 * k, y - 2 * k), (x + 98 * k, y + 32 * k), (x, y + 38 * k)], c)
    def sun(p, x, y, r=62, c=YEL, rays=ORA): p.f([(x + math.cos(i * math.pi / 10) * r * (1.62 if i % 2 else 1.12), y + math.sin(i * math.pi / 10) * r * (1.62 if i % 2 else 1.12)) for i in range(20)], rays); p.o(x, y, r, c)
    def star(p, x, y, r, c, turn=0): p.f([(x + math.cos(-math.pi / 2 + turn + i * math.pi / 5) * r * (1 if i % 2 == 0 else .5), y + math.sin(-math.pi / 2 + turn + i * math.pi / 5) * r * (1 if i % 2 == 0 else .5)) for i in range(10)], c)
    def wheel(p, x, y, r, hub=GRA, c=BLA): p.o(x, y, r, c); p.o(x, y, r * .5, hub)

@page("lion", "Lion")
def lion(p):
    p.sky(BLU); p.hill(560, 520, 580, GRE); p.sun(120, 120)
    p.f([(500 + math.cos(i * math.pi / 9) * (300 if i % 2 else 235), 370 + math.sin(i * math.pi / 9) * (300 if i % 2 else 235)) for i in range(18)], BRO); p.o(500, 370, 226, ORA)
    for q in (-1, 1): p.o(500 + q * 150, 236, 52, YEL); p.o(500 + q * 150, 236, 27, PIN)
    p.o(500, 384, 176, YEL); p.o(448, 450, 62, WHI); p.o(552, 450, 62, WHI); p.s([(456, 392), (500, 380), (544, 392), (500, 440)], PIN); p.eyes(500, 334, 70, 19); p.line([(500, 436), (500, 468)]); p.smile(464, 466, 36, 22); p.smile(536, 466, 36, 22)
    for q in (-1, 1): [p.dot(500 + q * (62 + i * 18), 446 + (i % 2) * 18, 4) for i in range(2)]
    p.star(860, 150, 62, RED); p.o(150, 640, 48, RED); p.o(150, 640, 21, YEL); p.o(850, 650, 48, PUR); p.o(850, 650, 21, YEL)
@page("puppy", "Puppy")
def puppy(p):
    p.sky(YEL); p.b(-5, 540, 1010, 215, GRE); p.s([(290, 720), (300, 520), (400, 430), (600, 430), (700, 520), (710, 720)], BRO); p.s([(410, 720), (420, 560), (500, 520), (580, 560), (590, 720)], WHI)
    p.o(380, 712, 82, BRO, 44); p.o(620, 712, 82, BRO, 44); p.s([(330, 180), (420, 110), (500, 98), (580, 110), (670, 180), (690, 320), (620, 430), (500, 462), (380, 430), (310, 320)], BRO)
    p.s([(340, 170), (250, 190), (206, 330), (250, 440), (320, 400), (350, 280)], BLA); p.s([(660, 170), (750, 190), (794, 330), (750, 440), (680, 400), (650, 280)], BLA); p.s([(500, 100), (548, 160), (540, 260), (500, 290), (460, 260), (452, 160)], WHI)
    p.o(500, 366, 104, WHI, 76); p.s([(446, 326), (500, 308), (554, 326), (500, 374)], BLA); p.s([(468, 414), (532, 414), (526, 474), (500, 490), (474, 474)], PIN); p.eyes(500, 262, 84, 21); p.line([(500, 372), (500, 394)]); p.smile(466, 392, 34, 20); p.smile(534, 392, 34, 20)
    p.b(388, 486, 224, 38, RED, 16); p.o(500, 540, 34, YEL); p.f([(90, 590), (200, 590), (222, 680), (68, 680)], BLU); p.o(145, 590, 56, BRO, 19); p.o(860, 640, 62, RED); p.s([(804, 616), (860, 636), (916, 616), (922, 650), (860, 668), (798, 650)], WHI); p.sun(118, 116, 54, ORA, RED)
@page("eagle", "Eagle")
def eagle(p):
    p.sky(BLU); p.cloud(160, 130, 1.1); p.cloud(860, 190, .95); p.f([(-20, 760), (150, 520), (290, 640), (420, 760)], GRA); p.f([(600, 760), (820, 480), (1020, 700), (1020, 760)], GRA); p.f([(96, 598), (150, 520), (204, 566), (160, 590), (130, 574)], WHI); p.f([(768, 546), (820, 480), (876, 540), (838, 566), (802, 548)], WHI)
    p.s([(420, 330), (250, 250), (70, 300), (30, 450), (130, 420), (120, 510), (220, 470), (240, 550), (330, 500), (430, 540)], BRO); p.s([(580, 330), (750, 250), (930, 300), (970, 450), (870, 420), (880, 510), (780, 470), (760, 550), (670, 500), (570, 540)], BRO)
    p.f([(430, 610), (570, 610), (610, 730), (540, 700), (500, 742), (460, 700), (390, 730)], WHI); p.s([(390, 380), (500, 330), (610, 380), (620, 540), (500, 650), (380, 540)], BRO); p.s([(440, 440), (500, 420), (560, 440), (556, 540), (500, 590), (444, 540)], ORA)
    p.s([(380, 250), (400, 140), (500, 90), (600, 140), (620, 250), (600, 360), (560, 340), (530, 390), (500, 356), (470, 390), (440, 340), (400, 360)], WHI); p.s([(446, 254), (500, 226), (554, 254), (540, 306), (500, 368), (460, 306)], YEL); p.eyes(500, 214, 58, 18); p.line([(404, 184), (478, 202)], 9); p.line([(596, 184), (522, 202)], 9); p.line([(456, 282), (500, 294), (544, 282)], 5); p.o(446, 648, 34, YEL, 24); p.o(554, 648, 34, YEL, 24)
@page("fire_truck", "Fire Truck")
def fire_truck(p):
    p.sky(BLU); p.cloud(180, 110); p.sun(860, 110, 54); p.b(60, 230, 150, 330, ORA); p.b(92, 270, 86, 80, YEL); p.b(92, 390, 86, 80, YEL); p.b(-5, 556, 1010, 210, GRA); p.b(-5, 646, 1010, 34, YEL)
    p.b(170, 330, 460, 250, RED, 14); p.s([(620, 580), (620, 270), (700, 250), (800, 270), (870, 400), (880, 580)], RED); p.f([(690, 300), (780, 300), (836, 410), (690, 410)], BLU); p.b(636, 300, 40, 110, BLU); p.b(170, 460, 710, 40, WHI); p.b(200, 356, 120, 86, GRA, 8); p.b(340, 356, 120, 86, GRA, 8); p.b(480, 356, 120, 86, GRA, 8)
    p.f([(140, 316), (152, 262), (660, 212), (656, 262)], WHI); [p.line([(200 + i * 62, 254 - i * 6), (194 + i * 62, 306 - i * 5.4)], 7) for i in range(7)]; p.b(700, 208, 90, 46, ORA, 14); p.o(860, 540, 25, YEL); p.wheel(290, 590, 80); p.wheel(510, 590, 80); p.wheel(770, 590, 80); [p.line([(x, 372), (x, 426)], 5) for x in (240, 280, 380, 420, 520, 560)]
@page("police_car", "Police Car")
def police_car(p):
    p.sky(YEL); p.b(40, 180, 170, 390, PUR); p.b(230, 260, 160, 310, ORA); p.b(700, 160, 150, 410, PUR); p.b(866, 290, 170, 290, ORA); [p.b(x, y, 40, 54, WHI) for x, y in ((72, 220), (138, 220), (72, 310), (138, 310), (726, 200), (784, 200))]; p.b(-5, 556, 1010, 210, GRA); p.b(-5, 664, 1010, 30, WHI)
    p.s([(100, 570), (96, 470), (150, 430), (290, 410), (390, 300), (600, 290), (710, 400), (860, 430), (906, 480), (900, 570)], BLU); p.f([(330, 416), (412, 326), (490, 322), (490, 416)], WHI); p.f([(514, 416), (514, 322), (592, 326), (668, 416)], WHI); p.s([(340, 570), (330, 440), (500, 432), (670, 440), (660, 570)], WHI); p.star(500, 502, 54, YEL)
    p.b(430, 252, 66, 44, RED, 12); p.b(504, 252, 66, 44, BLU, 12); p.o(870, 482, 26, YEL); p.o(124, 482, 24, RED); p.wheel(250, 580, 80); p.wheel(752, 580, 80); p.line([(352, 460), (384, 460)], 8); p.line([(616, 460), (648, 460)], 8)
@page("helicopter", "Helicopter")
def helicopter(p):
    p.sky(PIN); p.cloud(150, 180, 1.0); p.cloud(840, 560, 1.15); p.cloud(180, 610, 1.2); p.hill(720, 690, 724, GRE); p.l([(600, 380), (760, 330), (900, 290)], 80, ORA, 44); p.s([(850, 300), (880, 170), (940, 170), (944, 320)], RED); p.o(900, 250, 44, YEL); p.o(900, 250, 17, BLA)
    p.s([(180, 440), (220, 310), (360, 240), (540, 250), (640, 330), (650, 440), (560, 540), (360, 560), (230, 530)], ORA); p.s([(196, 440), (232, 326), (350, 262), (400, 290), (396, 430), (300, 470)], BLU); p.b(430, 300, 110, 100, BLU, 18); p.s([(236, 520), (420, 470), (640, 450), (560, 540), (360, 560)], RED); p.b(420, 186, 44, 66, GRA); p.b(130, 154, 640, 34, BLA, 14); p.o(442, 170, 32, RED)
    p.l([(320, 540), (300, 630)], 34, GRA); p.l([(530, 530), (550, 630)], 34, GRA); p.b(200, 612, 480, 40, BLA, 18); p.sun(560, 84, 38)
@page("rocket", "Rocket")
def rocket(p):
    p.sky(BLA); p.o(170, 170, 100, ORA); p.l([(20, 196), (170, 180), (320, 130)], 27, YEL); p.o(850, 600, 130, PUR); p.o(810, 560, 34, PIN); p.o(890, 640, 27, PIN); p.o(850, 170, 74, WHI); p.o(824, 150, 19, GRA); p.o(874, 194, 23, GRA)
    [p.star(x, y, r, YEL) for x, y, r in ((140, 420, 42), (700, 90, 38), (260, 640, 45), (690, 430, 36))]; p.s([(440, 600), (400, 700), (470, 680), (500, 760), (530, 680), (600, 700), (560, 600)], ORA); p.s([(466, 600), (452, 660), (500, 700), (548, 660), (534, 600)], YEL)
    p.s([(410, 420), (320, 500), (300, 620), (400, 580)], RED); p.s([(590, 420), (680, 500), (700, 620), (600, 580)], RED); p.s([(500, 60), (600, 200), (626, 400), (590, 600), (410, 600), (374, 400), (400, 200)], WHI); p.s([(500, 58), (560, 124), (594, 210), (500, 226), (406, 210), (440, 124)], RED); p.o(500, 330, 72, GRA); p.o(500, 330, 50, BLU); p.b(388, 470, 224, 40, BLU); p.b(400, 548, 200, 50, GRA); p.eyes(500, 326, 19, 8); p.smile(500, 342, 15, 9, 5)
@page("train", "Train")
def train(p):
    p.sky(YEL); p.hill(430, 380, 440, GRE); p.b(-5, 620, 1010, 140, BRO); p.b(-5, 596, 1010, 26, GRA); p.s([(640, 120), (700, 60), (780, 90), (780, 160), (700, 180)], WHI); p.s([(790, 60), (860, 20), (940, 50), (930, 120), (850, 130)], WHI)
    p.b(70, 360, 280, 190, BLU, 12); p.o(140, 356, 54, ORA); p.o(230, 346, 60, RED); p.o(300, 362, 44, YEL); p.b(70, 380, 280, 180, BLU, 12); p.b(100, 420, 220, 70, WHI, 10); p.b(350, 510, 60, 26, BLA); p.b(410, 230, 200, 330, RED, 10); p.b(440, 280, 140, 110, BLU, 10); p.b(384, 196, 252, 46, BLA, 12); p.b(600, 360, 280, 200, RED, 20); p.b(690, 190, 70, 170, BLA); p.b(670, 170, 110, 42, YEL, 10); p.s([(800, 362), (800, 320), (840, 300), (870, 330), (870, 362)], YEL); p.o(880, 460, 60, GRA); p.o(880, 460, 34, YEL)
    p.f([(860, 540), (960, 600), (820, 600), (820, 540)], GRA); p.wheel(150, 574, 48, YEL); p.wheel(270, 574, 48, YEL); p.wheel(500, 552, 76, YEL); p.wheel(660, 574, 50, YEL); p.wheel(780, 574, 50, YEL); p.eyes(880, 454, 13, 6); p.smile(880, 466, 12, 8, 5)
@page("dinosaur", "Dinosaur")
def dinosaur(p):
    p.sky(ORA); p.sun(140, 130, 60, YEL, RED); p.f([(620, 520), (780, 250), (850, 250), (1010, 540)], BRO); p.s([(772, 262), (800, 330), (830, 290), (858, 262), (846, 232), (786, 232)], RED); p.hill(560, 520, 560, YEL); p.b(-5, 690, 1010, 80, BRO)
    [p.f([(x - 42, y + 24), (x + dx, y - 70), (x + 48, y + 20)], PUR) for x, y, dx in ((330, 316, -14), (430, 282, 0), (540, 290, 10), (640, 336, 22), (730, 400, 34))]
    p.s([(120, 190), (190, 140), (290, 160), (320, 240), (360, 310), (500, 290), (640, 340), (760, 440), (940, 470), (960, 510), (800, 550), (680, 560), (560, 580), (360, 570), (270, 480), (230, 340), (140, 300), (100, 250)], GRE)
    p.s([(300, 460), (380, 440), (560, 450), (640, 500), (560, 566), (380, 560), (310, 520)], YEL); [p.b(x, 540, 78, 160, GRE, 20) for x in (330, 560)]; p.b(420, 556, 66, 144, GRE, 18); p.b(652, 540, 66, 160, GRE, 18); [p.o(x, y, r, PUR) for x, y, r in ((420, 380, 30), (520, 360, 24), (610, 410, 29), (708, 470, 23))]; p.eye(212, 206, 17); p.smile(160, 262, 34, 15); p.dot(130, 222, 5)
    p.l([(60, 700), (80, 560), (60, 440)], 32, BRO, 18); [p.s([(66, 440), (66 + math.cos(a) * 60 - math.sin(a) * 20, 440 + math.sin(a) * 60 + math.cos(a) * 20), (66 + math.cos(a) * 126, 440 + math.sin(a) * 126 + 16), (66 + math.cos(a) * 60 + math.sin(a) * 20, 440 + math.sin(a) * 60 - math.cos(a) * 20)], GRE) for a in (-.3, -1.3, -2.5, .7)]
@page("butterfly", "Butterfly")
def butterfly(p):
    p.sky(YEL); p.hill(620, 580, 630, GRE)
    for x, c in ((110, RED), (900, PIN)): p.l([(x, 740), (x, 600)], 21, GRE); [p.o(x + math.cos(i * math.tau / 5) * 44, 570 + math.sin(i * math.tau / 5) * 44, 33, c) for i in range(5)]; p.o(x, 570, 30, ORA)
    for q in (-1, 1):
        X = lambda P: [(500 + q * a, b) for a, b in P]; p.s(X([(20, 320), (120, 130), (290, 60), (400, 140), (370, 300), (220, 390), (30, 390)]), PUR); p.s(X([(20, 400), (200, 400), (320, 460), (320, 600), (200, 660), (90, 580)]), BLU); p.s(X([(80, 320), (160, 190), (270, 130), (330, 180), (300, 280), (200, 340)]), PIN); p.o(500 + q * 235, 226, 47, YEL); p.o(500 + q * 210, 530, 67, ORA); p.o(500 + q * 210, 530, 32, RED); p.line([(500 + q * 12, 210), (500 + q * 40, 130), (500 + q * 84, 100)], 8); p.dot(500 + q * 88, 98, 12)
    p.s([(500, 270), (536, 340), (536, 500), (500, 620), (464, 500), (464, 340)], BRO); p.o(500, 252, 50, BRO); p.eyes(500, 246, 19, 9); p.smile(500, 262, 16, 10, 5); [p.line([(470, y), (500, y + 9), (530, y)], 5) for y in (360, 420, 480)]
@page("fish", "Fish")
def fish(p):
    p.sky(BLU); p.s([(-60, 660), (200, 630), (500, 670), (800, 640), (1060, 670), (1060, 820), (-60, 820)], YEL); [p.l([(x, 740), (x - 24, 600), (x + 20, 480), (x - 8, 370)], 40, GRE, 14) for x in (80, 930)]; p.l([(170, 740), (190, 640), (160, 540)], 32, GRE, 12)
    p.s([(730, 360), (860, 230), (930, 240), (900, 360), (930, 490), (860, 500)], RED); p.s([(420, 210), (520, 110), (660, 130), (690, 240)], RED); p.s([(470, 510), (540, 610), (640, 600), (640, 490)], RED); p.s([(200, 370), (280, 240), (460, 180), (640, 230), (770, 360), (640, 500), (460, 540), (280, 490)], ORA)
    p.s([(410, 196), (480, 186), (500, 360), (480, 540), (410, 530), (440, 360)], WHI); p.s([(600, 218), (660, 244), (680, 360), (650, 484), (590, 508), (620, 360)], WHI); p.s([(480, 380), (560, 350), (570, 420), (500, 440)], YEL); p.o(312, 326, 43, WHI); p.eye(304, 330, 22); p.smile(238, 412, 30, 18); [p.o(x, y, r, WHI) for x, y, r in ((180, 220, 36), (120, 130, 27), (210, 80, 32))]
    p.s([(700, 740), (690, 680), (740, 640), (800, 650), (830, 740)], PIN); p.star(360, 690, 46, PUR, .2)
@page("turtle", "Turtle")
def turtle(p):
    p.sky(BLU); p.sun(860, 120, 60); p.cloud(180, 130); p.hill(540, 500, 540, YEL); p.b(-5, 660, 1010, 100, GRE); p.s([(690, 440), (760, 330), (860, 320), (910, 390), (880, 470), (790, 500), (720, 540)], GRE); [p.s([(x, 540), (x + 110, 540), (x + 100, 660), (x + 10, 664)], GRE) for x in (250, 590)]; p.f([(180, 520), (90, 560), (190, 566)], GRE)
    p.s([(160, 560), (190, 400), (320, 270), (480, 230), (640, 280), (740, 410), (760, 560)], BRO); p.f([(400, 350), (510, 310), (590, 380), (560, 470), (430, 480), (360, 420)], ORA); p.f([(246, 440), (340, 430), (410, 498), (380, 552), (214, 552)], YEL); p.f([(608, 392), (690, 420), (724, 550), (600, 552), (580, 486)], YEL); p.f([(430, 500), (560, 490), (580, 552), (410, 552)], RED); p.f([(300, 320), (400, 268), (380, 344), (330, 404), (262, 410)], RED); p.f([(526, 256), (620, 300), (652, 374), (606, 366), (530, 300)], RED); p.b(150, 548, 620, 40, BRO, 18)
    p.eye(836, 382, 19); p.smile(852, 430, 32, 16); [p.o(x, 640, 24, PIN) for x in (80, 930)]; p.o(490, 700, 32, RED); p.l([(490, 746), (490, 726)], 12, GRE)
@page("castle", "Castle")
def castle(p):
    p.sky(BLU); p.sun(120, 110, 48); p.cloud(880, 120, .95); p.hill(600, 560, 610, GRE)
    for x in (170, 690): p.b(x, 300, 140, 360, GRA); p.f([(x - 22, 306), (x + 70, 130), (x + 162, 306)], RED); p.s([(x + 40, 440), (x + 40, 380), (x + 70, 350), (x + 100, 380), (x + 100, 440)], YEL)
    p.b(300, 390, 400, 280, WHI); p.f([(300, 400), (300, 346), (356, 346), (356, 372), (414, 372), (414, 346), (470, 346), (470, 372), (530, 372), (530, 346), (586, 346), (586, 372), (644, 372), (644, 346), (700, 346), (700, 400)], PUR); p.b(420, 220, 160, 130, GRA); p.f([(396, 228), (500, 70), (604, 228)], PIN); p.o(500, 284, 34, YEL)
    p.s([(420, 670), (420, 520), (500, 460), (580, 520), (580, 670)], BRO); p.f([(400, 660), (600, 660), (700, 770), (300, 770)], YEL); p.f([(500, 78), (500, 16), (580, 40), (500, 62)], RED); p.line([(500, 80), (500, 14)], 7); [p.line([(x, 520), (x, 660)], 5) for x in (460, 500, 540)]; p.dot(560, 600, 8); p.o(340, 480, 29, BLU); p.o(660, 480, 29, BLU)
    for x in (70, 910): p.b(x - 15, 610, 30, 80, BRO); p.o(x, 560, 66, GRE, 76)
@page("cupcake", "Cupcake")
def cupcake(p):
    p.sky(BLU); p.b(-5, 600, 1010, 160, PIN); [p.o(x, 676, 32, WHI) for x in (90, 250, 750, 910)]; p.o(500, 690, 280, WHI, 46); p.f([(310, 460), (690, 460), (630, 690), (370, 690)], ORA); p.f([(400, 460), (460, 460), (466, 690), (426, 690)], YEL); p.f([(540, 460), (600, 460), (574, 690), (534, 690)], YEL)
    p.s([(270, 460), (260, 380), (340, 330), (500, 320), (660, 330), (740, 380), (730, 460), (640, 480), (570, 460), (500, 486), (430, 460), (360, 480)], PIN); p.s([(330, 350), (340, 270), (430, 230), (570, 230), (660, 270), (670, 350), (500, 384)], WHI); p.s([(410, 250), (430, 180), (500, 140), (570, 180), (590, 250), (500, 276)], PIN); p.o(500, 118, 50, RED); p.line([(504, 74), (520, 36), (560, 22)], 8)
    [p.b(x, y, 54, 24, c, 11) for x, y, c in ((330, 400, PUR), (450, 404, GRE), (580, 396, YEL), (400, 296, RED), (520, 312, BLU), (590, 278, PUR))]; p.star(130, 180, 72, YEL); p.star(860, 170, 72, YEL, .3); p.star(170, 440, 48, PUR, .2); p.star(850, 420, 48, PUR)
@page("robot", "Robot")
def robot(p):
    p.sky(PUR); p.b(-5, 620, 1010, 140, GRA); p.b(60, 90, 160, 120, YEL, 12); p.b(790, 90, 150, 170, YEL, 12); p.b(84, 114, 112, 72, BLU, 6); p.b(814, 114, 102, 122, BLU, 6)
    for q in (-1, 1): p.l([(500 + q * 160, 420), (500 + q * 250, 470), (500 + q * 260, 560)], 44, GRA); p.o(500 + q * 262, 584, 43, RED); p.b(500 + q * 80 - 32, 580, 64, 100, GRA); p.b(500 + q * 90 - 70, 668, 140, 50, RED, 18); p.o(500 + q * 150, 250, 32, RED)
    p.b(354, 370, 292, 230, BLU, 24); p.b(350, 150, 300, 200, WHI, 32); p.b(384, 184, 232, 130, BLA, 26); p.o(446, 244, 34, YEL); p.o(554, 244, 34, YEL); p.dot(446, 244, 11); p.dot(554, 244, 11); p.b(462, 346, 76, 30, GRA); p.b(488, 84, 24, 70, GRA); p.o(500, 70, 36, RED); p.line([(464, 292), (500, 302), (536, 292)], 8, "fffaf0")
    p.b(394, 410, 212, 90, WHI, 12); [p.o(424 + i * 51, 455, 21, [RED, YEL, GRE, ORA][i]) for i in range(4)]; p.star(500, 548, 40, YEL)
@page("balloon", "Hot Air Balloon")
def balloon(p):
    p.sky(BLU); p.cloud(150, 190, 1.05); p.cloud(860, 300, 1.05); p.cloud(840, 80, .8); p.hill(620, 580, 640, GRE); p.hill(700, 670, 690, YEL); B = [(500, 40), (680, 90), (770, 230), (720, 380), (590, 510), (410, 510), (280, 380), (230, 230), (320, 90)]
    p.s(B, RED); p.s([(500, 40), (620, 90), (680, 230), (640, 380), (556, 512), (444, 512), (360, 380), (320, 230), (380, 90)], ORA); p.s([(500, 40), (560, 100), (590, 230), (566, 380), (524, 512), (476, 512), (434, 380), (410, 230), (440, 100)], YEL); p.b(410, 496, 180, 36, PUR, 14); p.b(436, 590, 128, 96, BRO, 14); p.b(424, 578, 152, 30, ORA, 12); [p.line([(x0, 530), (x1, 580)], 6) for x0, x1 in ((430, 444), (570, 556))]; p.star(500, 264, 58, PUR)
    p.s([(150, 640), (170, 560), (210, 640)], GRE); p.b(720, 560, 90, 70, WHI); p.f([(706, 564), (765, 512), (824, 564)], RED)
@page("sailboat", "Sailboat")
def sailboat(p):
    p.sky(YEL); p.sun(850, 130, 66, ORA, RED); p.cloud(170, 120, 1.0); p.s([(-60, 520), (120, 500), (300, 526), (500, 500), (700, 526), (880, 500), (1060, 520), (1060, 820), (-60, 820)], BLU); p.b(484, 90, 28, 470, BRO); p.f([(470, 120), (470, 500), (210, 500)], RED); p.f([(404, 240), (440, 170), (470, 122), (470, 240)], WHI); p.f([(286, 400), (350, 316), (470, 316), (470, 400)], WHI); p.f([(526, 170), (526, 500), (760, 500)], PUR); p.o(596, 420, 44, YEL); p.f([(512, 92), (512, 40), (600, 66)], GRE)
    p.s([(200, 540), (500, 556), (820, 540), (740, 670), (500, 690), (280, 670)], BRO); p.s([(214, 566), (500, 584), (800, 566), (780, 606), (500, 622), (240, 606)], WHI); p.s([(-60, 660), (100, 630), (260, 670), (420, 640), (580, 676), (740, 640), (900, 670), (1060, 640), (1060, 820), (-60, 820)], GRE); p.s([(60, 610), (110, 570), (180, 580), (230, 556), (220, 620), (170, 626), (110, 636)], ORA); p.eye(108, 598, 8)
@page("snowman", "Snowman")
def snowman(p):
    p.sky(BLU); p.hill(560, 530, 570, WHI); p.f([(60, 600), (170, 440), (110, 450), (190, 330), (140, 340), (200, 220), (260, 340), (212, 330), (290, 450), (232, 440), (340, 600)], GRE); p.b(176, 596, 48, 56, BRO); p.star(200, 206, 40, YEL); p.o(500, 590, 160, WHI, 146); p.o(500, 400, 118, WHI); p.o(500, 244, 92, WHI)
    p.b(392, 158, 216, 30, BLA, 10); p.b(428, 50, 144, 116, BLA, 8); p.b(428, 124, 144, 34, RED); p.f([(500, 244), (606, 262), (500, 276)], ORA); p.eyes(500, 218, 36, 13); p.smile(496, 290, 34, 17); p.s([(410, 316), (500, 336), (590, 316), (596, 356), (500, 374), (404, 356)], RED); p.f([(540, 350), (600, 346), (616, 460), (556, 466)], RED); [p.o(500, y, 21, c) for y, c in ((424, PUR), (500, PUR), (580, PUR))]; p.line([(394, 400), (300, 340), (262, 350)], 14, "6b4430"); p.line([(606, 400), (700, 330), (740, 336)], 14, "6b4430"); p.line([(302, 342), (290, 300)], 11, "6b4430"); p.line([(698, 332), (706, 290)], 11, "6b4430")
    p.b(760, 440, 180, 150, RED); p.f([(736, 446), (850, 340), (964, 446)], BRO); p.b(820, 500, 60, 90, YEL); p.o(850, 420, 23, YEL); [p.o(x, y, 25, WHI) for x, y in ((80, 90), (330, 130), (700, 110), (900, 200), (800, 270), (60, 270))]
@page("flowers", "Flowers")
def flowers(p):
    p.sky(BLU); p.sun(870, 110, 54); p.b(-5, 640, 1010, 120, BRO); p.b(-5, 590, 1010, 60, GRE)
    for x, y, c, d, r in ((200, 300, RED, YEL, 74), (500, 220, PUR, ORA, 84), (800, 380, PIN, RED, 70)):
        p.l([(x, 640), (x - 8, 520), (x, y)], 26, GRE); p.s([(x, 580), (x + 40, 510), (x + 104, 490), (x + 74, 560)], GRE); p.s([(x, 560), (x - 40, 480), (x - 104, 460), (x - 74, 536)], GRE); [p.o(x + math.cos(i * math.tau / 6) * r, y + math.sin(i * math.tau / 6) * r, r * .62, c if i % 2 == 0 or x == 200 else WHI) for i in range(6)]; p.o(x, y, r * .6, d); p.eyes(x, y - 8, 15, 7); p.smile(x, y + 8, 14, 9, 5)
    p.s([(330, 690), (350, 660), (420, 656), (450, 690), (400, 704)], ORA); p.o(650, 170, 32, YEL, 24); p.o(666, 128, 25, WHI, 20); p.o(640, 126, 21, WHI, 24); p.line([(646, 150), (646, 192)], 7); p.line([(662, 152), (662, 188)], 7); p.eye(632, 166, 6)
@page("digger", "Digger")
def digger(p):
    p.sky(BLU); p.cloud(820, 100, 1.05); p.sun(110, 110, 50); p.hill(560, 520, 500, GRE); p.b(-5, 640, 1010, 120, BRO); p.s([(690, 660), (760, 560), (860, 530), (950, 590), (990, 660)], ORA); p.b(110, 330, 250, 210, YEL, 14); p.b(250, 210, 210, 330, YEL, 16); p.b(280, 240, 150, 140, BLU, 12); p.b(130, 360, 100, 60, BLA, 8); p.b(130, 270, 44, 64, GRA)
    p.l([(440, 440), (560, 260), (640, 170)], 66, YEL, 54); p.l([(640, 160), (750, 270), (800, 390)], 52, YEL, 44); p.o(640, 170, 37, GRA); p.s([(740, 380), (840, 370), (880, 460), (820, 530), (730, 500)], GRA)
    p.b(90, 540, 440, 120, BLA, 58); p.o(156, 600, 39, GRA); p.o(464, 600, 39, GRA); p.o(260, 612, 28, ORA); p.o(360, 612, 28, ORA); p.b(238, 430, 200, 34, RED); p.f([(590, 640), (630, 540), (670, 640)], ORA); p.f([(608, 596), (616, 574), (644, 574), (652, 596)], WHI)
@page("ice_cream", "Ice Cream")
def ice_cream(p):
    p.sky(YEL); p.sun(130, 130, 62, ORA, RED); p.f([(330, 420), (670, 420), (500, 740)], ORA); p.f([(400, 420), (470, 420), (560, 628), (534, 676)], BRO); p.f([(600, 420), (530, 420), (440, 628), (466, 676)], BRO); p.o(370, 350, 124, PIN); p.o(630, 350, 124, GRE); p.o(500, 220, 134, WHI); p.s([(376, 190), (400, 100), (500, 64), (600, 100), (624, 190), (580, 240), (540, 200), (500, 256), (460, 200), (420, 240)], BRO)
    p.b(310, 402, 380, 48, YEL, 22); p.o(500, 62, 44, RED); p.line([(504, 24), (530, 6)], 7); p.eyes(500, 268, 40, 13); p.smile(500, 294, 24, 15); [p.o(x, y, 23, c) for x, y, c in ((330, 320, PUR), (404, 372, RED), (600, 370, BRO), (676, 316, BRO), (330, 382, BLU))]; [p.b(x, y, 48, 24, c, 11) for x, y, c in ((430, 130, YEL), (530, 116, BLU), (546, 164, PIN))]; p.star(840, 170, 74, PIN); p.star(150, 460, 60, BLU, .2); p.star(860, 500, 66, PUR, .3); p.star(230, 640, 46, RED); p.star(780, 670, 44, GRE, .2)

# ---- Mystery pictures: nothing but squares, until it is painted
def grid(name, title, rows, key): GRIDS[name] = (title, rows, key)
grid("m_heart", "Heart", ["yyyyyyyyyyy", "yyrryyyrryy", "yrrrryrrrry", "yrprrrrrrry", "yrrrrrrrrry", "yyrrrrrrryy", "yyyrrrrryyy", "yyyyrrryyyy", "yyyyyryyyyy"], dict(y=YEL, r=RED, p=PIN))
grid("m_cat", "Cat", ["bbobbbbbobb", "bboobbboobb", "bbooooooobb", "bookoookoob", "booooooooob", "boowwpwwoob", "bbowwwwwobb", "bbbooooobbb", "ggggggggggg"], dict(b=BLU, o=ORA, k=BLA, p=PIN, w=WHI, g=GRE))
grid("m_rocket", "Rocket", ["kkkkkrkkkkyk", "kykkrrrkkkkk", "kkkkwwwkkkkk", "kkkkwbwkkykk", "kkkkwwwkkkkk", "kkkrwwwrkkkk", "kykrwwwrkkkk", "kkkrkokrkkyk", "kkkkkykkkkkk"], dict(k=BLA, r=RED, y=YEL, w=WHI, b=BLU, o=ORA))
grid("m_duck", "Duck", ["ssssssssssss", "ssssyyysssss", "sssyykyyssss", "ssooyyyyssss", "ssssyyyssssy", "sssyyyyyyyyy", "sssyyaaayyys", "ssssyyyyyyss", "bbbbbbbbbbbb"], dict(s=PIN, y=YEL, k=BLA, o=ORA, a=WHI, b=BLU))
grid("m_car", "Race Car", ["bbbbbbbbbbyy", "bbbbbbbbbbyy", "bbbbrrrbbbbb", "bbbrwwrrbbbb", "bbbrwwwrrbbb", "rrrrrrrrrrrb", "ryrrrrrrrryr"[:12], "rkkrrrrrkkrr", "gkkgggggkkgg"], dict(b=BLU, y=YEL, r=RED, w=WHI, k=BLA, g=GRA))
grid("m_dino", "Dinosaur", ["ooooooggggoo", "ooooooggkgoo", "ooooooggggoo", "ooooooggoooo", "goooogggggoo", "ggogggggoooo", "ogggggygoooo", "ooggggygoooo", "bbgbbbgbbbbb"], dict(o=ORA, g=GRE, k=BLA, y=YEL, b=BRO))

def raster(pts, w, h, k):
    f = cairo.ImageSurface(cairo.FORMAT_A8, w, h); c = cairo.Context(f); c.set_antialias(cairo.ANTIALIAS_NONE); c.scale(k, k); [c.line_to(*map(float, q)) for q in pts]; c.close_path(); c.set_source_rgba(1, 1, 1, 1); c.fill()
    return np.frombuffer(f.get_data(), np.uint8).reshape(h, f.get_stride())[:, :w] > 127
SHADES = {BLU: ["blue", "light blue", "dark blue"], RED: ["red", "dark red", "coral"], ORA: ["orange", "peach", "rust"], YEL: ["yellow", "light yellow", "gold"], GRE: ["green", "light green", "dark green"], PUR: ["purple", "lavender", "dark purple"],
    PIN: ["pink", "light pink", "rose"], BRO: ["brown", "tan", "dark brown"], BLA: ["black", "dark gray", "night blue"], GRA: ["gray", "silver", "steel blue"], WHI: ["white", "cream", "ice blue"]}
def split(ids, cols, kk, seed):
    """The same picture in many more pieces: rays behind it, patches on it, and two or three shades of every big paint."""
    rng = np.random.default_rng(seed); h, w = ids.shape; u = kk * kk; area = np.bincount(ids.ravel(), minlength=len(cols) + 1) / u; yy, xx = np.mgrid[:h, :w].astype(np.float32); yy /= kk; xx /= kk
    # Which paints get shades: the biggest ones, as long as there are pots for them
    tot = {}
    for i, c in enumerate(cols, 1):
        if area[i] > 5200: tot[c] = tot.get(c, 0) + area[i]
    pots = len(set(cols)); many = {}
    for c in sorted(tot, key=tot.get, reverse=True):
        if pots < 14: many[c] = 2; pots += 1
    for c in sorted(tot, key=tot.get, reverse=True):
        if pots < 14 and c in many: many[c] = 3; pots += 1
    out = np.zeros_like(ids); par, base, fix = [0], [None], [None]; n = 0
    for i, c in enumerate(cols, 1):
        me = ids == i
        if not me.any(): continue                                             # it went to a neighbor before
        bx = ndimage.find_objects(me.astype(np.int32))[0]; m = me[bx]; X, Y = xx[bx], yy[bx]
        if c not in many or area[i] < 5200: part = np.zeros(m.shape, np.int32)
        elif area[i] > 120000:   # what is behind everything: rays from the middle, a little bent
            a = np.arctan2(Y - 390, X - 500) + .12 * np.sin(np.hypot(X - 500, Y - 390) / 85); rad = np.hypot(X - 500, Y - 390); ray = np.floor((a + math.pi) / math.tau * 20).astype(np.int32) % 20; far = (rad > 330 + 24 * np.sin(a * 6)).astype(np.int32) + (rad > 480 + 20 * np.sin(a * 5)); tone = (ray + far) % 2; tone = np.where((far == 1) & (tone == 1) & (many[c] == 3), 2, tone); part = (ray * 3 + far) * 4 + tone
        elif many[c] == 2:       # two shades: a crooked checkerboard
            step = 84 if area[i] > 30000 else 68; t0 = .35 + (i % 5) * .16; A = X * math.cos(t0) + Y * math.sin(t0) + 9 * np.sin(Y / 31 + i); B = Y * math.cos(t0) - X * math.sin(t0) + 9 * np.sin(X / 37 + i); A = np.floor(A / step).astype(np.int32) + 100; B = np.floor(B / (step * .86)).astype(np.int32) + 100; part = (A * 300 + B) * 4 + (A + B) % 2
        else:                    # everything else: patches around points that keep their distance
            step = 80 if area[i] > 30000 else 66; ys, xs = np.nonzero(m); pts = []
            for q in rng.permutation(len(ys))[:3000]:
                v = (X[ys[q], xs[q]], Y[ys[q], xs[q]])
                if all((v[0] - z[0]) ** 2 + (v[1] - z[1]) ** 2 > step * step for z in pts): pts.append(v)
            wob = 7 * np.sin(Y / 17 + i), 7 * np.sin(X / 19 + i); D = np.stack([(X + wob[0] - a) ** 2 + (Y + wob[1] - b) ** 2 for a, b in pts]); part = D.argmin(0).astype(np.int32) * 4 + 3
        for v in np.unique(part[m]):
            lab, k = ndimage.label(m & (part == v))
            for j in range(1, k + 1): n += 1; t = out[bx]; t[lab == j] = n; par.append(i); base.append(c); fix.append(None if c not in many or area[i] < 5200 or v % 4 == 3 else int(v % 4))
    # Slivers join a neighbor from the same part of the picture
    while True:
        done = True
        for i, bx in enumerate(ndimage.find_objects(out), 1):
            if bx is None: continue
            y0, x0 = max(0, bx[0].start - 4), max(0, bx[1].start - 4); t = out[y0:bx[0].stop + 4, x0:bx[1].stop + 4]; m = t == i
            if ndimage.distance_transform_edt(np.pad(m, 1)).max() / kk >= 16: continue
            ring = t[ndimage.binary_dilation(m, iterations=3) & ~m]; ring = ring[np.array([par[q] == par[i] for q in ring], bool)] if len(ring) else ring
            if len(ring): t[m] = np.bincount(ring).argmax(); done = False
        if done: break
    # Neighbors get different shades. Two that end up the same become one piece.
    near = {i: set() for i in np.unique(out)}
    for a, b in ((out[:, :-1], out[:, 1:]), (out[:-1], out[1:])):
        d = a != b
        for p, q in np.unique(np.stack([a[d], b[d]], 1), axis=0): near[p].add(q); near[q].add(p)
    shade = {}
    for i in near:
        if fix[i] is not None: shade[i] = SHADES[base[i]][fix[i]]
    for i in sorted((q for q in near if q not in shade), key=lambda q: -len(near[q])):
        opts = SHADES[base[i]][:many.get(base[i], 1)]; hits = {o: sum(shade.get(q) == o for q in near[i]) for o in opts}; low = min(hits.values()); shade[i] = [o for o in opts if hits[o] == low][int(rng.integers(sum(v == low for v in hits.values())))]
    fin = np.zeros_like(out); cc = []; k0 = 0; names = sorted(set(shade.values())); code = np.zeros(max(near) + 1, np.int32)
    for i in near: code[i] = names.index(shade[i]) + 1
    key = code[out] * 1000 + np.array(par)[out]
    for v in np.unique(key):
        lab, k = ndimage.label(key == v)
        for j in range(1, k + 1): k0 += 1; fin[lab == j] = k0; cc.append(names[v // 1000 - 1])
    # The last specks, where two patches only touched at a corner
    while True:
        done = True
        for i, bx in enumerate(ndimage.find_objects(fin), 1):
            if bx is None: continue
            y0, x0 = max(0, bx[0].start - 4), max(0, bx[1].start - 4); t = fin[y0:bx[0].stop + 4, x0:bx[1].stop + 4]; m = t == i
            if ndimage.distance_transform_edt(np.pad(m, 1)).max() / kk >= 14.6: continue
            ring = t[ndimage.binary_dilation(m, iterations=3) & ~m]; same = [q for q in np.unique(ring) if cc[q - 1] == cc[i - 1]]; t[m] = same[0] if same else np.bincount(ring).argmax(); done = False
        if done: break
    return fin, cc
def make(name):
    small = name.endswith("_x"); full, name = name, name.removesuffix("_x")
    kk = K * S; w, h = int(W * kk), int(H * kk); inks = []
    if name in PAGES:
        title, f = PAGES[name]; p = Page(); f(p); inks = p.ink; stack = np.zeros((h, w), np.int32); paint = [s[1] for s in p.shapes]
        for i, (pts, c) in enumerate(p.shapes): stack[raster(pts, w, h, kk)] = i
        # Shapes of the same paint that touch are one piece, unless a line between them says something: here a line always does
        ids = np.zeros((h, w), np.int32); cols = []; n = 0
        for i in np.unique(stack):
            lab, m = ndimage.label(stack == i)
            for j in range(1, m + 1): n += 1; ids[lab == j] = n; cols.append(paint[i])
        # Slivers go to the neighbor with the longest border
        while True:
            tiny = None
            for i, box_ in enumerate(ndimage.find_objects(ids), 1):
                if box_ is None: continue
                y0, x0 = max(0, box_[0].start - 4), max(0, box_[1].start - 4); part = ids[y0:box_[0].stop + 4, x0:box_[1].stop + 4]; me = np.pad(part == i, 1); r = ndimage.distance_transform_edt(me).max() / kk
                if r < 15: tiny = (i, y0, x0, part, me[1:-1, 1:-1]); break
            if tiny is None: break
            i, y0, x0, part, me = tiny; ring = part[ndimage.binary_dilation(me, iterations=3) & ~me]; same = [q for q in np.unique(ring) if cols[q - 1] == cols[i - 1]]
            part[me] = same[0] if same else np.bincount(ring).argmax()
    else:
        title, rows, key = GRIDS[name]; R, C = len(rows), len(rows[0]); ids = np.zeros((h, w), np.int32); cols = []
        for a, row in enumerate(rows):
            for b, q in enumerate(row): cols.append(key[q]); ids[h * a // R:h * (a + 1) // R, w * b // C:w * (b + 1) // C] = len(cols)
    if small: ids, cols = split(ids, cols, kk, zlib.crc32(name.encode()))
    name = full
    use = np.unique(ids); again = np.zeros(ids.max() + 1, np.int32); again[use] = np.arange(1, len(use) + 1); ids = again[ids]; cols = [cols[u - 1] for u in use]; assert len(cols) < 250, name
    pieces = []
    for i, bx in enumerate(ndimage.find_objects(ids), 1):
        me = np.pad(ids[bx] == i, 1); d = ndimage.distance_transform_edt(me); free = d.copy()
        for ink in inks:                                                   # the number keeps away from eyes and smiles
            if ink[0] == "dot": spots = [(ink[1], ink[2], ink[3] + 4)]
            else: spots = [(x, y, ink[2] / 2 + 4) for x, y in ink[1]]
            yy, xx = np.ogrid[:me.shape[0], :me.shape[1]]
            for x, y, r in spots: d = np.minimum(d, np.maximum(0, np.hypot(xx + bx[1].start - 1 - x * kk, yy + bx[0].start - 1 - y * kk) - r * kk))
        # The roomiest spot, and how wide the piece is there: long sums like a wide place
        tag = d.max() / kk < 17 and free.max() > d.max()                      # no room beside the face: a tag on top of it
        if tag: d = free
        best, at = -1, None
        for y, x in zip(*np.where(d > d.max() * .72)) if (d > d.max() * .72).sum() < 4000 else [np.unravel_index(v, d.shape) for v in np.argsort(d.ravel())[-4000:][::9]]:
            v = d[y, x]
            if v > best: best, at = v, (y, x)
        pieces.append([cols[i - 1], round((at[1] + bx[1].start - 1) / kk), round((at[0] + bx[0].start - 1) / kk), round(best / kk, 1), int(me.sum() / kk / kk), int(tag)])
    thick = 2.3 if small else 3.1 if name in PAGES else 1.7; e = np.zeros((h, w), bool); e[:, 1:] |= ids[:, 1:] != ids[:, :-1]; e[1:] |= ids[1:] != ids[:-1]; d = ndimage.distance_transform_edt(~e) / kk
    wob = ndimage.gaussian_filter(np.random.default_rng(3).normal(size=(h, w)).astype(np.float32), 22); wob /= wob.std(); a = np.clip((thick + wob * .45 - d) * 1.6 + .5, 0, 1).astype(np.float32); out = np.zeros((h, w, 4), np.float32); out[..., :3] = (42, 38, 34); out[..., 3] = a
    f = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); c = cairo.Context(f); c.scale(kk, kk); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND)
    for q in inks:
        col = q[-1]; c.set_source_rgba(*(int(col[i:i + 2], 16) / 255 for i in (0, 2, 4)), 1)
        if q[0] == "dot": c.save(); c.translate(q[1], q[2]); c.scale(q[3], q[4]); c.arc(0, 0, 1, 0, math.tau); c.restore(); c.fill()
        else: c.set_line_width(q[2]); [c.line_to(*map(float, v)) for v in q[1]]; c.stroke()
    m = np.frombuffer(f.get_data(), np.uint8).reshape(h, w, 4).astype(np.float32); ma = m[..., 3:] / 255; rgb = m[..., 2::-1]; A = ma + out[..., 3:] * (1 - ma); out[..., :3] = (rgb + out[..., :3] * out[..., 3:] * (1 - ma)) / np.maximum(A, 1e-4); out[..., 3:] = A * 255
    out[..., :3] = np.where(A > .002, out[..., :3], (42, 38, 34)); size = (int(W * K), int(H * K)); im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize(size, Image.BOX); im.save(ROOT / f"art/color/{name}.png"); im.resize((420, 315), Image.BOX).save(ROOT / f"art/color/{name}_small.png")
    buf = io.BytesIO(); Image.fromarray(ids[2::4, 2::4].astype(np.uint8)).save(buf, "PNG", optimize=True)
    return name, dict(title=title, small=small, grid=name in GRIDS, pieces=pieces, map=base64.b64encode(buf.getvalue()).decode())
if __name__ == "__main__":
    EVERY = list(PAGES) + list(GRIDS) + [n + "_x" for n in PAGES]; names = sys.argv[1:] or EVERY; at = ROOT / "data/color.json"; old = json.loads(at.read_text()) if at.exists() else {}
    with ProcessPoolExecutor(2) as ex:
        for n, d in ex.map(make, names): old[n] = d; print(n, len(d["pieces"]), "pieces", len({q[0] for q in d["pieces"]}), "paints", "smallest", min(q[3] for q in d["pieces"]))
    at.write_text(json.dumps({n: old[n] for n in EVERY if n in old}, separators=(",", ":")))
