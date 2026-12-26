// Oyundaki bütün sesleri ve müzikleri üretir (hazır ses dosyası kullanılmadı).
// Çalıştırma: node tools/gen_sounds.js
const fs = require("fs"), path = require("path");
const RATE = 22050, OUT = path.join(__dirname, "..", "sounds");
fs.mkdirSync(OUT, { recursive: true });

function save(name, data, peak) {
  let max = 0;
  for (const v of data) max = Math.max(max, Math.abs(v));
  const b = Buffer.alloc(44 + data.length * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + data.length * 2, 4); b.write("WAVEfmt ", 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(RATE, 24);
  b.writeUInt32LE(RATE * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write("data", 36); b.writeUInt32LE(data.length * 2, 40);
  data.forEach((v, i) => b.writeInt16LE(Math.round(v / max * peak * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(OUT, name + ".wav"), b);
}

const WAVES = {
  sine: p => Math.sin(p * 2 * Math.PI),
  soft: p => Math.sin(p * 2 * Math.PI) + 0.3 * Math.sin(p * 4 * Math.PI) + 0.1 * Math.sin(p * 6 * Math.PI),
  bell: p => Math.sin(p * 2 * Math.PI) + 0.4 * Math.sin(p * 6 * Math.PI) + 0.2 * Math.sin(p * 10 * Math.PI),
  saw: p => 2 * (p % 1) - 1,
};

// Efekt: frekans f0'dan f1'e kayar, üstüne gürültü eklenir, ses giderek azalır.
function effect(name, sec, f0, f1, wave, noise, peak, power = 2) {
  const n = Math.floor(sec * RATE), d = new Float64Array(n);
  let phase = 0, low = 0;
  for (let i = 0; i < n; i++) {
    const t = i / n;
    phase += (f0 + (f1 - f0) * t) / RATE;
    low += (Math.random() * 2 - 1 - low) * 0.35;
    d[i] = (WAVES[wave](phase) * (1 - noise) + low * noise * 2) * Math.pow(1 - t, power) * Math.min(1, i / 60);
  }
  save(name, d, peak);
}
effect("jump", 0.16, 260, 520, "sine", 0.05, 0.35);
effect("slash", 0.13, 900, 300, "sine", 0.85, 0.4);
effect("hit", 0.14, 220, 80, "soft", 0.5, 0.6);
effect("hurt", 0.3, 320, 90, "saw", 0.3, 0.55);
effect("death", 1.0, 300, 50, "soft", 0.2, 0.6);
effect("dash", 0.2, 500, 150, "sine", 0.8, 0.45);
effect("door", 0.5, 120, 60, "soft", 0.5, 0.6);
effect("slam", 0.5, 90, 35, "soft", 0.45, 0.8);
effect("roar", 0.9, 110, 55, "saw", 0.4, 0.65, 1);
effect("thunder", 0.8, 70, 30, "saw", 0.85, 0.75);
effect("cast", 0.4, 200, 700, "bell", 0.1, 0.4);
effect("vanish", 0.35, 700, 120, "sine", 0.4, 0.4);
effect("menu", 0.07, 600, 620, "sine", 0, 0.3);

// Birkaç notadan oluşan kısa sesler
function jingle(name, notes, step, peak) {
  const d = new Float64Array(Math.floor((notes.length * step + 0.4) * RATE));
  notes.forEach((m, i) => note(d, i * step, 0.4, m, "bell", 1));
  save(name, d, peak);
}
// Tek nota: m = piyano tuşu numarası (69 = La 440 Hz). Sona taşan ses başa eklenir, böylece müzik kesintisiz döner.
function note(d, at, sec, m, wave, vol, attack = 0.01) {
  const f = 440 * Math.pow(2, (m - 69) / 12), n = Math.floor(sec * RATE), s = Math.floor(at * RATE);
  for (let i = 0; i < n; i++) {
    const t = i / RATE, env = Math.min(1, t / attack) * Math.pow(1 - i / n, 1.5);
    d[(s + i) % d.length] += WAVES[wave](f * t) * env * vol;
  }
}
jingle("coin", [88, 93], 0.06, 0.3);
jingle("heal", [72, 76, 79, 84], 0.08, 0.4);

// Müzik: her akor bir ölçü. Altta uzun akor sesi, üstte tek tek çalınan notalar.
function music(name, chords, bar, pattern, wave, octave, drums) {
  const d = new Float64Array(Math.floor(chords.length * bar * RATE));
  chords.forEach((chord, c) => {
    const at = c * bar;
    note(d, at, bar * 1.3, chord[0] - 12, "soft", 0.5, 0.05);
    for (const m of chord) note(d, at, bar * 1.4, m, "sine", 0.22, bar * 0.3);
    pattern.forEach((k, i) => {
      if (k >= 0) note(d, at + i * bar / pattern.length, bar * 0.6, chord[k % 3] + 12 * (octave + Math.floor(k / 3)), wave, 0.22);
    });
    if (drums) for (let i = 0; i < 8; i++) {
      const s = Math.floor((at + i * bar / 8) * RATE), hard = i % 4 === 0;
      for (let j = 0; j < RATE * 0.12; j++) {
        const fade = Math.pow(1 - j / (RATE * 0.12), 3);
        d[(s + j) % d.length] += (hard ? Math.sin(j / RATE * 2 * Math.PI * 60) * 0.9 : (Math.random() - 0.5) * 0.18) * fade;
      }
      note(d, at + i * bar / 8, bar / 9, chord[0] - 12, "saw", 0.16);
    }
  });
  save("music_" + name, d, 0.55);
}
const Am = [57, 60, 64], F = [53, 57, 60], C = [48, 52, 55], G = [55, 59, 62], Em = [52, 55, 59], Dm = [50, 53, 57], Bb = [46, 50, 53], E = [52, 56, 59];
// old version, replaced by tools/music: music("castle", [Am, F, C, Em, Am, Dm, F, E], 3.4, [0, -1, 2, 1, 3, -1, 2, -1], "soft", 1, false);
// old version, replaced by tools/music: music("crystal", [Dm, Bb, F, C, Dm, Am, Bb, Am], 3.2, [5, 4, 3, -1, 4, 2, -1, 3], "bell", 1, false);
// old version, replaced by tools/music: music("title", [F, C, G, Am, F, C, Dm, G], 3.6, [0, 1, 2, 3, 2, 1, 4, -1], "bell", 1, false);
// old version, replaced by tools/music: music("boss", [Em, Em, C, Dm, Em, Em, F, E, Em, G, C, Dm, Am, F, E, E], 1.7, [0, 2, 1, 3, 0, 2, 4, 3], "soft", 1, true);
console.log("sesler yazildi:", fs.readdirSync(OUT).filter(f => f.endsWith(".wav")).length);
