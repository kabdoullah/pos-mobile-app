/** Campagne 3 : miniature. L'onde au plus fort : dehors tout est figé, autour du téléphone le commerce tourne. */
import React from 'react';
import { AbsoluteFill, useVideoConfig } from 'remotion';
import { Lockup, StoreBadges } from '../components/Showcase';
import { Phone, phoneH } from '../campagne2/phone';
import { SellScreen } from '../campagne2/screens';
import { OFF, StatusOverride } from './screens';
import { c3 } from './theme';
import { Say } from './Type';
import { FREEZE, World } from './World';

const DONE = -120; // animations terminées

export const Thumbnail3: React.FC = () => {
  const { width, height } = useVideoConfig();
  const wide = width > height;
  const L = wide
    ? { cx: 920, cy: 400, r: 330, world: 760, ground: 660, phone: 262, title: { left: 60, top: 150, width: 560 }, size: 82, logo: 62, badge: 52, foot: { left: 60, top: 520 }, brand: { left: 60, top: 52 } }
    : { cx: 540, cy: 1275, r: 500, world: 1120, ground: 1660, phone: 392, title: { left: 90, top: 372, width: 880 }, size: 122, logo: 104, badge: 92, foot: { left: 266, top: 1797 }, brand: { left: 90, top: 236 } };
  const world = { bars: [0, 0, 0, 0], yaw: 8, pitch: -3, width: L.world, cx: L.cx, ground: L.ground };
  return (
    <AbsoluteFill>
      <World t={FREEZE} cold={1} {...world} />
      <AbsoluteFill style={{ clipPath: `circle(${L.r}px at ${L.cx}px ${L.cy}px)` }}><World t={FREEZE + 4} cold={0} {...world} /></AbsoluteFill>
      <div style={{ position: 'absolute', left: L.cx - L.r, top: L.cy - L.r, width: L.r * 2, height: L.r * 2, borderRadius: '50%', boxShadow: '0 0 0 8px #FFF6E0, 0 0 60px 26px rgba(255,214,140,0.8), inset 0 0 90px 24px rgba(255,226,160,0.7)' }} />
      <div style={{ position: 'absolute', left: L.cx - L.phone / 2, top: L.cy - phoneH(L.phone) / 2 }}>
        <Phone width={L.phone}><SellScreen qty={{ eau: 2, riz: 1 }} net="offline" /><StatusOverride net={OFF} /></Phone>
      </div>
      <div style={{ position: 'absolute', ...L.brand }}><Lockup start={DONE} size={L.logo} /></div>
      <div style={{ position: 'absolute', ...L.title }}>
        <Say text={'Pas d’Internet\u00a0?'} start={DONE} size={L.size * 0.8} color={c3.coldInk} accent={c3.accentOnCold} />
        <Say text={'*Continuez à\u00a0vendre.*'} start={DONE} size={L.size} color={c3.coldInk} accent={c3.accentOnCold} style={{ marginTop: L.size * 0.08 }} />
      </div>
      <div style={{ position: 'absolute', ...L.foot }}><StoreBadges height={L.badge} start={DONE} gap={18} /></div>
    </AbsoluteFill>
  );
};
