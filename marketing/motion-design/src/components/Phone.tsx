import React from 'react';
import { useCurrentFrame } from 'remotion';
import { app, fonts } from '../config/theme';
import { ease, easeInOut } from '../lib/motion';
import { Icon } from './primitives';

/** Taille logique de l'écran de l'app (dp), proche d'un Android courant. */
export const SCREEN_W = 412;
export const SCREEN_H = 892;

const bezelOf = (width: number): number => width * 0.032;

/** Hauteur totale du téléphone pour une largeur donnée. */
export const phoneHeight = (width: number): number => {
  const bezel = bezelOf(width);
  return SCREEN_H * ((width - bezel * 2) / SCREEN_W) + bezel * 2;
};

/**
 * Téléphone générique (aucun modèle réel) : bord fin, poinçon caméra.
 * Les enfants sont dessinés dans un repère de 412 × 892 dp.
 */
export const PhoneMockup: React.FC<{ width: number; children: React.ReactNode; shadow?: boolean }> = ({
  width,
  children,
  shadow = true,
}) => {
  const bezel = bezelOf(width);
  const s = (width - bezel * 2) / SCREEN_W;
  const height = SCREEN_H * s + bezel * 2;
  const radius = width * 0.13;
  return (
    <div
      style={{
        position: 'relative',
        width,
        height,
        borderRadius: radius,
        background: 'linear-gradient(145deg, #3A3B38 0%, #191A18 38%, #222320 100%)',
        boxShadow: shadow
          ? '0 50px 90px -20px rgba(24,14,8,0.45), 0 18px 36px -12px rgba(24,14,8,0.35), inset 0 0 0 1.5px rgba(255,255,255,0.12)'
          : 'inset 0 0 0 1.5px rgba(255,255,255,0.12)',
      }}
    >
      {/* Boutons latéraux */}
      <div style={{ position: 'absolute', right: -width * 0.008, top: height * 0.2, width: width * 0.012, height: height * 0.07, borderRadius: 4, background: '#2A2B28' }} />
      <div style={{ position: 'absolute', right: -width * 0.008, top: height * 0.3, width: width * 0.012, height: height * 0.11, borderRadius: 4, background: '#2A2B28' }} />
      <div
        style={{
          position: 'absolute',
          left: bezel,
          top: bezel,
          width: SCREEN_W * s,
          height: SCREEN_H * s,
          borderRadius: radius - bezel,
          overflow: 'hidden',
          backgroundColor: app.canvas,
        }}
      >
        <div
          style={{
            position: 'absolute',
            left: 0,
            top: 0,
            width: SCREEN_W,
            height: SCREEN_H,
            transform: `scale(${s})`,
            transformOrigin: '0 0',
            fontFamily: fonts.sans,
            color: app.textPrimary,
            overflow: 'hidden',
          }}
        >
          {children}
          {/* Poinçon caméra */}
          <div style={{ position: 'absolute', left: SCREEN_W / 2 - 6, top: 9, width: 12, height: 12, borderRadius: 6, background: '#0B0C0A', zIndex: 100 }} />
        </div>
      </div>
    </div>
  );
};

/** Position de caméra : échelle et point de l'écran (dp) amené sur l'ancre. */
export interface CamKey {
  at: number;
  scale: number;
  fx: number;
  fy: number;
  rotate?: number;
  /** Durée du mouvement vers cette position (images). */
  dur?: number;
}

const camAt = (frame: number, keys: CamKey[]): { scale: number; fx: number; fy: number; rotate: number } => {
  const first = keys[0];
  if (!first) return { scale: 1, fx: SCREEN_W / 2, fy: SCREEN_H / 2, rotate: 0 };
  let cur = { scale: first.scale, fx: first.fx, fy: first.fy, rotate: first.rotate ?? 0 };
  for (let i = 1; i < keys.length; i++) {
    const k = keys[i];
    if (!k || frame < k.at) break;
    const p = ease(frame, k.at, k.at + (k.dur ?? 16), 0, 1, easeInOut);
    cur = {
      scale: cur.scale + (k.scale - cur.scale) * p,
      fx: cur.fx + (k.fx - cur.fx) * p,
      fy: cur.fy + (k.fy - cur.fy) * p,
      rotate: cur.rotate + ((k.rotate ?? 0) - cur.rotate) * p,
    };
  }
  return cur;
};

/**
 * Téléphone filmé par une « caméra » : le point (fx, fy) de l'écran est placé
 * sur l'ancre (x, y) du canevas, avec l'échelle demandée. Permet des
 * rapprochements fluides sur la zone utile de l'écran.
 */
export const PhoneStage: React.FC<{
  width: number;
  x: number;
  y: number;
  keys: CamKey[];
  children: React.ReactNode;
  style?: React.CSSProperties;
}> = ({ width, x, y, keys, children, style }) => {
  const frame = useCurrentFrame();
  const cam = camAt(frame, keys);
  const bezel = bezelOf(width);
  const s = (width - bezel * 2) / SCREEN_W;
  return (
    <div style={{ position: 'absolute', left: x, top: y, width: 0, height: 0, ...style }}>
      <div style={{ position: 'absolute', transform: `rotate(${cam.rotate}deg) scale(${cam.scale})`, transformOrigin: '0 0' }}>
        <div style={{ position: 'absolute', left: -(bezel + cam.fx * s), top: -(bezel + cam.fy * s) }}>
          <PhoneMockup width={width}>{children}</PhoneMockup>
        </div>
      </div>
    </div>
  );
};

/** Barre d'état Android (heure, réseau, batterie). */
export const StatusBar: React.FC<{ online?: boolean; dark?: boolean; time?: string }> = ({
  online = true,
  dark = false,
  time = '09:41',
}) => {
  const c = dark ? app.onCamera : app.textPrimary;
  return (
    <div
      style={{
        position: 'absolute',
        left: 0,
        top: 0,
        width: SCREEN_W,
        height: 32,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'space-between',
        padding: '0 24px',
        fontSize: 13.5,
        fontWeight: 600,
        color: c,
        zIndex: 90,
      }}
    >
      <span>{time}</span>
      <span style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
        <svg width={16} height={12} viewBox="0 0 16 12">
          {[0, 1, 2, 3].map((i) => (
            <rect key={i} x={i * 4} y={9 - i * 3} width={3} height={3 + i * 3} rx={0.8} fill={c} opacity={online || i < 1 ? 1 : 0.28} />
          ))}
        </svg>
        {online ? <Icon name="wifi" size={15} color={c} stroke={2.4} /> : null}
        <svg width={24} height={12} viewBox="0 0 24 12">
          <rect x={0.75} y={0.75} width={20} height={10.5} rx={3} fill="none" stroke={c} strokeWidth={1.3} opacity={0.5} />
          <rect x={2.5} y={2.5} width={13} height={7} rx={1.6} fill={c} />
          <rect x={22} y={4} width={1.6} height={4} rx={0.8} fill={c} opacity={0.5} />
        </svg>
      </span>
    </div>
  );
};
