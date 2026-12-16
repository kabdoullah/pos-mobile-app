// Génère les effets sonores originaux de la vidéo dans public/audio/sfx/.
import { fileURLToPath } from 'node:url';
// Usage : npm run sfx
import {
  SR, stereo, mix, filter, noise, envelope, marimba, master, writeWav, rng, monoToStereo, midi,
} from './lib/dsp.mjs';

const OUT = fileURLToPath(new URL('../public/audio/sfx/', import.meta.url));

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
  console.log(`✓ ${name}.wav (${(mono.length / SR).toFixed(2)} s)`);
};

// Tap : clic sec et feutré, comme un doigt sur la vitre.
{
  const click = envelope(filter(noise(0.03, 21), 'bandpass', 2400, 1.2), 0.0008, 160, 0.004);
  const body = tone(0.03, (t) => [900 - t * 6000, Math.exp(-t * 180)]);
  save('tap', click.map((v, i) => v * 0.8 + body[i] * 0.5), -9);
}

// Bip de scan : 2,7 kHz, net, avec une harmonique impaire.
{
  const b = tone(0.14, (t) => [2700, Math.min(1, t / 0.004) * Math.min(1, (0.14 - t) / 0.01)]);
  const h = tone(0.14, (t) => [8100, 0.12 * Math.min(1, t / 0.004) * Math.min(1, (0.14 - t) / 0.01)]);
  save('scan', b.map((v, i) => v + h[i]), -6);
}

// Validation : deux lames de marimba montantes et un scintillement.
{
  const buf = stereo(1.4);
  mix(buf, 0, marimba(midi(81), 1.2), 0.7, -0.1);
  mix(buf, 0.085, marimba(midi(88), 1.2), 0.8, 0.1);
  mix(buf, 0.17, marimba(midi(93), 1.0, 0.6), 0.35, 0.25);
  master(buf, -4, 1);
  writeWav(`${OUT}success.wav`, buf);
  console.log('✓ success.wav');
}

// Whoosh de transition : bruit filtré en balayage.
{
  const d = 0.5;
  const n = noise(d, 31);
  filter(n, 'bandpass', 400, 1.4, (t) => 300 + 3600 * Math.pow(t / d, 1.6));
  for (let i = 0; i < n.length; i++) {
    const t = i / SR;
    n[i] *= Math.sin(Math.PI * Math.min(1, t / d)) ** 2;
  }
  save('whoosh', n, -8);
}

// Crayon sur papier : coups irréguliers de bruit filtré.
{
  const d = 2.6;
  const r = rng(41);
  const n = filter(noise(d, 42), 'bandpass', 3800, 0.7);
  filter(n, 'highpass', 1500);
  const env = new Float32Array(n.length);
  let t = 0.05;
  while (t < d - 0.2) {
    const len = 0.07 + r() * 0.14;
    const amp = 0.5 + r() * 0.5;
    const s = Math.round(t * SR);
    const e = Math.round((t + len) * SR);
    for (let i = s; i < e && i < env.length; i++) {
      const x = (i - s) / (e - s);
      env[i] = Math.max(env[i], amp * Math.sin(Math.PI * x) * (0.75 + 0.25 * Math.sin(i / 37)));
    }
    t += len + 0.03 + r() * 0.09;
  }
  save('pencil', n.map((v, i) => v * env[i]), -10);
}

// Impression thermique : moteur pas à pas (lignes à ~18 Hz) puis découpe.
{
  const d = 1.9;
  const out = new Float32Array(Math.ceil(d * SR));
  const hiss = filter(noise(d, 51), 'highpass', 3000);
  let ph = 0;
  for (let i = 0; i < out.length; i++) {
    const t = i / SR;
    if (t >= 1.6) break;
    ph += (2 * Math.PI * 310) / SR;
    const step = 0.55 + 0.45 * Math.sign(Math.sin(2 * Math.PI * 18 * t));
    const buzz = (Math.sign(Math.sin(ph)) * 0.18 + Math.sin(ph * 2) * 0.1) * step;
    const fade = Math.min(1, t / 0.03) * Math.min(1, (1.6 - t) / 0.04);
    out[i] = (buzz + hiss[i] * 0.25 * step) * fade;
  }
  filter(out, 'lowpass', 5200);
  const tear = envelope(filter(noise(0.12, 52), 'bandpass', 2200, 0.8), 0.005, 30, 0.02);
  for (let i = 0; i < tear.length; i++) out[Math.round(1.68 * SR) + i] += tear[i] * 1.4;
  save('printer', out, -8);
}

// Tiroir-caisse : choc sourd et petite cloche métallique.
{
  const d = 0.9;
  const thud = tone(d, (t) => [95 - t * 40, Math.exp(-t * 18)]);
  const bell = new Float32Array(Math.ceil(d * SR));
  for (let i = 0; i < bell.length; i++) {
    const t = i / SR - 0.04;
    if (t < 0) continue;
    bell[i] = (Math.sin(2 * Math.PI * 2093 * t) * 0.6 + Math.sin(2 * Math.PI * 5274 * t) * 0.25) * Math.exp(-t * 5);
  }
  save('drawer', thud.map((v, i) => v * 0.9 + bell[i] * 0.45), -6);
}

// Notification de message : deux gouttes montantes.
{
  const a = tone(0.09, (t) => [1175 + t * 900, Math.min(1, t / 0.003) * Math.exp(-t * 35)]);
  const b = tone(0.16, (t) => [1760 + t * 600, Math.min(1, t / 0.003) * Math.exp(-t * 22)]);
  const out = new Float32Array(Math.ceil(0.3 * SR));
  out.set(a, 0);
  for (let i = 0; i < b.length; i++) out[Math.round(0.09 * SR) + i] += b[i];
  save('notif', out, -7);
}

// Coupure réseau : descente étouffée.
{
  const d = 0.7;
  const s = tone(d, (t) => [880 * Math.pow(0.18, t / d), Math.min(1, t / 0.01) * Math.exp(-t * 3)]);
  filter(s, 'lowpass', 1800);
  save('offline', s, -8);
}

// Retour du réseau : montée lumineuse et scintillement.
{
  const s = tone(0.9, (t) => [330 * Math.pow(4.5, Math.min(1, t / 0.45)), Math.min(1, t / 0.02) * Math.exp(-t * 2.5)]);
  const buf = monoToStereo(s.map((v) => v * 0.5));
  mix(buf, 0.42, marimba(midi(86), 0.8), 0.5, -0.2);
  mix(buf, 0.5, marimba(midi(93), 0.8), 0.45, 0.2);
  master(buf, -6, 1);
  writeWav(`${OUT}online.wav`, buf);
  console.log('✓ online.wav');
}

// Tic de compteur : petit clic boisé.
save('tick', tone(0.04, (t) => [1500, Math.exp(-t * 140)]), -12);

// Apparition du logo : « pop » chaleureux.
{
  const s = tone(0.22, (t) => [420 + 600 * (1 - Math.exp(-t * 40)), Math.min(1, t / 0.003) * Math.exp(-t * 16)]);
  const buf = monoToStereo(s);
  mix(buf, 0.03, marimba(midi(77), 0.6), 0.35);
  master(buf, -6, 1);
  writeWav(`${OUT}pop.wav`, buf);
  console.log('✓ pop.wav');
}

// Impact : coup grave et souffle, pour les révélations.
{
  const d = 1.6;
  const boom = tone(d, (t) => [52 + 40 * Math.exp(-t * 12), Math.exp(-t * 2.4) * Math.min(1, t / 0.004)]);
  const air = envelope(filter(noise(d, 61), 'highpass', 4500), 0.002, 3.2, 0.1);
  save('impact', boom.map((v, i) => v + air[i] * 0.22), -4);
}
