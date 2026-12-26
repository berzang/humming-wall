"""Paint box for Morvath and his throne hall: round limbs, pointed crystals, rough cloth, everything on the pixel grid."""
import math

import numpy as np
from PIL import Image, ImageDraw

W, H = 220, 156
OX, OY = 110, 146
ROBE = [(14, 9, 22), (27, 17, 40), (44, 27, 62), (70, 44, 92), (104, 70, 128)]
LINING = [(18, 6, 16), (36, 8, 22), (66, 12, 28), (112, 22, 34), (150, 38, 42)]
BONE = [(58, 48, 60), (112, 97, 98), (172, 156, 136), (226, 214, 186), (250, 244, 224)]
CRYSTAL = [(10, 22, 54), (20, 50, 100), (42, 100, 160), (104, 184, 228), (222, 248, 255)]
GOLD = [(46, 28, 26), (92, 58, 36), (152, 106, 54), (220, 176, 98)]
INK = (8, 5, 14)
SKULL = """
..........######
.......###334444
.....##233444444
....#22334444444
...#223344444444
..#1223344444434
..#1223344444333
.#11223344443322
.#11222334433221
.#k1122233332211
.#kkk11222222211
.#kkkkkk11222211
.#kkkkkkkkk12221
.#1kkkkkkkkkk122
.#1kkkkkkkkkk122
.#12kkkkkkkkk12k
..#12kkkkkkk13kk
..#1122kkkk123kk
..##11222222233k
...#k11122333322
...#kk1112222211
....#kk11k1k1k11
....#kk#t#tt#tt#
....#kk#t#3t#3t#
....#kk#3#k3#k3k
....#kkk#kk#kk#k
"""
JAW = """
....#1k#k#kk#kk#
....#1#t#3t#3t#3
....#12#2#t2#t2#
.....#1122222222
.....#k112222333
......#k11222233
.......#k1112223
........##111122
..........######
"""
MASK = """
..##
.#cc
#ccd
#kkc
#kkd
#cdd
.#dk
.#dk
..#d
...#
"""


class Paint:
    def __init__(self, lean=0.0, squash=1.0, seed=3):
        self.a = np.zeros((H, W, 4), np.uint8)
        self.lean, self.squash, self.seed = lean, squash, seed
        self.yy, self.xx = np.mgrid[0:H, 0:W]
        self.rough = np.random.default_rng(seed).random((H // 2 + 1, W // 2 + 1)).repeat(2, 0).repeat(2, 1)[:H, :W]

    def at(self, p):
        x, y = p
        return OX + x - y * self.lean, OY + y * self.squash

    def mask(self, points):
        im = Image.new("L", (W, H))
        ImageDraw.Draw(im).polygon([self.at(p) for p in points], fill=255)
        return np.array(im) > 0

    def fill(self, mask, tone, ramp, noise=0.5):
        """tone: 0..1 for each pixel, dark to light; a rough edge between two colours looks like cloth or stone."""
        n = len(ramp)
        level = np.clip(tone * n + (self.rough - 0.5) * noise, 0, n - 0.01).astype(int)
        colors = np.array(ramp, np.uint8)
        self.a[mask, :3] = colors[level[mask]]
        self.a[mask, 3] = 255

    def limb(self, p, q, r0, r1, ramp, light=-0.6):
        """A round, tapered bone or arm."""
        (x0, y0), (x1, y1) = self.at(p), self.at(q)
        dx, dy = x1 - x0, y1 - y0
        length = max(math.hypot(dx, dy), 0.01)
        t = np.clip(((self.xx - x0) * dx + (self.yy - y0) * dy) / length ** 2, 0, 1)
        nx, ny = self.xx - (x0 + t * dx), self.yy - (y0 + t * dy)
        r = r0 + (r1 - r0) * t
        d = np.hypot(nx, ny)
        self.outlined(d <= r + 1.0, d <= r)
        tone = 0.55 + 0.42 * (nx * light + ny * -0.75) / np.maximum(r, 1)
        self.fill(d <= r, tone, ramp, 0.35)

    def outlined(self, outer, inner):
        edge = outer & ~inner
        self.a[edge, :3] = INK
        self.a[edge, 3] = 255

    def splinter(self, base, angle, length, wide, ramp=CRYSTAL, dark=0.0):
        """One pointed crystal: a light and a dark side with a bright edge between them."""
        c, s = math.cos(angle), math.sin(angle)
        bx, by = base
        side = (-s * wide, c * wide)
        knee = (bx + c * length * 0.62, by + s * length * 0.62)
        tip = (bx + c * length, by + s * length)
        a, b = (bx + side[0] * 0.7, by + side[1] * 0.7), (bx - side[0] * 0.7, by - side[1] * 0.7)
        ka, kb = (knee[0] + side[0], knee[1] + side[1]), (knee[0] - side[0], knee[1] - side[1])
        whole = self.mask([a, ka, tip, kb, b])
        grown = whole.copy()
        grown[1:] |= whole[:-1]
        grown[:-1] |= whole[1:]
        grown[:, 1:] |= whole[:, :-1]
        grown[:, :-1] |= whole[:, 1:]
        self.outlined(grown, whole)
        left, right = ([a, ka, tip, base], [b, kb, tip, base])
        if side[0] + side[1] > 0:
            left, right = right, left
        self.fill(self.mask(right) & whole, 0.22 - dark, ramp, 0.5)
        self.fill(self.mask(left) & whole, 0.58 - dark, ramp, 0.5)
        (x0, y0), (x1, y1) = self.at(base), self.at(tip)
        for i in range(int(length)):
            t = i / length
            x, y = int(x0 + (x1 - x0) * t), int(y0 + (y1 - y0) * t)
            if 0 <= x < whole.shape[1] and 0 <= y < whole.shape[0] and whole[y, x]:
                self.a[y, x, :3] = ramp[-1 if dark < 0.15 else 3]

    def dot(self, x, y, color, w=1, h=1):
        x, y = self.at((x, y))
        x, y = int(round(x)), int(round(y))
        self.a[max(y, 0):y + h, max(x, 0):x + w] = color + (255,)

    def stamp(self, text, x, y, colors):
        rows = text.strip("\n").split("\n")
        x0, y0 = self.at((x, y))
        x0, y0 = int(round(x0)), int(round(y0))
        for j, row in enumerate(rows):
            line = row + row[::-1]
            for i, c in enumerate(line):
                px, py = x0 - len(row) + i, y0 + j
                if c != "." and 0 <= px < self.a.shape[1] and 0 <= py < self.a.shape[0]:
                    self.a[py, px] = colors[c] + (255,)

    def stamp_wide(self, text, x, y, colors):
        """Like stamp, but the whole picture is written down, not only its left half."""
        x0, y0 = self.at((x, y))
        for j, row in enumerate(text.strip("\n").split("\n")):
            for i, c in enumerate(row):
                px, py = int(round(x0)) + i, int(round(y0)) + j
                if c != "." and 0 <= px < self.a.shape[1] and 0 <= py < self.a.shape[0]:
                    self.a[py, px] = colors[c] + (255,)

    def glow(self, x, y, radius, color, power):
        """Light on what is already painted."""
        x, y = self.at((x, y))
        k = np.clip(1 - np.hypot(self.xx - x, self.yy - y) / radius, 0, 1) ** 1.6 * power
        k = np.floor(k * 6) / 6  # steps, as in pixel art
        k[self.a[..., 3] == 0] = 0
        self.a[..., :3] = np.clip(self.a[..., :3] * (1 - k[..., None] * 0.55) + np.array(color) * k[..., None], 0, 255)


def elbow(shoulder, hand, upper, lower, out):
    dx, dy = hand[0] - shoulder[0], hand[1] - shoulder[1]
    d = min(math.hypot(dx, dy), upper + lower - 0.5)
    a = math.atan2(dy, dx)
    k = math.acos(max(-1, min(1, (upper ** 2 + d ** 2 - lower ** 2) / (2 * upper * max(d, 1)))))
    both = [(shoulder[0] + math.cos(a + k * o) * upper, shoulder[1] + math.sin(a + k * o) * upper) for o in (-1, 1)]
    return max(both, key=lambda e: out * e[0] + 0.35 * e[1])  # outwards and down: he spreads his arms
