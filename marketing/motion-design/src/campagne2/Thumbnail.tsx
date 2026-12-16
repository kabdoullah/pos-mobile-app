/**
 * Campagne 2 : miniature (image fixe), verticale 1080 × 1920 ou horizontale 1280 × 720.
 * Promesse de l'accroche, logo, accueil de l'app (chiffres de la démo), mentions.
 */
import React from 'react';
import { AbsoluteFill, useVideoConfig } from 'remotion';
import { Icon } from '../components/primitives';
import { AnimatedLogo, StoreBadges } from '../components/Showcase';
import { afterHero, heroSale, morningSales } from './data';
import { Night, Title } from './kit';
import { Phone } from './phone';
import { HomeScreen } from './screens';
import { c2, fonts } from './theme';

const DONE = -120; // toutes les animations sont terminées

const Pill: React.FC<{ icon?: 'wifiOff'; children: React.ReactNode; size: number; strong?: boolean }> = ({ icon, children, size, strong }) => (
  <span
    style={{
      display: 'inline-flex',
      alignItems: 'center',
      gap: size * 0.4,
      fontFamily: fonts.display,
      fontWeight: 600,
      fontSize: size,
      padding: `${size * 0.22}px ${size * 0.6}px`,
      borderRadius: size,
      background: strong ? c2.gold : 'rgba(241,240,235,0.08)',
      color: strong ? c2.night : c2.chalk,
      border: strong ? 'none' : '1.5px solid rgba(241,240,235,0.18)',
      whiteSpace: 'nowrap',
    }}
  >
    {icon ? <Icon name={icon} size={size * 1.1} color={c2.gold} stroke={2.2} /> : null}
    {children}
  </span>
);

export const Thumbnail2: React.FC = () => {
  const { width, height } = useVideoConfig();
  const wide = width > height;
  const k = wide ? 720 / 1080 : 1;
  const phoneW = wide ? 330 : 560;
  return (
    <Night glow={{ x: wide ? 960 : 640, y: wide ? 420 : 1500, r: wide ? 520 : 900, color: 'rgba(227,169,121,0.18)' }}>
      <div style={{ position: 'absolute', left: wide ? 830 : 480, top: wide ? 70 : 1250, perspective: 1800 }}>
        <div style={{ transform: 'rotateY(-14deg) rotateX(5deg) rotateZ(4deg)' }}>
          <Phone width={phoneW} shadow="night">
            <HomeScreen summary={afterHero} sales={[...morningSales, heroSale]} glowProfit={1} />
          </Phone>
        </div>
      </div>
      <AbsoluteFill style={{ padding: wide ? '64px 0 0 80px' : '230px 90px 0', display: 'flex', flexDirection: 'column', gap: 40 * k, width: wide ? 760 : undefined }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 26 * k }}>
          <AnimatedLogo size={120 * k} start={DONE} />
          <span style={{ fontFamily: fonts.display, fontWeight: 760, fontSize: 92 * k, color: c2.cream, letterSpacing: '-0.035em' }}>Ma Caisse</span>
        </div>
        <Title text={'Savez-vous combien vous *gagnez ?*'} start={DONE} size={wide ? 80 : 132} weight={800} maxWidth={wide ? 700 : 900} />
        <div style={{ display: 'flex', flexDirection: wide ? 'row' : 'column', alignItems: 'flex-start', gap: 18 * k, marginTop: 8 * k }}>
          <Pill size={wide ? 24 : 40} strong>
            Commencez gratuitement
          </Pill>
          <Pill size={wide ? 24 : 40} icon="wifiOff">
            Fonctionne hors ligne
          </Pill>
        </div>
        {wide ? (
          <div style={{ marginTop: 10 }}>
            <StoreBadges height={58} start={DONE} gap={16} />
          </div>
        ) : null}
      </AbsoluteFill>
      {wide ? null : (
        <div style={{ position: 'absolute', left: 90, top: 1075 }}>
          <StoreBadges height={92} start={DONE} gap={24} />
        </div>
      )}
    </Night>
  );
};
