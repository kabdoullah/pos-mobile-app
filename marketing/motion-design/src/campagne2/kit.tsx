/**
 * Briques de mise en scène de la campagne 2 : titres, compteurs financiers,
 * fonds, notes griffonnées, signal réseau.
 */
import React from 'react';
import { AbsoluteFill, interpolate, useCurrentFrame, useVideoConfig } from 'remotion';
import { c2, fonts, ui } from './theme';
import { ease, easeIn, easeOut, springAt } from '../lib/motion';

const soft = { damping: 24, stiffness: 120, mass: 1 };

/* ------------------------------------------------------------------ */
/* Titre de campagne : mots révélés sous un masque, accent `*mot*`      */
/* ------------------------------------------------------------------ */

type Seg = { text: string; accent: boolean };
/** Découpe en mots ; un mot peut mêler texte normal et accent (« *Caisse*. »). */
const tokenize = (text: string): Seg[][] => {
  const words: Seg[][] = [[]];
  let accent = false;
  for (const part of text.split(/(\*)/)) {
    if (part === '*') {
      accent = !accent;
      continue;
    }
    part.split(' ').forEach((chunk, i) => {
      if (i > 0) words.push([]);
      if (chunk) words[words.length - 1]!.push({ text: chunk, accent });
    });
  }
  return words.filter((w) => w.length > 0);
};

export const Title: React.FC<{
  text: string;
  start: number;
  size: number;
  color?: string;
  accent?: string;
  weight?: number;
  align?: 'left' | 'center' | 'right';
  stagger?: number;
  exit?: number;
  maxWidth?: number;
  lineHeight?: number;
  style?: React.CSSProperties;
}> = ({ text, start, size, color = c2.chalk, accent = c2.gold, weight = 760, align = 'left', stagger = 2, exit, maxWidth, lineHeight = 1.04, style }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const tokens = tokenize(text);
  return (
    <div
      style={{
        fontFamily: fonts.display,
        fontWeight: weight,
        fontSize: size,
        lineHeight,
        letterSpacing: '-0.035em',
        color,
        maxWidth,
        display: 'flex',
        flexWrap: 'wrap',
        justifyContent: align === 'center' ? 'center' : align === 'right' ? 'flex-end' : 'flex-start',
        columnGap: size * 0.24,
        fontFeatureSettings: '"ss01" 1, "cv11" 1',
        ...style,
      }}
    >
      {tokens.map((t, i) => {
        const p = springAt(frame, fps, start + i * stagger, soft);
        const out = exit === undefined ? 0 : ease(frame, exit + i * 1, exit + i * 1 + 12, 0, 1, easeIn);
        return (
          <span key={i} style={{ display: 'inline-block', overflow: 'hidden', padding: `0 0.04em ${size * 0.16}px`, margin: `0 -0.04em ${-size * 0.16}px` }}>
            <span
              style={{
                display: 'inline-block',
                transform: `translateY(${(1 - p) * 108 - out * 108}%)`,
                opacity: interpolate(p, [0, 0.35], [0, 1], { extrapolateRight: 'clamp' }) * (1 - out),
              }}
            >
              {t.map((seg, k) => (
                <span key={k} style={{ color: seg.accent ? accent : color }}>
                  {seg.text}
                </span>
              ))}
            </span>
          </span>
        );
      })}
    </div>
  );
};

/** Petite ligne de texte en fondu montant. */
export const Line: React.FC<{ start: number; children: React.ReactNode; style?: React.CSSProperties; exit?: number }> = ({ start, children, style, exit }) => {
  const frame = useCurrentFrame();
  const p = ease(frame, start, start + 14, 0, 1);
  const out = exit === undefined ? 0 : ease(frame, exit, exit + 10, 0, 1, easeIn);
  return <div style={{ opacity: p * (1 - out), transform: `translateY(${(1 - p) * 24 - out * 16}px)`, ...style }}>{children}</div>;
};

/* ------------------------------------------------------------------ */
/* Compteur financier : colonnes de chiffres qui roulent (odomètre)     */
/* ------------------------------------------------------------------ */

const NBSP = ' ';

/**
 * Montant qui roule chiffre par chiffre de `from` à `to` entre `start` et
 * `end`, comme un afficheur de marché : chaque colonne ne tourne que lorsque
 * la colonne de droite passe de 9 à 0. Flou de bougé proportionnel à la vitesse.
 */
export const Odometer: React.FC<{
  from: number;
  to: number;
  start: number;
  end: number;
  size: number;
  color?: string;
  suffix?: string;
  weight?: number;
  font?: string;
  easing?: (t: number) => number;
  /** Valeur libre en fonction de l'image (remplace from/to/start/end). */
  value?: (frame: number) => number;
  style?: React.CSSProperties;
}> = ({ from, to, start, end, size, color = c2.chalk, suffix = '', weight = 760, font = fonts.display, easing = easeOut, value, style }) => {
  const frame = useCurrentFrame();
  const valueAt = (f: number): number => (value ? value(f) : ease(f, start, end, from, to, easing));
  const v = valueAt(frame);
  const vPrev = valueAt(frame - 1);
  const maxV = Math.max(Math.abs(from), Math.abs(to), 1);
  const places = Math.floor(Math.log10(maxV)) + 1;
  const h = size * 1.0;
  const cells: React.ReactNode[] = [];
  for (let p = places - 1; p >= 0; p--) {
    const unit = 10 ** p;
    const columnPos = (x: number): number => {
      if (p === 0) return x;
      const below = x % unit;
      const carry = Math.min(1, Math.max(0, below - (unit - 1)));
      return Math.floor(x / unit) + carry;
    };
    const pos = columnPos(v);
    const speed = Math.abs(pos - columnPos(vPrev));
    const shown = v >= unit - 0.5 || p === 0 || Math.max(from, to) < unit;
    const lead = p > 0 && v < unit - 0.5 ? ease(v, unit - 1, unit - 0.5, 0, 1) : 1;
    const offset = ((pos % 10) + 10) % 10;
    cells.push(
      <span
        key={`d${p}`}
        style={{
          display: 'inline-block',
          position: 'relative',
          width: '0.62em',
          height: h,
          overflow: 'hidden',
          opacity: shown ? 1 : lead,
          filter: speed > 0.15 ? `blur(${Math.min(size * 0.05, speed * size * 0.025)}px)` : undefined,
        }}
      >
        <span style={{ position: 'absolute', left: 0, right: 0, top: 0, transform: `translateY(${-offset * h}px)` }}>
          {[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0].map((d, i) => (
            <span key={i} style={{ display: 'block', height: h, lineHeight: `${h}px`, textAlign: 'center' }}>
              {d}
            </span>
          ))}
        </span>
      </span>,
    );
    if (p > 0 && p % 3 === 0 && v >= unit - 0.5) {
      cells.push(
        <span key={`s${p}`} style={{ display: 'inline-block', width: '0.26em' }}>
          {NBSP}
        </span>,
      );
    }
  }
  return (
    <span
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        fontFamily: font,
        fontWeight: weight,
        fontSize: size,
        color,
        letterSpacing: '-0.02em',
        fontFeatureSettings: '"tnum" 1',
        lineHeight: 1,
        whiteSpace: 'nowrap',
        ...style,
      }}
    >
      {cells}
      {suffix ? <span style={{ marginLeft: '0.22em' }}>{suffix}</span> : null}
    </span>
  );
};

/* ------------------------------------------------------------------ */
/* Fonds                                                               */
/* ------------------------------------------------------------------ */

const GRAIN = `url("data:image/svg+xml;utf8,${encodeURIComponent(
  '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="240"><filter id="n"><feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed="11" stitchTiles="stitch"/><feColorMatrix values="0 0 0 0 0.5 0 0 0 0 0.5 0 0 0 0 0.5 0 0 0 0.9 0"/></filter><rect width="100%" height="100%" filter="url(#n)"/></svg>',
)}")`;

export const Grain: React.FC<{ opacity?: number }> = ({ opacity = 0.07 }) => (
  <AbsoluteFill style={{ backgroundImage: GRAIN, opacity, mixBlendMode: 'overlay', pointerEvents: 'none' }} />
);

/** Nuit : dégradé radial chaud au centre, vignette, grain. */
export const Night: React.FC<{ glow?: { x: number; y: number; r: number; color?: string }; children?: React.ReactNode }> = ({ glow, children }) => {
  const frame = useCurrentFrame();
  const g = glow ?? { x: 540, y: 860, r: 900 };
  const breathe = 1 + Math.sin(frame / 40) * 0.03;
  return (
    <AbsoluteFill style={{ background: c2.night, overflow: 'hidden' }}>
      <div
        style={{
          position: 'absolute',
          left: g.x - g.r * breathe,
          top: g.y - g.r * breathe,
          width: g.r * 2 * breathe,
          height: g.r * 2 * breathe,
          borderRadius: '50%',
          background: `radial-gradient(circle, ${g.color ?? 'rgba(227,169,121,0.10)'} 0%, rgba(227,169,121,0.03) 45%, rgba(0,0,0,0) 70%)`,
        }}
      />
      {children}
      <AbsoluteFill style={{ background: 'radial-gradient(ellipse at 50% 45%, rgba(0,0,0,0) 55%, rgba(0,0,0,0.55) 100%)', pointerEvents: 'none' }} />
      <Grain opacity={0.09} />
    </AbsoluteFill>
  );
};

/** Clair : fond de l'app, halos de profondeur très doux. */
export const Light: React.FC<{ children?: React.ReactNode; tint?: string }> = ({ children, tint }) => {
  const frame = useCurrentFrame();
  const dx = Math.sin(frame / 80) * 20;
  return (
    <AbsoluteFill style={{ background: tint ?? c2.light, overflow: 'hidden' }}>
      <div style={{ position: 'absolute', left: -380 + dx, top: -260, width: 1100, height: 1100, borderRadius: '50%', background: 'radial-gradient(circle, rgba(255,255,255,0.75) 0%, rgba(255,255,255,0) 65%)' }} />
      <div style={{ position: 'absolute', right: -420 - dx, bottom: -300, width: 1200, height: 1200, borderRadius: '50%', background: 'radial-gradient(circle, rgba(185,111,67,0.10) 0%, rgba(185,111,67,0) 65%)' }} />
      {children}
      <Grain opacity={0.05} />
    </AbsoluteFill>
  );
};

/* ------------------------------------------------------------------ */
/* Note griffonnée : un bout de papier avec un montant au stylo         */
/* ------------------------------------------------------------------ */

export const Scrap: React.FC<{ amount: string; note?: string; width?: number; fade?: number; style?: React.CSSProperties }> = ({ amount, note, width = 250, fade = 0, style }) => (
  <div
    style={{
      width,
      padding: `${width * 0.08}px ${width * 0.1}px ${width * 0.07}px`,
      background: c2.scrap,
      borderRadius: 4,
      boxShadow: '0 18px 30px -12px rgba(0,0,0,0.6)',
      fontFamily: fonts.hand,
      color: c2.scrapInk,
      backgroundImage: 'repeating-linear-gradient(180deg, rgba(0,0,0,0) 0 27px, rgba(80,110,160,0.16) 27px 28px)',
      ...style,
    }}
  >
    {note ? <div style={{ fontSize: width * 0.13, opacity: 0.75 * (1 - fade), lineHeight: 1.1 }}>{note}</div> : null}
    <div style={{ fontSize: width * 0.26, fontWeight: 700, lineHeight: 1.05, opacity: 1 - fade * 0.85, whiteSpace: 'nowrap' }}>{amount}</div>
  </div>
);

/* ------------------------------------------------------------------ */
/* Signal réseau : quatre barres qui tombent puis reviennent            */
/* ------------------------------------------------------------------ */

/** `levels` : visibilité (0–1) de chaque barre, de la plus petite à la plus grande. */
export const SignalGlyph: React.FC<{ size: number; levels: number[]; color: string; ghost?: string }> = ({ size, levels, color, ghost = 'rgba(37,41,35,0.12)' }) => (
  <svg width={size} height={size} viewBox="0 0 100 100" style={{ display: 'block', overflow: 'visible' }}>
    {[0, 1, 2, 3].map((i) => {
      const h = 26 + i * 22;
      const lv = levels[i] ?? 1;
      return (
        <g key={i}>
          <rect x={6 + i * 24} y={96 - h} width={16} height={h} rx={4} fill={ghost} />
          <rect x={6 + i * 24} y={96 - h + (1 - lv) * 40} width={16} height={h} rx={4} fill={color} opacity={lv} />
        </g>
      );
    })}
  </svg>
);

/** Point + mot, comme `StatusIndicator` dans l'app. */
export const Dot: React.FC<{ color: string; label: React.ReactNode; size?: number; weight?: number; textColor?: string }> = ({ color, label, size = 14, weight = 500, textColor }) => (
  <span style={{ display: 'inline-flex', alignItems: 'center', gap: size * 0.5, color: textColor ?? color, fontSize: size, fontWeight: weight, whiteSpace: 'nowrap' }}>
    <span style={{ width: size * 0.55, height: size * 0.55, borderRadius: '50%', background: color, flexShrink: 0 }} />
    {label}
  </span>
);

export { ui };
