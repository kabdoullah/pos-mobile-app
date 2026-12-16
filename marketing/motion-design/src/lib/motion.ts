import type React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import { springs } from '../config/theme';

/** Courbe « premium » : départ franc, arrivée très douce. */
export const easeOut = Easing.bezier(0.16, 1, 0.3, 1);
export const easeInOut = Easing.bezier(0.65, 0, 0.35, 1);
export const easeIn = Easing.bezier(0.55, 0, 1, 0.45);

/** Interpolation bornée de `frame` entre [start, end] vers [from, to]. */
export const ease = (
  frame: number,
  start: number,
  end: number,
  from = 0,
  to = 1,
  easing: (t: number) => number = easeOut,
): number =>
  interpolate(frame, [start, end], [from, to], {
    easing,
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });

type SpringConfig = { damping: number; stiffness: number; mass: number };

/** Ressort qui démarre à `start` (0 → 1). */
export const springAt = (frame: number, fps: number, start: number, config: SpringConfig = springs.soft): number =>
  spring({ frame: frame - start, fps, config });

/** Format de la composition. */
export interface Format {
  vertical: boolean;
  width: number;
  height: number;
}

export const useFormat = (): Format => {
  const { width, height } = useVideoConfig();
  return { vertical: height > width, width, height };
};

/** Apparition « pop » d'un élément : échelle, décalage, opacité. */
export const popStyle = (p: number, distance = 40): React.CSSProperties => ({
  opacity: Math.min(1, Math.max(0, p * 1.4)),
  transform: `translateY(${(1 - p) * distance}px) scale(${0.92 + 0.08 * p})`,
});
