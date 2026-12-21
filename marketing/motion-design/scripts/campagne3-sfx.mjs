// Campagne 3 « Le commerce continue » : effets sonores originaux (synthèse, aucun échantillon tiers).
// Usage : node scripts/campagne3-sfx.mjs → public/audio/campagne3/sfx/*.wav   (gamme de ré majeur)
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { SR, stereo, mix, filter, noise, envelope, marimba, reverb, master, writeWav, monoToStereo, midi } from './lib/dsp.mjs';

const OUT = fileURLToPath(new URL('../public/audio/campagne3/sfx/', import.meta.url));
mkdirSync(OUT, { recursive: true });
const tone = (seconds, fn) => {
  const out = new Float32Array(Math.ceil(seconds * SR));
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const [f, a] = fn(i / SR);
    ph += (2 * Math.PI * f) / SR;
    out[i] = Math.sin(ph) * a * Math.min(1, (out.length - i) / 300);
  }
  return out;
};
const save = (name, buf, peakDb) => {
  const b = buf.L ? buf : monoToStereo(buf);
  master(b, peakDb, 1);
  writeWav(`${OUT}${name}.wav`, b);
};
const wet = (buf, k) => { const w = reverb(buf, 0.84, 0.35); for (const c of ['L', 'R']) for (let i = 0; i < buf[c].length; i++) buf[c][i] += w[c][i] * k; return buf; };

// Quatre notes : les barres du réseau. Elles tombent (choc sourd) ou remontent (lame claire).
[74, 71, 69, 62].forEach((m, k) => {
  const b = stereo(1.6);
  mix(b, 0, tone(0.5, (t) => [58 + 70 * Math.exp(-t * 28), Math.exp(-t * 9) * Math.min(1, t / 0.002)]), 0.9);
  mix(b, 0, envelope(filter(noise(0.2, 30 + k), 'lowpass', 1100), 0.001, 26, 0.03), 0.5);
  mix(b, 0, marimba(midi(m - 12), 1.3, 0.5), 0.6, 0.3 - k * 0.2);
  save(`drop${k + 1}`, wet(b, 0.7), -4);
});
[62, 69, 71, 74].forEach((m, k) => {
  const b = stereo(1.2);
  mix(b, 0, marimba(midi(m), 1, 0.8), 0.7, -0.3 + k * 0.2);
  mix(b, 0, envelope(filter(noise(0.08, 50 + k), 'bandpass', 900, 1), 0.001, 60, 0.02), 0.3);
  save(`rise${k + 1}`, wet(b, 0.4), -7);
});
// L'onde : souffle qui s'ouvre et chapelet de lames.
{
  const d = 1.7;
  const b = stereo(d + 0.6);
  const n = filter(noise(d, 8), 'bandpass', 400, 0.9, (t) => 300 + 4200 * Math.min(1, t / 0.9) ** 2);
  for (let i = 0; i < n.length; i++) { const t = i / SR; n[i] *= Math.min(1, t / 0.5) * Math.exp(-Math.max(0, t - 0.7) * 4); }
  mix(b, 0, n, 0.9);
  mix(b, 0, tone(1.2, (t) => [73.4, Math.exp(-t * 3) * Math.min(1, t / 0.01)]), 0.8);
  [62, 66, 69, 74, 78, 81, 86].forEach((m, k) => mix(b, 0.05 + k * 0.075, marimba(midi(m), 1, 0.7), 0.4, -0.5 + k * 0.17));
  save('wave', wet(b, 0.7), -4);
}
// Doigt sur la vitre : premier instrument du retour.
{
  const c = envelope(filter(noise(0.05, 21), 'bandpass', 2200, 1.2), 0.0008, 130, 0.004);
  const w = tone(0.05, (t) => [760 - t * 4000, Math.exp(-t * 110)]);
  save('tap', c.map((v, i) => v * 0.7 + w[i] * 0.7), -9);
}
{ const b = stereo(1.5); [74, 81, 86].forEach((m, k) => mix(b, k * 0.08, marimba(midi(m), 1.2), [0.7, 0.8, 0.45][k], (k - 1) * 0.2)); save('sale', wet(b, 0.4), -5); }
save('coin', tone(0.6, (t) => [t < 0.05 ? 1760 : 2349, Math.exp(-t * 9) * Math.min(1, t / 0.001)]), -12);
save('pop', tone(0.14, (t) => [340 + 520 * Math.min(1, t / 0.05), Math.exp(-t * 34) * Math.min(1, t / 0.002)]), -10);
save('tick', envelope(filter(noise(0.04, 61), 'bandpass', 1900, 2.5), 0.0005, 130, 0.005), -12);
// Imprimante thermique : moteur pas à pas.
{
  const d = 1.05;
  const n = noise(d, 78);
  const out = new Float32Array(Math.ceil(d * SR));
  for (let i = 0; i < out.length; i++) { const t = i / SR; const st = Math.sin(2 * Math.PI * 88 * t) > 0 ? 1 : 0; out[i] = n[i] * st * 0.5 + Math.sin(2 * Math.PI * 176 * t) * 0.15 * st; }
  filter(out, 'bandpass', 1400, 0.7);
  for (let i = 0; i < out.length; i++) { const t = i / SR; out[i] *= Math.min(1, t / 0.03) * Math.min(1, (d - t) / 0.06); }
  save('printer', out, -13);
}
// Vente reçue par le serveur : trois hauteurs montantes.
[78, 81, 86].forEach((m, k) => { const b = stereo(1); mix(b, 0, marimba(midi(m), 0.9, 0.6), 0.7, -0.2 + k * 0.2); mix(b, 0.06, tone(0.5, (t) => [midi(m + 12), Math.exp(-t * 9) * Math.min(1, t / 0.002)]), 0.2); save(`sent${k + 1}`, wet(b, 0.4), -8); });
// Feuille de papier qui glisse ; décor qui se déplie.
{ const d = 0.5; const n = filter(noise(d, 91), 'bandpass', 900, 0.7, (t) => 700 + 2600 * (t / d)); for (let i = 0; i < n.length; i++) { const p = i / n.length; n[i] *= Math.sin(Math.PI * p) ** 1.5; } save('sheet', n, -12); }
{ const b = stereo(0.7); [0, 0.07, 0.13].forEach((t, k) => mix(b, t, envelope(filter(noise(0.09, 95 + k), 'bandpass', 1300 + k * 500, 1), 0.002, 45, 0.02), 0.7, (k - 1) * 0.3)); save('unfold', b, -11); }
// Cinquième note, chaude, sur le logo.
{ const b = stereo(2.4); [62, 66, 69].forEach((m, k) => mix(b, k * 0.012, marimba(midi(m), 2.2, 0.7), [0.8, 0.45, 0.5][k], (k - 1) * 0.3)); mix(b, 0.1, marimba(midi(86), 1.6, 0.5), 0.2, 0.3); save('logo', wet(b, 0.8), -5); }
console.log(`✓ effets sonores → ${OUT}`);
