// Campagne 3 « Le commerce continue » : musique originale (synthèse, aucun échantillon tiers).
// Afro-contemporain, 12/8 à 90 BPM (1 temps = 20 images à 30 i/s), ré majeur.
//  - activité   : groove complet (balafon, cloche, congas, basse ronde, claps)
//  - coupure    : arrêt net ; restent une résonance et un souffle
//  - révélation : le toucher relance la cloche, puis les congas, le balafon et la basse
//  - vente      : groove complet, alors que le réseau est toujours coupé
//  - synchro    : le balafon monte d'une octave, nappe claire
//  - poche      : respiration, puis relance
//  - appel      : silence sous les quatre notes qui descendent, accord chaud sur le logo
// Les repères viennent de src/campagne3/cuts.json. Usage : node scripts/campagne3-music.mjs
//   → public/audio/campagne3/theme-{35,30,15}s.wav
import { readFileSync, mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { SR, stereo, mix, filter, noise, envelope, bass, kick, clap, shaker, pad, reverb, master, writeWav, midi } from './lib/dsp.mjs';

const cuts = JSON.parse(readFileSync(new URL('../src/campagne3/cuts.json', import.meta.url), 'utf8'));
const dir = fileURLToPath(new URL('../public/audio/campagne3/', import.meta.url));
mkdirSync(dir, { recursive: true });

const BEAT = 20 / 30;
const E8 = BEAT / 3; // croche de 12/8

/** Lame de balafon : bois, avec le léger bourdonnement des calebasses. */
const balafon = (freq, seconds = 0.7, vel = 1) => {
  const out = new Float32Array(Math.ceil(seconds * SR));
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    const w = 2 * Math.PI * freq * t;
    const body = Math.sin(w) * Math.exp(-t * 6.5) + 0.3 * vel * Math.sin(w * 2.98) * Math.exp(-t * 16) + 0.12 * vel * Math.sin(w * 6.1) * Math.exp(-t * 40);
    const buzz = Math.sign(Math.sin(w * 2 + 0.4)) * Math.abs(Math.sin(w)) ** 3 * 0.09 * Math.exp(-t * 9);
    out[i] = (body + buzz) * vel * Math.min(1, t / 0.0015) * Math.min(1, (out.length - i) / 500);
  }
  return out;
};
const bell = (hi) => {
  const f = hi ? 1180 : 860;
  const out = new Float32Array(Math.ceil(0.22 * SR));
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    out[i] = (Math.sin(2 * Math.PI * f * t) + 0.55 * Math.sin(2 * Math.PI * f * 1.51 * t) + 0.25 * Math.sin(2 * Math.PI * f * 2.67 * t)) * Math.exp(-t * 24) * Math.min(1, t / 0.0008);
  }
  return out;
};
const conga = (freq, seed, slap) => {
  const out = new Float32Array(Math.ceil(0.32 * SR));
  const n = filter(noise(0.32, seed), 'bandpass', slap ? 2100 : 1100, 1.2);
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    ph += (2 * Math.PI * freq * (1 + 0.25 * Math.exp(-t * 70))) / SR;
    out[i] = (Math.sin(ph) * Math.exp(-t * (slap ? 26 : 13)) + n[i] * (slap ? 0.9 : 0.3) * Math.exp(-t * 60)) * Math.min(1, t / 0.001);
  }
  return out;
};

// Ré, sol, si mineur, la : [basse, accord, notes du balafon].
const CHORDS = [
  { root: 38, keys: [57, 62, 66], mel: [62, 66, 69, 71, 74, 78] },
  { root: 43, keys: [59, 62, 67], mel: [62, 67, 69, 71, 74, 79] },
  { root: 35, keys: [59, 62, 66], mel: [62, 66, 69, 71, 74, 78] },
  { root: 45, keys: [57, 61, 64], mel: [61, 64, 69, 71, 73, 76] },
];
const BELL = [0, 2, 4, 5, 7, 9, 11];
const RIGHT = [[0, 4], [2, 3], [3, 5], [5, 4], [6, 3], [8, 2], [9, 4], [11, 3]];
const RIGHT2 = [[0, 5], [1, 4], [3, 3], [5, 4], [6, 2], [7, 3], [9, 1], [11, 2]];
const LEFT = [[1, 0], [4, 1], [7, 0], [10, 1]];
const BASS = [[0, 0], [5, 7], [6, 0], [8, 7], [9, 12], [11, 7]];

function compose(id) {
  const at = {};
  let f = 0;
  for (const p of cuts[id]) {
    at[p.scene] = f / 20;
    if (p.scene === 'reveal') at.touch = (f + p.map.find(([, s]) => s === 60)?.[0] || f + 60) / 20;
    f += p.len;
  }
  if (id === '35') at.touch = at.reveal + 3;
  const END = f / 20;
  const sync = at.sync ?? at.cta;
  const pocket = at.pocket ?? at.cta;
  const FINAL = at.cta + 2; // la note chaude, sur le logo
  const T = END * BEAT;
  const drums = stereo(T + 2);
  const music = stereo(T + 2);
  const send = stereo(T + 2);

  for (let e = 0; e < END * 3; e++) {
    const beat = e / 3;
    const active = beat < at.cut;
    const back = beat >= at.touch && beat < at.cta;
    if (!active && !back) continue;
    // Les mesures repartent de la scène de vente.
    const rel = active ? e : e - Math.round(at.sell * 3) + 120;
    const s = rel % 12;
    const barN = Math.floor(rel / 12);
    const chord = CHORDS[barN % 4];
    const t = beat * BEAT + (s % 3 === 2 ? 0.006 : 0);
    const seed = 900 + e * 7;
    const since = active ? 99 : beat - at.touch;
    const breath = beat >= pocket && beat < pocket + Math.min(4, at.cta - pocket - 1);
    const on = { bell: true, shaker: since >= 0, conga: since >= 1, bal: since >= 2 || beat >= at.sell, low: active || beat >= at.sell - 0.01 };

    if (BELL.includes(s)) mix(drums, t, bell(s === 0 || s === 7), breath ? 0.07 : 0.11, 0.42);
    mix(drums, t, shaker(seed, 0.06, 6800), s % 3 === 0 ? 0.24 : 0.12, s % 2 ? -0.4 : -0.2);
    if (on.conga && !breath && [2, 3, 5, 8, 9, 10].includes(s)) mix(drums, t, conga(s === 3 || s === 9 ? 175 : 247, seed, s === 5 || s === 10), 0.3, s < 6 ? -0.3 : 0.25);
    if (on.low && !breath) {
      if (s === 0 || s === 6 || s === 8) mix(drums, t, kick(0.42), s === 8 ? 0.45 : 0.85);
      if (s === 3 || s === 9) { const c = clap(seed); mix(drums, t, c, 0.34, 0.06); mix(send, t, c, 0.14); }
    }
    if (on.low) {
      const b = BASS.find(([x]) => x === s);
      if (b && (!breath || s === 0 || s === 9)) mix(music, t, bass(midi(chord.root + (b[1] === 12 && chord.root > 42 ? 0 : b[1])), E8 * (s === 0 ? 4 : 2)), 0.32);
    }
    if (on.bal) {
      const up = beat >= sync && beat < at.cta ? 12 : 0;
      const r = (barN % 2 ? RIGHT2 : RIGHT).find(([x]) => x === s);
      if (r) {
        const n = balafon(midi(chord.mel[r[1]] + up), 0.8, s % 3 === 0 ? 1 : 0.8);
        mix(music, t, n, up ? 0.32 : 0.4, 0.25); mix(send, t, n, 0.1);
      }
      const l = LEFT.find(([x]) => x === s);
      if (l) mix(music, t, balafon(midi(chord.mel[l[1]]), 0.7, 0.8), 0.32, -0.35);
    }
    if (s === 0 && on.bal) {
      const len = BEAT * Math.min(4, (active ? at.cut : at.cta) - beat);
      mix(music, t, pad(chord.keys.map(midi), len, beat >= sync ? 1700 : 1000, seed), beat >= sync ? 0.1 : 0.06);
    }
  }

  // Le figé : résonance grave, souffle, et une seule note qui revient, comme une question.
  {
    const a = at.cut * BEAT;
    const d = (at.touch - at.cut) * BEAT;
    const p = pad([38, 45, 50, 53].map(midi), d + 0.7, 420, 5);
    mix(music, a + 0.25, p, 0.13); mix(send, a + 0.25, p, 0.12);
    const air = filter(noise(d + 0.4, 17), 'bandpass', 520, 0.8, (t) => 420 + 260 * Math.sin(t * 1.3));
    for (let i = 0; i < air.length; i++) air[i] *= Math.min(1, i / SR / 0.8) * Math.min(1, (air.length - i) / (0.4 * SR));
    mix(send, a + 0.2, air, 0.16);
    for (let b = at.cut + 2; b < at.touch - 0.4; b += 2) { const n = balafon(midi(b % 4 ? 69 : 65), 1.4, 0.5); mix(music, b * BEAT, n, 0.1, 0.2); mix(send, b * BEAT, n, 0.3); }
  }
  // Appels de balafon vers la vente et vers la fin.
  const fill = (end, notes, gain) => notes.forEach((m, i) => { const n = balafon(midi(m), 0.6); mix(music, (end * 3 - notes.length + i) * E8, n, gain * (0.6 + (0.4 * i) / notes.length), i % 2 ? 0.3 : -0.3); mix(send, (end * 3 - notes.length + i) * E8, n, 0.1); });
  fill(at.sell, [69, 71, 74, 78], 0.3);
  fill(at.cta, [74, 71, 69, 66, 64], 0.3);
  // Signature : accord chaud sur le logo, puis une queue légère.
  {
    const t = FINAL * BEAT;
    const len = T - t + 0.6;
    mix(music, t, pad([50, 57, 62, 66, 69].map(midi), len, 1500, 77), 0.17);
    mix(music, t, bass(midi(38), Math.min(2.6, len)), 0.6);
    mix(drums, t, kick(0.7), 0.85);
    [62, 66, 69, 74, 78].forEach((m, k) => { const n = balafon(midi(m), 1.6); mix(music, t + k * 0.035, n, 0.26, k % 2 ? 0.35 : -0.35); mix(send, t + k * 0.035, n, 0.3); });
    for (let e = FINAL * 3 + 3; e < END * 3 - 3; e++) {
      const k = 1 - (e / 3 - FINAL) / (END - FINAL);
      const s = Math.round(e - FINAL * 3) % 12;
      mix(drums, e * E8, shaker(3000 + e, 0.06, 6800), 0.22 * k, -0.25);
      if (BELL.includes(s)) mix(drums, e * E8, bell(s === 0), 0.09 * k, 0.4);
      if (s % 6 === 3) { const n = balafon(midi([74, 69, 71, 66][Math.floor(s / 3)]), 1); mix(music, e * E8, n, 0.28 * k, 0.2); mix(send, e * E8, n, 0.24 * k); }
    }
  }

  const wet = reverb(send, 0.85, 0.35);
  const out = { L: new Float32Array(Math.ceil(T * SR)), R: new Float32Array(Math.ceil(T * SR)) };
  // La coupure tranche le son sec en 12 ms ; seule la réverbération s'éteint.
  const gate = (t) => (t < at.cut * BEAT || t > at.cut * BEAT + 0.24 ? 1 : Math.max(0, 1 - (t - at.cut * BEAT) / 0.012));
  const gateEnd = (t) => (t < at.cta * BEAT || t >= FINAL * BEAT - 0.005 ? 1 : Math.max(0, 1 - (t - at.cta * BEAT) / 0.03));
  for (const ch of ['L', 'R']) for (let i = 0; i < out[ch].length; i++) {
    const t = i / SR;
    out[ch][i] = ((drums[ch][i] * 0.8 + music[ch][i]) * gate(t) * gateEnd(t) + wet[ch][i] * 0.8) * Math.min(1, (T - t) / 0.7);
  }
  master(out, -1.5, 1.15);
  writeWav(`${dir}theme-${id}s.wav`, out);
  console.log(`✓ theme-${id}s.wav`, Object.entries(at).map(([k, v]) => `${k}=${v}`).join(' '));
}
['35', '30', '15'].forEach(compose);
