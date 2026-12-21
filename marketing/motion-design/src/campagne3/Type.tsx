/**
 * Typographie de la campagne 3 : les mots obéissent au monde. Ils tombent en
 * place avec un rebond (`drop`), et peuvent rester suspendus (`hang` : part de
 * l'arrivée où le gel les saisit).
 */
import React from 'react';
import { useCurrentFrame, useVideoConfig } from 'remotion';
import { ease, easeIn, springAt } from '../lib/motion';
import { fonts } from './theme';

const bounce = { damping: 11, stiffness: 170, mass: 0.8 };

export const Say: React.FC<{
  text: string;
  start: number;
  size: number;
  color: string;
  accent: string;
  exit?: number;
  align?: 'left' | 'center';
  stagger?: number;
  /** Mots restés penchés, comme arrêtés en plein vol. */
  hang?: boolean;
  weight?: number;
  style?: React.CSSProperties;
}> = ({ text, start, size, color, accent, exit, align = 'left', stagger = 3, hang = false, weight = 860, style }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  let on = false;
  return (
    <div style={{ fontFamily: fonts.display, fontWeight: weight, fontSize: size, lineHeight: 1.0, letterSpacing: '-0.045em', color, display: 'flex', flexWrap: 'wrap', columnGap: size * 0.22, rowGap: size * 0.04, justifyContent: align === 'center' ? 'center' : 'flex-start', ...style }}>
      {text.split(' ').map((raw, i) => {
        if (raw.startsWith('*')) on = true;
        const accented = on;
        if (raw.replace(/[.,!?…\s]+$/u, '').endsWith('*')) on = false;
        const p = springAt(frame, fps, start + i * stagger, bounce);
        const out = exit === undefined ? 0 : ease(frame, exit + i, exit + i + 9, 0, 1, easeIn);
        const tilt = hang ? [-5, 4, -3, 6, -4][i % 5]! : 0;
        const lift = hang ? [-0.05, 0.06, -0.03, 0.05][i % 4]! * size : 0;
        return (
          <span
            key={i}
            style={{
              display: 'inline-block',
              color: accented ? accent : color,
              opacity: Math.min(1, Math.max(0, p * 2)) * (1 - out),
              transform: `translateY(${(1 - p) * -size * 1.1 + out * size * 0.7 + lift}px) rotate(${(1 - p) * (i % 2 ? 9 : -9) + tilt}deg)`,
            }}
          >
            {raw.replace(/\*/g, '')}
          </span>
        );
      })}
    </div>
  );
};
