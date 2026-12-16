// Campagne 2 « Le compte » : effets sonores originaux (synthèse, aucun échantillon tiers).
// Usage : node scripts/campagne2-sfx.mjs → public/audio/campagne2/sfx/*.wav
// Les notes sont dans la gamme de la bémol majeur, comme la musique.
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { SR, stereo, mix, filter, noise, envelope, marimba, master, writeWav, monoToStereo, midi, rng } from './lib/dsp.mjs';

const OUT = fileURLToPath(new URL('../public/audio/campagne2/sfx/', import.meta.url));
mkdirSync(OUT, { recursive: true });

const tone = (seconds, fn) => {
  const out = new Float32Array(Math.ceil(seconds * SR));
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    const [f, a] = fn(t);
    ph += (2 * Math.PI * f) / SR;
    out[i] = Math.sin(ph) * a;
  }
  return out;
};
const save = (name, mono, peakDb = -3) => {
  const buf = monoToStereo(mono);
  master(buf, peakDb, 1);
  writeWav(`${OUT}${name}.wav`, buf);
  console.log(`✓ ${name}.wav`);
};
const saveStereo = (name, buf, peakDb = -3) => {
  master(buf, peakDb, 1);
  writeWav(`${OUT}${name}.wav`, buf);
  console.log(`✓ ${name}.wav`);
};

// Compteur : série de petits clics mécaniques feutrés (0,3 s), comme des chiffres qui défilent.
{
  const d = 0.32;
  const out = new Float32Array(Math.ceil(d * SR));
  for (let k = 0; k < 9; k++) {
    const t0 = k * 0.034;
    const c = envelope(filter(noise(0.012, 40 + k), 'bandpass', 3200 + k * 120, 2), 0.0004, 300, 0.002);
    const g = 0.5 + 0.5 * (k / 8);
    for (let i = 0; i < c.length; i++) out[Math.floor(t0 * SR) + i] += c[i] * g;
  }
  save('count', out, -12);
}

// Arrêt : coup sourd et bref, pas de flash sonore.
{
  const body = tone(0.5, (t) => [70 + 60 * Math.exp(-t * 25), Math.exp(-t * 9) * Math.min(1, t / 0.002)]);
  const air = envelope(filter(noise(0.5, 7), 'lowpass', 900), 0.001, 12, 0.05);
  save('stop', body.map((v, i) => v + air[i] * 0.25), -6);
}

// Papier : un bout de papier posé (froissement bref).
{
  const d = 0.22;
  const n = filter(noise(d, 11), 'bandpass', 2600, 0.8);
  const r = rng(5);
  let flutter = 1;
  for (let i = 0; i < n.length; i++) {
    if (i % 220 === 0) flutter = 0.3 + r() * 0.7;
    const t = i / SR;
    n[i] *= flutter * Math.min(1, t / 0.01) * Math.exp(-t * 14);
  }
  save('paper', n, -10);
}

// Aimant : souffle qui accélère vers le téléphone, avec un léger ton.
{
  const d = 0.75;
  const n = noise(d, 31);
  filter(n, 'bandpass', 300, 1.6, (t) => 260 + 3400 * Math.pow(t / d, 2.2));
  const hum = tone(d, (t) => [220 + 440 * Math.pow(t / d, 2), 0.18]);
  for (let i = 0; i < n.length; i++) {
    const t = i / SR;
    const env = Math.pow(t / d, 1.6) * Math.min(1, (d - t) / 0.03);
    n[i] = (n[i] + hum[i]) * env;
  }
  save('magnet', n, -6);
}

// Arrivée d'une note dans l'historique : clic aimanté et lame de marimba (6 hauteurs montantes).
[72, 75, 77, 79, 82, 84].forEach((m, k) => {
  const buf = stereo(0.9);
  const click = envelope(filter(noise(0.015, 60 + k), 'highpass', 2500), 0.0003, 260, 0.002);
  mix(buf, 0, click, 0.5);
  mix(buf, 0.004, marimba(midi(m), 0.8, 0.7), 0.7, k % 2 ? 0.2 : -0.2);
  saveStereo(`land${k + 1}`, buf, -7);
});

// Tap : doigt sur la vitre.
{
  const click = envelope(filter(noise(0.03, 21), 'bandpass', 2400, 1.2), 0.0008, 160, 0.004);
  const body = tone(0.03, (t) => [900 - t * 6000, Math.exp(-t * 180)]);
  save('tap', click.map((v, i) => v * 0.8 + body[i] * 0.5), -10);
}

// Vente enregistrée : deux lames montantes (la bémol → mi bémol) et une étincelle.
{
  const buf = stereo(1.4);
  mix(buf, 0, marimba(midi(80), 1.2), 0.7, -0.1);
  mix(buf, 0.085, marimba(midi(87), 1.2), 0.8, 0.1);
  mix(buf, 0.17, marimba(midi(92), 1.0, 0.6), 0.35, 0.25);
  saveStereo('sale', buf, -5);
}

// « +2 500 F » : petite pièce claire.
{
  const buf = stereo(0.8);
  const a = tone(0.8, (t) => [2093, Math.exp(-t * 7) * Math.min(1, t / 0.001)]);
  const b = tone(0.8, (t) => [3136, 0.6 * Math.exp(-t * 9) * Math.min(1, t / 0.001)]);
  mix(buf, 0, a, 0.5, -0.2);
  mix(buf, 0.05, b, 0.5, 0.2);
  saveStereo('coin', buf, -9);
}

// Stock bas : note feutrée descendante (avertissement sans alarme).
{
  const buf = stereo(0.9);
  mix(buf, 0, marimba(midi(75), 0.8, 0.4), 0.6);
  mix(buf, 0.12, marimba(midi(72), 0.8, 0.4), 0.5);
  saveStereo('low', buf, -9);
}

// Compteur du chiffre d'affaires : clics qui ralentissent jusqu'à l'arrêt.
{
  const d = 0.65;
  const out = new Float32Array(Math.ceil(d * SR));
  let t0 = 0;
  let k = 0;
  while (t0 < d - 0.02) {
    const c = envelope(filter(noise(0.01, 90 + k), 'bandpass', 3000 + k * 40, 2), 0.0003, 320, 0.002);
    for (let i = 0; i < c.length; i++) out[Math.floor(t0 * SR) + i] += c[i] * 0.7;
    t0 += 0.022 + 0.05 * Math.pow(t0 / d, 2);
    k++;
  }
  save('tally', out, -12);
}

// Imprimante thermique : moteur pas à pas (1 s).
{
  const d = 1.05;
  const out = new Float32Array(Math.ceil(d * SR));
  const n = noise(d, 77);
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    const step = 0.5 + 0.5 * Math.sign(Math.sin(2 * Math.PI * 95 * t));
    out[i] = n[i] * step * 0.5 + Math.sin(2 * Math.PI * 190 * t) * 0.15 * step;
  }
  filter(out, 'bandpass', 1500, 0.7);
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    out[i] *= Math.min(1, t / 0.03) * Math.min(1, (d - t) / 0.06);
  }
  save('printer', out, -12);
}

// Coupure réseau : deux notes qui descendent, feutrées.
{
  const buf = stereo(0.9);
  mix(buf, 0, marimba(midi(79), 0.7, 0.3), 0.6);
  mix(buf, 0.14, marimba(midi(72), 0.75, 0.3), 0.6);
  saveStereo('netdown', buf, -9);
}

// Retour du réseau : trois notes qui montent.
{
  const buf = stereo(1.1);
  [72, 77, 84].forEach((m, k) => mix(buf, k * 0.09, marimba(midi(m), 0.9, 0.6), 0.6, (k - 1) * 0.25));
  saveStereo('netup', buf, -7);
}

// Synchronisé : étincelle brève.
{
  const buf = stereo(0.9);
  [87, 91, 96].forEach((m, k) => mix(buf, k * 0.04, tone(0.7, (t) => [midi(m), Math.exp(-t * 8) * Math.min(1, t / 0.002)]), 0.35, (k - 1) * 0.3));
  saveStereo('sync', buf, -10);
}

// Trait de crayon (caisse dessinée).
{
  const d = 0.7;
  const n = filter(noise(d, 123), 'bandpass', 3800, 1.2);
  const r = rng(9);
  let g = 1;
  for (let i = 0; i < n.length; i++) {
    if (i % 400 === 0) g = 0.6 + r() * 0.4;
    const t = i / SR;
    n[i] *= g * Math.min(1, t / 0.05) * Math.min(1, (d - t) / 0.1);
  }
  save('pencil', n, -16);
}

// Logo : scintillement doux.
{
  const buf = stereo(2);
  [84, 87, 91, 96, 99].forEach((m, k) => {
    const s = tone(1.6, (t) => [midi(m), Math.exp(-t * 3) * Math.min(1, t / 0.004)]);
    mix(buf, k * 0.05, s, 0.25, (k % 2 ? 1 : -1) * 0.4);
  });
  saveStereo('logo', buf, -10);
}
