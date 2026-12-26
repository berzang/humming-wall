"""Draws Runa: long black hair, pale skin, a grey linen blouse, a dark laced bodice, a red sash like Aren's scarf, a plain dark blue skirt
with an apron and boots. A working woman, not a princess. Every frame is put together from parts, so hair and skirt can move.
Four looks: "glove" (before: she hides her arm), "blue" (the crystal has come back), "bare" (just freed), "" (the wedding: flowers).
"""
import math
import os

from PIL import Image, ImageOps

from aren import dot, line, outlined, picture

SIZE = (64, 56)
FEET = (28, 56)          # the point between her feet
COLORS = {
    "#": (24, 14, 24), "a": (78, 78, 100), "h": (40, 37, 50), "H": (27, 24, 35), "K": (22, 18, 28),       # black hair, blue in the light
    "f": (252, 238, 232), "d": (218, 190, 194), "D": (160, 128, 144), "b": (242, 200, 200), "e": (30, 22, 36), "g": (84, 140, 122), "p": (176, 62, 76),
    "w": (194, 186, 190), "W": (148, 138, 150), "V": (106, 96, 114),                                        # blouse and apron
    "m": (92, 58, 54), "M": (60, 38, 44), "y": (188, 154, 104), "l": (176, 116, 74), "L": (122, 74, 52),                                             # bodice, laces
    "r": (140, 40, 52), "R": (90, 26, 42),                                                                  # sash, ribbon
}
TEAL = [(76, 108, 124), (48, 76, 96), (34, 54, 74), (22, 36, 54)]
HEAD = """
....######...
..##aahhhh#..
.#ahhaahhhh#.
#ahhahhhhhhh#
#hhahhhhhahh#
#hahhhffhfhh#
#hhhhfffffhh#
#Hhhhfgffgf#.
#hhHfbeffeb#.
#rrH#ffffff#.
#Rrh#dfppd#..
#hhH##dfd#...
"""
HEAD_BLINK = HEAD.replace("fgffgf", "ffffff").replace("beffeb", "bDffDb")
TORSO = """
....#dff#....
..##wffffw##.
.#wwwfffwwww#
.#wWmwwwwmWw#
.#WWmmyymmWW#
..##mymmym##.
...#mmyymM#..
...#mymmyM#..
...#rrrrrR#..
..#rrRrrrRR#.
"""
FLOWERS = """
..#r##..
.#rR#w#.
#w##wyw#
#wyw#w#.
.#w#r##.
..#gg#..
...gg...
...#g...
"""
FLOWER_COLORS = {"#": (40, 40, 38), "r": (226, 96, 96), "R": (164, 48, 62), "w": (252, 244, 236), "y": (250, 200, 90), "g": (84, 128, 72)}
ARMS = {"": ("f", "d"), "glove": ("l", "L"), "blue": ("c", "C"), "bare": ("f", "d")}   # colours of the hand and the arm below the elbow
CRYSTAL = {"c": (150, 226, 250), "C": (54, 128, 196), "B": (24, 62, 118), "s": (236, 252, 255)}


def hair(im, top, sway, length=17):
    """The long hair on her back: it is thick, wavy and moves later than she does."""
    def draw(p):
        for i in range(length):
            k = i / (length - 1)
            x = top[0] + sway * k ** 1.6 + 0.9 * math.sin(i * 0.5 + sway * 0.4) * k
            wide = 8.0 + 1.2 * math.sin(k * math.pi) if k < 0.72 else 8.6 - (k - 0.72) * 24
            for j in range(int(round(max(wide, 1.5)))):
                strand = int(j * 0.62 + 0.9 * math.sin(i * 0.42) + 1.2) % 4
                dot(p, x - wide * 0.5 + j, top[1] + i, COLORS["hahH"[strand] if j else "h"])
    im.alpha_composite(outlined(SIZE, draw))


def skirt(im, waist, hem, sway=0.0, flare=1.0, phase=0.0, lift=0):
    """waist: middle of the waist, hem: row of the lower edge."""
    rows = hem - waist[1]

    def draw(p):
        for i in range(rows):
            k = i / (rows - 1)
            middle = waist[0] + sway * k ** 1.5
            half = 4.2 + (4.4 * flare) * k ** 0.8
            edge = 1.2 * math.sin(phase + 5 * k) * k
            left, right = middle - half - edge * 0.6 - k * 1.5, middle + half + edge * 0.6
            for x in range(int(round(left)), int(round(right)) + 1):
                u = (x - left) / max(right - left, 1)
                fold = math.sin(u * 15.5 + phase + 0.6 * math.sin(k * 3)) * (0.35 + 0.65 * k)
                light = 0.62 - abs(u - 0.62) * 1.25 + fold * 0.42
                shade = 0 if light > 0.62 else (1 if light > 0.2 else (2 if light > -0.25 else 3))
                color = TEAL[shade]
                apron = 0.34 + 0.06 * math.sin(phase + k * 3) < u < 0.86 and i < rows * 0.72
                if apron:
                    rim = i >= rows * 0.72 - 1.2
                    color = COLORS["V" if rim or shade == 3 else ("W" if shade == 2 or fold < -0.45 else "w")]
                elif i == rows - 1:
                    color = TEAL[min(shade + 1, 3)]
                dot(p, x, waist[1] + i, color)
    im.alpha_composite(outlined(SIZE, draw))


def sleeve(im, shoulder, elbow, hand, far=False, look=""):
    """Puffed linen sleeve to the elbow, then the arm: bare, in a long glove, or under crystal."""
    colors = {**COLORS, **CRYSTAL}
    upper, lower = (colors[c] for c in ARMS["" if far else look])
    dim = (lambda c: tuple(int(v * 0.74) for v in c)) if far else (lambda c: c)

    def draw(p):
        for i in range(9):
            k = i / 8
            x, y = shoulder[0] + (elbow[0] - shoulder[0]) * k, shoulder[1] + (elbow[1] - shoulder[1]) * k
            r = 1.6 + 1.0 * math.sin(math.pi * min(k * 1.1, 1))
            for dy in range(-3, 4):
                for dx in range(-3, 4):
                    if dx * dx + dy * dy <= r * r:
                        dot(p, x + dx, y + dy, dim(COLORS["w" if dx + dy < 1 else ("W" if dx + dy < 3 else "V")]))
        line(p, elbow, hand, dim(upper))
        line(p, (elbow[0], elbow[1] + 1), (hand[0], hand[1] + 1), dim(lower))
        for x in (0, 1):
            for y in (0, 1):
                dot(p, hand[0] + x, hand[1] + y, dim(upper if y == 0 else lower))
        if look == "glove" and not far:
            for y in (-1, 0, 1, 2):
                dot(p, elbow[0], elbow[1] + y, COLORS["y"] if y < 1 else COLORS["l"])
        if look == "blue" and not far:  # splinters grow out of the arm, up to the shoulder
            for at, tip in (((0.15, shoulder, elbow), (1, -3)), ((0.7, shoulder, elbow), (1, -5)), ((0.2, elbow, hand), (0, -6)), ((0.75, elbow, hand), (2, -5)), ((0.5, elbow, hand), (1, 5))):
                k, a, b = at
                x, y = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
                line(p, (x + 1, y), (x + tip[0] + 1, y + tip[1] * 0.6), colors["B"])
                line(p, (x, y), (x + tip[0], y + tip[1]), colors["c"])
                dot(p, x + tip[0], y + tip[1], colors["s"])
            for i in range(5):
                dot(p, shoulder[0] + (elbow[0] - shoulder[0]) * i / 4, shoulder[1] + (elbow[1] - shoulder[1]) * i / 4, colors["C" if i % 2 else "c"])
    im.alpha_composite(outlined(SIZE, draw))


def boot(im, x, y):
    def draw(p):
        for dy in range(6):
            for dx in range(4 if dy == 0 else 3):
                dot(p, x + dx, y - dy, (146, 96, 66) if dx == 1 and dy else (106, 66, 52))
    im.alpha_composite(outlined(SIZE, draw))


def frame(dy=0, sway=0.0, hair_sway=0.0, phase=0.0, flare=1.0, blink=False, feet=((-3, 0), (2, 0)), near=None, far=None, flowers=True, swing=0.0, lean=0, look=""):
    """dy: the body is lower by this much, all other numbers move one part."""
    out = Image.new("RGBA", SIZE)
    cx = FEET[0]
    top = FEET[1] - 41 + dy                # upper edge of the head
    chest = (cx - 6 + lean, top + 11)      # left upper corner of the body
    for x, up in feet:
        boot(out, cx + x - 1, FEET[1] - 2 - up)
    hair(out, (cx - 4 + lean, top + 5), hair_sway - 1.5, 21)
    if far:
        sleeve(out, *[(chest[0] + x, chest[1] + y) for x, y in far], far=True)
    skirt(out, (cx + 0.5 + lean * 0.5, chest[1] + 9), FEET[1] - 5, sway, flare, phase)
    out.alpha_composite(picture(TORSO, COLORS), chest)
    out.alpha_composite(picture(HEAD_BLINK if blink else HEAD, COLORS), (cx - 7 + lean, top))
    if near:
        points = [(chest[0] + x, chest[1] + y) for x, y in near]
        if flowers and look == "":
            hx, hy = points[2]
            out.alpha_composite(picture(FLOWERS, FLOWER_COLORS), (int(round(hx - 2 + swing * 0.5)), hy - 6))
        sleeve(out, *points, look=look)
    if look == "":  # flowers in her hair
        for i, (x, y) in enumerate(((-4, 3), (-2, 2), (0, 1), (2, 1), (4, 2))):
            dot(out, cx + x + lean, top + y, FLOWER_COLORS["wryrw"[i]])
    return out


def build(look=""):
    frames = {"idle": [], "walk": [], "dance": []}
    for i in range(8):
        a = 2 * math.pi * i / 8
        low = 1 if i in (3, 4, 5) else 0
        frames["idle"].append(frame(dy=low, sway=0.7 * math.sin(a), hair_sway=1.2 * math.sin(a - 0.9), phase=0.35 * math.sin(a), blink=i == 6,
                near=((10, 3), (15, 3), (18, -3)) if look == "blue" else ((10, 3), (13, 8), (17, 8)), far=((2, 3), (0, 8), (3, 12)), swing=0.8 * math.sin(a - 0.5), look=look))
    for i in range(8):
        a = 2 * math.pi * i / 8
        step = math.sin(a)
        frames["walk"].append(frame(dy=1 if i % 4 in (0, 1) else 0, sway=-2.2 + 1.4 * math.sin(2 * a), hair_sway=-3.2 + 1.2 * math.sin(2 * a - 1), phase=1.6 * step,
                feet=((int(round(5 * step)) - 1, 1 if math.cos(a) > 0.3 else 0), (int(round(-5 * step)) + 1, 1 if math.cos(a) < -0.3 else 0)), flare=1.15, lean=1,
                near=((10, 3), (14, 7), (18, 7)), far=((2, 3), (-1, 7), (1 - int(2 * step), 11)), swing=1.4 * math.sin(a - 0.6), look=look))
    if look:
        frames.pop("dance")
        return frames
    for i in range(8):  # she turns: half of the time she looks the other way
        a = 2 * math.pi * i / 8
        wide = 1.7 + 0.4 * abs(math.cos(a))
        f = frame(dy=0 if i % 2 else -1, sway=-3.0 * math.cos(a), hair_sway=-5.0 * math.cos(a - 0.3), phase=i * 1.4, flare=wide, feet=((-1 - i % 2, 0), (2 + i % 2, 1)),
                near=((10, 3), (14, -1), (17, -5)), far=((2, 3), (-3, 5), (-7, 4)), flowers=False)
        if 2 <= i <= 5:
            f = Image.new("RGBA", SIZE)
            f.paste(ImageOps.mirror(frame(dy=0 if i % 2 else -1, sway=3.0 * math.cos(a), hair_sway=5.0 * math.cos(a - 0.3), phase=i * 1.4, flare=wide, feet=((-1 - i % 2, 0), (2 + i % 2, 1)),
                    near=((10, 3), (14, 4), (18, 4)), far=((2, 3), (-2, -1), (-4, -5)), flowers=False)), (2 * FEET[0] - SIZE[0] + 1, 0))
        frames["dance"].append(f)
    return frames


def save(folder):
    for look in ARMS:
        for name, frames in build(look).items():
            sheet = Image.new("RGBA", (SIZE[0] * len(frames), SIZE[1]))
            for i, f in enumerate(frames):
                sheet.paste(f, (i * SIZE[0], 0))
            sheet.save(os.path.join(folder, "runa_%s.png" % "_".join(filter(None, [look, name]))))
