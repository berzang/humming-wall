"""Paints Morvath's throne hall (768 x 384, one picture for the whole room). The big window is a hole: the sky is behind it."""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

import painter as king

W, H, FLOOR = 768, 384, 352
STONE = [(13, 11, 22), (22, 19, 35), (33, 29, 50), (47, 42, 68), (68, 62, 92)]
IRON = [(18, 15, 26), (38, 34, 50), (70, 64, 84)]


def arch(cx, half, top, bottom):
    """A pointed arch as polygon."""
    pts = [(cx - half, bottom)]
    spring = top + half * 1.25
    for i in range(13):
        t = i / 12
        pts.append((cx - half * math.cos(t * math.pi / 2) ** 0.85, spring - (spring - top) * math.sin(t * math.pi / 2) ** 1.15))
    right = [(2 * cx - x, y) for x, y in reversed(pts)]
    return pts + right


def area(points):
    im = Image.new("L", (W, H))
    ImageDraw.Draw(im).polygon(points, fill=255)
    return np.array(im) > 0


def grow(m, n):
    for _ in range(n):
        g = m.copy()
        g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
        m = g
    return m


class Hall(king.Paint):
    def __init__(self):
        self.a = np.zeros((H, W, 4), np.uint8)
        self.lean, self.squash = 0.0, 1.0
        self.yy, self.xx = np.mgrid[0:H, 0:W]
        self.rough = np.random.default_rng(8).random((H // 2 + 1, W // 2 + 1)).repeat(2, 0).repeat(2, 1)[:H, :W]

    def at(self, p):
        return p

    def mask(self, points):
        return area(points)

    def stones(self, m, light, bw=26, bh=13):
        row = self.yy // bh
        shift = (row % 2) * (bw // 2)
        col = (self.xx + shift) // bw
        tone = light + (np.sin(col * 12.9 + row * 78.2) * 43758.5 % 1 - 0.5) * 0.14
        ix, iy = (self.xx + shift) % bw, self.yy % bh
        tone = np.where((ix < 2) | (iy < 2), tone + 0.09, tone)
        tone = np.where((ix >= bw - 2) | (iy >= bh - 2), tone - 0.17, tone)
        self.fill(m, tone, STONE, 0.45)


def splinters(h, rnd, spots):
    for x, y, a, l, w, d in spots:
        h.splinter((x, y), a, l, w, dark=d)


def build():
    h, rnd = Hall(), random.Random(12)
    everywhere = np.ones((H, W), bool)
    far = np.hypot((h.xx - 384) / 420, (h.yy - 190) / 330)
    h.stones(everywhere, 0.5 - far * 0.42)

    # --- niches: people in crystal on the left, the lamp of the hall on the right
    for cx in (154, 616):
        hole = area(arch(cx, 58, 84, 214))
        h.fill(grow(hole, 9) & ~hole, 0.62 - 0.3 * ((h.xx + h.yy) // 9 % 2) * 0.5, STONE, 0.3)
        h.fill(grow(hole, 2) & ~hole, np.full((H, W), 0.02), STONE, 0.1)
        h.stones(hole, 0.17, 18, 9)
    for cx in (154, 616):  # balconies on stone brackets
        for side in (-1, 1):
            h.fill(area([(cx + side * 56, 226), (cx + side * 36, 226), (cx + side * 54, 254)]), 0.3, STONE, 0.4)
        h.fill(area([(cx - 72, 214), (cx + 71, 214), (cx + 71, 226), (cx - 72, 226)]), 0.75 - (h.yy - 214) / 18, STONE, 0.4)

    # --- the window: a hole with stone ribs
    window = area(arch(384, 112, 26, 262))
    h.fill(grow(window, 13) & ~window, 0.7 - 0.26 * ((np.arctan2(h.yy - 160, h.xx - 384) * 16).astype(int) % 2), STONE, 0.35)
    h.fill(grow(window, 3) & ~window, np.full((H, W), 0.04), STONE, 0.1)
    ribs = np.zeros((H, W), bool)
    for x in (-56, 0, 56):
        ribs |= np.abs(h.xx - 384 - x) < 3
    for y in (150, 206):
        ribs |= np.abs(h.yy - y) < 2
    ring = np.hypot(h.xx - 384, h.yy - 96)
    ribs = (ribs & (ring > 40)) | (np.abs(ring - 40) < 3.5) | ((ring < 40) & ((np.arctan2(h.yy - 96, h.xx - 384) * 8 / math.tau + 0.5) % 1 < 0.09)) | (ring < 8)
    for side in (-1, 1):
        ribs |= np.abs(np.hypot(h.xx - 384 - side * 28, (h.yy - 160) * 1.0) - 28) * (h.yy < 160) + 99 * (h.yy >= 160) < 2.5
        ribs |= np.abs(np.hypot(h.xx - 384 - side * 84, (h.yy - 160) * 1.0) - 28) * (h.yy < 160) + 99 * (h.yy >= 160) < 2.5
    h.a[window & ~ribs] = 0
    h.fill(window & ribs, 0.34 + 0.2 * (h.rough > 0.6), STONE, 0.2)
    # a few panes of dark glass are left
    for x0, y0, c in ((331, 154, (70, 12, 26)), (387, 210, (30, 24, 76)), (443, 210, (70, 12, 26)), (331, 210, (24, 40, 86)), (387, 154, (24, 40, 86))):
        pane = window & ~ribs & (h.xx >= x0) & (h.xx < x0 + 52) & (h.yy >= y0) & (h.yy < y0 + 50) & ((h.xx - x0) * 0.8 + (h.yy - y0) < 50 + h.rough * 12)
        h.a[pane] = c + (150,)

    # --- columns with banners
    for cx in (40, 244, 524, 728):
        shaft = (np.abs(h.xx - cx) < 17)
        round_ = 0.62 - np.abs(h.xx - cx + 5) / 26
        flute = ((h.xx - cx + 40) % 8 < 2) * -0.13
        joint = ((h.yy % 44) < 2) * -0.2
        h.fill(shaft, round_ + flute + joint - np.clip((90 - h.yy) / 260, 0, 0.3), STONE, 0.4)
        h.a[(np.abs(np.abs(h.xx - cx) - 17.5) < 1)] = king.INK + (255,)
        for y, half, tall in ((0, 26, 16), (16, 22, 7), (FLOOR - 22, 23, 9), (FLOOR - 13, 28, 14)):
            block = (np.abs(h.xx - cx) < half) & (h.yy >= y) & (h.yy < y + tall)
            h.fill(block, 0.66 - (h.yy - y) / tall * 0.5, STONE, 0.3)
    for cx in (244, 524):
        y1 = 214
        cloth = [(cx - 14, 52), (cx + 14, 52), (cx + 14, y1), (cx + 7, y1 - 14), (cx + 3, y1 + 6), (cx - 4, y1 - 10), (cx - 9, y1 + 10), (cx - 14, y1 - 4)]
        m = area(cloth)
        h.outlined(grow(m, 1), m)
        h.fill(m, 0.42 + 0.26 * np.sin((h.xx - cx) * 0.55 + h.yy * 0.03), king.LINING, 0.4)
        h.limb((cx - 17, 51), (cx + 17, 51), 2, 2, king.GOLD)
        for px, a, l in ((-6, -1.9, 15), (0, -1.57, 24), (6, -1.24, 15)):  # his sign: the crown
            h.splinter((cx + px, 128), a, l, 3.2)
        h.stamp(king.MASK, cx, 130, {"#": king.INK, "k": king.INK, "c": king.BONE[3], "d": king.BONE[1]})

    # --- people in the crystal
    spots = []
    for i in range(26):
        x = 100 + (i * 7 % 26) * 4.2
        spots.append((x, 214, -1.57 + (x - 154) * 0.006 + rnd.uniform(-0.08, 0.08), 92 - abs(x - 154) * 0.9 + rnd.uniform(-16, 14), 7, rnd.random() * 0.3))
    splinters(h, rnd, spots)
    for x, y in ((130, 180), (154, 160), (176, 184), (146, 198), (166, 203), (118, 202), (190, 205)):
        blue = {"#": king.CRYSTAL[1], "k": king.CRYSTAL[0], "c": (170, 220, 240), "d": (104, 164, 206)}
        for j, row in enumerate(king.MASK.strip("\n").split("\n")):  # twice as big as on his robe
            for i, c in enumerate(row + row[::-1]):
                if c != ".":
                    h.a[y + j * 2 - 6:y + j * 2 - 4, x + i * 2 - 8:x + i * 2 - 6] = blue[c] + (255,)
    # crystal creeps out of the corners
    corner = []
    for i in range(12):
        corner.append((4 + i * 5, FLOOR + 3, -1.1 - i * 0.05 + rnd.uniform(-0.1, 0.1), 70 - i * 4.4 + rnd.uniform(-8, 8), 6.5, rnd.random() * 0.3))
        corner.append((764 - i * 4, FLOOR + 3, -2.0 + i * 0.05, 40 - i * 2.5, 5.5, rnd.random() * 0.3))
    splinters(h, rnd, corner)

    # --- the throne
    for i, (half, y) in enumerate(((132, 342), (112, 332), (92, 322))):
        step = (np.abs(h.xx - 384) < half) & (h.yy >= y) & (h.yy < FLOOR + 2)
        h.fill(step, 0.7 - (h.yy - y) / 11 * 0.45, STONE, 0.3)
        h.a[(np.abs(h.xx - 384) < half) & (h.yy == y + 10)] = king.INK + (255,)
    ray = []
    for i in range(17):
        k = (i * 5) % 17 - 8
        ray.append((384 + k * 7, 300, -math.pi / 2 + k * 0.105, 196 - abs(k) * 9 + rnd.uniform(-22, 14), 9, 0.1 + rnd.random() * 0.3))
    splinters(h, rnd, ray)
    back = [(342, 324), (336, 190), (346, 150), (356, 176), (370, 128), (384, 108), (398, 128), (412, 176), (422, 150), (432, 190), (426, 324)]
    m = area(back)
    h.outlined(grow(m, 2), m)
    h.fill(m, 0.34 - np.abs(h.xx - 376) / 160 + 0.1 * (h.rough > 0.7), STONE, 0.4)
    inner = area([(354, 296), (350, 200), (384, 150), (418, 200), (414, 296)])
    h.outlined(grow(inner, 2), inner)
    h.fill(inner, 0.36 + 0.22 * np.sin(h.xx * 0.35) * np.sin(h.yy * 0.35), king.LINING, 0.4)
    for side in (-1, 1):
        rest = area([(384 + side * 40, 284), (384 + side * 64, 284), (384 + side * 64, 326), (384 + side * 40, 326)])
        h.outlined(grow(rest, 2), rest)
        h.fill(rest, 0.55 - (h.yy - 284) / 80, STONE, 0.3)
        h.stamp(king.MASK, 384 + side * 52, 288, {"#": king.INK, "k": king.INK, "c": king.BONE[2], "d": king.BONE[1]})
    # long shadows at the top and at the floor
    dark = np.clip(1 - h.yy / 110, 0, 1) * 0.65 + np.clip((h.yy - 300) / 60, 0, 1) * 0.25
    dark = np.floor(dark * 8) / 8
    h.a[..., :3] = (h.a[..., :3] * (1 - dark[..., None])).astype(np.uint8)
    return Image.fromarray(h.a)


def rail():
    """The iron rail of the balcony, in front of Runa."""
    im = Image.new("RGBA", (140, 26))
    d = ImageDraw.Draw(im)
    for x in range(3, 138, 9):
        d.rectangle((x, 5, x + 1, 25), fill=IRON[1] + (255,))
        d.point((x, 5), fill=IRON[2] + (255,))
        d.polygon([(x - 1, 4), (x + 0.5, 0), (x + 2, 4)], fill=IRON[2] + (255,))
    d.rectangle((0, 6, 139, 8), fill=IRON[2] + (255,))
    d.rectangle((0, 8, 139, 8), fill=IRON[0] + (255,))
    d.rectangle((0, 22, 139, 24), fill=IRON[1] + (255,))
    return im


def great_lamp(lit):
    """The lamp of the hall: brass and glass, dark for a hundred and forty years."""
    im = Image.new("RGBA", (44, 74))
    d = ImageDraw.Draw(im)
    gold = [c + (255,) for c in (king.GOLD if lit else [(26, 20, 26), (52, 40, 40), (84, 64, 54), (118, 94, 74)])]
    ink = king.INK + (255,)
    for y in range(0, 14, 4):
        d.rectangle((20, y, 23, y + 2), outline=gold[1])
    d.polygon([(21, 12), (6, 26), (37, 26)], fill=gold[1], outline=ink)
    d.line((21, 14, 10, 25), fill=gold[3])
    d.rectangle((3, 26, 40, 29), fill=gold[2], outline=ink)
    glass = [(255, 206, 104), (255, 236, 170), (255, 252, 230)] if lit else [(18, 22, 34), (28, 34, 50), (46, 56, 76)]
    d.rectangle((7, 30, 36, 58), fill=glass[0] + (255,), outline=ink)
    d.rectangle((12, 34, 31, 58), fill=glass[1] + (255,))
    if lit:
        d.polygon([(21, 34), (14, 52), (22, 58), (30, 52)], fill=glass[2] + (255,))
    else:
        d.line((11, 33, 11, 50), fill=glass[2] + (255,))
        d.rectangle((20, 50, 22, 57), fill=(90, 82, 78, 255))
    for x in (7, 16, 27, 36):
        d.line((x, 30, x, 58), fill=gold[1])
    d.rectangle((3, 58, 40, 62), fill=gold[2], outline=ink)
    d.line((4, 59, 39, 59), fill=gold[3])
    d.polygon([(10, 63), (33, 63), (22, 72)], fill=gold[1], outline=ink)
    return im


def save(backgrounds, props):
    build().save(os.path.join(backgrounds, "throne_hall.png"))
    rail().save(os.path.join(props, "balcony_rail.png"))
    great_lamp(False).save(os.path.join(props, "great_lamp_dark.png"))
    great_lamp(True).save(os.path.join(props, "great_lamp.png"))
