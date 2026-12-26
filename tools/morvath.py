"""Draws Morvath, the god-king: a man of marble with white hair, a crown and a turning halo of crystal blades.

Every frame is painted from a small skeleton (hands, sword, lean, breath). Feet at (110, 146) of a 220 x 156 frame,
he looks to the right and is about twice as tall as Aren. "rage": the last phase, his face has cracked open.
"""
import math
import multiprocessing
import os
import random
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from painter import CRYSTAL, GOLD, H, INK, OX, OY, Paint, W, elbow

SKIN = [(92, 86, 116), (150, 144, 170), (204, 198, 212), (240, 236, 240)]
HAIR = [(112, 116, 146), (170, 176, 202), (222, 226, 240), (252, 252, 255)]
BLACK = [(12, 9, 20), (22, 18, 36), (36, 30, 56), (60, 52, 86)]
CAPE = [(28, 6, 16), (62, 10, 24), (112, 20, 34), (166, 38, 44)]
RICH = [(74, 44, 26), (146, 94, 38), (214, 160, 66), (255, 226, 132)]
BLOOD = [(50, 6, 16), (120, 14, 28), (206, 38, 40), (255, 110, 80), (255, 224, 190)]
FACE = """
....hhhhhhh.....
...hhhhhhhhh....
..hhGGGGGGGGg...
..hGgGcGgGcGG...
..hhffffffff#...
.hhHffffffff#...
.hhHdfffffff#...
.hhd###ff###f#..
.hHdkeedfkeef#..
.hHddkkdffkkf#..
.hHdddfdfffff#..
.hHHddfddffff#..
.hHHdddf##fff#..
.hhHdcdffffff#..
..hHddc#####f#..
..hHHddfffdf#...
..hhH#ddddd#....
...hH.#####.....
"""
CRACKED = """
....hhhhhhh.....
...hhhhhhhhh....
..hhGGGGGGGGg...
..hGgGcGgGcGG...
..hhffffckkk#...
.hhHffffckkc#...
.hhHdfffcckk#...
.hhd###fc###k#..
.hHdkeedckeek#..
.hHddkcdkckkk#..
.hHddcfdkkckk#..
.hHHdcfdckkkk#..
.hHHd######kk#..
.hhHd#tktktk##..
..hHd#rrrrrr#...
..hHH#tktktk#...
..hhH#######....
...hH.#####.....
"""


def halo(p, x, y, turn, rage, open_=1.0):
    """A dark golden ring behind his head. The blades turn."""
    ramp = BLOOD if rage else CRYSTAL
    r = 23 * open_
    count = 12
    for i in range(count):
        a = turn + i * math.tau / count
        long = (15 if i % 2 else 22) * (1.35 if rage else 1.0) * open_
        p.splinter((x + math.cos(a) * r, y + math.sin(a) * r), a, long, 3.0 if i % 2 else 3.8, ramp, dark=0.12 if i % 2 else 0)
    ring = np.abs(np.hypot(p.xx - p.at((x, y))[0], p.yy - p.at((x, y))[1]) - r)
    p.outlined(ring < 3, ring < 2)
    p.fill(ring < 2, 0.75 - (p.yy - p.at((x, y))[1] + r) / (2 * r) * 0.5, RICH, 0.3)


def sword(p, x, y, angle, rage, length=48):
    """A greatsword: golden hilt, blade of one long crystal."""
    c, s = math.cos(angle), math.sin(angle)
    ramp = BLOOD if rage else CRYSTAL
    p.limb((x - c * 9, y - s * 9), (x + c * 6, y + s * 6), 1.6, 1.6, BLACK)
    p.limb((x - c * 10, y - s * 10), (x - c * 9, y - s * 9), 2.2, 2.2, RICH)
    p.splinter((x + c * 7, y + s * 7), angle, length, 3.6, ramp)
    p.limb((x + c * 7 - s * 8, y + s * 7 + c * 8), (x + c * 7 + s * 8, y + s * 7 - c * 8), 1.8, 1.8, RICH)
    p.limb((x + c * 7, y + s * 7), (x + c * 8, y + s * 8), 2.6, 2.6, ramp)


def arm(p, side, target, rage):
    shoulder = (side * 14, -64)
    e = elbow(shoulder, target, 17, 17, side)
    p.limb(shoulder, e, 4.6, 3.6, SKIN)
    p.limb(e, target, 3.6, 2.8, SKIN)
    for k in (0.35, 0.6):  # golden arm guard
        c = (e[0] + (target[0] - e[0]) * k, e[1] + (target[1] - e[1]) * k)
        p.limb((c[0] - 0.8, c[1]), (c[0] + 0.8, c[1]), 3.8, 3.8, RICH)
    p.limb((target[0] - 1, target[1]), (target[0] + 1, target[1]), 3.0, 3.0, SKIN)


def frame(breath=0.0, right=(21, -34), blade=1.45, left=(-24, -44), gem=True, lean=0.0, squash=1.0, head=(1, 0), turn=0.0, sit=False,
          eyes=1.0, trail=None, rage=False, ring=1.0):
    p = Paint(lean, squash)
    rnd = random.Random(4)
    s = math.sin(breath)
    up = -1.0 * s
    glow = (110, 205, 255) if not rage else (255, 62, 44)
    ramp = BLOOD if rage else CRYSTAL
    hx, hy = head[0], -88 + head[1] + up
    if ring > 0.05:
        halo(p, hx - 1, hy + 8, turn, rage, ring)
    if rage:  # arms of crystal have grown out of his back
        for side in (-1, 1):
            for k, (a, l) in enumerate(((0.55, 34), (0.05, 40), (-0.42, 36))):
                base = (side * 10, -58 + up)
                angle = -a + 0.06 * math.sin(breath + k)
                knee = (base[0] + side * math.cos(angle) * l * 0.55, base[1] + math.sin(angle) * l * 0.55 - 6)
                p.limb(base, knee, 2.6, 2.0, BLACK)
                p.splinter(knee, angle + 0.5 if side > 0 else math.pi - angle - 0.5, l, 3.6, BLOOD, dark=0.05 * k)
    hem = -2 if not sit else -1
    # cape
    for side in (-1, 1):
        edge = [(0, -68 + up), (side * 17, -67 + up)]
        for i in range(7):
            y = -58 + i * 9
            edge.append((side * (19 + i * 2.1 + 2.2 * math.sin(breath + i * 0.9)) - lean * 10, y))
        for i in range(6):
            edge.append((side * (32 - i * 6) + 1.5 * math.sin(breath + i), hem - (0 if i % 2 else 5)))
        edge.append((0, -6))
        m = p.mask(edge)
        g = m.copy(); g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]; g[1:] |= m[:-1]
        p.outlined(g, m)
        fold = np.sin((p.xx - OX) * 0.62 / (0.5 + p.yy / H * 0.8) + breath * 0.5) * 0.5 + 0.5
        p.fill(m, 0.1 + 0.68 * fold * np.clip((p.yy - 66) / 60 + 0.25, 0.2, 1), CAPE, 0.4)
    # white hair down his back
    for side in (-1, 1):
        lock = [(hx + side * 5, hy + 3), (hx + side * 10, hy + 12), (side * 13 + 2 * math.sin(breath), -56), (side * 11 + 3 * math.sin(breath + 1), -40), (side * 7, -50), (hx + side * 3, hy + 18)]
        m = p.mask(lock)
        g = m.copy(); g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]; g[1:] |= m[:-1]
        p.outlined(g, m)
        p.fill(m, 0.35 + 0.4 * ((p.xx + p.yy // 5) % 4 < 2), HAIR, 0.3)
    arm(p, -1, left, rage)
    if gem:  # a crystal floats over his open hand
        gx, gy = left[0] - 1, left[1] - 13 + 1.5 * math.sin(breath + 1)
        for a, l in ((-1.57, 9), (1.57, 6), (0, 4), (math.pi, 4)):
            p.splinter((gx, gy), a, l, 2.4, ramp)
    # robe
    if sit:
        robe = [(-10, -46), (10, -46), (16, -30), (19, -24), (20, -14), (17, -1), (-17, -1), (-20, -14), (-19, -24), (-16, -30)]
    else:
        robe = [(-9, -48 + up), (9, -48 + up), (12, -34), (15, -18), (19 + s, -6)] + [(17 - i * 5.6 + s, hem - (3 if i % 2 else 0)) for i in range(7)] + [(-19 + s, -6), (-15, -18), (-12, -34)]
    m = p.mask(robe)
    g = m.copy(); g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]; g[1:] |= m[:-1]
    p.outlined(g, m)
    fold = np.sin((p.xx - OX) / (1.7 + np.clip(p.yy - 100, 0, 60) * 0.02) + 0.6) * 0.5 + 0.5
    p.fill(m, 0.12 + 0.6 * fold, BLACK, 0.5)
    cloth = [(-5, -46 + up), (5, -46 + up), (6, -20), (7, -8), (0, -3), (-7, -8), (-6, -20)]
    m2 = p.mask(cloth) & m
    p.fill(m2, 0.75 - np.abs(p.xx - OX) / 18, SKIN, 0.3)
    for y in range(-42, -8, 1):
        for sx in (-1, 1):
            w = 5 + max(0, y + 20) / 8
            if y % 2 == 0:
                p.dot(sx * w, y, RICH[2])
    for a, l in ((-1.57, 9), (-2.2, 6), (-0.94, 6)):  # his sign
        p.splinter((0, -22), a, l, 1.6, ramp)
    # chest of marble
    chest = [(-15, -66 + up), (-6, -70 + up), (6, -70 + up), (15, -66 + up), (13, -57 + up), (9, -46 + up), (-9, -46 + up), (-13, -57 + up)]
    m = p.mask(chest)
    g = m.copy(); g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    p.outlined(g, m)
    p.fill(m, 0.92 - np.abs(p.xx - OX - 3) / 26 - np.clip(p.yy - 82, 0, 30) / 90, SKIN, 0.35)
    for x0, x1, y in ((-9, -1, -59), (1, 9, -59), (-5, 5, -53), (-5, 5, -49)):  # muscles
        for x in range(x0, x1):
            p.dot(x, y + up + (0 if abs(x - (x0 + x1) / 2) < 3 else -1), SKIN[1])
    for y in range(-58, -47):
        p.dot(0, y + up, SKIN[1])
    for i in range(3 if not rage else 7):  # veins of crystal under the skin
        x, y = rnd.uniform(-9, 9), rnd.uniform(-66, -60)
        for _ in range(9):
            p.dot(x, y + up, glow)
            x += rnd.choice((-1, 0, 1)); y += 1
    p.limb((-1, -62 + up), (1, -62 + up), 3.4, 3.4, RICH)
    p.limb((-0.5, -62 + up), (0.5, -62 + up), 2.0, 2.0, ramp[2:])
    p.limb((-10, -46 + up), (0, -43 + up), 1.8, 2.2, RICH)
    p.limb((10, -46 + up), (0, -43 + up), 1.8, 2.2, RICH)
    # collar and shoulders of gold
    for side in (-1, 1):
        p.limb((side * 12, -69 + up), (side * 3, -70 + up), 2.4, 2.0, RICH)
        for a, l in ((-0.35, 13), (-0.85, 17), (-1.3, 11)):
            p.splinter((side * 15, -67 + up), a if side > 0 else math.pi - a, l * (1.3 if rage else 1), 2.8, ramp, dark=0.08)
        p.limb((side * 13, -66 + up), (side * 18, -63 + up), 4.6, 3.8, RICH)
    # head
    p.limb((0, -68 + up), (hx, hy + 16), 3.4, 3.4, SKIN[:3])
    for px, l in ((-6, 9), (-3, 12), (0.5, 17), (4, 12), (7, 9)):  # crown
        p.splinter((hx + px, hy + 3), -1.57 + px * 0.045, l, 1.7, RICH)
    colors = {"#": INK, "h": HAIR[3], "H": HAIR[1], "f": SKIN[3], "d": SKIN[2], "k": (10, 7, 16), "G": RICH[2], "g": RICH[3], "c": glow, "e": glow, "r": (150, 20, 30), "t": (250, 244, 232)}
    if eyes < 0.1:
        colors["e"] = SKIN[1]
        colors["k"] = SKIN[1]
    p.stamp_wide(CRACKED if rage else FACE, hx - 7, hy, colors)
    if eyes > 0.1:
        for ex in (-1.5, 4.5):
            p.glow(hx + ex - 1, hy + 8.5, 6 if not rage else 8, glow, 0.7 * eyes)
        for ex in (-3, 3):
            p.dot(hx + ex, hy + 8, (240, 252, 255) if not rage else (255, 230, 190), 2, 1)
        if rage:
            for k in range(4):
                p.dot(hx + 5 + k % 2, hy + 6 - k * 2, glow, 2 if k < 2 else 1, 2)
    # sword arm in front
    if trail:  # the light of the stroke
        a0, a1, r0, r1 = trail
        cx, cy = p.at((8, -56))
        ang, dist = np.arctan2(p.yy - cy, p.xx - cx), np.hypot(p.xx - cx, p.yy - cy)
        t = np.clip((ang - a0) / (a1 - a0), 0, 1)
        arc = (ang > a0) & (ang < a1) & (dist < r1) & (dist > r1 - (r1 - r0) * t ** 0.7) & (p.a[..., 3] == 0)
        p.fill(arc, 0.35 + 0.6 * t, ramp[2:], 0.5)
    sword(p, right[0], right[1], blade, rage)
    arm(p, 1, right, rage)
    return Image.fromarray(p.a)


def wheel(i, rage):
    """The rush: he is gone, only his halo races over the floor like a saw of light. Low enough to jump over."""
    p = Paint()
    ramp = BLOOD if rage else CRYSTAL
    glow = (110, 205, 255) if not rage else (255, 62, 44)
    turn = i * math.tau / 12 / 4 * 2
    for k in range(9):  # the light that stays behind
        y = -34 + k * 4
        long = 26 + (k * 7 + i * 5) % 23
        p.limb((-18 - long, y), (-14, y), 0.5, 1.6, ramp[1:4])
    for k in range(12):
        a = turn + k * math.tau / 12
        p.splinter((math.cos(a) * 12, -18 + math.sin(a) * 12), a + 0.45, 15 if k % 2 else 19, 3.6, ramp, dark=0.12 if k % 2 else 0)
    ring = np.abs(np.hypot(p.xx - OX, p.yy - OY + 18) - 12)
    p.outlined(ring < 3.6, ring < 2.6)
    p.fill(ring < 2.6, 0.6 + 0.35 * np.sin(np.arctan2(p.yy - OY + 18, p.xx - OX) * 3 + turn * 4), RICH, 0.3)
    p.limb((-1, -18), (1, -18), 7.5, 7.5, BLACK)
    for ex in (-2, 4):
        p.dot(ex - 1, -20, glow, 4, 2)
        p.dot(ex, -20, (250, 250, 250), 2, 1)
    return Image.fromarray(p.a)


def dissolve(im, k, seed=9):
    """Death: the marble breaks into light from the feet upwards."""
    a = np.array(im)
    rough = np.random.default_rng(seed).random((H // 2 + 1, W // 2 + 1)).repeat(2, 0).repeat(2, 1)[:H, :W]
    value = rough * 0.55 + (1 - np.mgrid[0:H, 0:W][0] / H) * 0.75
    gone = value < k * 1.3
    out = a.copy()
    out[gone, 3] = 0
    edge = ~gone & (value < k * 1.3 + 0.09) & (a[..., 3] > 0)
    out[edge, :3] = (255, 236, 200)
    return Image.fromarray(out)


def build():
    tau, sets = math.tau, {}
    pool = ProcessPoolExecutor(4, multiprocessing.get_context("fork"))
    job = pool.submit
    for rage in (False, True):
        n, base = "rage_" if rage else "", {"rage": rage}
        step = tau / 12 / 8   # the halo turns by one blade in eight frames: no jump at the end
        sets[n + "idle"] = [job(frame, i / 8 * tau, right=(23, -42 - math.sin(i / 8 * tau)), blade=0.78, left=(-32, -51 - 1.5 * math.sin(i / 8 * tau)), turn=i * step, **base) for i in range(8)]
        sets[n + "windup"] = [job(frame, 0.5, right=((22, -58), (10, -88), (-2, -92))[i], blade=(-0.6, -1.9, -2.6)[i], left=(-20, -52), gem=False, turn=i * step, head=(1 - i, 0), lean=-0.05 * i, **base) for i in range(3)]
        sets[n + "claw"] = [job(frame, 1.0, right=((30, -78), (40, -54), (36, -36), (32, -32))[i], blade=(-0.7, 0.15, 0.85, 1.05)[i], left=(-26, -56), gem=False, lean=(0.1, 0.2, 0.2, 0.1)[i], head=(3, 1),
                                trail=((-1.9, -0.5, 62, 74), (-1.5, 0.25, 64, 80), (-0.7, 0.8, 70, 80), None)[i], turn=i * step, **base) for i in range(4)]
        sets[n + "cast"] = [job(frame, i, right=(26 + i, -58 - i * 6), blade=-1.2 - 0.04 * i, left=(-26 - i, -58 - i * 6), turn=i * tau / 12 / 3, ring=1.0 + i * 0.05, head=(1, -1), **base) for i in range(6)]
        sets[n + "run"] = [job(wheel, i, rage) for i in range(4)]
        sets[n + "hurt"] = [job(frame, i / 4 * tau, right=(17, -48), blade=1.4, left=(-14, -30), gem=False, squash=0.86, lean=0.08, head=(4, 5), eyes=0.4, ring=0.8, turn=0.2, **base) for i in range(4)]
    sets["sleep"] = [job(frame, i / 4 * tau, right=(25, -36), blade=1.25, left=(-24, -34), gem=False, sit=True, head=(2, 3), eyes=0.0, ring=1.0, turn=i * tau / 48) for i in range(4)]
    sets["death"] = [job(frame, i * 0.6, right=(26, -40 - i), blade=0.9, left=(-26, -66 - i * 2), gem=False, head=(-1, -2), rage=True, turn=i * 0.2, ring=1.0 + i * 0.06) for i in range(8)]
    done = {name: [f.result() for f in frames] for name, frames in sets.items()}
    pool.shutdown()
    done["death"] = [dissolve(im, i / 7) for i, im in enumerate(done["death"])]
    return done


def crystals(folder):
    """What he throws and calls out of the floor: pillars (three pictures blue, three red), a falling blade, a flying shard."""
    sheet = Image.new("RGBA", (44 * 6, 84))
    for c, ramp in enumerate((CRYSTAL, BLOOD)):
        for i, grown in enumerate((0.35, 0.75, 1.0)):
            p = Paint()
            for k, (x, a, l, w) in enumerate(((-12, -0.22, 40, 5), (12, 0.2, 44, 5.5), (-6, -0.08, 62, 6), (7, 0.1, 58, 6), (0, 0.0, 78, 7.5), (-15, -0.4, 22, 4), (15, 0.42, 24, 4))):
                p.splinter((x, 1), -math.pi / 2 + a, l * grown, w, ramp, dark=0.1 if k % 2 else 0.0)
            sheet.paste(Image.fromarray(p.a).crop((OX - 22, OY - 83, OX + 22, OY + 1)), ((c * 3 + i) * 44, 0))
    sheet.save(os.path.join(folder, "king_pillar.png"))
    p = Paint()
    p.splinter((0, -44), math.pi / 2, 46, 5.5)
    p.splinter((0, -44), -math.pi / 2, 7, 5)
    Image.fromarray(p.a).crop((OX - 9, OY - 52, OX + 9, OY + 4)).save(os.path.join(folder, "king_blade.png"))
    p = Paint()
    p.splinter((-3, -40), math.pi, 10, 2.6)
    p.splinter((-5, -40), 0, 20, 4.2)
    Image.fromarray(p.a).crop((OX - 14, OY - 46, OX + 16, OY - 34)).save(os.path.join(folder, "king_shard.png"))


def save(folder):
    crystals(folder)
    for name, frames in build().items():
        sheet = Image.new("RGBA", (W * len(frames), H))
        for i, im in enumerate(frames):
            sheet.paste(im, (i * W, 0))
        sheet.save(os.path.join(folder, "king_%s.png" % name))
