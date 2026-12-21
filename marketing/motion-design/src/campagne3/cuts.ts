/**
 * Les trois montages (35, 30 et 15 s). `map` relie les images du montage à celles
 * de la scène d'origine : les scènes ne sont écrites qu'une fois.
 * `cuts.json` est aussi lu par `scripts/campagne3-music.mjs`.
 */
import { createContext, useContext } from 'react';
import raw from './cuts.json';
import type { T } from './theme';

export type CutId = '35' | '30' | '15';
export type SceneKey = keyof typeof T;
export interface Part { scene: SceneKey; from: number; len: number; map: [number, number][] }

const build = (id: CutId): Part[] => {
  let from = 0;
  return (raw[id] as Omit<Part, 'from'>[]).map((p) => {
    const part = { ...p, from };
    from += p.len;
    return part;
  });
};
export const CUTS: Record<CutId, Part[]> = { '35': build('35'), '30': build('30'), '15': build('15') };
export const cutLength = (id: CutId): number => CUTS[id].reduce((s, p) => s + p.len, 0);

/** Image de la scène pour l'image `frame` du montage (vitesse réelle au-delà des bornes). */
export const toScene = (map: [number, number][], frame: number): number => {
  const last = map[map.length - 1]!;
  if (frame >= last[0]) return last[1] + frame - last[0];
  for (let i = 1; i < map.length; i++) {
    const [f1, s1] = map[i]!;
    const [f0, s0] = map[i - 1]!;
    if (frame <= f1) return s0 + ((frame - f0) * (s1 - s0)) / (f1 - f0);
  }
  return frame;
};

/** Image du montage où tombe l'image `at` de la scène ; `null` si elle est coupée. */
export const toCut = (map: [number, number][], at: number): number | null => {
  for (let i = 1; i < map.length; i++) {
    const [f1, s1] = map[i]!;
    const [f0, s0] = map[i - 1]!;
    if (at >= s0 && at <= s1) return Math.round(f0 + ((at - s0) * (f1 - f0)) / (s1 - s0));
  }
  return null;
};

export const CutContext = createContext<CutId>('35');
export const useCut = (): CutId => useContext(CutContext);
