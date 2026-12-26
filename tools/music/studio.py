"""Score, players and mixing desk: everything compose.py needs to turn written notes into a looping track."""
import itertools
import os
import re
import subprocess
import wave

import numpy as np

from soundfont import RATE, SoundFont

STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
KINDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "dim": (0, 3, 6), "m7b5": (0, 3, 6, 10),
         "sus4": (0, 5, 7), "add9": (0, 4, 7, 14), "m9": (0, 3, 7, 14)}
# name: (bank, program, loudness, place from left -1 to right 1, share of the hall, sustained)
PLAYERS = {
    "violins": (0, 49, 1.0, -0.35, 0.5, True), "fast_strings": (0, 48, 1.7, -0.2, 0.35, True), "low_strings": (0, 49, 1.0, 0.35, 0.4, True),
    "tremolo": (0, 44, 0.9, -0.1, 0.5, True), "pizzicato": (0, 45, 0.9, 0.15, 0.45, False),
    "violin": (0, 40, 0.62, -0.25, 0.5, True), "fiddle": (0, 110, 0.5, -0.25, 0.25, True), "cello": (0, 42, 0.62, 0.3, 0.45, True), "bass": (0, 43, 0.7, 0.3, 0.25, True),
    "harp": (0, 46, 0.8, 0.45, 0.5, False), "box": (0, 10, 0.95, 0.1, 0.5, False), "celeste": (0, 8, 0.85, 0.25, 0.6, False), "piano": (0, 0, 0.7, 0.0, 0.45, False),
    "vibes": (11, 11, 2.4, -0.3, 0.7, False), "bell": (0, 14, 0.9, -0.4, 0.7, False), "big_bell": (8, 14, 0.8, 0.0, 0.7, False),
    "choir": (0, 52, 1.1, 0.0, 0.65, True), "oohs": (0, 53, 0.8, 0.1, 0.65, True), "vox": (0, 85, 0.5, 0.0, 0.7, True), "glass": (0, 92, 0.6, 0.0, 0.7, True),
    "organ": (0, 19, 0.75, 0.0, 0.6, True), "horns": (0, 60, 1.7, -0.45, 0.5, True), "trombones": (0, 57, 1.25, 0.4, 0.4, True), "tuba": (0, 58, 0.9, 0.35, 0.35, True), "trumpet": (0, 56, 0.95, 0.25, 0.45, True),
    "flute": (0, 73, 0.36, 0.2, 0.55, True), "oboe": (0, 68, 0.42, 0.15, 0.5, True), "horn_e": (0, 69, 0.45, -0.1, 0.5, True), "bassoon": (0, 70, 0.55, 0.25, 0.5, True), "whistle": (24, 75, 0.5, 0.3, 0.3, True), "recorder": (0, 74, 0.4, 0.3, 0.35, True),
    "guitar": (0, 24, 0.75, 0.35, 0.25, False), "mandolin": (16, 25, 1.6, 0.45, 0.25, False), "accordion": (8, 21, 0.75, -0.1, 0.3, True),
    "timpani": (0, 47, 1.1, 0.1, 0.45, False), "taiko": (0, 116, 0.72, -0.1, 0.35, False), "drums": (128, 48, 1.4, 0.0, 0.35, False), "town_drum": (0, 116, 0.4, -0.1, 0.3, False), "tambourine": (128, 48, 11.0, 0.4, 0.3, False),
}


def key_of(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    return STEPS[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)


def tune(text, shift=0):
    """"A4:2 D5:1 -:1" -> [(key or None, beats)]"""
    out = []
    for word in text.replace("|", " ").split():
        n, b = word.split(":")
        out.append((None if n == "-" else key_of(n) + shift, float(b)))
    return out


def chord(name):
    """"Bbmaj7/D" -> (notes of the chord as steps 0..11, step of the bass)"""
    name, _, low = name.partition("/")
    m = re.fullmatch(r"([A-G][#b]?)(.*)", name)
    root = key_of(m[1] + "0") % 12
    return [(root + k) % 12 for k in KINDS[m[2]]], (key_of(low + "0") % 12 if low else root)


def voicings(names, low, high, voices=3):
    """Spreads each chord over the range so that the voices move as little as possible."""
    out, last = [], None
    for name in names:
        steps = chord(name)[0]
        keys = [k for k in range(low, high + 1) if k % 12 in steps]
        best = None
        for pick in itertools.combinations(keys, voices):
            if len({k % 12 for k in pick}) < min(voices, len(steps)) or any(b - a < 3 for a, b in zip(pick, pick[1:])):
                continue
            cost = sum(abs(a - b) for a, b in zip(pick, last)) if last else abs(sum(pick) / voices - (low + high) / 2)
            if best is None or cost < best[0]:
                best = (cost, pick)
        last = best[1]
        out.append(last)
    return out


class Piece:
    def __init__(self, font, bpm, beats, seed=1, hall=0.32, seconds=2.6, air=1.6):
        self.font, self.beat, self.beats, self.hall, self.tail, self.air = font, 60.0 / bpm, beats, hall, seconds, air
        self.n = int(round(beats * self.beat * RATE))
        self.dry, self.wet = np.zeros((2, self.n), np.float32), np.zeros((2, self.n), np.float32)
        self.rnd = np.random.default_rng(seed)

    def play(self, who, key, at, beats, loud=80, swell=0.0, place=None, loose=0.006):
        """at and beats in beats. swell: how much a held note grows and falls again (0..1)."""
        bank, program, gain, pan, hall, held = PLAYERS[who]
        loud = int(np.clip(round((loud + self.rnd.normal(0, 2.5)) / 4) * 4, 4, 124))  # steps of 4, so equal notes are made once
        sound = self.font.note(bank, program, int(key), loud, round(beats * self.beat, 3))
        if swell:
            n = sound.shape[1]
            m = max(int(beats * self.beat * RATE), 1)
            t = np.minimum(np.arange(n) / m, 1.0)
            sound = sound * (1.0 - swell + swell * np.sin(np.pi * (0.12 + 0.76 * t))).astype(np.float32)
        pan = pan if place is None else place
        side = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)], np.float32)[:, None] * 1.414 * gain
        start = int((at * self.beat + self.rnd.normal(0, loose)) * RATE) % self.n
        done = 0
        while done < sound.shape[1]:  # what rings on at the end comes back at the beginning: a loop without a seam
            size = min(self.n - start, sound.shape[1] - done)
            part = sound[:, done:done + size] * side
            self.dry[:, start:start + size] += part * (1 - 0.35 * hall)
            self.wet[:, start:start + size] += part * hall
            done, start = done + size, 0

    def melody(self, who, notes, at, loud=(80, 80), swell=0.25, hold=1.02, **more):
        total = sum(b for _, b in notes)
        pos = 0.0
        for key, beats in notes:
            if key is not None:
                k = pos / total
                level = loud[0] + (loud[1] - loud[0]) * k
                accent = 4 if pos % 1 == 0 else -3
                self.play(who, key, at + pos, beats * hold, level + accent, swell if beats >= 1.5 else 0.0, **more)
            pos += beats
        return at + pos

    def pad(self, who, names, at, each, low, high, loud=60, voices=3, swell=0.35):
        for i, keys in enumerate(voicings(names, low, high, voices)):
            level = loud[0] + (loud[1] - loud[0]) * i / max(len(names) - 1, 1) if isinstance(loud, tuple) else loud
            for v, k in enumerate(keys):
                self.play(who, k, at + i * each, each * 1.04, level, swell, loose=0.012)

    def bass(self, who, names, at, each, octave=2, loud=70, rhythm=((0, 1.0),), swell=0.2):
        """rhythm: (start, length) inside one chord, as parts of its time."""
        for i, name in enumerate(names):
            key = chord(name)[1] + 12 * (octave + 1)
            for start, length in rhythm:
                self.play(who, key, at + (i + start) * each, length * each, loud, swell)

    def arpeggio(self, who, names, at, each, low, high, pattern, step, loud=60, ring=2.5, voices=4):
        """pattern: numbers of the chord notes from the lowest (0) upwards, None = rest; one every "step" beats."""
        for i, name in enumerate(names):
            steps = chord(name)[0]
            keys = [k for k in range(low, high + 1) if k % 12 in steps]
            for j in range(int(round(each / step))):
                p = pattern[j % len(pattern)]
                if p is not None:
                    self.play(who, keys[min(p, len(keys) - 1)], at + i * each + j * step, step * ring, loud + (6 if j == 0 else 0) - (j % 2) * 3)

    def beat_line(self, who, key, at, bars, per_bar, hits, step=1.0):
        """hits: "X" strong, "x" weak, "." nothing."""
        for bar in range(bars):
            for i, h in enumerate(hits):
                if h != ".":
                    self.play(who, key, at + bar * per_bar + i * step, step * 1.5, {"X": 104, "x": 74, "o": 52}[h], loose=0.004)

    def roll(self, who, key, at, beats, start, end, per_beat=8):
        for i in range(int(beats * per_beat)):
            k = i / (beats * per_beat)
            self.play(who, key, at + i / per_beat, 2.0 / per_beat, start + (end - start) * k, loose=0.003)

    def mix(self):
        n = self.n
        m = int(self.tail * 1.3 * RATE)
        t = np.arange(m) / RATE
        room = np.zeros((2, m))
        for low, high, long in [(0, 400, 1.15), (400, 2500, 1.0), (2500, 9000, 0.55)]:  # high tones die sooner in a hall
            noise = np.fft.rfft(self.rnd.normal(0, 1, (2, m)))
            f = np.fft.rfftfreq(m, 1 / RATE)
            noise[:, (f < low) | (f >= high)] = 0
            room += np.fft.irfft(noise, m) * 10 ** (-3 * t / (self.tail * long))
        room[:, :int(0.018 * RATE)] = 0
        for d, a in [(0.019, 6), (0.027, 5), (0.041, 4), (0.053, 3)]:
            room[0, int(d * RATE)] += a
            room[1, int((d + 0.004) * RATE)] += a
        room /= np.sqrt((room ** 2).sum(axis=1, keepdims=True))
        folded = np.zeros((2, n))
        for i in range(0, m, n):
            part = room[:, i:i + n]
            folded[:, :part.shape[1]] += part
        spectrum = np.fft.rfft(self.dry) * (1 - self.hall * 0.5) + np.fft.rfft(self.wet) * np.fft.rfft(folded) * self.hall * 3.2
        f = np.fft.rfftfreq(n, 1 / RATE)
        spectrum *= (f / 32) ** 2 / (1 + (f / 32) ** 2)
        spectrum *= 1 + (self.air - 1) * (f / 2200) ** 2 / (1 + (f / 2200) ** 2)  # a little more brightness
        out = np.fft.irfft(spectrum, n)
        out *= 0.13 / np.sqrt((out ** 2).mean())
        return np.tanh(out * 1.05) / 1.05  # rounds off the few highest peaks

    def save(self, name, folder):
        out = self.mix()
        path = os.path.join(folder, "music_%s.ogg" % name)
        raw = path + ".wav"
        with wave.open(raw, "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((np.clip(out, -1, 1).T * 32000).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-c:a", "libvorbis", "-q:a", "5", path], check=True)
        os.remove(raw)
        return "%-10s %5.1f s  peak %.2f  %d kB" % (name, self.n / RATE, np.abs(out).max(), os.path.getsize(path) // 1024)
