"""A small SoundFont player: turns notes into sound with the samples of an .sf2 file. Only numpy is needed."""
import struct

import numpy as np

RATE = 44100
GEN = {0: "start", 1: "end", 2: "loop_start", 3: "loop_end", 4: "start_c", 6: "vib_pitch", 8: "cutoff", 12: "end_c", 17: "pan",
       23: "vib_delay", 24: "vib_freq", 34: "attack", 35: "hold", 36: "decay", 37: "sustain", 38: "release", 41: "instrument", 43: "keys",
       44: "vels", 45: "loop_start_c", 48: "quiet", 50: "loop_end_c", 51: "semis", 52: "cents", 53: "sample", 54: "mode", 56: "scale", 58: "root"}
SIGNED = {"start", "end", "loop_start", "loop_end", "vib_pitch", "cutoff", "pan", "vib_delay", "vib_freq", "attack", "hold", "decay",
          "sustain", "release", "quiet", "semis", "cents"}
DEFAULT = {"cutoff": 13500, "pan": 0, "vib_pitch": 0, "vib_delay": -12000, "vib_freq": 0, "attack": -12000, "hold": -12000, "decay": -12000,
           "sustain": 0, "release": -12000, "quiet": 0, "semis": 0, "cents": 0, "mode": 0, "scale": 100, "root": -1, "start": 0, "end": 0,
           "loop_start": 0, "loop_end": 0, "start_c": 0, "end_c": 0, "loop_start_c": 0, "loop_end_c": 0}


def seconds(timecents):
    return 2.0 ** (timecents / 1200.0)


class SoundFont:
    def __init__(self, path):
        self.data = np.memmap(path, dtype=np.uint8, mode="r")
        chunks, at = {}, 12
        while at < len(self.data):
            name, size = bytes(self.data[at:at + 4]), int(self.data[at + 4:at + 8].view("<u4")[0])
            if name == b"LIST":
                inner, end = at + 12, at + 8 + size
                while inner < end:
                    n, s = bytes(self.data[inner:inner + 4]).decode(), int(np.array(self.data[inner + 4:inner + 8]).view("<u4")[0])
                    chunks[n] = (inner + 8, s)
                    inner += 8 + s + s % 2
            at += 8 + size + size % 2
        a, n = chunks["smpl"]
        self.samples = np.memmap(path, dtype="<i2", mode="r", offset=a, shape=(n // 2,))
        raw = lambda k: bytes(self.data[chunks[k][0]:chunks[k][0] + chunks[k][1]])
        self.headers = [struct.unpack("<20sIIIIIBbHH", raw("shdr")[i:i + 46]) for i in range(0, chunks["shdr"][1], 46)]
        self.instruments = self._zones([struct.unpack("<20sH", raw("inst")[i:i + 22])[1] for i in range(0, chunks["inst"][1], 22)], raw("ibag"), raw("igen"))
        presets = [struct.unpack("<20sHHHIII", raw("phdr")[i:i + 38]) for i in range(0, chunks["phdr"][1], 38)]
        zones = self._zones([p[3] for p in presets], raw("pbag"), raw("pgen"))
        self.presets = {(p[2], p[1]): (p[0].split(b"\0")[0].decode(), z) for p, z in zip(presets, zones)}
        self.cache = {}

    @staticmethod
    def _zones(starts, bags, gens):
        out = []
        for first, last in zip(starts, starts[1:]):
            zones = []
            for b in range(first, last):
                g0, g1 = struct.unpack_from("<H", bags, b * 4)[0], struct.unpack_from("<H", bags, b * 4 + 4)[0]
                zone = {}
                for g in range(g0, g1):
                    op, value = struct.unpack_from("<HH", gens, g * 4)
                    name = GEN.get(op)
                    if name in ("keys", "vels"):
                        zone[name] = (value & 255, value >> 8)
                    elif name:
                        zone[name] = value - 65536 if name in SIGNED and value > 32767 else value
                zones.append(zone)
            out.append(zones)
        return out

    def _layers(self, bank, program, key, vel):
        inside = lambda z: z.get("keys", (0, 127))[0] <= key <= z.get("keys", (0, 127))[1] and z.get("vels", (0, 127))[0] <= vel <= z.get("vels", (0, 127))[1]
        zones, common, found = self.presets[(bank, program)][1], {}, []
        for i, pz in enumerate(zones):
            if "instrument" not in pz:
                common = pz if i == 0 else common
                continue
            if not inside(pz):
                continue
            icommon = {}
            for j, iz in enumerate(self.instruments[pz["instrument"]]):
                if "sample" not in iz:
                    icommon = iz if j == 0 else icommon
                    continue
                if not inside(iz):
                    continue
                g = dict(DEFAULT)
                g.update(icommon)
                g.update(iz)
                for k, v in {**common, **pz}.items():
                    if k in SIGNED and k not in ("start", "end", "loop_start", "loop_end"):
                        g[k] += v
                found.append(g)
        return found

    def note(self, bank, program, key, vel, length, tune=0.0):
        """One note as stereo sound. length: seconds the key is held; the release follows it."""
        name = (bank, program, key, vel, round(length, 3), tune)
        if name in self.cache:
            return self.cache[name]
        parts = [self._layer(g, key, vel, length, tune) for g in self._layers(bank, program, key, vel)]
        out = np.zeros((2, max((p.shape[1] for p in parts), default=1)), np.float32)
        for p in parts:
            out[:, :p.shape[1]] += p
        if len(self.cache) < 400:
            self.cache[name] = out
        return out

    def _layer(self, g, key, vel, length, tune):
        _, start, end, ls, le, rate, root, fix, _, _ = self.headers[g["sample"]]
        start += g["start"] + 32768 * g["start_c"]
        end += g["end"] + 32768 * g["end_c"]
        ls += g["loop_start"] + 32768 * g["loop_start_c"] - start
        le += g["loop_end"] + 32768 * g["loop_end_c"] - start
        root = g["root"] if 0 <= g["root"] < 128 else root
        cents = (key - root) * g["scale"] + g["semis"] * 100 + g["cents"] + fix + tune
        release = min(max(seconds(g["release"]), 0.02), 3.0)
        n = int((length + release) * RATE)
        t = np.arange(n) / RATE
        pitch = np.full(n, cents)
        if g["vib_pitch"]:
            begin = seconds(g["vib_delay"])
            pitch += g["vib_pitch"] * np.sin(2 * np.pi * 8.176 * 2 ** (g["vib_freq"] / 1200) * np.maximum(t - begin, 0)) * np.clip((t - begin) / 0.4, 0, 1)
        pos = np.concatenate(([0.0], np.cumsum(2.0 ** (pitch / 1200.0) * rate / RATE)[:-1]))
        wave = np.asarray(self.samples[start:end], dtype=np.float32) / 32768.0
        if g["mode"] in (1, 3) and le - ls > 8:
            pos = np.where(pos >= le, ls + np.mod(pos - ls, le - ls), pos)
            wave = wave[:le + 1].copy() if le < len(wave) else np.append(wave[:le], wave[ls])
            wave[le] = wave[ls]
        else:
            pos = pos[pos < len(wave) - 1]
            n, t = len(pos), t[:len(pos)]
        i = pos.astype(np.int64)
        f = (pos - i).astype(np.float32)
        sound = wave[i] * (1 - f) + wave[np.minimum(i + 1, len(wave) - 1)] * f
        # loudness over time: attack, hold, decay to the sustain level, release
        a, h, d = seconds(g["attack"]), seconds(g["hold"]), max(seconds(g["decay"]), 0.001)
        db = -np.clip((t - a - h) / d, 0, 1) * min(g["sustain"], 1000) / 10.0 * 1.0
        env = 10 ** (db / 20) * np.clip(t / max(a, 0.002), 0, 1)
        out_from = int(length * RATE)
        if out_from < n:
            env[out_from:] = env[min(out_from, n - 1)] * 10 ** (-(t[out_from:] - length) / release * 4.0)
            env[-min(200, n):] *= np.linspace(1, 0, min(200, n))
        gain = 10 ** (-min(max(g["quiet"], 0), 1440) * 0.4 / 200.0) * (vel / 127.0) ** 1.6
        sound = sound * env.astype(np.float32) * gain
        cutoff = 8.176 * 2 ** (min(g["cutoff"], 13500) / 1200.0) * (0.35 + 0.65 * vel / 127.0)  # soft notes are darker
        if cutoff < 15000 and n > 16:
            size = 1 << (n - 1).bit_length()
            spec = np.fft.rfft(sound, size)
            spec *= 1.0 / np.sqrt(1.0 + (np.fft.rfftfreq(size, 1 / RATE) / cutoff) ** 4)
            sound = np.fft.irfft(spec, size)[:n].astype(np.float32)
        angle = (np.clip(g["pan"], -500, 500) / 1000.0 + 0.5) * np.pi / 2
        return np.stack([sound * np.cos(angle), sound * np.sin(angle)]) * 1.414
