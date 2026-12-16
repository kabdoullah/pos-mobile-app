/**
 * Téléphone générique de la campagne 2 (aucun modèle réel) et « caméra ».
 * L'écran est dessiné en points, dans le repère des captures de référence
 * de la 1.8.1 (402 × 874).
 */
import React from 'react';
import { useCurrentFrame } from 'remotion';
import { fonts, ui } from './theme';
import { ease, easeInOut } from '../lib/motion';

export const SW = 402;
export const SH = 874;

const bezelOf = (w: number): number => w * 0.03;
/** Échelle écran (points → pixels) pour une largeur de téléphone. */
export const screenScale = (w: number): number => (w - bezelOf(w) * 2) / SW;
export const phoneH = (w: number): number => SH * screenScale(w) + bezelOf(w) * 2;

export const Phone: React.FC<{ width: number; children: React.ReactNode; shadow?: 'light' | 'night' | 'none' }> = ({
  width,
  children,
  shadow = 'light',
}) => {
  const bezel = bezelOf(width);
  const s = screenScale(width);
  const height = phoneH(width);
  const radius = width * 0.125;
  const shadows = {
    light: '0 60px 110px -30px rgba(40,28,18,0.38), 0 22px 40px -18px rgba(40,28,18,0.30)',
    night: '0 60px 140px -20px rgba(0,0,0,0.75), 0 0 0 1px rgba(255,255,255,0.05)',
    none: 'none',
  } as const;
  return (
    <div
      style={{
        position: 'relative',
        width,
        height,
        borderRadius: radius,
        background: 'linear-gradient(150deg, #474844 0%, #1C1D1B 30%, #141513 70%, #2B2C29 100%)',
        boxShadow: `${shadows[shadow]}, inset 0 0 0 1.5px rgba(255,255,255,0.14)`,
      }}
    >
      <div style={{ position: 'absolute', right: -width * 0.007, top: height * 0.19, width: width * 0.011, height: height * 0.075, borderRadius: 4, background: '#2E2F2C' }} />
      <div style={{ position: 'absolute', right: -width * 0.007, top: height * 0.29, width: width * 0.011, height: height * 0.12, borderRadius: 4, background: '#2E2F2C' }} />
      <div
        style={{
          position: 'absolute',
          left: bezel,
          top: bezel,
          width: SW * s,
          height: SH * s,
          borderRadius: radius - bezel,
          overflow: 'hidden',
          background: ui.canvas,
        }}
      >
        <div
          style={{
            position: 'absolute',
            left: 0,
            top: 0,
            width: SW,
            height: SH,
            transform: `scale(${s})`,
            transformOrigin: '0 0',
            fontFamily: fonts.app,
            color: ui.text,
            overflow: 'hidden',
          }}
        >
          {children}
          {/* Poinçon caméra générique */}
          <div style={{ position: 'absolute', left: SW / 2 - 6, top: 12, width: 12, height: 12, borderRadius: 6, background: '#0B0C0A', zIndex: 200 }} />
        </div>
      </div>
    </div>
  );
};

/** Position de caméra : échelle et point de l'écran (points) amené sur l'ancre. */
export interface Cam {
  at: number;
  scale: number;
  fx: number;
  fy: number;
  rotate?: number;
  dur?: number;
}

export const camAt = (frame: number, keys: Cam[]): { scale: number; fx: number; fy: number; rotate: number } => {
  const first = keys[0];
  if (!first) return { scale: 1, fx: SW / 2, fy: SH / 2, rotate: 0 };
  let cur = { scale: first.scale, fx: first.fx, fy: first.fy, rotate: first.rotate ?? 0 };
  for (let i = 1; i < keys.length; i++) {
    const k = keys[i];
    if (!k || frame < k.at) break;
    const p = ease(frame, k.at, k.at + (k.dur ?? 18), 0, 1, easeInOut);
    cur = {
      scale: cur.scale + (k.scale - cur.scale) * p,
      fx: cur.fx + (k.fx - cur.fx) * p,
      fy: cur.fy + (k.fy - cur.fy) * p,
      rotate: cur.rotate + ((k.rotate ?? 0) - cur.rotate) * p,
    };
  }
  return cur;
};

/** Téléphone filmé : le point (fx, fy) de l'écran est posé sur l'ancre (x, y). */
export const PhoneStage: React.FC<{
  width: number;
  x: number;
  y: number;
  keys: Cam[];
  children: React.ReactNode;
  shadow?: 'light' | 'night' | 'none';
  style?: React.CSSProperties;
}> = ({ width, x, y, keys, children, shadow, style }) => {
  const frame = useCurrentFrame();
  const cam = camAt(frame, keys);
  const bezel = bezelOf(width);
  const s = screenScale(width);
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: 0, height: 0, ...style }}>
      <div style={{ position: 'absolute', transform: `rotate(${cam.rotate}deg) scale(${cam.scale})`, transformOrigin: '0 0' }}>
        <div style={{ position: 'absolute', left: -(bezel + cam.fx * s), top: -(bezel + cam.fy * s) }}>
          <Phone width={width} shadow={shadow}>
            {children}
          </Phone>
        </div>
      </div>
    </div>
  );
};

/** Coordonnées canevas d'un point de l'écran, pour une caméra donnée. */
export const screenToCanvas = (
  pt: { x: number; y: number },
  stage: { width: number; x: number; y: number },
  cam: { scale: number; fx: number; fy: number },
): { x: number; y: number; scale: number } => {
  const s = screenScale(stage.width) * cam.scale;
  return { x: stage.x + (pt.x - cam.fx) * s, y: stage.y + (pt.y - cam.fy) * s, scale: s };
};
