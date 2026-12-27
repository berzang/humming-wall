"""Makes Aren, the hero, from the Fantasy Knight (aamatniekss): the strong animations stay, the knight goes.

The helmet is replaced by the head of a young man, the plates become a leather vest, trousers and boots, the golden
sleeves become bare arms. The bow poses, the stroke downwards and the things on his back are drawn here.
"""
import math
import os

from PIL import Image, ImageDraw

AIMS = [-68, -45, -22, 0, 22, 45, 68, 90]   # degrees of the bow poses, also in figure.gd
SIZE = (120, 80)          # every frame has this size, the feet are at (55, 80)
OUTLINE = (26, 14, 19)
LIGHT, MID, DARK, SHINE = (199, 199, 176), (134, 130, 115), (58, 56, 54), (230, 230, 212)   # steel of the knight
GOLD = {(159, 128, 63): 0, (105, 85, 42): 1, (54, 41, 23): 2}
RED = {(131, 60, 34): (158, 58, 46), (72, 26, 19): (98, 34, 36)}

LEATHER = {LIGHT: (192, 140, 92), MID: (142, 95, 62), DARK: (86, 57, 47), SHINE: (214, 166, 112)}
TROUSERS = {LIGHT: (156, 112, 74), MID: (106, 82, 74), DARK: (66, 56, 66), SHINE: (156, 112, 74)}
BLADE = {LIGHT: (214, 216, 222), MID: (140, 144, 164), DARK: (96, 98, 120), SHINE: (252, 250, 240)}
SKIN = [(238, 186, 146), (192, 134, 106), (122, 80, 72)]
BELT = [(176, 124, 70), (124, 82, 52), (74, 48, 42)]

HEAD_COLORS = {"#": OUTLINE, "H": (62, 38, 36), "h": (104, 66, 46), "i": (146, 98, 62), "f": SKIN[0], "d": SKIN[1], "D": (150, 98, 84),
               "e": (38, 28, 40), "w": (250, 236, 220)}
HEAD = """
....##.##...
..##hi#ih##.
.#ihhhihhhi#
#hhihhhihhh#
.#Hhhhhhhfh#
#HhhhdhffhH#
.#HhdffffD#.
.#hdfefffe#.
.##Hffffffd#
..#Hdffff##.
..##dffd#...
....####....
"""

HELMETS = {  # the helmet from the front and from the side, as letters: # outline, a b c steel
    "front": ["..####..", ".#aabb#.", "#aacabb#", "#aaaa###", "#bbaaca#", "#bcbccaa", "#bccaabb", "##baaab#", ".##bab#."],
    "side": ["...####..", "..#baaa#.", ".#baaaab#", "#baaaaab#", "#bbaaaacc", "#babbcacc", "#baaaccbb", "#baaabb#.", ".#bab##.."],
}
LETTERS = {OUTLINE: "#", MID: "a", DARK: "b", LIGHT: "c"}


def picture(text, colors):
    rows = text.strip("\n").split("\n")
    im = Image.new("RGBA", (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                im.putpixel((x, y), colors[c] + (255,))
    return im


def face():
    """Only the head, also used as the marker on the map."""
    return picture(HEAD, HEAD_COLORS)


def find_helmet(im):
    """Returns (matching points, x, y, kind)."""
    px, best = im.load(), (0, 0, 0, "")
    for kind, rows in HELMETS.items():
        for y in range(im.height - 9):
            for x in range(im.width - 9):
                hits = 0
                for j, row in enumerate(rows):
                    for i, c in enumerate(row):
                        p = px[x + i, y + j]
                        hits += (c == "." or (p[3] > 0 and LETTERS.get(p[:3]) == c))
                best = max(best, (hits, x, y, kind))
    return best


def blade_pixels(im):
    """The sword and its trace: large light areas."""
    px, seen, blade = im.load(), set(), set()
    steel = (LIGHT, MID, DARK, SHINE)
    for y in range(im.height):
        for x in range(im.width):
            if (x, y) in seen or not px[x, y][3] or px[x, y][:3] not in steel:
                continue
            part, todo = [], [(x, y)]
            while todo:
                cx, cy = todo.pop()
                if (cx, cy) in seen or not (0 <= cx < im.width and 0 <= cy < im.height) or not px[cx, cy][3] or px[cx, cy][:3] not in steel:
                    continue
                seen.add((cx, cy))
                part.append((cx, cy))
                todo += [(cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)]
            light = sum(px[p][:3] in (LIGHT, SHINE) for p in part)
            if len(part) >= 14 and light > 0.6 * len(part):
                blade.update(part)
    return blade


def dot(im, x, y, color, over=True):
    x, y = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
    if 0 <= x < im.width and 0 <= y < im.height and (over or im.getpixel((x, y))[3] == 0):
        im.putpixel((x, y), color + (255,))


def line(im, a, b, color, over=True):
    steps = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) or 1
    for i in range(steps + 1):
        dot(im, a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps, color, over)


def outlined(size, draw):
    """Draws on an empty picture and adds the dark edge that all of his parts have."""
    part = Image.new("RGBA", size)
    draw(part)
    out = Image.new("RGBA", size)
    for y in range(size[1]):
        for x in range(size[0]):
            if part.getpixel((x, y))[3] == 0 and any(0 <= x + i < size[0] and 0 <= y + j < size[1] and part.getpixel((x + i, y + j))[3]
                    for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), OUTLINE + (255,))
    out.alpha_composite(part)
    return out


def arm(im, shoulder, elbow, hand, far=False):
    """Bare upper arm, leather bracer, hand: as strong as in the other frames."""
    dim = (lambda c: tuple(int(v * 0.66) for v in c)) if far else (lambda c: c)

    def draw(p):
        for a, b, tones in [(shoulder, elbow, (SKIN[0], SKIN[1])), (elbow, hand, (LEATHER[MID], LEATHER[DARK]))]:
            flat = abs(b[0] - a[0]) >= abs(b[1] - a[1])
            for k, c in [(2, tones[1]), (-1, tones[0]), (0, tones[0]), (1, tones[0] if a == shoulder else tones[1])]:
                o = (0, k) if flat else (-k, 0)
                line(p, (a[0] + o[0], a[1] + o[1]), (b[0] + o[0], b[1] + o[1]), dim(c))
        for x in range(-1, 2):
            for y in range(-1, 3):
                dot(p, hand[0] + x, hand[1] + y, dim(SKIN[1] if y == 2 else SKIN[0]))
    im.alpha_composite(outlined(im.size, draw))


def bow(im, grip, pull, angle, arrow, height=14):
    """angle: where he aims (0 = ahead, 90 = up), pull: how far the string is drawn."""
    c, d = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    turn = lambda x, y: (grip[0] + x * c + y * d, grip[1] - x * d + y * c)
    end = -4

    def wood(p):
        for i in range(-height * 2, height * 2 + 1):
            y = i / 2.0
            x = 1 - 5.0 * (abs(y) / height) ** 2
            dot(p, *turn(x, y), (182, 122, 70))
            if abs(y) < height * 0.6:
                dot(p, *turn(x - 1, y), (120, 76, 50))
    im.alpha_composite(outlined(im.size, wood))
    for a, b in [((end, -height), (end - pull, 0)), ((end - pull, 0), (end, height))]:
        line(im, turn(*a), turn(*b), (232, 224, 206))
    if arrow:
        line(im, turn(end - pull, 0), turn(8, 0), (222, 196, 150))
        for k in (8, 9, 10):
            dot(im, *turn(k, 0), (240, 244, 248))


def back_gear(neck):
    """Bow and quiver on his back, behind the body."""
    def draw(p):
        for i in range(18):
            k = i / 17.0
            x, y = neck[0] - 6 - 3.0 * math.sin(math.pi * k) + 3 * (0.5 - k) * -1, neck[1] - 5 + i
            dot(p, x, y, (182, 122, 70))
            dot(p, x + 1, y, (120, 76, 50))
        for k in range(3):  # arrows
            line(p, (neck[0] - 6 + k * 2, neck[1] - 6 + k % 2), (neck[0] - 4 + k * 2, neck[1] + 1), (226, 214, 196) if k % 2 == 0 else (186, 70, 56))
    return outlined(SIZE, draw)


def sheath(neck, hilt=True):
    """The sword on his hip. Returns the scabbard (behind the body) and the hilt (in front of it)."""
    x, y = neck[0] + 5, neck[1] + 9

    def scabbard(p):
        for i in range(20):
            sx, sy = x - i * 0.86, y + i * 0.5
            for w in range(3):
                dot(p, sx, sy + w, (142, 60, 50) if w == 0 else (104, 42, 42))
        for i in (0, 1, 18, 19):  # brass mouth and tip
            for w in range(3):
                dot(p, x - i * 0.86, y + i * 0.5 + w, BELT[0])

    def grip(p):
        line(p, (x, y - 2), (x + 3, y + 2), (232, 190, 104))      # guard
        line(p, (x + 2, y - 1), (x + 5, y - 3), (96, 62, 48))      # grip
        dot(p, x + 6, y - 4, (232, 190, 104))
        dot(p, x + 6, y - 3, (232, 190, 104))
    return outlined(SIZE, scabbard), outlined(SIZE, grip) if hilt else Image.new("RGBA", SIZE)


def recolour(im, hip):
    """hip: row where the vest ends and the trousers begin."""
    px, blade = im.load(), blade_pixels(im)
    box = im.getbbox()
    for y in range(im.height):
        for x in range(im.width):
            p = px[x, y]
            if not p[3]:
                continue
            c = p[:3]
            near_body = abs(x - recolour.middle) <= 13 and hip - 9 < y < hip + 2 and c in (MID, DARK)
            if (x, y) in blade and not near_body:
                c = BLADE[c]
            elif c in LEATHER:
                c = (LEATHER if y < hip or y >= box[3] - 3 else TROUSERS)[c]
            elif c in GOLD:
                on_belt = hip - 4 <= y <= hip + 3 and abs(x - recolour.middle) <= 5
                c = (BELT if on_belt else SKIN)[GOLD[c]]
            elif c in RED:
                c = RED[c]
            px[x, y] = c + (255,)


def young_man(im, gear=True, hip=18, head_dx=0, sword=True):
    """One frame of the knight -> one frame of Aren."""
    im = im.copy()
    hits, hx, hy, kind = find_helmet(im)
    young_man.report = (hits, hx, hy, kind)
    rows = HELMETS[kind]
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != "." and not (j == 8 and im.getpixel((hx + i, hy + j))[:3] in RED):
                im.putpixel((hx + i, hy + j), (0, 0, 0, 0))
    for i in range(1, 8):  # neck
        for j in (7, 8, 9):
            if 2 <= i <= 5 and im.getpixel((hx + i, hy + j))[3] == 0:
                im.putpixel((hx + i, hy + j), SKIN[1] + (255,))
    recolour.middle = hx + 4
    recolour(im, hy + hip)
    out = back_gear((hx + 2, hy + 9)) if gear else Image.new("RGBA", im.size)
    if gear:
        scabbard, grip = sheath((hx + 2, hy + 9 - (18 - hip)), sword)
        out.alpha_composite(scabbard)
    out.alpha_composite(im)
    if gear:
        out.alpha_composite(grip)
    out.alpha_composite(face(), (hx - 2 + head_dx, hy - 3))
    return out


def without_arms(im):
    """The first standing frame without the hanging arms, for the poses with the bow."""
    im = im.copy()
    for y in range(80):
        for x in range(120):
            if (x <= 49 and y >= 52 and not (y >= 68)) or (x <= 48 and y >= 50 and y < 68) or (x >= 60 and 51 <= y < 68) or (y == 68 and (x <= 48 or x >= 62)):
                im.putpixel((x, y), (0, 0, 0, 0))
    for y in range(53, 62):  # close the edge of the vest
        for x in (50, 60):
            if im.getpixel((x, y))[3] == 0:
                im.putpixel((x, y), OUTLINE + (255,))
    return im


def build(packs):
    folder = os.path.join(packs, "knight", "Colour1", "Outline", "120x80_PNGSheets")

    def sheet(name):
        im = Image.open(os.path.join(folder, "_%s.png" % name)).convert("RGBA")
        return [im.crop((i * 120, 0, i * 120 + 120, 80)) for i in range(im.width // 120)]
    combo = sheet("AttackComboNoMovement")
    frames, build.report = {}, {}
    plan = {"idle": (sheet("Idle"), 18), "run": (sheet("Run"), 18), "jump": (sheet("Jump"), 18), "jump_to_fall": (sheet("JumpFallInbetween"), 18),
            "fall": (sheet("Fall"), 18), "attack_1": (combo[1:4], 18), "attack_2": (combo[6:9], 18), "dash": (sheet("Dash"), 18),
            "hurt": (sheet("Hit"), 18), "kneel": (sheet("Crouch"), 15), "wall_slide": (sheet("WallSlide"), 18)}
    for name, (source, hip) in plan.items():
        frames[name] = []
        for f in source:
            frames[name].append(young_man(f, hip=hip, sword=not name.startswith("attack")))
            build.report.setdefault(name, []).append(young_man.report)

    body = young_man(without_arms(sheet("Idle")[0]), gear=False)
    legs = young_man(sheet("Fall")[0], gear=False)

    def down():  # both hands on the sword, point first
        out = back_gear((52, 45))
        for y in range(60, 70):  # without the hands of the falling frame
            for x in list(range(0, 49)) + list(range(64, 120)):
                legs.putpixel((x, y), (0, 0, 0, 0))
        out.alpha_composite(legs.crop((0, 60, 120, 80)), (0, 56))
        out.alpha_composite(body.crop((0, 0, 120, 62)), (0, -6))

        def draw(p):
            for k in range(20):
                dot(p, 57, 60 + k, BLADE[SHINE])
                dot(p, 58, 60 + k, BLADE[LIGHT if k < 17 else SHINE])
            line(p, (54, 59), (61, 59), BELT[0])
        out.alpha_composite(outlined(SIZE, draw))
        arm(out, (62, 48), (63, 53), (59, 56), far=True)
        arm(out, (51, 48), (51, 53), (56, 56))
        return out
    frames["attack_3"] = [down()] * 3

    for angle in AIMS:
        name = "shoot_%d" % angle
        c, d = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        at = lambda reach: (57 + reach * c, 55 - reach * d)
        frames[name] = []
        for pull, arrow in [(3, True), (9, True), (0, False)]:
            out = sheath((54, 51))[0]
            arm(out, (61, 54), at(9), at(15), far=True)
            out.alpha_composite(body)
            out.alpha_composite(sheath((54, 51))[1])
            bow(out, at(16), pull, angle, arrow)
            arm(out, (51, 54), (50 + 3 * d, 57 + 2 * d), at(16 - 4 - pull) if arrow else at(-4))
            frames[name].append(out)
        frames[name].append(frames[name][-1])

    def guard(sparks):  # the sword held up in front of him
        out = sheath((54, 51), False)[0]
        arm(out, (61, 54), (65, 59), (68, 57), far=True)
        out.alpha_composite(body)

        def blade(p):
            for k in range(25):
                x = 71 - k * 0.22
                dot(p, x, 60 - k, BLADE[LIGHT])
                dot(p, x + 1, 60 - k, BLADE[SHINE])
            line(p, (68, 60), (75, 61), BELT[0])
            line(p, (71, 62), (71, 65), BELT[2])
        out.alpha_composite(outlined(SIZE, blade))
        arm(out, (51, 54), (59, 62), (69, 62))
        if sparks:
            for a in range(0, 360, 40):
                for r in range(4, 11 if a % 80 == 0 else 8):
                    dot(out, 73 + r * math.cos(math.radians(a)), 46 + r * math.sin(math.radians(a)), (255, 246, 206) if r < 7 else (255, 196, 96))
        return out
    frames["block"] = [guard(False), guard(True)]

    # --- on Ember: he sits in the saddle, hip at (55, 58), one leg down her side (feet of the frame stay at (55, 80))
    bust = without_arms(sheet("Idle")[0])
    top = young_man(bust, gear=False)

    def rider(mode, i):
        lean = {"ride": 0.30, "attack": 0.36, "shoot": 0.16, "air": 0.42}[mode]
        lift = {"ride": (0, 1, 1, 0)[i % 4], "air": 3}.get(mode, 1)
        out = Image.new("RGBA", SIZE)

        def far_leg(p):
            for k in (0, 1, 2):
                line(p, (58, 59 + k), (67, 64 + k), TROUSERS[DARK])
        out.alpha_composite(outlined(SIZE, far_leg))

        def saddle(p):
            for k in range(4):
                line(p, (47 + k // 2, 60 + k), (66 - k // 2, 60 + k), [(150, 58, 46), (122, 40, 40), (94, 30, 36), (72, 24, 32)][k])
            line(p, (47, 58), (47, 60), BELT[1])
            line(p, (65, 57), (66, 60), BELT[1])
        out.alpha_composite(outlined(SIZE, saddle))
        body = Image.new("RGBA", SIZE)
        gear = back_gear((54, 51))
        for layer in (gear, top):
            for y in range(30, 64):  # every row a little further to the front: he leans over her neck
                row = layer.crop((0, y, 120, y + 1))
                body.alpha_composite(row, (max(0, int(round((63 - y) * lean))), y))
        shift = -5 - lift
        moved = lambda x, y: (x + (63 - y) * lean, y + shift)
        if mode == "shoot":
            hand = moved(68, 53)
            arm(out, moved(60, 54), moved(64, 54), hand, far=True)
        elif mode == "ride":
            arm(out, moved(60, 54), moved(65, 59), moved(70, 57), far=True)
        out.alpha_composite(body.crop((0, 0, 120, 64)), (0, shift) if shift >= 0 else (0, 0), (0, -min(shift, 0)))

        def leg(p):
            for k, tone in enumerate((LIGHT, MID, MID, DARK, DARK)):
                line(p, (54, 57 - lift // 2 + k), (63, 62 + k), TROUSERS[tone])       # thigh
            for k, tone in enumerate((DARK, MID, MID, LIGHT)):
                line(p, (59 + k, 64), (56 + k, 73), TROUSERS[tone] if k else TROUSERS[DARK])  # calf
            for k, tone in enumerate((DARK, MID, MID, LIGHT)):
                line(p, (57 + k, 70), (55 + k, 77), LEATHER[tone])                    # boot
            line(p, (55, 77), (62, 78), LEATHER[DARK])
            line(p, (56, 76), (62, 77), LEATHER[MID])
        out.alpha_composite(outlined(SIZE, leg))
        for y in range(66, 80):  # stirrup
            dot(out, 60, y, BELT[2], over=False)
        if mode in ("ride", "air"):
            hand = moved(71, 58)
            line(out, hand, (86, 50), BELT[2])
            line(out, (hand[0], hand[1] + 1), (86, 52), BELT[1])
            arm(out, moved(51, 54), moved(57, 60), hand)
        elif mode == "attack":
            elbow_, hand = ((46, 46), (44, 38)), 0
            at = [(moved(47, 47), moved(45, 39), (-0.6, -1.0)), (moved(60, 52), moved(70, 50), (1.0, 0.05)), (moved(58, 58), moved(67, 63), (0.85, 0.6))][i]

            def blade(p):
                x, y = at[1]
                dx, dy = at[2]
                n = math.hypot(dx, dy)
                for k in range(27):
                    dot(p, x + dx / n * k, y + dy / n * k, BLADE[LIGHT])
                    dot(p, x + dx / n * k + (0 if abs(dx) > abs(dy) else 1), y + dy / n * k + (1 if abs(dx) > abs(dy) else 0), BLADE[SHINE])
                line(p, (x - dy / n * 3 + dx / n * 3, y + dx / n * 3 + dy / n * 3), (x + dy / n * 3 + dx / n * 3, y - dx / n * 3 + dy / n * 3), BELT[0])
            out.alpha_composite(outlined(SIZE, blade))
            arm(out, moved(51, 54), at[0], at[1])
        elif mode == "shoot":
            bow(out, moved(70, 53), (9, 0)[i], 0, i == 0)
            arm(out, moved(51, 54), moved(48, 57), moved(57 if i == 0 else 52, 53))
        return out
    frames["ride"] = [rider("ride", i) for i in range(4)]
    frames["ride_air"] = [rider("air", 0)]
    frames["ride_attack"] = [rider("attack", i) for i in range(3)]
    frames["ride_shoot"] = [rider("shoot", i) for i in range(2)]

    lying = young_man(sheet("Idle")[0], gear=False)
    lying = lying.crop(lying.getbbox()).rotate(90, expand=True)
    floor = Image.new("RGBA", SIZE)
    floor.paste(lying, (55 - lying.width // 2, SIZE[1] - lying.height))
    frames["death"] = frames["hurt"][:1] * 2 + frames["kneel"][:1] * 2 + [floor] * 5
    return frames


def save(packs, folder):
    os.makedirs(folder, exist_ok=True)
    for name, frames in build(packs).items():
        sheet = Image.new("RGBA", (SIZE[0] * len(frames), SIZE[1]))
        for i, f in enumerate(frames):
            sheet.paste(f, (i * SIZE[0], 0))
        sheet.save(os.path.join(folder, name + ".png"))
    power(folder)


def power(folder):
    """The strong strike: sword held low behind him, steel while he gathers, golden when it is ready. Made from the
    finished sheets (attack_2 and run), so it can be repeated without the packs."""
    pose = Image.open(os.path.join(folder, "attack_2.png")).convert("RGBA").crop((240, 0, 360, 80))
    run = Image.open(os.path.join(folder, "run.png")).convert("RGBA")
    steel = {(214, 216, 222), (140, 144, 164), (96, 98, 120)}
    px = pose.load()
    for y in range(60, 80):  # the wide smear of the old blade goes away
        for x in range(120):
            if px[x, y][:3] in steel or (px[x, y][:3] == (26, 14, 19) and x < 42 and y > 63):
                px[x, y] = (66, 56, 66, 255) if x > 45 and y > 65 else (0, 0, 0, 0)
    legs = 67

    def frame(under, edge, core):
        im = Image.new("RGBA", SIZE)
        if under is None:
            im.alpha_composite(pose)
        else:
            im.alpha_composite(under.crop((0, legs, 120, 80)), (0, legs))
            im.alpha_composite(pose.crop((0, 0, 120, legs)))
        blade = Image.new("RGBA", SIZE)
        d = ImageDraw.Draw(blade)
        d.line([(41, 63), (25, 77)], fill=(26, 14, 19, 255), width=5)
        d.line([(41, 63), (26, 76)], fill=edge, width=3)
        d.line([(41, 62), (26, 75)], fill=core, width=1)
        d.line([(38, 60), (44, 66)], fill=(122, 80, 40, 255), width=2)  # the guard of the sword
        im.alpha_composite(blade)
        return im

    grey, white = (178, 182, 196, 255), (252, 250, 242, 255)
    gold, amber, light = (255, 206, 96, 255), (255, 168, 60, 255), (255, 250, 214, 255)
    walk = [run.crop((i * 120, 0, i * 120 + 120, 80)) for i in range(10)]
    sheets = {
        "power": [frame(None, grey, white)], "power_walk": [frame(w, grey, white) for w in walk],
        "power_ready": [frame(None, gold, light), frame(None, amber, light)],
        "power_ready_walk": [frame(w, gold if i % 2 else amber, light) for i, w in enumerate(walk)],
    }
    for name, frames in sheets.items():
        sheet = Image.new("RGBA", (SIZE[0] * len(frames), SIZE[1]))
        for i, f in enumerate(frames):
            sheet.paste(f, (i * SIZE[0], 0))
        sheet.save(os.path.join(folder, name + ".png"))
