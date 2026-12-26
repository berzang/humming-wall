"""Builds the game's art files from the downloaded packs (see assets/CREDITS.md).
Usage: python3 tools/build_assets.py <folder with the extracted packs>

Every tile theme uses the same 8x5 grid of 16x16 tiles, so room.gd can pick tiles
without knowing which theme it is drawing:
  row 0  floor tops: 0-5 variants (used in pairs), 6 left end, 7 right end
  row 1  the part of each floor top that sticks out above the tile
  row 2  0-3 just below the floor, 4-5 left wall, 6-7 right wall
  row 3  0 plain fill, 1-3 fill with bricks, 4-7 ceiling
  row 4  0 platform, 1-2 platform ends, 3-4 spikes, 5 invisible, 6-7 below left / right end
"""
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageOps

import aren
import runa
import morvath
import props_art
import throne
import ui_art

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")
T = 16
PATREON = os.path.join(SRC, "patreon", " gothicvania patreon collection")
CEMETERY = os.path.join(SRC, "cemetery", "gothicvania-cemetery-files", "Assets", "Environment")


def load(*parts):
    return Image.open(os.path.join(*parts)).convert("RGBA")


def tile(src, col, row, dy=0):
    return src.crop((col * T, row * T + dy, col * T + T, row * T + T + dy))


def put(atlas, col, row, im):
    atlas.paste(im, (col * T, row * T))


def solid(im, color):
    """Fills the see-through pixels, so walls have no holes."""
    base = Image.new("RGBA", im.size, color)
    base.alpha_composite(im)
    return base


def castle():
    s = load(PATREON, "Old-dark-Castle-tileset-Files", "PNG", "old-dark-castle-interior-tileset.png")
    fill = s.getpixel((352, 40))
    a = Image.new("RGBA", (8 * T, 5 * T))
    for i, col in enumerate([29, 30, 38, 39, 26, 27, 20, 42]):
        put(a, i, 0, solid(tile(s, col, 10), fill))
        put(a, i, 1, tile(s, col, 9))
    for i, (col, row) in enumerate([(26, 11), (27, 11), (22, 5), (24, 5), (20, 11), (20, 12), (42, 11), (42, 12)]):
        put(a, i, 2, solid(tile(s, col, row), fill))
    put(a, 0, 3, Image.new("RGBA", (T, T), fill))
    for i, col in enumerate([21, 23, 25]):
        put(a, 1 + i, 3, solid(tile(s, col, 5), fill))
    for i, col in enumerate([21, 22, 25, 26]):
        put(a, 4 + i, 3, solid(tile(s, col, 6), fill))
    platform = s.crop((144, 97, 160, 113))
    for i in range(3):
        put(a, i, 4, platform)
    put(a, 6, 4, solid(tile(s, 20, 11), fill))
    put(a, 7, 4, solid(tile(s, 42, 11), fill))
    return a


def graveyard():
    s = load(CEMETERY, "tileset.png")
    fill = s.getpixel((20 * T + 8, 8 * T + 8))
    a = Image.new("RGBA", (8 * T, 5 * T))
    for i, col in enumerate([4, 5, 6, 7, 4, 7, 1, 12]):
        put(a, i, 0, tile(s, col, 4) if i >= 6 else solid(tile(s, col, 4), fill))
        put(a, i, 1, tile(s, col, 3))
    for i, (col, row) in enumerate([(4, 5), (5, 5), (6, 5), (7, 5), (1, 6), (1, 5), (12, 6), (12, 5)]):
        put(a, i, 2, solid(tile(s, col, row), fill))
    put(a, 0, 3, Image.new("RGBA", (T, T), fill))
    for i, col in enumerate([22, 23, 24]):
        put(a, 1 + i, 3, solid(tile(s, col, 7), fill))
    for i, col in enumerate([19, 20, 21, 19]):
        put(a, 4 + i, 3, ImageOps.flip(solid(tile(s, col, 7), fill)))
    put(a, 6, 4, solid(tile(s, 1, 5), fill))
    put(a, 7, 4, solid(tile(s, 12, 5), fill))
    return a


def town_tiles():
    s = load(SRC, "new_GothicVania_town_files", "GothicVania-town-files", "PNG", "environment", "layers", "tileset.png")
    fill = s.getpixel((20 * T + 8, 10 * T + 12))
    a = Image.new("RGBA", (8 * T, 5 * T))
    for i, col in enumerate([20, 21, 20, 21, 20, 21, 20, 21]):
        put(a, i, 0, solid(tile(s, col, 9), fill))
        put(a, i, 1, tile(s, col, 8))
    for i, (col, row) in enumerate([(20, 10), (21, 10), (20, 10), (21, 10), (4, 6), (4, 7), (14, 7), (14, 9)]):
        put(a, i, 2, solid(tile(s, col, row), fill))
    put(a, 0, 3, Image.new("RGBA", (T, T), fill))
    for i in range(3):
        put(a, 1 + i, 3, Image.new("RGBA", (T, T), fill))
    for i, col in enumerate([7, 8, 7, 8]):
        put(a, 4 + i, 3, solid(tile(s, col, 9), fill))
    for i in range(3):
        put(a, i, 4, tile(s, 20, 5))
    put(a, 6, 4, solid(tile(s, 4, 6), fill))
    put(a, 7, 4, solid(tile(s, 14, 7), fill))
    return a


def church_tiles():
    s = load(CHURCH, "ENVIRONMENT", "tileset.png")
    fill = s.getpixel((1 * T + 8, 5 * T + 8))
    a = Image.new("RGBA", (8 * T, 5 * T))
    for i, col in enumerate([4, 5, 8, 9, 0, 1, 4, 10]):
        put(a, i, 0, solid(tile(s, col, 11), fill))
        put(a, i, 1, tile(s, col, 10))
    for i, (col, row) in enumerate([(4, 12), (5, 12), (8, 12), (9, 12), (1, 2), (1, 3), (6, 2), (6, 3)]):
        put(a, i, 2, solid(tile(s, col, row), fill))
    put(a, 0, 3, Image.new("RGBA", (T, T), fill))
    for i, (col, row) in enumerate([(3, 2), (4, 2), (19, 7)]):
        put(a, 1 + i, 3, solid(tile(s, col, row), fill))
    for i, col in enumerate([3, 4, 3, 4]):
        put(a, 4 + i, 3, solid(tile(s, col, 3), fill))
    put(a, 6, 4, solid(tile(s, 1, 2), fill))
    put(a, 7, 4, solid(tile(s, 6, 2), fill))
    return a


def church_wall(parts):
    """The church background: window, pillars, altar and candles side by side."""
    s = load(CHURCH, "ENVIRONMENT", "backgrounds.png")
    boxes = {"window": (0, 160), "pillar": (176, 304), "altar": (320, 448), "statue": (464, 544), "candle": (560, 624)}
    cut = [s.crop((boxes[p][0], 0, boxes[p][1], 192)) for p in parts]
    out = Image.new("RGBA", (sum(c.width for c in cut), 192))
    x = 0
    for c in cut:
        out.paste(c, (x, 0))
        x += c.width
    return out


SWAMP = os.path.join(SRC, "new_Gothicvania_Swamp_files", "Gothicvania Swamp files", "Evironment")


def forest_tiles():
    s = load(SWAMP, "tileset.png")
    fill = s.getpixel((3 * T + 8, 3 * T + 8))
    a = Image.new("RGBA", (8 * T, 5 * T))
    for i, col in enumerate([14, 15, 16, 17, 2, 3, 0, 20]):
        put(a, i, 0, tile(s, col, 0, 6) if i >= 6 else solid(tile(s, col, 0, 6), fill))
        put(a, i, 1, tile(s, col, -1, 6))
    for i, (col, row) in enumerate([(14, 1), (15, 1), (16, 1), (17, 1), (0, 1), (0, 2), (20, 1), (20, 2)]):
        put(a, i, 2, solid(tile(s, col, row), fill))
    put(a, 0, 3, Image.new("RGBA", (T, T), fill))
    for i, col in enumerate([2, 5, 15]):
        put(a, 1 + i, 3, solid(tile(s, col, 2), fill))
    for i, col in enumerate([14, 15, 16, 17]):
        put(a, 4 + i, 3, ImageOps.flip(solid(tile(s, col, 1), fill)))
    put(a, 6, 4, solid(tile(s, 0, 1), fill))
    put(a, 7, 4, solid(tile(s, 20, 1), fill))
    px = a.load()
    for y in range(a.height):  # darker earth
        for x in range(a.width):
            if px[x, y][:3] == fill[:3]:
                px[x, y] = (13, 12, 18, px[x, y][3])
    return a


def forest_wall():
    """The wood at sunset: orange light behind dark trees, without the torches of the swamp."""
    near = load(SWAMP, "mid-layer-01.png")
    px = near.load()
    for y in range(near.height):
        for x in range(near.width):
            r, g, b, a = px[x, y]
            if a and r > 1.35 * g and r > 80:
                px[x, y] = (50, 48, 28, a)
    far = duotone(load(SWAMP, "background.png"), (52, 28, 52), (112, 56, 64), (196, 124, 88))
    return far, duotone(near, (12, 14, 22), (26, 36, 38), (70, 94, 66))


def cave_wall():
    """Roots and dead trees of the swamp in the cold colours of the cave."""
    env = os.path.join(SRC, "new_Gothicvania_Swamp_files", "Gothicvania Swamp files", "Evironment")
    out = Image.new("RGBA", (416, 256))
    out.paste(load(env, "mid-layer-01.png"), (0, 0))
    out.paste(load(env, "mid-layer-02.png"), (208, 0))
    far = load(env, "background.png")
    return (duotone(far, (10, 26, 40), (22, 58, 74), (58, 130, 138)), duotone(out, (6, 12, 22), (20, 46, 58), (120, 214, 200)))


def home_wall():
    """Inside of Runa's house: plaster, wooden beams and a window, built from the town tiles."""
    s = load(TOWN, "environment", "layers", "tileset.png")
    plaster = s.getpixel((7 * T + 2, 6 * T + 2))
    out = Image.new("RGBA", (192, 160), plaster)
    for x, y, col, row in [(1, 2, 7, 7), (9, 6, 7, 7), (4, 7, 14, 7), (10, 2, 14, 7), (7, 8, 14, 6), (2, 5, 14, 7)]:
        out.alpha_composite(tile(s, col, row), (x * T, y * T))
    wood, dark, light = (74, 46, 40, 255), (44, 28, 38, 255), (104, 66, 50, 255)
    for x in (0, 96):  # posts
        out.paste(dark, (x, 0, x + 12, 160))
        out.paste(wood, (x + 1, 0, x + 11, 160))
        out.paste(light, (x + 2, 0, x + 4, 160))
    for y in (0, 118):  # beam and wall panel
        out.paste(dark, (0, y, 192, y + 10))
        out.paste(wood, (0, y + 1, 192, y + 9))
        out.paste(light, (0, y + 2, 192, y + 4))
    out.alpha_composite(s.crop((13 * T, 1 * T, 15 * T, 5 * T)), (134, 30))
    return out


def new_places():
    os.makedirs(os.path.join(OUT, "ui"), exist_ok=True)
    frame_picture(40, 9).save(os.path.join(OUT, "ui", "frame.png"))
    frame_picture(24, 5).save(os.path.join(OUT, "ui", "frame_small.png"))
    home_wall().save(os.path.join(OUT, "backgrounds", "home.png"))
    town_env = os.path.join(TOWN, "environment")
    load(town_env, "layers", "background.png").save(os.path.join(OUT, "backgrounds", "sunset.png"))
    load(town_env, "layers", "middleground.png").save(os.path.join(OUT, "backgrounds", "roofs.png"))
    for name in ["house-a", "house-b", "house-c", "well", "wagon", "crate", "crate-stack", "barrel", "sign"]:
        load(town_env, "props-sliced", name + ".png").save(os.path.join(OUT, "props", name.replace("-", "_") + ".png"))
    lamp = load(town_env, "props-sliced", "street-lamp.png")
    lamp.save(os.path.join(OUT, "props", "street_lamp.png"))
    dark = lamp.copy()
    for y in range(28):  # the same lamp without its flames
        for x in range(dark.width):
            r, g, b, a = dark.getpixel((x, y))
            if a and r > 110:
                dark.putpixel((x, y), (40, 34, 58, 255))
    dark = dark.point(lambda v: min(255, int(v * 1.5)))
    dark.putalpha(lamp.getchannel("A"))
    dark.save(os.path.join(OUT, "props", "street_lamp_dark.png"))
    church_wall(["window", "pillar", "altar", "pillar", "statue", "candle"]).save(os.path.join(OUT, "backgrounds", "church.png"))
    ice = church_wall(["window", "pillar", "candle", "window", "pillar"])
    duotone(ice, (12, 18, 40), (44, 74, 128), (214, 240, 255)).save(os.path.join(OUT, "backgrounds", "ice_hall.png"))
    far, near = forest_wall()
    far.save(os.path.join(OUT, "backgrounds", "forest_far.png"))
    near.save(os.path.join(OUT, "backgrounds", "forest.png"))
    plants = load(SWAMP, "props.png")
    for name, box in [("fern", (8, 4, 46, 39)), ("root", (60, 20, 115, 41)), ("thicket", (128, 10, 173, 42))]:
        plants.crop(box).save(os.path.join(OUT, "props", name + ".png"))
    far, near = cave_wall()
    far.save(os.path.join(OUT, "backgrounds", "cave_far.png"))
    near.save(os.path.join(OUT, "backgrounds", "cave.png"))
    for who, w, h, idle, walk in [("oldman", 34, 42, 8, 12), ("bearded", 40, 47, 5, 6), ("hat-man", 39, 52, 4, 6), ("woman", 37, 46, 7, 6)]:
        for anim in ["idle", "walk"]:
            load(TOWN, "spritesheets", "%s-%s.png" % (who, anim)).save(os.path.join(OUT, "people", "%s_%s.png" % (who.replace("-", ""), anim)))
    for anim, count in [("idle", 7), ("walk", 6)]:  # more people from the same woman: other colours, and a child
        src = load(TOWN, "spritesheets", "woman-%s.png" % anim)
        dress = {(129, 9, 54): (92, 112, 66), (90, 18, 54): (58, 74, 52)}
        hunter = {(129, 9, 54): (104, 76, 58), (90, 18, 54): (68, 50, 46), (255, 217, 185): (150, 132, 112), (138, 122, 113): (104, 90, 80)}
        child = {(129, 9, 54): (176, 112, 62), (90, 18, 54): (124, 72, 52)}
        for name, colours in [("healer", dress), ("archer", hunter), ("mila", child)]:
            im = src.copy()
            px = im.load()
            for y in range(im.height):
                for x in range(im.width):
                    if px[x, y][3] and px[x, y][:3] in colours:
                        px[x, y] = colours[px[x, y][:3]] + (255,)
            if name == "mila":  # shorter dress and body, the head stays
                small = Image.new("RGBA", im.size)
                small.paste(im.crop((0, 0, im.width, 19)), (0, 15))
                small.paste(im.crop((0, 34, im.width, 46)), (0, 34))
                im = small
            im.save(os.path.join(OUT, "people", "%s_%s.png" % (name, anim)))
    for anim in ("idle", "walk"):  # Bram: the same build as Hob, black hair and a grey coat
        im = load(TOWN, "spritesheets", "bearded-%s.png" % anim)
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                if a and r > 1.5 * b and not (r > 215 and g > 120):
                    v = int(r * 0.42)
                    px[x, y] = (v, v, int(v * 1.12), a)
        im.save(os.path.join(OUT, "people", "bram_%s.png" % anim))
    sprites = os.path.join(CHURCH, "SPRITES")
    strip(load(sprites, "burning-ghoul", "spritesheet", "v1", "burning-ghoul.png"), (57, 60), (57, 60), (0, 0), True).save(
        os.path.join(OUT, "enemies", "ghoul.png"))
    strip(load(sprites, "wizard", "spritesheet", "wizard.png"), (81, 66), (81, 66), (0, 0), True).save(os.path.join(OUT, "enemies", "cultist.png"))


def spikes(tint):
    s = load(CEMETERY, "tileset.png")
    out = []
    for col in (8, 9):
        out.append(duotone(tile(s, col, 4, 3), *tint))
    return out


def duotone(im, dark, mid, light):
    """Recolours by brightness and keeps the pixel shading and transparency."""
    alpha = im.getchannel("A")
    grey = ImageOps.autocontrast(im.convert("RGB").convert("L"), cutoff=1)
    out = ImageOps.colorize(grey, dark, light, mid).convert("RGBA")
    out.putalpha(alpha)
    return out


LANTERN = """
.....kk.....
.....kk.....
....kiik....
...kiiiik...
..kiiiiiik..
..kyyooyyk..
..kywwwwyk..
..kowwwwok..
..kywwwwyk..
..kyoyyoyk..
..kiiiiiik..
...kiiiik...
....kkkk....
"""
LANTERN_COLORS = {"k": (18, 15, 20), "i": (62, 54, 58), "y": (240, 170, 70), "o": (196, 104, 44), "w": (255, 236, 170)}


def ascii_sprite(text, colors):
    rows = text.strip("\n").split("\n")
    im = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in colors:
                im.putpixel((x, y), colors[c] + (255,))
    return im


def strip(im, size, new_size, shift=(0, 0), flip=False):
    """Cuts a row of frames and places each one in a new frame size. shift moves the picture inside the frame.
    flip mirrors every frame, so all characters in the game face right."""
    w, h = size
    count = im.width // w
    out = Image.new("RGBA", (new_size[0] * count, new_size[1]))
    for i in range(count):
        frame = Image.new("RGBA", new_size)
        frame.paste(im.crop((i * w, 0, i * w + w, h)), shift)
        if flip:
            frame = ImageOps.mirror(frame)
        out.paste(frame, (i * new_size[0], 0))
    return out


def red_to_ice(im):
    """Turns the warm colours into cold ones (red wings -> blue wings)."""
    r, g, b, a = im.split()
    warm = Image.eval(ImageChops.subtract(r, b), lambda v: 255 if v > 18 else 0)
    return Image.composite(Image.merge("RGBA", (g, ImageChops.lighter(g, Image.eval(r, lambda v: int(v * 0.62))), r, a)), im, warm)


CHURCH = os.path.join(SRC, "new_gothicvania_church_files", "gothicvania church files")
TOWN = os.path.join(SRC, "new_GothicVania_town_files", "GothicVania-town-files", "PNG")

def frame_picture(size, corner):
    """Wooden frame with metal corners for menus. Used as a nine-patch: only the middle is stretched."""
    out = Image.new("RGBA", (size, size), (26, 17, 24, 245))
    rings = [(14, 8, 14), (92, 58, 40), (146, 98, 60), (58, 36, 30), (18, 11, 18)]
    for i, c in enumerate(rings):
        for k in range(i, size - i):
            for x, y in [(k, i), (k, size - 1 - i), (i, k), (size - 1 - i, k)]:
                out.putpixel((x, y), c + (255,))
    for cx in (0, 1):
        for cy in (0, 1):
            for y in range(corner):
                for x in range(corner):
                    if x + y > corner + 1:
                        continue
                    edge = x == 0 or y == 0 or x + y >= corner
                    shine = x == 1 or y == 1
                    c = (20, 13, 18) if edge else ((236, 190, 112) if shine else (176, 122, 66))
                    out.putpixel((size - 1 - x if cx else x, size - 1 - y if cy else y), c + (255,))
    return out


def parchment():
    """The paper of the map: stained, torn at the edges, with hills, waves and a compass drawn in thin ink."""
    rnd = random.Random(12)
    w, h = 640, 360
    small = Image.new("L", (27, 16))
    small.putdata([rnd.randint(0, 255) for _ in range(27 * 16)])
    big = small.resize((w, h), Image.BICUBIC).load()
    fine = Image.new("L", (160, 90))
    fine.putdata([rnd.randint(0, 255) for _ in range(160 * 90)])
    grain = fine.resize((w, h), Image.NEAREST).load()
    tear = [[6 + rnd.randint(0, 3) + int(3 * math.sin(i * 0.31 + side) + 2 * math.sin(i * 0.83 + side * 2)) for i in range(160)] for side in range(4)]
    out = Image.new("RGBA", (w, h), (20, 13, 14, 255))
    px = out.load()
    for y in range(h):
        for x in range(w):
            bx, by = x // 4, y // 4
            edge = min(x - tear[0][by], w - 1 - x - tear[1][by], y - tear[2][bx], h - 1 - y - tear[3][bx])
            if edge < 0:
                continue
            shade = (big[x, y] - 128) * 0.13 + (grain[x, y] - 128) * 0.035 - max(0, 46 - edge) * 0.9 - (26 if edge < 3 else 0)
            shade = int(shade // 5) * 5  # few steps, like pixel art
            px[x, y] = tuple(max(0, min(255, int(c + shade * k))) for c, k in [(205, 1.0), (176, 1.0), (130, 1.0)]) + (255,)
    ink = (112, 80, 58)

    def dot(x, y):
        if 0 <= x < w and 0 <= y < h and px[x, y][0] > 90:
            px[x, y] = tuple((a * 2 + b) // 3 for a, b in zip(ink, px[x, y])) + (255,)

    def stroke(points):
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            n = max(abs(bx - ax), abs(by - ay), 1)
            for i in range(int(n) + 1):
                dot(int(ax + (bx - ax) * i / n), int(ay + (by - ay) * i / n))
    for x, y, s in [(34, 74, 13), (52, 80, 9), (24, 88, 8), (574, 292, 12), (592, 298, 9), (556, 300, 8), (40, 262, 9), (28, 270, 7)]:  # hills
        stroke([(x - s, y), (x, y - s), (x + s, y)])
        for k in range(2, s, 3):
            stroke([(x + k // 2, y - s + k), (x + k // 2 + 1, y - s + k + 3)])
    for x, y in [(30, 306), (52, 312), (76, 306), (590, 196), (606, 204), (586, 214), (26, 176), (34, 186)]:  # waves
        stroke([(x - 8, y), (x - 5, y - 2), (x - 2, y), (x + 1, y - 2), (x + 4, y), (x + 7, y - 2)])
    cx, cy = 592, 66  # compass
    for k in range(8):
        a, long = math.pi * k / 4, 19 if k % 2 == 0 else 10
        tip = (cx + math.cos(a) * long, cy + math.sin(a) * long)
        for side in (-0.32, 0.32):
            stroke([(cx + math.cos(a + side) * 5, cy + math.sin(a + side) * 5), tip])
    for k in range(48):
        dot(int(cx + 13 * math.cos(k * math.pi / 24)), int(cy + 13 * math.sin(k * math.pi / 24)))
    stroke([(cx - 2, cy - 22), (cx - 2, cy - 28), (cx + 2, cy - 22), (cx + 2, cy - 28)])  # N
    return out


def mine_wall():
    """The rock of the mine: timber frames, blue crystal, and faces that can be seen in it. Repeats in both directions."""
    rnd = random.Random(21)
    size = 256
    im = Image.new("RGBA", (size, size), (17, 22, 34, 255))
    d = im.load()

    def put(x, y, c):
        d[x % size, y % size] = tuple(c) + (255,)
    for _ in range(420):  # stones
        x, y, w, h = rnd.randrange(0, 128) * 2, rnd.randrange(0, 128) * 2, rnd.randrange(3, 13) * 2, rnd.randrange(2, 6) * 2
        base = rnd.choice([(21, 28, 42), (25, 33, 48), (14, 18, 29), (29, 37, 52)])
        for j in range(h):
            for i in range(w):
                if (i in (0, w - 1)) and (j in (0, h - 1)):
                    continue
                put(x + i, y + j, [min(255, int(v * (1.25 if j < 2 else (0.7 if j >= h - 2 else 1)))) for v in base])
    for cx, cy, n in ((60, 70, 9), (196, 34, 7), (178, 176, 11), (34, 200, 7), (112, 150, 6)):  # crystal
        for k in range(n):
            a = -math.pi / 2 + (k - n / 2) * 0.33
            long, wide = rnd.randrange(20, 46), rnd.randrange(5, 9)
            for t in range(long):
                half = wide * (1 - t / long) if t > long * 0.55 else wide * 0.62
                for s in range(-int(half), int(half) + 1):
                    x, y = cx + math.cos(a) * t - math.sin(a) * s, cy + math.sin(a) * t + math.cos(a) * s
                    tone = (72, 132, 186) if s < -half * 0.3 else ((40, 84, 134) if s < half * 0.4 else (26, 56, 98))
                    put(int(x) // 2 * 2, int(y) // 2 * 2, tone)
                    put(int(x) // 2 * 2 + 1, int(y) // 2 * 2, tone)
                    put(int(x) // 2 * 2, int(y) // 2 * 2 + 1, tone)
                    put(int(x) // 2 * 2 + 1, int(y) // 2 * 2 + 1, tone)
    face = ["..xxxx..", ".xxxxxx.", "xxxxxxxx", "x..xx..x", "xxxxxxxx", "xxx..xxx", ".xxxxxx.", ".xx..xx.", "..xxxx.."]
    for fx, fy in ((52, 44), (172, 148)):  # somebody is in there
        for j, row in enumerate(face):
            for i, c in enumerate(row):
                for p in range(4):
                    put(fx + i * 2 + p % 2, fy + j * 2 + p // 2, (112, 170, 206) if c == "x" else (24, 48, 84))
    for x in (0, 128):  # timber frames
        for y in range(size):
            for i in range(10):
                put(x + i, y, (74, 52, 44) if i == 0 else ((34, 24, 28) if i > 7 or (y // 2 * 7 + i) % 41 == 0 else (54, 38, 36)))
    for x in range(size):
        for j in range(10):
            put(x, 118 + j, (80, 56, 46) if j == 0 else ((34, 24, 28) if j > 7 or (x // 2 * 5 + j) % 47 == 0 else (58, 40, 38)))
    return im


def town():
    """The night town from its layers, without the power lines (they do not fit a castle)."""
    def layer(name):
        return load(PATREON, "night-town-background-files", "layers", "night-town-background-%s.png" % name)
    out = Image.new("RGBA", (512, 224))
    for name, y in [("sky", 0), ("mountains", 0), ("forest", 128)]:
        im = layer(name)
        for x in range(0, 512, im.width):
            out.alpha_composite(im, (x, y)) if x + im.width <= 512 else out.alpha_composite(im.crop((0, 0, 512 - x, im.height)), (x, y))
    out.alpha_composite(layer("clouds"), (60, 0))
    out.alpha_composite(layer("town"), (0, 125))
    return out


def people_and_monsters():
    monsters = os.path.join(SRC, "monsters", "Monsters_Creatures_Fantasy")
    extra = os.path.join(SRC, "monsters13", "Monster_Creatures_Fantasy(Version 1.3)")
    box, shift = (92, 62), (-30, -40)  # the feet are at (46, 61) in the new frame
    for folder, name, files in [
        ("Skeleton", "skeleton", ["Idle", "Walk", "Shield", "Attack", "Take Hit", "Death"]),
        ("Goblin", "goblin", ["Idle", "Run", "Attack", "Take Hit", "Death"]),
        ("Mushroom", "mushroom", ["Idle", "Attack", "Take Hit", "Death"]),
        ("Flying eye", "eye", ["Flight", "Attack", "Take Hit", "Death"]),
    ]:
        for f in files:
            im = strip(load(monsters, folder, f + ".png"), (150, 150), box, shift)
            im.save(os.path.join(OUT, "enemies", "%s_%s.png" % (name, f.lower().replace(" ", "_"))))
    strip(load(extra, "Mushroom", "Attack3.png"), (150, 150), box, shift).save(os.path.join(OUT, "enemies", "mushroom_spores.png"))
    load(extra, "Skeleton", "Sword_sprite.png").save(os.path.join(OUT, "bosses", "sword.png"))

    ice = ((8, 14, 34), (58, 104, 168), (226, 246, 255))
    hound = os.path.join(PATREON, "Hell-Hound-Files", "PNG")
    for f, w, h in [("run", 67, 32), ("jump", 65, 48), ("walk", 64, 32)]:
        im = strip(load(hound, "hell-hound-%s.png" % f), (w, h), (68, 48), (0, 48 - h), True)
        duotone(im, *ice).save(os.path.join(OUT, "enemies", "hound_%s.png" % f))
    skull = load(PATREON, "Fire-Skull-Files", "PNG", "fire-skull.png")
    skull = duotone(skull.resize((skull.width // 2, skull.height // 2), Image.NEAREST), *ice)
    strip(skull, (48, 56), (48, 56), (0, 0), True).save(os.path.join(OUT, "enemies", "skull.png"))

    horse = os.path.join(PATREON, "Nightmare-Files", "PNG")
    strip(load(horse, "nightmare-galloping.png"), (144, 96), (144, 96), (0, 0), True).save(os.path.join(OUT, "bosses", "nightmare_gallop.png"))
    strip(load(horse, "nightmare-idle.png"), (128, 96), (144, 96), (0, 0), True).save(os.path.join(OUT, "bosses", "nightmare_idle.png"))
    beast = os.path.join(PATREON, "Hell-Beast-Files", "PNG", "with-stroke")
    for f, w, h in [("idle", 55, 67), ("breath", 64, 64)]:
        strip(load(beast, "hell-beast-%s.png" % f), (w, h), (80, 70), ((80 - w) // 2, 70 - h), True).save(
            os.path.join(OUT, "bosses", "beast_%s.png" % f))
    burn = load(beast, "hell-beast-burn.png")
    strip(burn.crop((0, 90, 74 * 4, 160)), (74, 70), (80, 70), (3, 0), True).save(os.path.join(OUT, "bosses", "beast_burn.png"))
    burn.crop((74 * 4, 0, 74 * 6, 160)).save(os.path.join(OUT, "bosses", "fire_column.png"))

    demon = os.path.join(PATREON, "demon-Files", "PNG")
    red_to_ice(strip(load(demon, "demon-idle.png"), (160, 144), (192, 176), (24, 44), True)).save(os.path.join(OUT, "bosses", "raven_idle.png"))
    red_to_ice(strip(load(demon, "demon-attack-no-breath.png"), (192, 176), (192, 176), (0, 0), True)).save(
        os.path.join(OUT, "bosses", "raven_attack.png"))
    wizard = os.path.join(SRC, "wizard", "EVil Wizard 2", "Sprites")
    for f in ["Idle", "Run", "Attack1", "Attack2", "Death"]:  # feet at (60, 147)
        strip(load(wizard, f + ".png"), (250, 250), (170, 162), (-70, -20)).save(os.path.join(OUT, "bosses", "morvath_%s.png" % f.lower()))

    lenny = os.path.join(SRC, "cemetery", "gothicvania-cemetery-files", "Assets", "Characters", "Enemies", "ghost", "Sprites")
    row = Image.new("RGBA", (37 * 4, 65))
    for i in range(4):
        row.paste(load(lenny, "ghost-%d.png" % (i + 1)), (i * 37, 0))
    row.save(os.path.join(OUT, "people", "lenny.png"))
    ghost = load(PATREON, "Ghost-Files", "PNG", "ghost-idle.png")
    duotone(ghost, (40, 70, 120), (110, 170, 220), (240, 252, 255)).save(os.path.join(OUT, "people", "echo.png"))
    runa.save(os.path.join(OUT, "people"))
    props_art.save(os.path.join(OUT, "props"))
    morvath.save(os.path.join(OUT, "bosses"))
    throne.save(os.path.join(OUT, "backgrounds"), os.path.join(OUT, "props"))


def main():
    aren.save(SRC, os.path.join(OUT, "hero"))
    aren.face().save(os.path.join(OUT, "ui", "aren_head.png"))
    ui_art.save(os.path.join(OUT, "ui"), os.path.join(OUT, "props"), aren.build(SRC)["idle"][0])
    parchment().save(os.path.join(OUT, "ui", "parchment.png"))
    people_and_monsters()
    new_places()
    base_castle, base_grave = castle(), graveyard()
    themes = {
        "castle": (base_castle, ((44, 26, 30), (190, 120, 96), (255, 236, 200))),
        "forest": (forest_tiles(), ((40, 34, 30), (130, 110, 70), (230, 214, 160))),
        "graveyard": (base_grave, ((46, 22, 60), (190, 110, 170), (255, 226, 245))),
        "cave": (duotone(base_castle, (8, 16, 27), (44, 98, 108), (160, 226, 208)), ((14, 30, 40), (90, 190, 180), (230, 255, 245))),
        "town": (town_tiles(), ((34, 20, 40), (170, 90, 80), (255, 214, 170))),
        "church": (church_tiles(), ((34, 22, 48), (150, 100, 180), (240, 220, 255))),
        "crystal": (duotone(church_tiles(), (11, 17, 42), (66, 112, 182), (214, 242, 255)), ((24, 40, 90), (130, 190, 250), (245, 253, 255))),
        "storm": (duotone(base_castle, (20, 8, 15), (112, 42, 54), (236, 150, 118)), ((40, 10, 20), (200, 60, 70), (255, 210, 190))),
    }
    for name, (atlas, tint) in themes.items():
        for i, im in enumerate(spikes(tint)):
            put(atlas, 3 + i, 4, im)
        if name in ("graveyard", "church", "crystal", "forest"):  # wooden platform comes from the castle pack
            for i in range(3):
                put(atlas, i, 4, tile(base_castle if name != "crystal" else duotone(base_castle, (11, 17, 42), (66, 112, 182), (214, 242, 255)), i, 4))
        atlas.save(os.path.join(OUT, "tiles", name + ".png"))

    load(PATREON, "Old-dark-Castle-tileset-Files", "PNG", "old-dark-castle-interior-background.png").save(
        os.path.join(OUT, "backgrounds", "castle.png"))
    deep = load(PATREON, "Old-dark-Castle-tileset-Files", "PNG", "old-dark-castle-interior-background.png")
    px = deep.load()
    for y in range(deep.height):  # below the ground no light comes through the windows
        for x in range(deep.width):
            r, g, b, a = px[x, y]
            if min(r, g, b) > 120:
                px[x, y] = (20, 26, 34, a)
    deep.save(os.path.join(OUT, "backgrounds", "dungeon.png"))
    mine_wall().save(os.path.join(OUT, "backgrounds", "mine.png"))
    town().save(os.path.join(OUT, "backgrounds", "town.png"))
    for src, dst in [("background", "moon"), ("mountains", "mountains"), ("graveyard", "graveyard")]:
        load(CEMETERY, src + ".png").save(os.path.join(OUT, "backgrounds", dst + ".png"))
    for name in ["bush-large", "bush-small", "statue", "stone-1", "stone-2", "stone-3", "stone-4", "tree-1", "tree-2", "tree-3"]:
        load(CEMETERY, "sliced-objects", name + ".png").save(os.path.join(OUT, "props", name.replace("-", "_") + ".png"))
    ascii_sprite(LANTERN, LANTERN_COLORS).save(os.path.join(OUT, "props", "lantern.png"))

    warden = os.path.join(SRC, "executioner", "Undead executioner puppet", "png")
    for src, dst in [("idle2", "idle"), ("attacking", "attack"), ("skill1", "burst"), ("summon", "summon"), ("death", "death"),
                     ("summonAppear", "spirit_appear"), ("summonIdle", "spirit_idle"), ("summonDeath", "spirit_death")]:
        im = load(warden, src + ".png")
        if dst == "death":  # the last frames look like a hateful symbol: they are wiped, particles replace them
            im.paste((0, 0, 0, 0), (400, 100, im.width, im.height))
        im.save(os.path.join(OUT, "warden", dst + ".png"))


main()
