// Campagne 2 « Le compte » : musique originale (synthèse, aucun échantillon tiers).
// Afro-contemporain, 120 BPM (1 temps = 15 images à 30 i/s), 35 s.
//  - temps 0–2    : compteurs de l'accroche, pulsation feutrée ; arrêt net au temps 2
//  - temps 2–18   : tension en fa mineur (accroche, problèmes), percussions clairsemées
//  - temps 18–24  : l'aimant : montée, pulsation qui se resserre
//  - temps 24     : résolution en la bémol majeur, groove complet (« Découvrez Ma Caisse »)
//  - temps 42–49  : hors ligne : le mix s'étouffe, puis s'ouvre au retour du réseau
//  - temps 52–60  : respiration (accessible), sans grosse caisse
//  - temps 64     : accord final (composition finale), queue jusqu'à 35 s
// Usage : node scripts/campagne2-music.mjs [--cut15]
//   → public/audio/campagne2/theme.wav (35 s) ou theme-15s.wav (version courte :
//     accroche, aimant, deux plans de l'app, appel à l'action ; résolution au temps 13,
//     accord final au temps 24).
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import {
  SR, stereo, mix, filter, Biquad, noise, envelope, marimba, bass, logDrum, kick, clap, shaker,
  pad, reverb, master, writeWav, midi, rng,
} from './lib/dsp.mjs';

const CUT = process.argv.includes('--cut15');
const BEAT = 0.5;
const STEP = BEAT / 4;
const at = (beat) => beat * BEAT;
const swing = (s) => (s % 2 === 1 ? STEP * 0.14 : 0);

// Repères en temps (1 temps = 15 images).
const PLAN = CUT
  ? { TOTAL: 15, STOP: 2, MAGNET: 7, DROP: 13, OFF: null, BACK: null, BREATH: null, BUILD: null, FINAL: 24, END: 30 }
  : { TOTAL: 35, STOP: 2, MAGNET: 18, DROP: 24, OFF: 42.4, BACK: 49, BREATH: 52, BUILD: 58, FINAL: 64, END: 70 };
const { TOTAL, STOP, MAGNET, DROP, OFF, BACK, BREATH, BUILD, FINAL, END } = PLAN;
// Les mesures partent de la résolution (temps 24 → grille à 0 ; temps 13 → grille à 1).
const ORIGIN = DROP % 4;

const drums = stereo(TOTAL + 2);
const music = stereo(TOTAL + 2);
const send = stereo(TOTAL + 2);

/* ---------------- instruments propres à la campagne ---------------- */

/** Piano électrique (FM 1:1, indice qui décroît) : touche chaude, pas de dents de scie. */
const epiano = (freq, seconds, vel = 1) => {
  const out = new Float32Array(Math.ceil(seconds * SR));
  let pc = 0;
  let pm = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    pm += (2 * Math.PI * freq) / SR;
    const index = (1.6 * vel + 0.3) * Math.exp(-t * 5);
    pc += (2 * Math.PI * freq) / SR;
    const tine = 0.12 * vel * Math.sin(2 * Math.PI * freq * 7.1 * t) * Math.exp(-t * 18);
    const s = Math.sin(pc + index * Math.sin(pm)) + tine;
    out[i] = s * Math.min(1, t / 0.003) * Math.exp(-t * 1.6) * Math.min(1, (out.length - i) / (0.08 * SR));
  }
  return out;
};

/** Guitare pincée (Karplus-Strong), style highlife. */
const pluck = (freq, seconds, seed, bright = 0.5) => {
  const out = new Float32Array(Math.ceil(seconds * SR));
  const N = Math.max(2, Math.round(SR / freq));
  const r = rng(seed);
  const buf = new Float32Array(N);
  for (let i = 0; i < N; i++) buf[i] = r() * 2 - 1;
  for (let k = 0; k < 2; k++) for (let i = 1; i < N; i++) buf[i] = buf[i] * bright + buf[i - 1] * (1 - bright);
  let idx = 0;
  for (let i = 0; i < out.length; i++) {
    const a = buf[idx];
    const b = buf[(idx + 1) % N];
    buf[idx] = 0.996 * 0.5 * (a + b);
    out[i] = a;
    idx = (idx + 1) % N;
  }
  filter(out, 'lowpass', 3800, 0.7);
  return envelope(out, 0.001, 0, 0.03);
};

/** Conga : sinus accordé, attaque de peau. */
const conga = (freq, seed, slap = false) => {
  const d = 0.35;
  const out = new Float32Array(Math.ceil(d * SR));
  let ph = 0;
  const skin = filter(noise(0.02, seed), 'bandpass', slap ? 3200 : 1800, 1.5);
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    ph += (2 * Math.PI * freq * (1 + 0.25 * Math.exp(-t * 40))) / SR;
    out[i] = Math.sin(ph) * Math.exp(-t * (slap ? 22 : 11)) * Math.min(1, t / 0.0015);
    if (i < skin.length) out[i] += skin[i] * (slap ? 0.9 : 0.35) * (1 - i / skin.length);
  }
  return out;
};

/** Rimshot boisé. */
const rim = (seed) => envelope(filter(noise(0.05, seed), 'bandpass', 2100, 4), 0.0005, 70, 0.004);

/* ---------------- harmonie ---------------- */

// Tension : Fm9 – Dbmaj7 – Ebsus – Cm7 (une mesure chacun).
const MINOR = [
  { root: 41, keys: [56, 60, 63, 67] },
  { root: 37, keys: [56, 60, 65, 68] },
  { root: 39, keys: [56, 58, 63, 65] },
  { root: 36, keys: [55, 58, 63, 67] },
];
// Résolution : Abmaj9 – Fm9 – Dbmaj9 – Eb6/9 ; mélodie en pentatonique de la bémol.
const MAJOR = [
  { root: 44, keys: [60, 63, 67, 70], mel: [72, 75, 77, 79, 80, 84] },
  { root: 41, keys: [56, 60, 63, 67], mel: [72, 75, 77, 80, 82, 84] },
  { root: 37, keys: [56, 60, 63, 65], mel: [68, 72, 75, 77, 80, 82] },
  { root: 39, keys: [55, 58, 60, 65], mel: [70, 72, 75, 77, 79, 82] },
];
const GUITAR = [
  { s: [0, 3, 6, 8, 10, 12, 14], n: [2, 4, 3, 2, 0, 2, 3] },
  { s: [0, 2, 6, 8, 11, 14], n: [4, 3, 2, 3, 1, 0] },
];
const STABS = [3, 6, 11, 14];

/* ---------------- écriture ---------------- */

for (let bar = ORIGIN ? -1 : 0; ORIGIN + bar * 4 < END; bar++) {
  const b0 = Math.max(0, ORIGIN + bar * 4);
  const barLen = ORIGIN + bar * 4 + 4 - b0;
  const major = b0 >= DROP;
  const chord = major ? MAJOR[(((b0 - DROP) / 4) % 4 + 4) % 4] : MINOR[((bar % 4) + 4) % 4];

  if (!major) {
    if (b0 === 0) {
      // Compteurs : pulsation feutrée en doubles croches jusqu'à l'arrêt.
      for (let s = 0; s < 8; s++) mix(drums, at(0) + s * STEP, shaker(10 + s, 0.03, 7000), 0.12 + (s % 4 === 0 ? 0.12 : 0), s % 2 ? 0.3 : -0.3);
      mix(music, 0, bass(midi(29), BEAT * 2), 0.42);
      mix(music, 0, pad(chord.keys.map(midi), BEAT * 2, 700, 3), 0.12);
    }
    const start = Math.max(b0, STOP); // rien avant l'arrêt des compteurs
    const len = at(b0 + barLen - start) + 0.6;
    const problems = b0 >= 8;
    if (start < b0 + barLen) {
      mix(music, at(start), pad(chord.keys.map(midi), len, problems ? 900 : 600, 20 + bar), 0.13);
      mix(send, at(start), pad(chord.keys.map(midi), len, 700, 40 + bar), 0.07);
    }
    for (let s = 0; s < barLen * 4; s++) {
      const beat = b0 + s / 4;
      if (beat < STOP + 1) continue; // silence après l'arrêt
      const t = at(b0) + s * STEP + swing(s);
      if (beat < MAGNET) {
        if (s === 0 || s === 10) mix(drums, t, kick(0.4), 0.42);
        if (s === 0) mix(music, t, bass(midi(chord.root), BEAT * 2.5), 0.38);
      }
      if (problems && beat < MAGNET && !CUT) {
        if (s === 3 || s === 7 || s === 13) mix(drums, t, conga(s === 7 ? 196 : 262, 300 + bar * 16 + s, s === 13), 0.22, s === 7 ? 0.35 : -0.3);
        if (s % 4 === 2) mix(drums, t, shaker(500 + bar * 16 + s, 0.05, 6500), 0.12, 0.2);
        if (s === 12) mix(drums, t, rim(600 + bar), 0.18, -0.2);
      }
      if (beat >= MAGNET) {
        // L'aimant : pulsation qui se resserre (noires, croches, doubles croches).
        const k = (beat - MAGNET) / (DROP - MAGNET);
        const dense = beat >= DROP - 2 ? 1 : beat >= DROP - 4 ? 2 : 4;
        if (s % dense === 0) mix(drums, t, kick(0.25), 0.18 + 0.45 * k);
        if (s % 2 === 0) mix(drums, t, shaker(700 + bar * 16 + s, 0.04, 8000), 0.1 + 0.18 * k, s % 4 ? 0.3 : -0.3);
        if (s === 0) mix(music, t, bass(midi(chord.root), BEAT * 3.5), 0.34);
      }
    }
    continue;
  }

  // ---------------- groove majeur ----------------
  const breath = BREATH !== null && b0 >= BREATH && b0 < BUILD + 2;
  if (b0 < FINAL) {
    mix(music, at(b0), pad(chord.keys.map(midi), BEAT * 4 + 0.5, 1300, 60 + bar), 0.06);
    mix(send, at(b0), pad(chord.keys.map(midi), BEAT * 4 + 0.5, 1100, 80 + bar), 0.05);
  }
  for (let s = 0; s < 16; s++) {
    const beat = b0 + s / 4;
    if (beat >= END) break;
    const t = at(b0) + s * STEP + swing(s);
    const sd = 1000 + bar * 16 + s;
    if (beat >= FINAL) {
      const fade = 1 - (beat - FINAL) / (END - FINAL);
      if (beat < FINAL + 1) continue;
      if (s % 2 === 0) mix(drums, t, shaker(sd, 0.05, 7000), 0.12 * fade, s % 4 ? 0.3 : -0.3);
      if (s === 6 || s === 14) mix(drums, t, conga(262, sd, s === 14), 0.16 * fade, 0.3);
      continue;
    }
    if (!breath && s % 4 === 0) mix(drums, t, kick(), 0.9);
    if (!breath && (s === 4 || s === 12)) {
      const c = clap(sd);
      mix(drums, t, c, 0.3, 0.05);
      mix(send, t, c, 0.18);
    }
    mix(drums, t, shaker(sd + 2000, 0.06, 7200), s % 4 === 2 ? 0.26 : 0.11, s % 2 ? 0.35 : -0.25);
    if (s === 3 || s === 7 || s === 10 || s === 15) mix(drums, t, conga(s === 10 ? 196 : 262, sd + 4000, s === 15), 0.24, s === 10 ? 0.4 : -0.35);
    if (s === 6 || s === 13) mix(drums, t, rim(sd + 6000), 0.16, 0.25);
    if (!breath && (s === 0 || s === 3 || s === 7 || s === 10)) {
      const n = chord.root + (s === 7 ? 7 : s === 10 ? 12 : 0);
      mix(music, t, logDrum(midi(n + 12), s === 0 ? 0.5 : 0.32), s === 0 ? 0.36 : 0.26, 0.05);
    }
    if (breath && s === 0) mix(music, t, bass(midi(chord.root), BEAT * 3), 0.34);
    if (STABS.includes(s)) {
      const vel = s === 3 ? 1 : 0.7;
      chord.keys.forEach((k, j) => {
        const e = epiano(midi(k), BEAT * 1.4, vel);
        mix(music, t + j * 0.004, e, 0.075, j % 2 ? 0.25 : -0.25);
        mix(send, t, e, 0.04);
      });
    }
  }
  if (b0 < FINAL && !(breath && b0 === BREATH)) {
    const g = GUITAR[((bar % 2) + 2) % 2];
    g.s.forEach((s, k) => {
      if (b0 + s / 4 >= FINAL) return;
      const t = at(b0) + s * STEP + swing(s);
      const note = pluck(midi(chord.mel[g.n[k]]), 0.9, 1500 + bar * 16 + k, 0.55);
      mix(music, t, note, breath ? 0.2 : 0.17, k % 2 ? 0.45 : 0.3);
      mix(send, t, note, 0.08);
    });
  }
}

/* ---------------- montées, impacts, accord final ---------------- */

const riser = (fromBeat, toBeat, gain, seed) => {
  const d = at(toBeat - fromBeat);
  const n = noise(d, seed);
  filter(n, 'bandpass', 500, 1.1, (t) => 350 + 5200 * Math.pow(t / d, 2));
  for (let i = 0; i < n.length; i++) n[i] *= Math.pow(i / n.length, 2.2);
  mix(music, at(fromBeat), n, gain);
};
riser(DROP - 6, DROP, 0.4, 71);
if (BACK !== null) riser(BACK - 2, BACK, 0.3, 72);
if (BUILD !== null) riser(BUILD, BUILD + 2, 0.3, 73);
for (let k = 0; k < 8; k++) mix(drums, at(FINAL - 2 + k * 0.25), clap(900 + k), 0.08 + k * 0.03, (k % 2) * 0.4 - 0.2);

const boom = (beat, gain, seed) => {
  const d = 1.8;
  const out = new Float32Array(Math.ceil(d * SR));
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    ph += (2 * Math.PI * (48 + 40 * Math.exp(-t * 10))) / SR;
    out[i] = Math.sin(ph) * Math.exp(-t * 2.4) * Math.min(1, t / 0.003);
  }
  mix(music, at(beat), out, gain);
  mix(send, at(beat), envelope(filter(noise(d, seed), 'highpass', 5000), 0.002, 2.6, 0.2), gain * 0.35);
};
boom(STOP, 0.35, 81);
boom(DROP, 0.6, 82);

// Résolution : accord de la bémol majeur au piano au temps 24.
[60, 63, 67, 70, 75].forEach((n, k) => {
  const e = epiano(midi(n), 2.4, 1);
  mix(music, at(DROP) + k * 0.012, e, 0.09, k % 2 ? 0.3 : -0.3);
  mix(send, at(DROP), e, 0.08);
});

// Accord final (temps 64).
{
  const len = at(END - FINAL) + 0.5;
  mix(music, at(FINAL), pad([56, 60, 63, 67].map(midi), len, 1500, 99), 0.12);
  [68, 72, 75, 79, 84].forEach((n, k) => {
    const e = epiano(midi(n), 3, 1);
    mix(music, at(FINAL) + k * 0.015, e, 0.08, k % 2 ? 0.3 : -0.3);
    mix(send, at(FINAL), e, 0.1);
  });
  [72, 75, 79, 84].forEach((n, k) => {
    const m = marimba(midi(n), 2.2, 0.7);
    mix(music, at(FINAL) + 0.06 + k * 0.05, m, 0.2, k % 2 ? 0.35 : -0.35);
    mix(send, at(FINAL) + 0.06 + k * 0.05, m, 0.2);
  });
  mix(music, at(FINAL), bass(midi(32), 2.6), 0.5);
  mix(drums, at(FINAL), kick(0.7), 0.85);
  boom(FINAL, 0.4, 83);
}

/* ---------------- mixage ---------------- */

const wet = reverb(send, 0.86, 0.35);
const n = Math.ceil(TOTAL * SR);
const out = { L: new Float32Array(n), R: new Float32Array(n) };
for (let i = 0; i < n; i++) {
  out.L[i] = drums.L[i] * 0.85 + music.L[i] + wet.L[i] * 0.8;
  out.R[i] = drums.R[i] * 0.85 + music.R[i] + wet.R[i] * 0.8;
}

const tOff = OFF === null ? Infinity : at(OFF);
const tBack = BACK === null ? Infinity : at(BACK);
const cutoffAt = (t) => {
  if (t < tOff) return 18000;
  if (t < tOff + 0.4) return 18000 * Math.pow(420 / 18000, (t - tOff) / 0.4);
  if (t < tBack) return 420;
  if (t < tBack + 0.5) return 420 * Math.pow(18000 / 420, (t - tBack) / 0.5);
  return 18000;
};
const gainAt = (t) => (t >= tOff + 0.2 && t < tBack ? 0.8 : 1);
for (const ch of [out.L, out.R]) {
  const f1 = new Biquad('lowpass', 18000, 0.8);
  const f2 = new Biquad('lowpass', 18000, 0.6);
  for (let i = 0; i < ch.length; i++) {
    const t = i / SR;
    if (i % 32 === 0) {
      f1.set(cutoffAt(t));
      f2.set(cutoffAt(t) * 1.2);
    }
    ch[i] = f2.run(f1.run(ch[i])) * gainAt(t);
  }
}
for (const ch of [out.L, out.R]) for (let i = 0; i < ch.length; i++) {
  const left = (ch.length - i) / SR;
  if (left < 1) ch[i] *= left;
}

master(out, -1.5, 1.2);
const dir = fileURLToPath(new URL('../public/audio/campagne2/', import.meta.url));
mkdirSync(dir, { recursive: true });
const name = CUT ? 'theme-15s.wav' : 'theme.wav';
writeWav(`${dir}${name}`, out);
console.log(`✓ campagne2/${name} (${TOTAL} s, 120 BPM)`);
