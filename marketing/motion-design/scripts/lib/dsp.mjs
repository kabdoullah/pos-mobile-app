// Petite bibliothèque de synthèse audio, sans dépendance : tous les sons de la
// vidéo sont générés ici, donc originaux et libres de droits. Déterministe :
// le bruit vient d'un générateur pseudo-aléatoire à graine fixe.
import { writeFileSync, mkdirSync } from 'node:fs';
import { dirname } from 'node:path';

export const SR = 44100;

/** Générateur pseudo-aléatoire (mulberry32) : même graine, même son. */
export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Tampon stéréo de `seconds` secondes. */
export function stereo(seconds) {
  const n = Math.ceil(seconds * SR);
  return { L: new Float32Array(n), R: new Float32Array(n) };
}

/** Ajoute un son mono dans un tampon stéréo, à `t0` secondes, avec gain et panoramique (−1…1). */
export function mix(buf, t0, mono, gain = 1, pan = 0) {
  const start = Math.round(t0 * SR);
  const gl = gain * Math.cos(((pan + 1) * Math.PI) / 4);
  const gr = gain * Math.sin(((pan + 1) * Math.PI) / 4);
  for (let i = 0; i < mono.length; i++) {
    const j = start + i;
    if (j < 0 || j >= buf.L.length) continue;
    buf.L[j] += mono[i] * gl;
    buf.R[j] += mono[i] * gr;
  }
}

/** Filtre biquad RBJ (lowpass, highpass, bandpass). */
export class Biquad {
  constructor(type, freq, q = 0.707) {
    this.type = type;
    this.q = q;
    this.x1 = this.x2 = this.y1 = this.y2 = 0;
    this.set(freq);
  }
  set(freq) {
    const f = Math.min(Math.max(freq, 10), SR * 0.45);
    const w = (2 * Math.PI * f) / SR;
    const cos = Math.cos(w);
    const alpha = Math.sin(w) / (2 * this.q);
    let b0, b1, b2;
    if (this.type === 'highpass') {
      b0 = (1 + cos) / 2; b1 = -(1 + cos); b2 = (1 + cos) / 2;
    } else if (this.type === 'bandpass') {
      b0 = alpha; b1 = 0; b2 = -alpha;
    } else {
      b0 = (1 - cos) / 2; b1 = 1 - cos; b2 = (1 - cos) / 2;
    }
    const a0 = 1 + alpha;
    this.b0 = b0 / a0; this.b1 = b1 / a0; this.b2 = b2 / a0;
    this.a1 = (-2 * cos) / a0; this.a2 = (1 - alpha) / a0;
  }
  run(x) {
    const y = this.b0 * x + this.b1 * this.x1 + this.b2 * this.x2 - this.a1 * this.y1 - this.a2 * this.y2;
    this.x2 = this.x1; this.x1 = x; this.y2 = this.y1; this.y1 = y;
    return y;
  }
}

/** Applique un filtre à tout un signal mono (en place) ; `freqAt(t)` permet une automation. */
export function filter(mono, type, freq, q = 0.707, freqAt = null) {
  const f = new Biquad(type, freq, q);
  for (let i = 0; i < mono.length; i++) {
    if (freqAt && i % 32 === 0) f.set(freqAt(i / SR));
    mono[i] = f.run(mono[i]);
  }
  return mono;
}

/** Bruit blanc de `seconds` secondes. */
export function noise(seconds, seed = 1) {
  const r = rng(seed);
  const out = new Float32Array(Math.ceil(seconds * SR));
  for (let i = 0; i < out.length; i++) out[i] = r() * 2 - 1;
  return out;
}

/** Multiplie par une enveloppe attaque / décroissance exponentielle / relâchement. */
export function envelope(mono, attack, decayPerSecond, release = 0.01) {
  const n = mono.length;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    const a = attack > 0 ? Math.min(1, t / attack) : 1;
    const d = Math.exp(-Math.max(0, t - attack) * decayPerSecond);
    const r = Math.min(1, (n - i) / Math.max(1, release * SR));
    mono[i] *= a * d * r;
  }
  return mono;
}

/** Note de type marimba : partiels 1, 3,93 et 9,2 qui s'éteignent vite. */
export function marimba(freq, seconds = 1.2, bright = 1) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  const partials = [
    [1, 1, 3.2],
    [3.93, 0.32 * bright, 10],
    [9.2, 0.1 * bright, 22],
  ];
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    let s = 0;
    for (const [m, a, d] of partials) s += a * Math.sin(2 * Math.PI * freq * m * t) * Math.exp(-t * d);
    out[i] = s * Math.min(1, t / 0.002);
  }
  return envelope(out, 0, 0, 0.02);
}

/** Basse ronde : sinus + harmoniques, légère saturation. */
export function bass(freq, seconds) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    ph += (2 * Math.PI * freq) / SR;
    const s = Math.sin(ph) + 0.25 * Math.sin(2 * ph) + 0.08 * Math.sin(3 * ph);
    const env = Math.min(1, t / 0.006) * Math.exp(-t * 2.2) * Math.min(1, (out.length - i) / (0.03 * SR));
    out[i] = Math.tanh(s * 1.4) * env;
  }
  return out;
}

/** « Log drum » : sinus à attaque descendante, chaleureux, typique des grooves afro. */
export function logDrum(freq, seconds = 0.5) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    const f = freq * (1 + 0.6 * Math.exp(-t * 60));
    ph += (2 * Math.PI * f) / SR;
    out[i] = Math.tanh(Math.sin(ph) * 2.2) * Math.exp(-t * 6) * Math.min(1, t / 0.002) * Math.min(1, (out.length - i) / 300);
  }
  return out;
}

/** Grosse caisse. */
export function kick(seconds = 0.5) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  let ph = 0;
  const click = filter(noise(0.004, 7), 'highpass', 2500);
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    const f = 46 + 120 * Math.exp(-t * 30);
    ph += (2 * Math.PI * f) / SR;
    out[i] = Math.sin(ph) * Math.exp(-t * 6.5) * Math.min(1, (out.length - i) / 400);
    if (i < click.length) out[i] += click[i] * 0.25 * (1 - i / click.length);
  }
  return out;
}

/** Clap : trois rafales de bruit filtré et une queue. */
export function clap(seed = 3) {
  const out = new Float32Array(Math.ceil(0.32 * SR));
  const n = noise(0.32, seed);
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    let env = 0;
    for (const o of [0, 0.011, 0.022]) if (t >= o) env = Math.max(env, Math.exp(-(t - o) * 90));
    env = Math.max(env, t >= 0.022 ? 0.5 * Math.exp(-(t - 0.022) * 16) : 0);
    out[i] = n[i] * env * Math.min(1, (out.length - i) / 300);
  }
  return filter(out, 'bandpass', 1300, 0.9);
}

/** Shaker / charleston : bruit aigu très court. */
export function shaker(seed, seconds = 0.07, freq = 7000) {
  const out = filter(noise(seconds, seed), 'highpass', freq);
  return envelope(out, 0.004, 55, 0.005);
}

/** Nappe : dents de scie désaccordées, filtrées. */
export function pad(freqs, seconds, cutoff = 1400, seed = 11) {
  const out = new Float32Array(Math.ceil(seconds * SR));
  const r = rng(seed);
  const voices = [];
  for (const f of freqs) for (const d of [-0.006, 0, 0.0065]) voices.push({ f: f * (1 + d), ph: r() });
  for (let i = 0; i < out.length; i++) {
    let s = 0;
    for (const v of voices) {
      v.ph += v.f / SR;
      if (v.ph >= 1) v.ph -= 1;
      s += 2 * v.ph - 1;
    }
    out[i] = s / voices.length;
  }
  filter(out, 'lowpass', cutoff, 0.6);
  filter(out, 'lowpass', cutoff * 1.3, 0.6);
  const n = out.length;
  for (let i = 0; i < n; i++) {
    const t = i / SR;
    out[i] *= Math.min(1, t / 0.5) * Math.min(1, (n - i) / (0.7 * SR));
  }
  return out;
}

/** Réverbération de type Freeverb (stéréo). Renvoie un nouveau tampon « mouillé ». */
export function reverb(buf, size = 0.82, damp = 0.3) {
  const combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617];
  const alls = [556, 441, 341, 225];
  const make = (spread) => ({
    combs: combs.map((d) => ({ b: new Float32Array(d + spread), i: 0, f: 0 })),
    alls: alls.map((d) => ({ b: new Float32Array(d + spread), i: 0 })),
  });
  const chans = [make(0), make(23)];
  const out = { L: new Float32Array(buf.L.length), R: new Float32Array(buf.L.length) };
  for (let n = 0; n < buf.L.length; n++) {
    const input = (buf.L[n] + buf.R[n]) * 0.015;
    for (let k = 0; k < 2; k++) {
      const c = chans[k];
      let s = 0;
      for (const cb of c.combs) {
        const y = cb.b[cb.i];
        cb.f = y * (1 - damp) + cb.f * damp;
        cb.b[cb.i] = input + cb.f * size;
        cb.i = (cb.i + 1) % cb.b.length;
        s += y;
      }
      for (const ap of c.alls) {
        const y = ap.b[ap.i];
        ap.b[ap.i] = s + y * 0.5;
        ap.i = (ap.i + 1) % ap.b.length;
        s = y - s;
      }
      (k === 0 ? out.L : out.R)[n] = s;
    }
  }
  return out;
}

/** Écrêtage doux puis normalisation au pic `peakDb` (dBFS). */
export function master(buf, peakDb = -1, drive = 1.1) {
  for (const ch of [buf.L, buf.R]) for (let i = 0; i < ch.length; i++) ch[i] = Math.tanh(ch[i] * drive);
  let peak = 0;
  for (const ch of [buf.L, buf.R]) for (let i = 0; i < ch.length; i++) peak = Math.max(peak, Math.abs(ch[i]));
  const g = peak > 0 ? Math.pow(10, peakDb / 20) / peak : 1;
  for (const ch of [buf.L, buf.R]) for (let i = 0; i < ch.length; i++) ch[i] *= g;
  return buf;
}

/** Écrit un WAV PCM 16 bits stéréo. */
export function writeWav(path, buf) {
  mkdirSync(dirname(path), { recursive: true });
  const n = buf.L.length;
  const data = Buffer.alloc(44 + n * 4);
  data.write('RIFF', 0);
  data.writeUInt32LE(36 + n * 4, 4);
  data.write('WAVE', 8);
  data.write('fmt ', 12);
  data.writeUInt32LE(16, 16);
  data.writeUInt16LE(1, 20);
  data.writeUInt16LE(2, 22);
  data.writeUInt32LE(SR, 24);
  data.writeUInt32LE(SR * 4, 28);
  data.writeUInt16LE(4, 32);
  data.writeUInt16LE(16, 34);
  data.write('data', 36);
  data.writeUInt32LE(n * 4, 40);
  for (let i = 0; i < n; i++) {
    const l = Math.max(-1, Math.min(1, buf.L[i]));
    const r = Math.max(-1, Math.min(1, buf.R[i]));
    data.writeInt16LE(Math.round(l * 32767), 44 + i * 4);
    data.writeInt16LE(Math.round(r * 32767), 46 + i * 4);
  }
  writeFileSync(path, data);
}

/** Fréquence d'une note MIDI. */
export const midi = (m) => 440 * Math.pow(2, (m - 69) / 12);

/** Copie mono → stéréo centré. */
export function monoToStereo(mono) {
  return { L: Float32Array.from(mono), R: Float32Array.from(mono) };
}
