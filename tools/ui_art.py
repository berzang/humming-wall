"""Draws the small pictures of the HUD and the shop, the mine wagon and Lenny's stall."""
import math
import os

from PIL import Image

from aren import dot, line

INK = (23, 13, 20)
WOOD = [(168, 114, 70), (124, 80, 52), (86, 54, 42), (56, 35, 33)]
IRON = [(150, 152, 168), (102, 102, 120), (66, 64, 82)]
BRASS = [(246, 208, 122), (204, 148, 70), (138, 92, 48)]
C = {"#": INK, "r": (206, 48, 58), "R": (142, 28, 50), "w": (255, 176, 160), "y": (242, 186, 82), "Y": (255, 236, 164), "o": (176, 112, 46),
     "s": (170, 178, 196), "S": (236, 240, 246), "t": (176, 128, 80), "f": (232, 224, 204), "l": (232, 112, 58), "L": (255, 206, 122), "d": (170, 60, 46),
     "g": (164, 178, 192), "c": (150, 104, 66), "e": (52, 32, 42), "E": (72, 46, 56), "D": (38, 23, 32)}
HEART = """
..###...###..
.#rrr#.#rrr#.
#rwwrr#rrrrR#
#rwrrrrrrrrR#
#rrrrrrrrrRR#
#rrrrrrrrrRR#
.#rrrrrrrRR#.
..#rrrrrRR#..
...#rrrRR#...
....#rRR#....
.....#R#.....
......#......
"""
COIN = """
..#####..
.#yyyyy#.
#yYYyyyo#
#yYy#yyo#
#yyy#yyo#
#yyy#yyo#
#yyyyyoo#
.#yoooo#.
..#####..
"""
ARROW = """
..#..
.#S#.
#sSs#
.#t#.
.#t#.
.#t#.
.#t#.
.#t#.
#ftf#
#ftf#
#ftf#
.#t#.
..#..
"""
TONIC = """
...###...
..#ccc#..
...#g#...
...#g#...
..#ggg#..
.#lLlll#.
#lLLlllo#
#lLlllld#
#lllllld#
#llllldd#
.#ldddd#.
..#####..
"""


def picture(text, swap=None):
    rows = text.strip("\n").split("\n")
    im = Image.new("RGBA", (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((x, y), C[(swap or {}).get(c, c)] + (255,))
    return im


def edge(im):
    """Dark line around everything."""
    out = Image.new("RGBA", im.size)
    a = im.getchannel("A").load()
    for y in range(im.height):
        for x in range(im.width):
            if not a[x, y] and any(0 <= x + i < im.width and 0 <= y + j < im.height and a[x + i, y + j] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), INK + (255,))
    out.alpha_composite(im)
    return out


def box(im, x, y, w, h, tones):
    """A block with a light upper and left side."""
    for j in range(h):
        for i in range(w):
            dot(im, x + i, y + j, tones[0] if j == 0 or i == 0 else (tones[2] if j == h - 1 or i == w - 1 else tones[1]))


def blade(length, wide, glow):
    im = Image.new("RGBA", (18, 18))
    for k in range(length):
        for w in range(wide):
            dot(im, 5 + k + w, 12 - k, C["S"] if w == 0 else C["s"])
    line(im, (3, 10), (7, 14), BRASS[0])
    line(im, (4, 13), (2, 15), WOOD[1])
    dot(im, 1, 16, BRASS[1])
    if glow:
        for x, y in ((13, 7), (9, 3), (15, 10)):
            for i, j in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                dot(im, x + i, y + j, (255, 232, 150) if (i, j) == (0, 0) else (240, 160, 70))
    return edge(im)


def heart_charm(gold):
    im = Image.new("RGBA", (18, 18))
    im.alpha_composite(picture(HEART, {"r": "y", "R": "o", "w": "Y"} if gold else None), (2, 4))
    for i in range(5):
        dot(im, 13, 1 + i, C["f"])
        dot(im, 11 + i, 3, C["f"])
    return edge(im)


def medallion(aren_idle):
    """Round brass frame with Aren's face."""
    im = Image.new("RGBA", (36, 36))
    bust = aren_idle.crop((41, 38, 69, 66))
    for y in range(36):
        for x in range(36):
            r = math.hypot(x - 17.5, y - 17.5)
            shine = (x + y) < 34
            if r <= 17.6:
                color = INK if r > 16.4 else (BRASS[0 if shine else 1] if r > 14.8 else (BRASS[2] if r > 13.6 else (INK if r > 12.8 else (58, 36, 50))))
                im.putpixel((x, y), color + (255,))
    for y in range(28):
        for x in range(28):
            p = bust.getpixel((x, y))
            if p[3] and math.hypot(x + 4 - 17.5, y + 6 - 17.5) <= 12.8:
                im.putpixel((x + 4, y + 6), p)
    for a in range(0, 360, 90):  # rivets
        x, y = 17.5 + 15.4 * math.cos(math.radians(a + 45)), 17.5 + 15.4 * math.sin(math.radians(a + 45))
        dot(im, x, y, INK)
    return im


def wagon():
    """A wagon of the mine on its rails: planks, iron bands, a lamp. Splinters of blue crystal lie in it."""
    im = Image.new("RGBA", (84, 52))
    for i in range(7):  # sleepers and rails
        box(im, 3 + i * 12, 48, 8, 3, (WOOD[2], WOOD[3], WOOD[3]))
    for x in range(1, 83):
        dot(im, x, 46, IRON[0])
        dot(im, x, 47, IRON[2])
    for j in range(20):  # body: wider at the top
        left, right = 16 + j * 0.28, 62 - j * 0.28
        for x in range(int(left), int(right) + 1):
            plank = j // 5
            tone = WOOD[0] if j % 5 == 0 else (WOOD[2] if j % 5 == 4 else WOOD[1])
            if (x * 7 + plank * 13) % 23 == 0 and j % 5 in (1, 2):
                tone = WOOD[2]
            dot(im, x, 20 + j, tone)
    for x in (20, 38, 56):  # iron bands
        for j in range(20):
            for w in range(3):
                dot(im, x + w, 20 + j, IRON[0 if w == 0 else 1])
        for j in (3, 10, 16):
            dot(im, x + 1, 20 + j, BRASS[0])
    box(im, 14, 18, 51, 3, (IRON[0], IRON[1], IRON[2]))
    for x, tall, tone in ((26, 6, 0), (30, 9, 1), (34, 5, 0), (45, 7, 1), (49, 4, 0)):  # crystal
        for j in range(tall):
            w = 1 if j < 2 else 2
            for i in range(-w, w):
                dot(im, x + i, 18 - tall + j, ((190, 240, 255), (104, 180, 226))[(i >= 0) ^ tone])
    for cx in (27, 52):  # wheels
        for y in range(-6, 7):
            for x in range(-6, 7):
                r = math.hypot(x, y)
                if r <= 5.6:
                    spoke = abs(x) < 1 or abs(y) < 1 or abs(abs(x) - abs(y)) < 1
                    dot(im, cx + x, 40 + y, IRON[1] if r > 4 else (IRON[0] if r < 1.5 else (WOOD[1] if spoke else INK)))
    for j in range(24):  # lamp post
        dot(im, 68, 18 + j - 12, WOOD[1])
        dot(im, 69, 18 + j - 12, WOOD[2])
    line(im, (68, 6), (75, 6), WOOD[1])
    line(im, (64, 28), (69, 24), IRON[1])
    box(im, 72, 9, 7, 9, (IRON[1], (255, 196, 96), IRON[2]))
    box(im, 74, 11, 3, 5, ((255, 246, 200), (255, 246, 200), (255, 226, 150)))
    dot(im, 75, 8, IRON[0])
    return edge(im)


def stall():
    """Lenny's stall in two parts: what is behind him and the counter in front of him."""
    back, front = Image.new("RGBA", (120, 84)), Image.new("RGBA", (120, 84))
    for x in (8, 108):  # posts
        box(back, x, 14, 4, 70, WOOD[:3])
    for x in range(12, 108):  # back wall with shelves
        for y in range(22, 70):
            dot(back, x, y, (52, 33, 38) if (x // 8) % 2 else (46, 29, 35))
    for y, goods in ((40, "tbtgbt"), (56, "gtbbtg")):
        box(back, 14, y, 92, 3, WOOD[1:])
        for i, kind in enumerate(goods):
            x = 18 + i * 15
            if 44 < x < 74:
                continue  # Lenny stands here
            if kind == "t":
                back.alpha_composite(picture(TONIC), (x, y - 12))
            elif kind == "b":
                box(back, x, y - 9, 10, 9, (WOOD[0], WOOD[1], WOOD[2]))
                line(back, (x, y - 5), (x + 9, y - 5), BRASS[1])
            else:
                box(back, x, y - 7, 8, 7, ((196, 176, 138), (160, 138, 108), (116, 96, 80)))
    for i in range(12):  # awning: dark red and cream stripes with a waved edge
        tones = ((158, 52, 52), (118, 34, 44)) if i % 2 == 0 else ((226, 206, 170), (182, 158, 130))
        for x in range(10):
            for y in range(18):
                sx = 2 + i * 10 + x - (17 - y) * (i - 5.5) * 0.06
                drop = 2 if 2 <= x <= 7 and y == 17 else 0
                dot(front, sx, 4 + y + drop, tones[0] if y < 11 else tones[1])
            if 2 <= x <= 7:
                dot(front, 2 + i * 10 + x, 22, tones[1])
    for x in range(4, 116):
        dot(front, x, 3, WOOD[0])
        dot(front, x, 4, WOOD[2])
    for row in range(3):  # counter
        for x in range(4, 116):
            for y in range(6):
                dot(front, x, 64 + row * 6 + y, WOOD[0] if y == 0 else (WOOD[2] if y == 5 or (x + row * 9) % 28 == 0 else WOOD[1]))
    box(front, 2, 61, 116, 4, WOOD[:3])
    front.alpha_composite(picture(TONIC), (12, 50))
    front.alpha_composite(picture(TONIC, {"l": "y", "L": "Y", "d": "o"}), (22, 50))
    for x, y in ((92, 56), (97, 56), (102, 56), (95, 53), (99, 53), (97, 50)):  # coins
        for i in range(5):
            dot(front, x + i, y + 4, C["o"])
            dot(front, x + i, y + 3, C["y"])
        dot(front, x + 1, y + 3, C["Y"])
    for i in range(5):  # arrows in a bucket
        front.alpha_composite(picture(ARROW), (76 + i * 2, 44 + i % 2))
    box(front, 75, 53, 14, 9, (IRON[0], IRON[1], IRON[2]))
    line(front, (24, 23), (24, 28), IRON[1])   # hanging sword and lamp
    for y in range(20):
        dot(front, 22, 30 + y, C["S"])
        dot(front, 23, 30 + y, C["s"])
    line(front, (19, 30), (26, 30), BRASS[0])
    line(front, (22, 27), (22, 29), WOOD[1])
    line(front, (98, 23), (98, 27), IRON[1])
    box(front, 94, 28, 9, 11, (IRON[1], (255, 192, 92), IRON[2]))
    box(front, 97, 31, 3, 5, ((255, 246, 200), (255, 246, 200), (255, 226, 150)))
    return edge(back), edge(front)


def forge(lit):
    """Hob's forge: a stone hearth with a chimney, and the anvil in front of it."""
    im = Image.new("RGBA", (76, 72))
    stone = ((112, 104, 112), (82, 74, 86), (54, 47, 62))
    for y in range(0, 72):  # chimney and hearth
        left, right = (14, 30) if y < 26 else (14 - min(10, y - 26), 30 + min(10, y - 26)) if y < 40 else (2, 44)
        for x in range(left, right):
            row = y // 6
            joint = y % 6 == 5 or (x + (row % 2) * 5) % 10 == 9
            dot(im, x, y, stone[2] if joint or x == right - 1 else (stone[0] if y % 6 == 0 or x == left else stone[1]))
    for y in range(44, 62):  # the mouth
        for x in range(9, 37):
            if (x - 22.5) ** 2 / 196 + min(0, y - 52) ** 2 / 70 <= 1:
                dot(im, x, y, INK)
                if y > 56:
                    dot(im, x, y, (C["o"] if (x * 3 + y) % 5 else C["y"]) if lit else (62, 52, 58))
    if lit:
        for x, tall in ((14, 5), (18, 9), (22, 12), (26, 8), (30, 6)):
            for j in range(tall):
                w = 2 if j > 2 else 1
                for i in range(-w, w + 1):
                    dot(im, x + i, 57 - tall + j, C["Y"] if j > tall - 4 and abs(i) < 2 else (C["y"] if j > 3 else C["o"]))
    box(im, 54, 64, 14, 8, WOOD[:3])  # block, anvil and hammer
    box(im, 57, 59, 8, 5, IRON)
    box(im, 50, 54, 22, 5, IRON)
    dot(im, 49, 54, IRON[0])
    dot(im, 48, 54, IRON[1])
    line(im, (60, 52), (70, 47), WOOD[1])
    box(im, 57, 50, 5, 4, IRON)
    return edge(im)


def chest(is_open):
    """Oak planks, iron bands and a brass lock. Open: the lid is up and the gold shines."""
    im = Image.new("RGBA", (32, 28))
    top = 13 if is_open else 9
    for y in range(17, 27):
        for x in range(4, 28):
            dot(im, x, y, WOOD[0] if y == 17 else (WOOD[2] if y in (21, 26) or x == 27 else WOOD[1]))
    if is_open:
        for y in range(3, 11):
            for x in range(4, 28):
                if y > 4 or 6 <= x <= 25:
                    dot(im, x, y, WOOD[3] if y > 5 else WOOD[2])
        for x in range(5, 27):
            for y in range(12, 17):
                dot(im, x, y, INK if y < 14 else (C["y"] if (x * 5 + y * 3) % 7 < 5 else C["Y"]))
        for x, y in ((9, 13), (14, 12), (18, 13), (23, 13)):
            dot(im, x, y, C["Y"])
            dot(im, x + 1, y, C["y"])
    else:
        for y in range(9, 17):
            cut = max(0, 11 - y)
            for x in range(4 + cut, 28 - cut):
                dot(im, x, y, WOOD[0] if y < 11 else (WOOD[2] if y == 16 else WOOD[1]))
    for x in (7, 23):  # iron bands
        for y in range(5 if is_open else 9, 27):
            if is_open and 11 <= y <= 16:
                continue
            for w in range(3):
                dot(im, x + w, y, IRON[0] if w == 0 else IRON[1])
        dot(im, x + 1, 19, BRASS[0])
        dot(im, x + 1, 24, BRASS[0])
    y = 17 if is_open else 15
    box(im, 13, y, 6, 6, BRASS)
    dot(im, 15, y + 2, INK)
    dot(im, 16, y + 2, INK)
    dot(im, 15, y + 3, INK)
    return edge(im)


def crystal_blade():
    im = blade(11, 3, False)
    px = im.load()
    for y in range(18):
        for x in range(18):
            if px[x, y][:3] in (C["S"], C["s"]):
                px[x, y] = ((206, 246, 255) if px[x, y][:3] == C["S"] else (92, 178, 232)) + (255,)
    return im


def save(folder, props, aren_idle):
    pictures = {"heart": picture(HEART), "heart_empty": picture(HEART, {"r": "e", "R": "D", "w": "E"}), "coin": picture(COIN), "arrow": picture(ARROW),
                "arrow_empty": picture(ARROW, {"S": "e", "s": "e", "t": "e", "f": "D"}), "potion": picture(TONIC), "sharp_sword": blade(8, 3, True),
                "long_sword": blade(11, 2, False), "crystal_sword": crystal_blade(), "heart_1": heart_charm(False), "heart_2": heart_charm(True), "medallion": medallion(aren_idle)}
    for name, im in pictures.items():
        im.save(os.path.join(folder, "icon_%s.png" % name))
    forge(False).save(os.path.join(props, "forge_cold.png"))
    forge(True).save(os.path.join(props, "forge.png"))
    chest(False).save(os.path.join(props, "chest.png"))
    chest(True).save(os.path.join(props, "chest_open.png"))
    wagon().save(os.path.join(props, "mine_wagon.png"))
    back, front = stall()
    back.save(os.path.join(props, "stall_back.png"))
    front.save(os.path.join(props, "stall_front.png"))
