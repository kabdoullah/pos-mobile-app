// Compose la musique originale de la vidéo (groove afro-house chaleureux,
// 112,5 BPM, fa majeur) calée sur src/config/timeline.json.
// Usage : npm run music  →  public/audio/music/ma-caisse-theme.wav
//
// Piste provisoire : Pixabay Music refuse les téléchargements automatisés
// (Cloudflare, 403). Pour la remplacer, voir le README (section Musique).
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import {
  SR, stereo, mix, filter, Biquad, noise, envelope, marimba, bass, logDrum, kick, clap, shaker,
  pad, reverb, master, writeWav, midi,
} from './lib/dsp.mjs';

const timeline = JSON.parse(readFileSync(new URL('../src/config/timeline.json', import.meta.url), 'utf8'));
const { fps, beatFrames, durationInFrames, scenes, actions } = timeline;
const BEAT = beatFrames / fps; // 0,5333 s
const STEP = BEAT / 4; // double croche
const TOTAL = durationInFrames / fps; // 40 s
const beatOf = (frame) => frame / beatFrames;
const at = (beat) => beat * BEAT;

// Repères musicaux, en temps (beats), dérivés de la timeline.
const REVEAL = beatOf(scenes.reveal.from); // 8 : impact de la révélation
const FULL = beatOf(scenes.sale.from); // 16 : groove complet
const OFF = beatOf(scenes.offline.from + actions.offline.drop); // coupure réseau
const BACK = beatOf(scenes.offline.from + actions.offline.back); // retour du réseau
const CTA = beatOf(scenes.cta.from); // 64 : appel à l'action
const END_HIT = CTA + 8; // 72 : accord final
const END = beatOf(durationInFrames);

const drums = stereo(TOTAL + 1);
const music = stereo(TOTAL + 1);
const send = stereo(TOTAL + 1); // envoi réverbération

// Accords : Rém9 – Si♭maj9 – Famaj7 – Do(add9), une mesure chacun.
const CHORDS = [
  { root: 38, pad: [50, 53, 57, 60, 64], mel: [69, 72, 74, 76, 77, 81] },
  { root: 34, pad: [46, 50, 53, 57, 60], mel: [70, 72, 74, 77, 79, 81] },
  { root: 41, pad: [53, 57, 60, 64], mel: [69, 72, 76, 77, 79, 81] },
  { root: 36, pad: [48, 52, 55, 62], mel: [67, 72, 74, 76, 79, 84] },
];
const MOTIFS = [
  { steps: [0, 3, 6, 8, 10, 13], idx: [2, 1, 3, 4, 2, 5] },
  { steps: [0, 3, 6, 8, 11, 14], idx: [4, 3, 2, 1, 2, 0] },
];
const swing = (step) => (step % 2 === 1 ? STEP * 0.12 : 0);

const bars = Math.ceil(END / 4);
for (let bar = 0; bar < bars; bar++) {
  const b0 = bar * 4;
  const chord = CHORDS[bar % 4];
  const intro = b0 < REVEAL;
  if (b0 >= END_HIT) break;

  // Nappe : fermée pendant l'accroche, ouverte ensuite.
  mix(music, at(b0), pad(chord.pad.map(midi), BEAT * 4 + 0.6, intro ? 520 : 1500, 11 + bar), intro ? 0.22 : 0.16);
  mix(send, at(b0), pad(chord.pad.map(midi), BEAT * 4 + 0.6, 900, 31 + bar), 0.1);

  for (let s = 0; s < 16; s++) {
    const t = at(b0) + s * STEP + swing(s);
    const beat = b0 + s / 4;
    if (beat >= END_HIT) break;

    if (intro) {
      // Accroche : horloge qui tourne, pulsation grave, tension.
      if (s % 4 === 0) mix(drums, t, shaker(100 + bar * 16 + s, 0.03, 5200), 0.35, 0.3);
      if (s % 4 === 2) mix(drums, t, shaker(200 + bar * 16 + s, 0.02, 7600), 0.18, -0.3);
      if (s === 0) mix(music, t, bass(midi(chord.root), BEAT * 1.6), 0.5);
      continue;
    }

    const full = beat >= FULL;
    // Grosse caisse en quatre temps.
    if (s % 4 === 0) mix(drums, t, kick(), 0.95);
    // Clap sur 2 et 4 (dès la 2e mesure de la révélation).
    if ((s === 4 || s === 12) && (full || b0 >= REVEAL + 4)) {
      const c = clap(300 + bar * 2 + s);
      mix(drums, t, c, 0.42, 0.05);
      mix(send, t, c, 0.25);
    }
    // Shaker en doubles croches, accent sur les contretemps.
    if (full || s % 2 === 0) mix(drums, t, shaker(400 + bar * 16 + s), s % 4 === 2 ? 0.34 : 0.16, s % 2 ? 0.35 : -0.25);
    // Charleston ouvert sur les contretemps.
    if (full && s % 4 === 2) mix(drums, t, shaker(500 + bar * 16 + s, 0.16, 6000), 0.14, -0.4);
    // Log drum syncopé.
    if (full && (s === 3 || s === 7 || s === 14)) {
      const f = midi(chord.root + (s === 7 ? 19 : 12));
      mix(music, t, logDrum(f, 0.42), 0.34, 0.1);
    }
    // Basse.
    if (s === 0 || s === 6 || s === 10) {
      const n = s === 6 ? chord.root + 7 : chord.root;
      mix(music, t, bass(midi(n), s === 0 ? BEAT * 1.4 : BEAT * 0.8), 0.55);
    }
  }

  // Marimba : motif en arpège (pas pendant l'accroche).
  if (intro) continue;
  const motif = MOTIFS[bar % 2];
  motif.steps.forEach((s, k) => {
    const beat = b0 + s / 4;
    if (beat >= END_HIT) return;
    const n = chord.mel[motif.idx[k]];
    const t = at(b0) + s * STEP + swing(s);
    const note = marimba(midi(n), 1.1, 0.9);
    const lift = beat >= CTA ? 1.15 : 1;
    mix(music, t, note, 0.3 * lift, k % 2 ? 0.35 : -0.35);
    mix(send, t, note, 0.18);
    if (beat >= CTA) mix(music, t, marimba(midi(n + 12), 0.8, 0.6), 0.12, k % 2 ? -0.4 : 0.4);
  });
}

// Montée vers la révélation et vers le retour du réseau.
const riser = (fromBeat, toBeat, gain) => {
  const d = at(toBeat - fromBeat);
  const n = noise(d, 700 + Math.round(fromBeat));
  filter(n, 'bandpass', 500, 1.1, (t) => 400 + 5000 * Math.pow(t / d, 2));
  for (let i = 0; i < n.length; i++) n[i] *= Math.pow(i / n.length, 2);
  mix(music, at(fromBeat), n, gain);
};
riser(REVEAL - 2.5, REVEAL, 0.5);
riser(BACK - 2, BACK, 0.45);

// Roulement de clap avant l'appel à l'action.
for (let k = 0; k < 8; k++) mix(drums, at(CTA - 2 + k * 0.25), clap(900 + k), 0.12 + k * 0.035, (k % 2) * 0.4 - 0.2);

// Impacts.
const boom = (beat, gain) => {
  const d = 1.8;
  const out = new Float32Array(Math.ceil(d * SR));
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    ph += (2 * Math.PI * (50 + 45 * Math.exp(-t * 10))) / SR;
    out[i] = Math.sin(ph) * Math.exp(-t * 2.2) * Math.min(1, t / 0.003);
  }
  mix(music, at(beat), out, gain);
  const air = envelope(filter(noise(d, 800 + beat), 'highpass', 5000), 0.002, 2.6, 0.2);
  mix(send, at(beat), air, gain * 0.5);
  mix(drums, at(beat), air, gain * 0.18);
};
boom(REVEAL, 0.75);
boom(CTA, 0.6);

// Accord final : nappe + marimba, qui s'éteint jusqu'à la fin.
{
  const final = CHORDS[2];
  const len = at(END - END_HIT) + 0.4;
  mix(music, at(END_HIT), pad(final.pad.map(midi), len, 1800, 99), 0.2);
  [65, 69, 72, 77].forEach((n, k) => {
    const note = marimba(midi(n), 2.4, 0.8);
    mix(music, at(END_HIT) + k * 0.03, note, 0.32, k % 2 ? 0.3 : -0.3);
    mix(send, at(END_HIT) + k * 0.03, note, 0.3);
  });
  mix(music, at(END_HIT), bass(midi(41), 2.2), 0.6);
  mix(drums, at(END_HIT), kick(0.7), 0.9);
  boom(END_HIT, 0.4);
}

// Mixage : groove + musique + réverbération.
const wet = reverb(send, 0.86, 0.35);
const n = Math.ceil(TOTAL * SR);
const out = { L: new Float32Array(n), R: new Float32Array(n) };
for (let i = 0; i < n; i++) {
  out.L[i] = drums.L[i] * 0.9 + music.L[i] + wet.L[i] * 0.9;
  out.R[i] = drums.R[i] * 0.9 + music.R[i] + wet.R[i] * 0.9;
}

// Hors ligne : tout s'étouffe (passe-bas) puis s'ouvre au retour du réseau.
const tOff = at(OFF);
const tBack = at(BACK);
const cutoffAt = (t) => {
  if (t < tOff) return 18000;
  if (t < tOff + 0.35) return 18000 * Math.pow(380 / 18000, (t - tOff) / 0.35);
  if (t < tBack) return 380;
  if (t < tBack + 0.5) return 380 * Math.pow(18000 / 380, (t - tBack) / 0.5);
  return 18000;
};
const gainAt = (t) => (t >= tOff + 0.2 && t < tBack ? 0.78 : 1);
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

// Fondu final sur la dernière demi-seconde.
for (const ch of [out.L, out.R]) {
  for (let i = 0; i < ch.length; i++) {
    const left = (ch.length - i) / SR;
    if (left < 0.5) ch[i] *= left / 0.5;
  }
}

master(out, -1.5, 1.25);
const path = fileURLToPath(new URL('../public/audio/music/ma-caisse-theme.wav', import.meta.url));
writeWav(path, out);
console.log(`✓ ma-caisse-theme.wav (${TOTAL} s, ${(60 / BEAT).toFixed(1)} BPM)`);
