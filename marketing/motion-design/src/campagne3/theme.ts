/**
 * Campagne 3 « Le commerce continue » : couleurs et rythme.
 *
 * Règle visuelle : ce qui bouge est chaud (ocre, terracotta, crème, tirés de
 * l'or et du cacao de l'icône) ; ce qui est figé passe à l'indigo de l'app.
 * Le téléphone garde toujours ses vraies couleurs.
 */
export { ui, fonts } from '../campagne2/theme';

export const c3 = {
  sky: '#F3BE72',
  skyDeep: '#E79F55',
  sun: '#F9D99B',
  ground: '#D9824A',
  groundDark: '#B96F43',
  cream: '#FFF4E2',
  paper: '#FBE6C6',
  terracotta: '#C2562F',
  cacao: '#7A3E1D',
  cacaoDeep: '#3B1D0E',
  teal: '#398477',
  tealDeep: '#25594F',
  gold: '#E9A93C',
  green: '#4E8A4C',
  ink: '#331A0D',
  /** Monde figé. */
  coldSky: '#53629A',
  coldInk: '#F4F6FD',
  accentOnCold: '#FFD38E',
  accentOnWarm: '#A33E1B',
} as const;

const rgb = (hex: string): [number, number, number] => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)) as [number, number, number];
const hex = (v: number[]): string => `#${v.map((x) => Math.round(Math.min(255, Math.max(0, x))).toString(16).padStart(2, '0')).join('')}`;
const lerp = (a: number, b: number, p: number): number => a + (b - a) * p;

/** Rampe indigo du monde figé, de l'ombre à la lumière. */
const COLD: [number, [number, number, number]][] = [
  [0, rgb('#1E2748')],
  [0.45, rgb('#4C5B93')],
  [0.75, rgb('#8D9BC9')],
  [1, rgb('#E9EDF9')],
];

/** Couleur du monde : `k` = 0 chaude, 1 figée (même luminance, teinte indigo). */
export const worldColor = (color: string, k: number): string => {
  if (k <= 0) return color;
  const [r, g, b] = rgb(color);
  const l = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
  let i = 0;
  while (i < COLD.length - 2 && l > COLD[i + 1]![0]) i++;
  const [l0, a] = COLD[i]!;
  const [l1, c] = COLD[i + 1]!;
  const p = (l - l0) / (l1 - l0);
  const cold = a.map((v, j) => lerp(v, c[j]!, p));
  return hex([r, g, b].map((v, j) => lerp(v, cold[j]!, k)));
};

/** 90 BPM en 12/8 à 30 i/s : un temps = 20 images. Toutes les scènes tombent sur un temps. */
export const BEAT = 20;
export const T = {
  activity: { from: 0, len: 120 },
  cut: { from: 120, len: 120 },
  reveal: { from: 240, len: 160 },
  sell: { from: 400, len: 240 },
  sync: { from: 640, len: 120 },
  pocket: { from: 760, len: 140 },
  cta: { from: 900, len: 150 },
} as const;
