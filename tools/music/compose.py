"""The music of The Humming Wall, written as notes.
Usage: python3 tools/music/compose.py <GeneralUser-GS.sf2> [track ...]

One tune runs through the whole game: Runa's waltz, the dance of the night they met. It is a music box in her memories,
a sad accordion in the dark town and a jig when the lamps burn again, a gallop on the horse, and Morvath plays it
on a church organ, because he stole it.
"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor

from soundfont import SoundFont
from studio import Piece, tune

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "sounds")

# ------------------------------------------------------------------ Runa's waltz (3/4, D minor)
WALTZ_1 = "A4:2 D5:1 | F5:2 E5:.5 D5:.5 | C5:2 A4:1 | G4:2 A4:1 | Bb4:2 D5:1 | A4:1.5 G4:.5 F4:1 | E4:2 G4:1 | A4:3"
WALTZ_2 = "D5:2 F5:1 | G5:1.5 F5:.5 D5:1 | C5:2 F5:1 | E5:2 D5:1 | D5:1.5 C5:.5 Bb4:1 | A4:2 F4:1 | Bb4:1 A4:1 C#5:1 | D5:3"
WALTZ_A = WALTZ_1 + " | " + WALTZ_2
WALTZ_B = "A5:2 G5:.5 F5:.5 | G5:2 E5:1 | F5:2 D5:1 | D5:1 F5:1 Bb5:1 | A5:2 F5:1 | D5:1 G5:1 A5:1 | G5:1 E5:1 C#5:1 | D5:3"
CHORDS_1 = "Dm Bb F C Gm Dm Em7b5 A".split()
CHORDS_2 = "Dm Bb F C Gm Dm/F A7 Dm".split()
CHORDS_B = "F C/E Dm Bb F/A Gm A7 Dm".split()
ROLL3 = [0, 2, 3, 4, 3, 2]   # harp in 3/4, six eighths


def move(names, steps):
    """The same chords in another key."""
    order = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    flat = {"Db": "C#", "D#": "Eb", "Gb": "F#", "G#": "Ab", "A#": "Bb"}

    def one(word):
        root = word[:2] if len(word) > 1 and word[1] in "#b" else word[:1]
        return order[(order.index(flat.get(root, root)) + steps) % 12] + word[len(root):]
    return ["/".join(one(part) for part in name.split("/")) for name in names]


def title(font):
    p = Piece(font, 88, 48 * 3, hall=0.4, seconds=3.0)
    start = "Dm Bb Gm A".split()
    p.arpeggio("harp", start, 0, 3, 45, 76, ROLL3, .5, 58)
    p.pad("violins", start, 0, 3, 55, 72, (30, 48))
    at = 12
    p.melody("box", tune(WALTZ_A, 12), at, (74, 82))
    p.arpeggio("harp", CHORDS_1 + CHORDS_2, at, 3, 45, 74, ROLL3, .5, 54)
    p.pad("violins", CHORDS_1 + CHORDS_2, at, 3, 55, 72, (38, 54))
    p.bass("cello", CHORDS_2, at + 24, 3, 2, 52)
    at += 48
    p.melody("violin", tune(WALTZ_B), at, (72, 90), swell=.35)
    p.arpeggio("harp", CHORDS_B, at, 3, 45, 76, ROLL3, .5, 62)
    p.pad("violins", CHORDS_B, at, 3, 55, 74, (52, 66))
    p.bass("low_strings", CHORDS_B, at, 3, 2, 62)
    p.melody("cello", tune("F4:3 E4:3 D4:2 F4:1 F4:3 C4:3 Bb3:3 A3:2 G3:1 F3:3"), at, (58, 66))
    at += 24
    p.melody("violins", tune(WALTZ_A), at, (80, 98), swell=.3)
    p.melody("violins", tune(WALTZ_A, 12), at, (62, 84), swell=.3)
    p.melody("horns", tune("F4:3 D4:3 F4:3 E4:3 D4:3 F4:3 E4:3 E4:3 F4:3 D4:3 F4:3 G4:3 G4:3 F4:3 E4:3 F4:3", -12), at, (56, 74))
    p.pad("choir", CHORDS_1 + CHORDS_2, at, 3, 55, 74, (46, 72))
    p.arpeggio("harp", CHORDS_1 + CHORDS_2, at, 3, 45, 81, ROLL3, .5, 66)
    p.bass("low_strings", CHORDS_1 + CHORDS_2, at, 3, 2, 76)
    p.roll("timpani", 45, at + 21, 3, 30, 70)
    p.play("timpani", 38, at + 24, 3, 84)
    at += 48
    end = "Bb Gm A7 Dm".split()
    p.arpeggio("harp", end, at, 3, 45, 76, ROLL3, .5, 52)
    p.pad("violins", end, at, 3, 55, 72, (56, 30))
    p.melody("box", tune("F6:2 D6:1 Bb5:2 A5:1 G5:1 E5:1 C#6:1 D6:3"), at, (68, 50))
    return p


def castle(font):
    p = Piece(font, 70, 32 * 4, hall=0.45, seconds=3.4)
    one = "Dm Dm Bb Bb Gm Gm A A".split()
    two = "Dm F Gm A Bb Gm Asus4 A".split()
    three = "Bb F Gm Dm Eb Dm A7 A".split()
    four = "Dm C Bb A Gm Bb A7 Dm".split()
    every = one + two + three + four
    p.arpeggio("harp", every, 0, 4, 38, 70, [0, 2, 4, 5, 6, 5, 4, 2], .5, 50)
    p.bass("low_strings", every, 0, 4, 2, 56)
    p.pad("low_strings", every, 0, 4, 48, 65, 40)
    p.melody("cello", tune("-:8 D4:2 F4:1 E4:.5 D4:.5 | D4:3 C4:1 | Bb3:2 D4:1 C4:1 | Bb3:2 A3:1 G3:1 | A3:3 G3:1 | A3:4"), 0, (66, 80), swell=.4)
    p.melody("horn_e", tune("A4:2 D5:1 C5:1 | C5:2 A4:2 | Bb4:2 D5:1 C5:1 | A4:3 C#5:1 | D5:2 F5:1 E5:1 | D5:2 Bb4:2 | D5:2 A4:2 | C#5:4"), 32, (70, 84), swell=.35)
    p.pad("oohs", two, 32, 4, 57, 74, (30, 48))
    p.melody("flute", tune("F5:3 D5:1 | C5:4 | Bb4:2 D5:2 | A4:4 | G4:3 Bb4:1 | A4:4 | E4:2 G4:2 | A4:4"), 64, (66, 70), swell=.35)
    p.pad("choir", three, 64, 4, 55, 72, (42, 58))
    for at in (0, 32, 64, 96):
        p.play("bell", 62, at, 6, 46)
    high = tune("D5:2 A4:2 | C5:2 G4:1 C5:1 | Bb4:2 D5:1 F5:1 | E5:3 C#5:1 | D5:2 Bb4:1 G4:1 | F4:2 Bb4:1 D5:1 | C#5:2 E5:1 C#5:1 | D5:4")
    p.melody("violins", high, 96, (72, 88), swell=.35)
    p.melody("violins", [(k + 12, b) for k, b in high], 96, (46, 62), swell=.35)
    p.melody("cello", tune("F3:4 E3:4 D3:4 C#3:4 Bb2:4 D3:4 E3:4 D3:4", 12), 96, (60, 66))
    p.roll("timpani", 45, 92, 4, 24, 62)
    p.play("timpani", 38, 96, 4, 70)
    p.roll("timpani", 45, 120, 4, 24, 54)
    return p


def crystal(font):
    p = Piece(font, 64, 24 * 4, hall=0.55, seconds=4.2)
    one = "Em C G D/F# Em C Am B7".split()
    two = "C D Em Em C D G B7".split()
    three = "Am Em C G Am Em Bsus4 B7".split()
    every = one + two + three
    p.arpeggio("celeste", every, 0, 4, 64, 95, [0, 2, 4, 6, 5, 3, 4, 1], .5, 58, ring=3)
    p.arpeggio("harp", every, 0, 4, 40, 64, [0, None, 2, None, 4, None, 3, None], .5, 48)
    p.pad("glass", every, 0, 4, 64, 81, 44)
    p.pad("tremolo", every, 0, 4, 59, 76, 34)
    p.bass("low_strings", every, 0, 4, 2, 48)
    song = tune("E5:2 G5:2 | F#5:3 D5:1 | E5:3 B4:1 | B4:4 | E5:2 C5:1 E5:1 | D5:2 A5:2 | B5:3 G5:1 | F#5:2 D#5:2")
    p.melody("flute", song, 32, (66, 78), swell=.4)
    answer = tune("C5:2 E5:1 D5:1 | B4:3 G4:1 | C5:2 E5:1 G5:1 | D5:4 | E5:2 C5:1 A4:1 | G4:2 B4:2 | F#4:2 B4:2 | D#5:4")
    p.melody("violin", answer, 64, (64, 80), swell=.45)
    p.pad("choir", three, 64, 4, 55, 76, (40, 62))
    p.pad("oohs", two, 32, 4, 55, 74, 34)
    p.melody("vibes", tune("-:3 B5:1 | -:3 G5:1 | -:3 D6:1 | -:4 | -:3 B5:1 | -:3 E5:1 | -:2 C6:1 A5:1 | -:4"), 0, (58, 58))
    for at in (0, 32, 64):
        p.play("bell", 64, at, 8, 40)
    return p


def depths(font):
    p = Piece(font, 58, 20 * 4, hall=0.55, seconds=4.5)
    every = "Dm Dm Eb Dm Dm Bb Eb A Dm Dm Gm Eb Dm C#dim Dm Eb Gm Dm A A".split()
    p.bass("bass", every, 0, 4, 1, 62, swell=.4)
    p.bass("low_strings", every, 0, 4, 2, 50, swell=.5)
    p.pad("tremolo", every, 0, 4, 50, 67, 34, swell=.6)
    p.pad("oohs", every[8:], 32, 4, 50, 67, (30, 46), swell=.5)
    for bar in range(20):  # a slow heart
        p.play("timpani", 38, bar * 4, 1, 40)
        p.play("timpani", 38, bar * 4 + .5, 1, 28)
    p.melody("bassoon", tune("-:8 D3:3 Eb3:1 | D3:4 | -:4 F3:2 D3:2 | Eb3:3 G3:1 | A3:2 C#4:2"), 0, (62, 76), swell=.4)
    p.melody("cello", tune("D4:3 F4:1 | E4:2 D4:2 | Bb3:3 A3:1 | G3:4 | F3:2 A3:2 | G3:3 E3:1 | F3:4 | G3:2 Bb3:2 | D4:3 Bb3:1 | A3:4 | E4:2 C#4:2 | A3:4"), 32, (58, 78), swell=.45)
    drops = [(2.5, 86), (7, 81), (11.5, 87), (15, 74), (21.5, 82), (26, 86), (30.5, 79), (37, 81), (42.5, 86), (47, 74), (53.5, 85), (58, 81), (63, 86), (69.5, 79), (74, 81), (77.5, 85)]
    for at, key in drops:  # water
        p.play("vibes", key, at, 2, 46)
        p.play("pizzicato", key - 24, at + .5, 1, 44)
    return p


def town_dark(font):
    p = Piece(font, 78, 28 * 3, hall=0.35, seconds=2.6)
    names = move("Dm Bb Gm A".split() + CHORDS_1 + CHORDS_2 + CHORDS_B, 5)
    p.arpeggio("guitar", names, 0, 3, 43, 69, [0, 3, 4, 5, 4, 3], .5, 58)
    p.melody("accordion", tune(WALTZ_1, 5), 12, (60, 72), swell=.4)
    p.melody("violin", tune(WALTZ_2, 5), 36, (62, 76), swell=.4)
    p.melody("accordion", tune(WALTZ_B, -7), 60, (68, 76), swell=.4)
    p.melody("violin", tune("C5:3 B4:3 Bb4:3 Bb4:3 C5:3 G4:2 A4:1 F#4:3 G4:3"), 60, (50, 60), swell=.4)
    p.pad("low_strings", names[4:], 12, 3, 50, 67, (28, 44))
    p.bass("bass", names[4:], 12, 3, 2, 44)
    for at in (0, 36, 60):
        p.play("bell", 55, at, 6, 42)
    return p


JIG_1 = "A4:2 D5:1 | F#5:2 E5:.5 D5:.5 | D5:2 A4:1 | C#5:2 A4:1 | B4:2 D5:1 | A4:1 G4:1 F#4:1 | E4:2 G4:1 | A4:3"
JIG_2 = "A4:2 D5:1 | F#5:2 A5:1 | B5:2 A5:1 | G5:1 F#5:1 E5:1 | F#5:2 D5:1 | A4:1 B4:1 D5:1 | E5:1 D5:1 C#5:1 | D5:3"
JIG_B = "B5:2 G5:1 | A5:2 F#5:1 | E5:1 F#5:1 G5:1 | F#5:2 D5:1 | B4:1 D5:1 G5:1 | F#5:2 D5:1 | E5:1 D5:1 E5:1 | A4:3"


def town(font):
    p = Piece(font, 312, 128 * 3, hall=0.22, seconds=1.8)
    a, b, c = "D G D A G D Em A".split(), "D D G Em D D A D".split(), "G D A D G D Em A".split()
    whole = a + b + c + b
    for turn in range(4):
        at = turn * 96
        lead = ["fiddle", "whistle", "accordion", "fiddle"][turn]
        for i, text in enumerate([JIG_1, JIG_2, JIG_B, JIG_2]):
            p.melody(lead, tune(text), at + i * 24, (76, 86), swell=0, hold=.92)
            if turn == 3 or (turn == 1 and i == 3):
                p.melody("whistle", tune(text, 12 if turn == 3 and i < 2 else 0), at + i * 24, (62, 72), swell=0, hold=.9)
        for i, name in enumerate(whole):  # strummed on one and three
            p.pad("guitar", [name], at + i * 3, 1, 52, 69, 56, swell=0)
            p.pad("mandolin" if turn else "guitar", [name], at + i * 3 + 2, 1, 62, 79, 44, swell=0)
        p.bass("pizzicato", whole, at, 3, 2, 78, ((0, .5),))
        if turn > 0:
            p.beat_line("tambourine", 54, at, 32, 3, "x.o")
        if turn in (1, 3):
            p.beat_line("town_drum", 45, at, 16, 6, "x..o..")
        if turn >= 2:
            p.pad("violins", whole, at, 3, 57, 74, 38)
    return p


def boss(font):
    p = Piece(font, 150, 48 * 4, hall=0.28, seconds=2.0, air=2.2)
    a, b, c = "Dm Dm Bb C Dm Dm Gm A".split(), "Bb C Dm Dm Bb C A7 A".split(), "Dm Eb Dm Eb Gm Eb A7 A".split()
    song = tune("D4:3 A3:1 | D4:2 F4:2 | F4:3 D4:1 | E4:2 G4:2 | A4:3 F4:1 | D4:4 | Bb4:2 A4:1 G4:1 | A4:4")
    high = tune("D5:3 F5:1 | E5:3 G5:1 | F5:2 E5:1 D5:1 | A5:4 | Bb5:3 A5:1 | G5:2 E5:2 | C#5:2 E5:2 | A5:4")
    dark = tune("A3:3 D4:1 | Bb3:2 G3:2 | A3:2 F4:1 D4:1 | Eb4:4 | D4:2 G4:1 F4:1 | Eb4:2 Bb3:2 | C#4:2 E4:2 | A3:4")
    at = 0
    for part, names in [("a", a), ("a2", a), ("b", b), ("c", c), ("a3", a), ("b2", b)]:
        soft = part == "c"
        p.arpeggio("fast_strings", names, at, 4, 50, 70, [0, 0, 2, 0, 1, 0, 2, 1], .5, 62 if soft else 86, ring=.55)
        if not soft:
            p.arpeggio("fast_strings", names, at, 4, 62, 82, [0, 0, 2, 0, 1, 0, 2, 1], .5, 66, ring=.5)
        p.bass("low_strings", names, at, 4, 2, 92, ((0, .3), (.375, .1), (.5, .2), (.75, .2)), 0)
        p.bass("tuba", names, at, 4, 1, 78, ((0, .45), (.5, .4)), 0)
        if part in ("a2", "a3"):
            p.melody("horns", song, at, (92, 108), swell=.15)
            p.melody("trombones", [(k - 12, n) for k, n in song], at, (80, 96), swell=.1)
        if part == "a3":
            p.melody("violins", [(k + 12, n) for k, n in song], at, (84, 100), swell=.2)
        if part in ("b", "b2"):
            p.melody("violins", high, at, (90, 108), swell=.2)
            p.pad("choir", names, at, 4, 55, 76, (74, 96), swell=.2)
            p.pad("horns", names, at, 4, 48, 65, 74, swell=.2)
        if part == "b2":
            p.melody("trumpet", [(k, n) for k, n in high], at, (78, 96), swell=.1)
        if soft:
            p.melody("cello", dark, at, (86, 100), swell=.3)
            p.pad("tremolo", names, at, 4, 57, 74, (44, 84))
            p.beat_line("timpani", 38, at, 8, 4, "X..x..x.", .5)
            p.roll("drums", 38, at + 28, 4, 24, 96)
        else:
            p.beat_line("taiko", 45, at, 8, 4, "X..xx.x.", .5)
            p.beat_line("timpani", 38, at, 8, 4, "X...x...", .5)
            p.beat_line("drums", 38, at, 8, 4, "..x...xo", .5)
        if part != "a":
            p.play("drums", 49, at, 6, 96)
        p.roll("timpani", 45, at + 30, 2, 50, 100)
        at += 32
    return p


def final(font):
    """The stolen waltz: too fast, too loud, on a church organ."""
    p = Piece(font, 172, 72 * 3, hall=0.4, seconds=3.0)
    fall = "Dm C#dim Dm Bb Gm Eb Em7b5 A".split()
    parts = [("intro", fall), ("one", CHORDS_1 + CHORDS_2), ("b", CHORDS_B), ("two", CHORDS_1 + CHORDS_2), ("fall", fall), ("end", CHORDS_1 + CHORDS_2)]
    at = 0
    for part, names in parts:
        loud = part in ("two", "end")
        for i, name in enumerate(names):  # one - two - three
            p.bass("low_strings", [name], at + i * 3, 3, 2, 92, ((0, .33),), 0)
            for k in (1, 2):
                p.pad("fast_strings", [name], at + i * 3 + k, .5, 57, 74, 76, swell=0)
        p.bass("organ", names, at, 3, 2, 80, swell=0)
        p.pad("organ", names, at, 3, 50, 67, 64, swell=0)
        p.beat_line("timpani", 38, at, len(names), 3, "X.x")
        if part != "intro":
            p.beat_line("taiko", 43, at, len(names) // 2, 6, "X..x.x")
        if part in ("intro", "fall"):
            p.melody("choir", tune("D5:3 C#5:3 D5:2 E5:1 F5:3 G5:3 Eb5:3 D5:3 C#5:3"), at, (74, 100), swell=.2)
            p.arpeggio("organ", names, at, 3, 74, 98, [6, 5, 4, 3, 2, 1], .5, 56, ring=1)
        if part in ("one", "end"):
            p.melody("trombones", tune(WALTZ_A, -12), at, (92, 104), swell=.1)
            p.melody("organ", tune(WALTZ_A), at, (78, 86), swell=0)
        if part == "b":
            p.melody("violins", tune(WALTZ_B), at, (88, 104), swell=.2)
            p.melody("horns", tune(WALTZ_B, -12), at, (84, 100), swell=.2)
        if loud:
            p.melody("violins", tune(WALTZ_A, 12), at, (92, 108), swell=.2)
            p.melody("horns", tune(WALTZ_A), at, (88, 104), swell=.2)
            p.pad("choir", names, at, 3, 57, 77, (78, 98), swell=.2)
            p.beat_line("drums", 38, at, len(names), 3, ".xo")
        p.play("drums", 49, at, 6, 92)
        p.play("big_bell", 50, at, 9, 72)
        p.roll("timpani", 45, at + len(names) * 3 - 3, 3, 40, 100, 6)
        at += len(names) * 3
    return p


def ride(font):
    p = Piece(font, 432, 64 * 6, hall=0.3, seconds=2.2, air=2.1)
    double = lambda text, shift=0: [(k, b * 2) for k, b in tune(text, shift)]
    start = "Dm Dm Bb C Dm Dm Gm A".split()
    parts = [("start", start), ("a", CHORDS_1 + CHORDS_2), ("b", CHORDS_B), ("start2", start), ("a2", CHORDS_1 + CHORDS_2), ("b2", CHORDS_B)]
    at = 0
    for part, names in parts:
        n = len(names)
        p.arpeggio("fast_strings", names, at, 6, 50, 69, [0, None, 1, 2, None, 1], 1, 84, ring=.7)
        p.arpeggio("fast_strings", names, at, 6, 62, 81, [0, 1, 2, 1, 2, 1], 1, 58, ring=.6)
        p.bass("low_strings", names, at, 6, 2, 88, ((0, .3), (.33, .12), (.5, .3), (.83, .12)), 0)
        p.beat_line("taiko", 45, at, n, 6, "X.xx.x")  # hooves
        p.beat_line("drums", 38, at, n, 6, "..o..o")
        p.beat_line("timpani", 38, at, n // 2, 12, "X.....x.....")
        if part == "a":
            p.melody("horns", double(WALTZ_A, -12), at, (92, 106), swell=.15)
            p.melody("cello", double(WALTZ_A, -12), at, (70, 84), swell=.15)
        if part in ("b", "b2"):
            p.melody("violins", double(WALTZ_B), at, (90, 106), swell=.2)
            p.melody("trumpet", double(WALTZ_B, -12), at, (76, 92), swell=.1)
            p.pad("choir", names, at, 6, 57, 76, (62, 84), swell=.2)
        if part == "a2":
            p.melody("violins", double(WALTZ_A), at, (88, 104), swell=.2)
            p.melody("violins", double(WALTZ_A, 12), at, (68, 88), swell=.2)
            p.melody("horns", double(WALTZ_A, -12), at, (88, 104), swell=.15)
            p.pad("choir", names, at, 6, 57, 76, (56, 80), swell=.2)
        if part.startswith("start"):
            p.pad("horns", names, at, 6, 50, 67, (66, 92), swell=.2)
        p.play("drums", 49, at, 8, 86)
        p.roll("timpani", 45, at + n * 6 - 6, 6, 40, 96, 2)
        at += n * 6
    return p


def memory(font):
    p = Piece(font, 72, 28 * 3, hall=0.5, seconds=3.4)
    names = "Dm Bb F A".split() + CHORDS_1 + CHORDS_2 + CHORDS_B
    p.arpeggio("piano", names, 0, 3, 45, 70, ROLL3, .5, 42)
    p.pad("violins", names, 0, 3, 57, 74, (26, 44))
    p.melody("box", tune(WALTZ_A, 12), 12, (70, 76))
    p.melody("violin", tune(WALTZ_B), 60, (56, 70), swell=.45)
    p.melody("box", tune("-:2 C6:1 | -:2 G6:1 | -:2 A6:1 | -:2 D6:1 | -:2 C6:1 | -:2 D6:1 | -:2 E6:1 | D6:3"), 60, (54, 54))
    p.bass("cello", names[4:], 12, 3, 2, 40, swell=.4)
    return p


TRACKS = {f.__name__: f for f in (title, castle, crystal, depths, town_dark, town, boss, final, ride, memory)}


def make(job):
    path, name = job
    return TRACKS[name](SoundFont(path)).save(name, OUT)


if __name__ == "__main__":
    names = sys.argv[2:] or list(TRACKS)
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(make, [(sys.argv[1], n) for n in names]):
            print(line, flush=True)
