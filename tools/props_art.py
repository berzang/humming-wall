"""Paints the things that stand in the rooms: camp fire, graves, tables, lever, crystal with people in it, spikes and planks of the mine."""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from painter import CRYSTAL, INK, MASK, Paint

WOOD = [(46, 28, 28), (84, 54, 40), (124, 82, 54), (170, 118, 74)]
STONE = [(40, 38, 52), (72, 70, 88), (112, 110, 130), (156, 156, 174)]
IRON = [(34, 32, 46), (68, 66, 84), (112, 112, 132), (176, 178, 196)]
PAPER = [(150, 128, 98), (206, 186, 146), (240, 226, 190)]
FIRE = [(150, 34, 26), (226, 88, 34), (252, 164, 56), (255, 226, 122), (255, 250, 214)]
EVIL = [(48, 6, 26), (112, 16, 44), (190, 38, 62), (244, 96, 96), (255, 204, 190)]
FUR = [(76, 54, 46), (120, 88, 66), (168, 130, 98), (214, 186, 152)]


class Sheet(Paint):
    """A small picture, (0, 0) is the middle of its lower edge."""

    def __init__(self, w, h, seed=3):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        self.yy, self.xx = np.mgrid[0:h, 0:w]
        self.rough = np.random.default_rng(seed).random((h, w))

    size = 1.0

    def at(self, p):
        return self.w // 2 + p[0] * self.size, self.h - 1 + p[1] * self.size

    def limb(self, p, q, r0, r1, ramp, light=-0.6):
        super().limb(p, q, r0 * self.size, r1 * self.size, ramp, light)

    def mask(self, points):
        im = Image.new("L", (self.w, self.h))
        ImageDraw.Draw(im).polygon([self.at(p) for p in points], fill=255)
        return np.array(im) > 0

    def block(self, x, y, w, h, ramp, light=0.62):
        """A plank or stone block: light upper edge, dark lower edge. (x, y): upper left corner."""
        m = self.mask([(x, y), (x + w - 1, y), (x + w - 1, y + h - 1), (x, y + h - 1)])
        self.outlined(grow(m), m)
        top = self.at((x, y))[1]
        k = (self.yy - top) / max(h, 1)
        self.fill(m, light + 0.22 - k * 0.4, ramp, 0.5)

    def done(self):
        return Image.fromarray(self.a)


def grow(m):
    g = m.copy()
    g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    return g


def campfire(i):
    """Logs in a ring of stones, the flame is different in each of the four pictures."""
    p = Sheet(48, 44)
    rnd = random.Random(i * 7 + 2)
    for a, b in (((-13, -3), (9, -8)), ((13, -3), (-9, -8)), ((-9, -2), (10, -3))):
        p.limb(a, b, 2.4, 2.0, WOOD)
    for x, tall, wide in ((-6, 15, 4.0), (6, 14, 4.0), (0, 27, 6.4), (-3, 20, 4.6), (4, 19, 4.4)):
        tall += rnd.uniform(-3, 4)
        sway = rnd.uniform(-2.5, 2.5)
        for layer, (k, tone) in enumerate(((1.0, 0.25), (0.72, 0.5), (0.44, 0.78))):
            m = p.mask([(x - wide * k, -5), (x - wide * k * 0.8, -5 - tall * 0.42 * k), (x + sway * k, -5 - tall * k), (x + wide * k * 0.8, -5 - tall * 0.38 * k), (x + wide * k, -5)])
            p.fill(m, tone, FIRE, 0.35)
    for _ in range(4):  # sparks
        p.dot(rnd.uniform(-10, 10), -rnd.uniform(22, 38), FIRE[rnd.randrange(2, 4)], 1, 1)
    for x in (-17, -11, -4, 4, 11, 17):
        p.limb((x - 1, -1.5), (x + 1, -1.5), 3.0, 2.8, STONE)
    return p.done()


def hares():
    """Two hares hang on a stick: dinner."""
    p = Sheet(38, 34)
    for x in (-14, 14):
        p.limb((x, 0), (x, -22), 1.3, 1.1, WOOD)
        p.limb((x, -22), (x - 3, -27), 1.1, 0.7, WOOD)
        p.limb((x, -22), (x + 3, -27), 1.1, 0.7, WOOD)
    p.limb((-17, -24), (17, -24), 1.1, 1.1, WOOD)
    for x in (-6, 6):
        p.limb((x, -24), (x, -20), 0.6, 0.6, PAPER)
        p.limb((x - 1, -20), (x - 1, -17), 0.9, 1.0, FUR)
        p.limb((x + 1, -20), (x + 1, -17), 0.9, 1.0, FUR)
        p.limb((x, -16), (x, -10), 2.6, 3.0, FUR)
        p.limb((x, -7), (x, -6), 2.1, 1.9, FUR)
        p.limb((x - 1, -5), (x - 2, -1), 0.9, 0.7, FUR)
        p.limb((x + 1, -5), (x + 2, -1), 0.9, 0.7, FUR)
        p.dot(x + 1, -7, INK)
    return p.done()


def grave():
    p = Sheet(38, 38)
    m = p.mask([(-10, -2), (-10, -24), (-7, -30), (0, -33), (7, -30), (10, -24), (10, -2)])
    p.outlined(grow(m), m)
    p.fill(m, 0.78 - (p.xx - p.w / 2 + 10) / 34 - (p.yy / p.h) * 0.18, STONE, 0.9)
    p.limb((-0.5, -28), (-0.5, -20), 0.8, 0.8, [STONE[0], STONE[0]])
    p.limb((-3.5, -25), (2.5, -25), 0.8, 0.8, [STONE[0], STONE[0]])
    for y, w in ((-16, 6), (-13, 4), (-10, 5)):
        for x in range(-w, w):
            if (x * 7 + y) % 5:
                p.dot(x, y, STONE[0])
    for x, y in ((8, -20), (7, -19), (7, -18), (6, -17), (7, -16)):  # a crack
        p.dot(x, y, INK)
    for x in range(-10, -5):
        for y in range(-8 - (x % 3) * 2, -1):
            if (x + y) % 3:
                p.dot(x, y, (66, 104, 66) if (x + y) % 2 else (44, 74, 56))
    for x in range(-17, 18, 3):  # the hump of earth
        p.limb((x, -1), (x + 1, -1), 2.6 - abs(x) / 14, 2.4 - abs(x) / 14, [(38, 24, 28), (62, 42, 38), (90, 62, 48)])
    return p.done()


def coffin():
    p = Sheet(60, 24)
    m = p.mask([(-27, -2), (-28, -10), (-24, -17), (24, -17), (28, -10), (27, -2)])
    p.outlined(grow(m), m)
    p.fill(m, 0.7 - (p.yy / p.h) * 0.3, WOOD, 0.8)
    for y in (-13, -7):
        for x in range(-26, 27):
            p.dot(x, y, WOOD[0])
    for x in (-22, -9, 5, 19):
        p.dot(x, -15, IRON[3], 2, 2)
        p.dot(x + 3, -5, IRON[2], 2, 2)
    p.limb((0, -15), (0, -4), 0.8, 0.8, IRON)
    p.limb((-3, -12), (3, -12), 0.8, 0.8, IRON)
    return p.done()


def table(kind):
    p = Sheet(56, 40)
    for x in (-19, 16):
        p.block(x, -14, 4, 14, WOOD, 0.4)
    p.block(-17, -8, 34, 2, WOOD, 0.3)
    p.block(-23, -18, 46, 4, WOOD, 0.7)
    if kind == "meal":  # two bowls, bread, a candle
        for x in (-14, 2):
            p.limb((x - 3, -20), (x + 3, -20), 1.8, 1.8, [(92, 60, 48), (140, 96, 66), (188, 140, 96)])
            p.limb((x - 2, -22), (x + 2, -22), 0.7, 0.7, [(160, 96, 48), (206, 138, 66)])
            p.dot(x - 1, -26, (190, 190, 210), 1, 2)
            p.dot(x + 1, -28, (150, 150, 176), 1, 2)
        p.limb((-6, -20), (-4, -20), 1.7, 1.5, [(120, 74, 44), (178, 118, 66), (220, 166, 104)])
        candle(p, 14, -19)
    else:  # the thick book, ink and a feather
        p.block(-13, -21, 24, 3, [(66, 18, 28), (112, 32, 38), (150, 52, 46)], 0.6)
        for side in (-1, 1):
            m = p.mask([(-1, -22), (-1 + side * 11, -23), (-1 + side * 11, -25), (-1 + side * 5, -26), (-1, -24)])
            p.outlined(grow(m), m)
            p.fill(m, 0.85, PAPER, 0.3)
            for k in range(3):
                p.dot(-1 + side * (3 + k * 3), -24, (96, 78, 74), 2, 1)
        p.block(14, -23, 5, 5, [(18, 18, 34), (38, 40, 66), (74, 78, 110)])
        p.limb((16, -24), (20, -33), 0.7, 1.4, [(150, 156, 176), (206, 210, 224), (250, 250, 255)])
        candle(p, -19, -19)
    return p.done()


def candle(p, x, y):
    p.limb((x, y), (x, y - 6), 1.5, 1.4, PAPER)
    p.dot(x, y - 8, INK)
    p.limb((x, y - 9), (x, y - 12), 1.3, 0.4, FIRE[2:])


def shoe():
    p = Sheet(20, 16)
    red = [(76, 22, 28), (132, 42, 40), (184, 72, 58), (222, 120, 90)]
    m = p.mask([(-6, -2), (-6, -11), (-1, -11), (0, -6), (6, -5), (7, -2)])
    p.outlined(grow(m), m)
    p.fill(m, 0.75 - (p.yy / p.h) * 0.3, red, 0.5)
    for x in range(-6, 0):
        p.dot(x, -11, PAPER[2])
    for x in range(-6, 8):
        p.dot(x, -1, (44, 26, 26))
    for y in (-8, -6):
        p.dot(-2, y, PAPER[1], 2, 1)
    return p.done()


def glove():
    """Runa's long leather glove, lying on the ground."""
    p = Sheet(26, 14)
    leather = [(52, 32, 38), (92, 58, 54), (134, 88, 70), (178, 126, 92)]
    p.limb((-9, -3), (1, -3), 2.6, 2.2, leather)
    p.limb((1, -3), (4, -3), 2.6, 2.4, leather)
    for x, y in ((9, -5), (10, -3), (9, -2)):
        p.limb((4, -3), (x, y), 1.3, 0.8, leather)
    p.limb((3, -4), (5, -8), 1.2, 0.8, leather)
    for y in range(-6, -1):
        p.dot(-10, y, (206, 170, 112))
    for x in (-7, -5, -3):
        p.dot(x, -4, (206, 170, 112))
    return p.done()


def arch():
    """The wedding arch: two birch poles, white cloth, leaves and flowers. The two stand under it at the end."""
    p = Sheet(116, 88, 11)
    rnd = random.Random(7)
    birch = [(86, 74, 78), (150, 138, 134), (206, 198, 188), (240, 234, 222)]
    top = [(-44 + i * 4, -62 - 15 * math.sin(math.pi * i / 22)) for i in range(23)]
    for x in (-44, 44):
        p.limb((x, 0), (x, -62), 2.4, 2.0, birch)
        for y in range(-58, -2, 7):
            p.dot(x - 1 + (y // 7) % 3, y, (70, 58, 64), 2, 1)
    for a, b in zip(top, top[1:]):
        p.limb(a, b, 2.0, 2.0, birch)
    cloth = [(150, 142, 160), (198, 192, 204), (232, 228, 234), (252, 250, 252)]
    def drape(points, folds):
        m = p.mask(points)
        p.outlined(grow(m), m)
        x = (p.xx - p.w / 2)
        p.fill(m, 0.72 + 0.22 * np.sin(x * folds + p.yy * 0.25), cloth, 0.25)

    for side in (-1, 1):   # cloth hangs from the poles
        drape([(side * 45, -63), (side * 34, -61), (side * 37, -50), (side * 42, -38), (side * 46, -34)], 1.1)
    bow = [(-40 + i * 4, -62 + 9 * math.sin(math.pi * i / 20)) for i in range(21)]
    drape(bow + [(x, y + 5 + 4 * math.sin(math.pi * i / 20)) for i, (x, y) in reversed(list(enumerate(bow)))], 0.55)
    leaf = [(30, 52, 42), (52, 88, 58), (86, 128, 72), (132, 170, 96)]
    spots = [(x + rnd.uniform(-3, 3), y + rnd.uniform(-4, 3)) for x, y in top for _ in range(3)]
    spots += [(side * 44 + rnd.uniform(-3, 3), -rnd.uniform(34, 62)) for side in (-1, 1) for _ in range(9)]
    for x, y in spots:
        p.limb((x, y), (x + rnd.uniform(-4, 4), y + rnd.uniform(-3, 3)), 2.0, 0.8, leaf)
    for i, (x, y) in enumerate(spots):
        if i % 3 == 0:
            c = [((252, 244, 236), (250, 200, 90)), ((232, 110, 106), (255, 214, 150)), ((244, 176, 184), (250, 230, 160))][i // 3 % 3]
            for dx, dy in ((0, -2), (-2, 0), (2, 0), (0, 2), (0, 0)):
                p.dot(x + dx, y + dy, c[0] if (dx, dy) != (0, 0) else c[1], 2, 2)
    return p.done()


def lever(up):
    p = Sheet(36, 30)
    tip = (-11, -21) if up else (11, -21)
    p.limb((0, -4), tip, 1.7, 1.3, WOOD)
    p.limb((tip[0], tip[1]), (tip[0] * 1.08, tip[1] - 1), 3.2, 3.0, [(90, 20, 28), (160, 38, 40), (222, 82, 62), (255, 170, 130)])
    m = p.mask([(-9, 0), (-7, -6), (7, -6), (9, 0)])
    p.outlined(grow(m), m)
    p.fill(m, 0.75 - (p.yy - p.h + 8) / 14, IRON, 0.5)
    p.limb((-1, -4), (1, -4), 2.0, 2.0, IRON)
    return p.done()


def crystal_wall(hits):
    """Crystal that has grown over a tunnel (32 x 48). Somebody is in it. Every stroke of the pick leaves cracks."""
    p = Sheet(40, 56, 5)
    rnd = random.Random(3)
    back = p.mask([(-15, 0), (-15, -48), (15, -48), (15, 0)])
    p.fill(back, 0.2, CRYSTAL, 0.8)
    spots = [(-13 + (i * 5 % 9) * 3.3, 1 - (i % 4) * 11, rnd.uniform(-0.45, 0.45), rnd.uniform(18, 30), rnd.uniform(4, 6.5)) for i in range(22)]
    for x, y, a, l, w in sorted(spots, key=lambda s: s[1]):
        p.splinter((x, y), -math.pi / 2 + a, min(l, 50 + y), w, dark=rnd.random() * 0.25)
    colors = {"#": CRYSTAL[1], "k": CRYSTAL[0], "c": (176, 224, 242), "d": (108, 168, 210)}
    for j, row in enumerate(MASK.strip("\n").split("\n")):
        for i, c in enumerate(row + row[::-1]):
            if c != ".":
                p.dot(-8 + i * 2, -36 + j * 2, colors[c], 2, 2)
    for k in range(hits):
        x, y = (-7, -40) if k == 0 else (6, -22)
        for a in range(0, 360, 45):
            cx, cy = x, y
            for s in range(rnd.randrange(5, 12)):
                p.dot(cx, cy, (250, 255, 255))
                cx += math.cos(math.radians(a)) + rnd.uniform(-0.5, 0.5)
                cy += math.sin(math.radians(a)) + rnd.uniform(-0.5, 0.5)
    return p.done()


def tobin(heart):
    """Tobin, grown into the wall. After he has given his piece the light is gone."""
    p = Sheet(78, 70, 9)
    p.size = 0.72  # as big as Aren
    rnd = random.Random(11)
    dull = 0.0 if heart else 0.3
    for i in range(21):
        k = (i * 8) % 21 - 10
        x = k * 4.3
        p.splinter((x, 2), -math.pi / 2 + k * 0.045 + rnd.uniform(-0.05, 0.05), 84 - abs(k) * 5.2 + rnd.uniform(-9, 7), 6.2, dark=0.12 + dull + rnd.random() * 0.16)
    skin = [(76, 120, 158), (124, 176, 206), (176, 220, 236), (226, 246, 250)] if heart else [(46, 70, 96), (70, 100, 130), (96, 130, 158), (128, 160, 182)]
    hair = [(70, 88, 112), (112, 134, 158), (164, 184, 200)] if heart else [(44, 54, 72), (64, 78, 98), (90, 106, 126)]
    p.limb((-13, -12), (-9, -28), 4.0, 4.6, skin)          # shoulders and folded arms
    p.limb((13, -12), (9, -28), 4.0, 4.6, skin)
    m = p.mask([(-10, 0), (-13, -26), (-6, -33), (6, -33), (13, -26), (10, 0)])
    p.fill(m, 0.6 - np.abs(p.xx - p.w / 2) / 40, skin, 0.5)
    p.limb((-13, -14), (3, -12), 3.0, 2.8, skin)
    p.limb((13, -10), (-3, -9), 3.0, 2.8, skin)
    p.limb((0, -34), (0, -38), 3.6, 3.6, skin)
    m = p.mask([(-9, -40), (-10, -52), (-7, -59), (0, -61), (7, -59), (10, -52), (9, -40), (5, -34), (-5, -34)])
    p.outlined(grow(m), m)
    p.fill(m, 0.86 - (p.xx - p.w / 2 + 10) / 38, skin, 0.4)
    hair_m = p.mask([(-10, -50), (-11, -58), (-6, -64), (3, -65), (10, -60), (11, -50), (7, -57), (-6, -57)])
    p.fill(hair_m, 0.6, hair, 0.9)
    beard = p.mask([(-9, -46), (-8, -36), (-4, -28), (0, -25), (4, -28), (8, -36), (9, -46), (5, -42), (-5, -42)])
    p.fill(beard, 0.62 - (p.yy - 50) / 80, hair, 0.9)
    for x in (-6, 3):
        p.dot(x, -52, hair[0], 4, 1)
        p.dot(x, -50, INK if heart else hair[0], 3, 2 if heart else 1)
        if heart:
            p.dot(x + 1, -50, (240, 252, 255), 1, 1)
    p.dot(-1, -48, skin[0], 2, 4)
    p.dot(-3, -41, (40, 60, 84), 6, 1)
    if heart:
        for a, l in ((-1.57, 11), (1.57, 8), (-0.5, 6), (3.6, 6)):
            p.splinter((0, -20), a, l, 2.8)
        p.glow(0, -20, 22, (170, 230, 255), 0.7)
    return p.done()


def spikes():
    """The spikes of the mine: red crystal. Blue is people, red is danger."""
    p = Sheet(18, 20, 2)
    for x, a, l, w in ((-6, -0.16, 12, 2.6), (6, 0.2, 13, 2.8), (0, 0.02, 18, 3.4), (-3, 0.12, 10, 2.2), (4, -0.1, 9, 2.0)):
        p.splinter((x, 1), -math.pi / 2 + a, l, w, EVIL)
    return Image.fromarray(p.a[:, 1:17])


def plank():
    """One tile of a wooden walkway in the mine."""
    p = Sheet(16, 10, 6)
    im = p.a
    for y in range(1, 7):
        for x in range(16):
            tone = WOOD[3] if y == 1 else (WOOD[2] if y < 4 else WOOD[1])
            if x in (7, 15) or (x * 5 + y * 3) % 17 == 0:
                tone = WOOD[1] if y == 1 else WOOD[0]
            im[y, x] = tone + (255,)
    im[0], im[7] = INK + (255,), INK + (255,)
    for x in (3, 11):
        im[2, x] = IRON[3] + (255,)
    return p.done()


def save(folder):
    fire = Image.new("RGBA", (48 * 4, 44))
    for i in range(4):
        fire.paste(campfire(i), (i * 48, 0))
    everything = {"campfire": fire, "hares": hares(), "grave": grave(), "coffin": coffin(), "table": table("meal"), "ledger": table("book"), "shoe": shoe(),
                  "glove": glove(), "wedding_arch": arch(), "lever_up": lever(True), "lever_down": lever(False), "crystal_wall_0": crystal_wall(0), "crystal_wall_1": crystal_wall(1),
                  "crystal_wall_2": crystal_wall(2), "tobin": tobin(True), "tobin_dark": tobin(False), "mine_spikes": spikes(), "mine_plank": plank()}
    for name, im in everything.items():
        im.save(os.path.join(folder, name + ".png"))
    return everything
