"""The car wash in Siren City."""
import math
from picbox import *
@pic("sponge")
def sponge(p):
    p.b(24, 84, 208, 112, "e9b23b", r=18); p.b(24, 164, 208, 36, "4e7f4b", r=10)
    for x, y, r in ((58, 112, 10), (96, 134, 13), (142, 108, 9), (178, 138, 14), (208, 108, 8), (120, 100, 6), (66, 146, 7), (152, 150, 7)): p.o(x, y, r, r * .8, "b9822a", 0)
    for x, y, r in ((50, 78, 26), (88, 62, 32), (130, 72, 24), (168, 58, 30), (206, 78, 22)): p.o(x, y, r, r, CREAM); p.o(x - r * .3, y - r * .3, r * .26, r * .26, "b4d6e4", 0)
@pic("sprayer")
def sprayer(p):
    p.l([(188, 246), (206, 206), (182, 176), (176, 140)], 16, RED)
    p.f([(148, 112), (200, 96), (216, 176), (168, 186)], "2f5d8a"); p.b(92, 78, 120, 44, YELLOW, r=8); p.b(66, 84, 34, 32, DARK, r=5); p.l([(146, 122), (138, 152), (152, 158)], 9, DARK)
    for a in (-24, -8, 8, 24):
        c, s = math.cos(math.radians(180 + a)), math.sin(math.radians(180 + a)); p.l([(58 + c * 6, 100 + s * 6), (58 + c * 48, 100 + s * 48)], 8, "8fc0e0")
@pic("carwash")
def carwash(p):
    p.b(18, 40, 220, 40, YELLOW, r=6)
    for i, c in enumerate((RED, "4e7f4b", "2f5d8a", RED, "4e7f4b")): p.o(42 + i * 43, 60, 11, 11, c)
    for x, c, d in ((18, "2f5d8a", "8fc0e0"), (188, RED, "f0a08c")):
        p.b(x, 84, 50, 148, c, r=8)
        for k in range(5): p.b(x - 4 + (k % 2) * 8, 94 + k * 27, 50, 14, d, r=4, sh=0)
    p.b(82, 158, 92, 48, RED, r=8); p.f([(94, 160), (106, 124), (150, 124), (162, 160)], "8fc0e0"); p.o(104, 208, 16, 16, DARK); p.o(152, 208, 16, 16, DARK); p.o(104, 208, 6, 6, CREAM, 0); p.o(152, 208, 6, 6, CREAM, 0)
    for x, y, r in ((92, 104, 12), (126, 96, 15), (160, 106, 11)): p.o(x, y, r, r, CREAM)
@pic("steering")
def steering(p):
    p.o(128, 128, 104, 104, DARK); p.o(128, 128, 78, 78, CREAM, 0); p.b(44, 114, 168, 28, DARK, r=5, sh=0); p.b(114, 128, 28, 92, DARK, r=5, sh=0); p.o(128, 128, 32, 32, RED)
