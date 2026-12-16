import React from 'react';
import { AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig } from 'remotion';
import { app, brand, fonts, springs } from '../config/theme';
import { ease, easeIn, springAt } from '../lib/motion';

/* ------------------------------------------------------------------ */
/* Icônes (trait de 1,8 sur une grille de 24, proches de celles de l'app) */
/* ------------------------------------------------------------------ */

const ICONS = {
  search: ['M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14z', 'M16.2 16.2L21 21'],
  scan: [
    'M3 8V4h4', 'M17 4h4v4', 'M21 16v4h-4', 'M7 20H3v-4',
    'M7 7h3v3H7z', 'M14 7h3v3h-3z', 'M7 14h3v3H7z', 'M14 14h1.5M17 14v1.5M14 17h3',
  ],
  printer: ['M7 9V3h10v6', 'M7 18H5a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-2', 'M7 14h10v7H7z'],
  home: ['M3.5 10.5L12 3.5l8.5 7V20.5h-5.5v-6h-6v6H3.5z'],
  register: ['M4 13h16v7.5H4z', 'M6.5 13V8.5h11V13', 'M9 3.5h6v5H9z', 'M8 16.5h2M12 16.5h4'],
  stock: ['M3 4h18v5H3z', 'M5 9v11.5h14V9', 'M10 13h4'],
  receipt: ['M6 2.5h12v19l-3-2-3 2-3-2-3 2z', 'M9 7.5h6M9 11h6M9 14.5h4'],
  settings: [
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z',
    'M12 2.5v2.5M12 19v2.5M2.5 12H5M19 12h2.5M5.3 5.3l1.8 1.8M16.9 16.9l1.8 1.8M5.3 18.7l1.8-1.8M16.9 7.1l1.8-1.8',
  ],
  plus: ['M12 5v14', 'M5 12h14'],
  trash: ['M4.5 6.5h15', 'M9.5 6.5V3.5h5v3', 'M6.5 6.5l1 14h9l1-14'],
  back: ['M20 12H5', 'M11.5 18.5L5 12l6.5-6.5'],
  chevronUp: ['M6 15l6-6 6 6'],
  wifi: ['M2.5 8.8a14 14 0 0 1 19 0', 'M5.5 12.3a9.5 9.5 0 0 1 13 0', 'M8.6 15.7a5 5 0 0 1 6.8 0', 'M12 19.5h.01'],
  wifiOff: ['M2.5 8.8a14 14 0 0 1 19 0', 'M5.5 12.3a9.5 9.5 0 0 1 13 0', 'M8.6 15.7a5 5 0 0 1 6.8 0', 'M12 19.5h.01', 'M3 3l18 18'],
  check: ['M5 12.5l4.5 4.5L19 7.5'],
  sync: ['M20 11a8 8 0 0 0-14.3-4.3L4 8.5', 'M4 3.5v5h5', 'M4 13a8 8 0 0 0 14.3 4.3L20 15.5', 'M20 20.5v-5h-5'],
  bluetooth: ['M7 7.5l10 9-5 4.5V3l5 4.5-10 9'],
  message: ['M20.5 11.5a8.5 8.5 0 0 1-12.4 7.6L3.5 20.5l1.4-4.4A8.5 8.5 0 1 1 20.5 11.5z'],
  tag: ['M3 12.2V3.5h8.7l9 9-8.7 8.7z', 'M7.5 7.5h.01'],
  cube: ['M12 3l8 4.5v9L12 21l-8-4.5v-9z', 'M4 7.5l8 4.5 8-4.5', 'M12 12v9'],
  more: ['M12 5h.01M12 12h.01M12 19h.01'],
  arrowDown: ['M12 4v15', 'M5.5 12.5L12 19l6.5-6.5'],
  arrowUp: ['M12 20V5', 'M5.5 11.5L12 5l6.5 6.5'],
} as const;

export type IconName = keyof typeof ICONS;

export const Icon: React.FC<{ name: IconName; size?: number; color?: string; stroke?: number; style?: React.CSSProperties }> = ({
  name,
  size = 24,
  color = 'currentColor',
  stroke = 1.8,
  style,
}) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none" style={{ display: 'block', flexShrink: 0, ...style }}>
    {ICONS[name].map((d) => (
      <path key={d} d={d} stroke={color} strokeWidth={name === 'more' ? 3.2 : stroke} strokeLinecap="round" strokeLinejoin="round" />
    ))}
  </svg>
);

/* ------------------------------------------------------------------ */
/* Titres animés : révélation mot à mot sous un masque                 */
/* ------------------------------------------------------------------ */

interface Token {
  word: string;
  accent: boolean;
}

/** Découpe « Vendez en quelques *secondes* » en mots, accent compris. */
const tokenize = (text: string): Token[] => {
  const out: Token[] = [];
  let accent = false;
  for (const part of text.split(/(\*)/)) {
    if (part === '*') {
      accent = !accent;
      continue;
    }
    for (const w of part.split(' ')) if (w) out.push({ word: w, accent });
  }
  return out;
};

export interface HeadlineProps {
  text: string;
  /** Image de départ (relative à la séquence). Négative = déjà affiché à l'image 0. */
  start: number;
  size: number;
  color?: string;
  accentColor?: string;
  weight?: 400 | 500 | 600;
  align?: 'left' | 'center';
  /** Décalage entre deux mots (images). */
  stagger?: number;
  /** Image de sortie : les mots remontent et disparaissent. */
  exit?: number;
  lineHeight?: number;
  maxWidth?: number;
  style?: React.CSSProperties;
  tracking?: number;
}

export const Headline: React.FC<HeadlineProps> = ({
  text,
  start,
  size,
  color = brand.ink,
  accentColor = app.actionText,
  weight = 600,
  align = 'left',
  stagger = 2.5,
  exit,
  lineHeight = 1.08,
  maxWidth,
  style,
  tracking = -0.025,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const tokens = tokenize(text);
  return (
    <div
      style={{
        fontFamily: fonts.sans,
        fontWeight: weight,
        fontSize: size,
        lineHeight,
        letterSpacing: `${tracking}em`,
        color,
        maxWidth,
        display: 'flex',
        flexWrap: 'wrap',
        justifyContent: align === 'center' ? 'center' : 'flex-start',
        columnGap: size * 0.26,
        ...style,
      }}
    >
      {tokens.map((t, i) => {
        const p = springAt(frame, fps, start + i * stagger, springs.soft);
        const out = exit === undefined ? 0 : ease(frame, exit + i * 1.2, exit + i * 1.2 + 10, 0, 1, easeIn);
        const y = (1 - p) * 105 - out * 105;
        return (
          <span
            key={`${t.word}-${i}`}
            style={{ display: 'inline-block', overflow: 'hidden', paddingBottom: size * 0.14, marginBottom: -size * 0.14 }}
          >
            <span
              style={{
                display: 'inline-block',
                transform: `translateY(${y}%)`,
                color: t.accent ? accentColor : color,
                opacity: interpolate(p, [0, 0.4], [0, 1], { extrapolateRight: 'clamp' }) * (1 - out),
              }}
            >
              {t.word}
            </span>
          </span>
        );
      })}
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Fond : aplat, disques de profondeur (parallaxe), grain discret       */
/* ------------------------------------------------------------------ */

const GRAIN = `url("data:image/svg+xml;utf8,${encodeURIComponent(
  '<svg xmlns="http://www.w3.org/2000/svg" width="220" height="220"><filter id="n"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="7" stitchTiles="stitch"/><feColorMatrix values="0 0 0 0 0.5 0 0 0 0 0.5 0 0 0 0 0.5 0 0 0 0.9 0"/></filter><rect width="100%" height="100%" filter="url(#n)"/></svg>',
)}")`;

export interface Disc {
  x: number;
  y: number;
  r: number;
  color: string;
  /** Amplitude de dérive (px). */
  drift?: number;
}

export const Backdrop: React.FC<{ color: string; discs?: Disc[]; grain?: number; children?: React.ReactNode }> = ({
  color,
  discs = [],
  grain = 0.08,
  children,
}) => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill style={{ backgroundColor: color, overflow: 'hidden' }}>
      {discs.map((d, i) => {
        const dx = Math.sin(frame / 70 + i) * (d.drift ?? 18);
        const dy = Math.cos(frame / 90 + i * 2) * (d.drift ?? 18);
        return (
          <div
            key={i}
            style={{
              position: 'absolute',
              left: d.x - d.r + dx,
              top: d.y - d.r + dy,
              width: d.r * 2,
              height: d.r * 2,
              borderRadius: '50%',
              backgroundColor: d.color,
            }}
          />
        );
      })}
      {children}
      {grain > 0 ? (
        <AbsoluteFill style={{ backgroundImage: GRAIN, opacity: grain, mixBlendMode: 'overlay', pointerEvents: 'none' }} />
      ) : null}
    </AbsoluteFill>
  );
};

/* ------------------------------------------------------------------ */
/* Doigt qui touche l'écran (coordonnées de l'écran de l'app, en dp)    */
/* ------------------------------------------------------------------ */

export const Tap: React.FC<{ x: number; y: number; at: number }> = ({ x, y, at }) => {
  const frame = useCurrentFrame();
  if (frame < at - 8 || frame > at + 20) return null;
  const approach = ease(frame, at - 8, at, 0, 1);
  const press = frame < at ? 1 : ease(frame, at, at + 4, 0.82, 1);
  const leave = ease(frame, at + 8, at + 18, 1, 0);
  const ring = ease(frame, at, at + 16, 0, 1);
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: 0, height: 0, pointerEvents: 'none', zIndex: 50 }}>
      <div
        style={{
          position: 'absolute',
          left: -40 * ring,
          top: -40 * ring,
          width: 80 * ring,
          height: 80 * ring,
          borderRadius: '50%',
          border: '2px solid rgba(255,255,255,0.95)',
          boxShadow: '0 0 0 1px rgba(37,41,35,0.15)',
          opacity: frame >= at ? 1 - ring : 0,
        }}
      />
      <div
        style={{
          position: 'absolute',
          left: -19,
          top: -19,
          width: 38,
          height: 38,
          borderRadius: '50%',
          background: 'rgba(37,41,35,0.24)',
          border: '2.5px solid rgba(255,255,255,0.96)',
          boxShadow: '0 4px 12px rgba(0,0,0,0.2)',
          transform: `scale(${(0.6 + 0.4 * approach) * press})`,
          opacity: approach * leave,
        }}
      />
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Compteurs                                                           */
/* ------------------------------------------------------------------ */

/** Nombre qui défile de `from` à `to` entre deux images. */
export const useCount = (from: number, to: number, start: number, end: number, step = 1): number => {
  const frame = useCurrentFrame();
  const v = ease(frame, start, end, from, to);
  return Math.round(v / step) * step;
};

/** Valeur qui roule (ancienne vers le haut, nouvelle par le bas). */
export const Roll: React.FC<{ from: React.ReactNode; to: React.ReactNode; at: number; style?: React.CSSProperties }> = ({
  from,
  to,
  at,
  style,
}) => {
  const frame = useCurrentFrame();
  const p = ease(frame, at, at + 10, 0, 1);
  return (
    <span style={{ display: 'inline-grid', overflow: 'hidden', verticalAlign: 'bottom', ...style }}>
      <span style={{ gridArea: '1/1', transform: `translateY(${-p * 100}%)`, opacity: 1 - p }}>{from}</span>
      <span style={{ gridArea: '1/1', transform: `translateY(${(1 - p) * 100}%)`, opacity: p }}>{to}</span>
    </span>
  );
};

/** Point de statut + mot, comme `StatusIndicator` dans l'app. */
export const StatusDot: React.FC<{ color: string; label: React.ReactNode; size?: number; weight?: number }> = ({
  color,
  label,
  size = 15,
  weight = 500,
}) => (
  <span style={{ display: 'inline-flex', alignItems: 'center', gap: size * 0.55, color, fontSize: size, fontWeight: weight }}>
    <span style={{ width: size * 0.62, height: size * 0.62, borderRadius: '50%', backgroundColor: color, flexShrink: 0 }} />
    {label}
  </span>
);
