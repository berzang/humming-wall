"""All sound effects, made from soft instrument samples and air. Usage: python3 tools/music/effects.py <GeneralUser-GS.sf2>

They are quiet and rounded on purpose: no sharp attacks, little above 6 kHz, and a short room around them.
"""
import os
import sys
import wave

import numpy as np

from soundfont import RATE, SoundFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "sounds")
LOUDER = 5.5   # dB for all effects together, against the music
rnd = np.random.default_rng(5)


def notes(font, *played):
    """(bank, program, key, loudness, start, length, gain) -> one mono sound"""
    parts = [(int(at * RATE), font.note(b, p, k, v, n).sum(0) * 0.5 * g) for b, p, k, v, at, n, g in played]
    out = np.zeros(max(a + len(s) for a, s in parts))
    for a, s in parts:
        out[a:a + len(s)] += s
    return out


def air(seconds, low, high, shape):
    """Moving air: noise between two moving limits (functions of 0..1)."""
    n = int(seconds * RATE)
    out, size, hop = np.zeros(n + 2048), 1024, 256
    window = np.hanning(size)
    f = np.fft.rfftfreq(size, 1 / RATE)
    for at in range(0, n - size + 1, hop):
        k = at / max(n - size, 1)
        a, b = low(k), high(k)
        band = 1 / (1 + (a / np.maximum(f, 1)) ** 4) / (1 + (f / b) ** 4)
        out[at:at + size] += np.fft.irfft(np.fft.rfft(rnd.normal(0, 1, size)) * band) * window
    out = out[:n] / (np.abs(out).max() + 1e-9)
    return out * shape(np.linspace(0, 1, n))


def mix(*parts):
    out = np.zeros(max(len(p) for p, _, _ in parts) + int(max(at for _, at, _ in parts) * RATE) + 1)
    for p, at, gain in parts:
        a = int(at * RATE)
        out[a:a + len(p)] += p * gain
    return out


def unit(x):
    return x / (np.abs(x).max() + 1e-9)


def slide(x, start, end):
    """Bends the pitch from start to end (factors)."""
    speed = np.linspace(start, end, int(len(x) * 2 / (start + end)))
    return np.interp(np.cumsum(speed), np.arange(len(x)), x, right=0)


def save(name, x, level, top=6500.0, room=0.12, seconds=None, soft=0.004):
    """level: loudness of the loudest 50 ms in dB."""
    if seconds:
        x = x[:int(seconds * RATE)].copy()
        fade = min(len(x), int(seconds * RATE * 0.45))
        x[-fade:] *= np.linspace(1, 0, fade) ** 1.5
    tail = int(0.35 * RATE)
    n = len(x) + tail
    if room:
        t = np.arange(tail) / RATE
        echo = rnd.normal(0, 1, tail) * np.exp(-t * 16)
        echo /= np.sqrt((echo ** 2).sum())
        x = np.concatenate([x, np.zeros(tail)]) + room * np.fft.irfft(np.fft.rfft(x, 2 * n) * np.fft.rfft(echo, 2 * n), 2 * n)[:n] * 2
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    x = np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / top) ** 6) * (f / 55) ** 2 / (1 + (f / 55) ** 2), len(x))
    a = max(int(soft * RATE), 1)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-200:] *= np.linspace(1, 0, 200)
    w = int(0.05 * RATE)
    loud = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "same").max())
    x *= 10 ** ((level + LOUDER) / 20) / loud
    x = np.tanh(x / 0.7) * 0.7
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((x * 32000).astype("<i2").tobytes())


def main():
    font = SoundFont(sys.argv[1])
    n = lambda *played: notes(font, *played)
    flat = lambda v: (lambda k: v)
    swell = lambda p, q: (lambda t: np.sin(np.pi * t ** p) ** q)
    fall = lambda d: (lambda t: np.exp(-t * d))
    drum = lambda key, v=80: unit(n((0, 116, key, v, 0, .5, 1)))
    # --- things he picks up and menus
    save("coin", n((0, 8, 84, 52, 0, .25, 1), (0, 46, 84, 46, 0, .25, .7)), -30, 4200, .25, .5)
    save("menu", n((0, 108, 72, 50, 0, .1, 1)), -31, 3000, .1, .18)
    save("heal", n(*[(0, 46, k, 62, i * .07, .9, 1) for i, k in enumerate((62, 66, 69, 74, 78))], (0, 49, 62, 40, 0, .9, .8), (0, 49, 69, 40, 0, .9, .8)), -24, 5000, .35, 1.5)
    save("cast", mix((unit(n(*[(0, 46, k, 56, i * .035, .5, 1) for i, k in enumerate((57, 62, 64, 69, 74))])), 0, .6), (air(.5, flat(400), lambda k: 900 + 2500 * k, swell(.7, 1.5)), 0, .35)), -26, 4500, .3, .7)
    save("vanish", mix((unit(slide(n((0, 92, 69, 60, 0, .6, 1)), 1.1, .7)), 0, .6), (air(.5, flat(300), lambda k: 2600 - 2000 * k, fall(3)), 0, .3)), -28, 3500, .35, .6, .02)
    save("bell", n((0, 14, 62, 74, 0, 1.6, 1), (0, 14, 74, 50, 0, 1.2, .4)), -24, 4500, .3, 2.2)
    # --- moving
    save("jump", mix((air(.17, flat(250), lambda k: 700 + 900 * k, swell(.6, 1.4)), 0, 1), (drum(60, 40), 0, .12)), -33, 2600, .05, .3, .012)
    save("dash", air(.3, lambda k: 220 + 200 * k, lambda k: 2400 - 1300 * k, swell(.45, 1.6)), -28, 3600, .12, None, .012)
    save("slash", air(.2, lambda k: 500 + 500 * np.sin(np.pi * k), lambda k: 1300 + 2400 * np.sin(np.pi * k), swell(.55, 2)), -29, 5200, .08, None, .01)
    save("bow_draw", mix((air(.24, flat(300), flat(1100), lambda t: t * (.5 + .5 * np.sin(t * 95) ** 2)), 0, 1)), -36, 2000, .05, None, .03)
    save("bow_shot", mix((unit(n((0, 45, 45, 78, 0, .15, 1))), 0, .7), (air(.22, flat(500), lambda k: 3000 - 1600 * k, fall(6)), .01, .45)), -27, 4500, .1, .35)
    save("arrow_stick", mix((unit(n((0, 115, 50, 60, 0, .1, 1))), 0, .5), (drum(64, 50), 0, .5)), -29, 2600, .1, .22)
    # --- fighting
    save("hit", mix((drum(57, 84), 0, .8), (air(.12, flat(200), flat(2200), fall(9)), 0, .45)), -23, 3200, .08, .24, .003)
    save("hurt", mix((drum(50, 90), 0, .7), (unit(slide(n((0, 42, 50, 80, 0, .35, 1)), 1.0, .72)), .01, .45)), -23, 2600, .15, .42)
    save("death", mix((unit(n((0, 47, 38, 84, 0, 1, 1))), 0, .6), (unit(n((0, 49, 50, 66, 0, 1.2, 1), (0, 49, 53, 66, 0, 1.2, 1), (0, 49, 57, 66, 0, 1.2, 1))), 0, .5)), -23, 2600, .35, 1.9, .01)
    save("guard", air(.11, flat(500), flat(1900), swell(.4, 1.5)), -36, 2600, .05, None, .015)
    metal = lambda key, v: unit(n((0, 14, key, v, 0, .2, 1), (0, 9, key + 7, v - 20, 0, .2, .3)))
    save("block", mix((metal(62, 70), 0, .5), (drum(62, 70), 0, .6)), -25, 3600, .15, .32)
    save("parry", mix((metal(74, 74), 0, .7), (metal(81, 60), .03, .35), (drum(57, 60), 0, .35)), -24, 5200, .35, .9)
    save("slam", mix((unit(n((8, 116, 41, 90, 0, .7, 1))), 0, .9), (air(.35, flat(60), lambda k: 900 - 600 * k, fall(6)), 0, .4)), -20, 1800, .25, .8)
    save("door", mix((drum(48, 76), 0, .5), (unit(n((0, 115, 40, 60, .0, .1, 1))), .02, .25), (air(.5, flat(90), flat(600), lambda t: np.sin(np.pi * t) * (.6 + .4 * np.sin(t * 60) ** 2)), .05, .5)), -26, 1800, .25, .7)
    growl = slide(n((0, 43, 33, 92, 0, 1, 1), (0, 43, 34, 86, 0, 1, .8), (0, 58, 33, 70, 0, 1, .6)), 1.15, .8)
    save("roar", mix((unit(growl), 0, .7), (air(1, flat(90), lambda k: 500 + 600 * np.sin(np.pi * k), swell(.5, 1)), 0, .5)), -22, 1700, .3, 1.2, .05)
    save("thunder", mix((unit(n((8, 116, 36, 90, 0, 1, 1))), 0, .8), (air(1.3, flat(40), lambda k: 1100 * np.exp(-2.5 * k) + 160, fall(3.2)), 0, .8)), -21, 1600, .3, 1.6, .008)


main()
