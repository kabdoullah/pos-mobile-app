/**
 * Compositions Remotion : film vertical 9:16, film horizontal 16:9 et
 * miniatures publicitaires (images fixes).
 */
import React from 'react';
import { AbsoluteFill, Composition, Still, staticFile } from 'remotion';
import { loadFont } from '@remotion/fonts';
import { copy, heroSale } from './config/content';
import { DURATION, FPS } from './config/timeline';
import { brand, fonts } from './config/theme';
import { Main, type MainProps } from './Main';
import { PhoneStage } from './components/Phone';
import { Backdrop, Headline, Icon } from './components/primitives';
import { Lockup, StoreBadges } from './components/Showcase';
import { SellScreen } from './screens/AppScreens';

// Polices embarquées (Inter = police de l'app, Caveat = écriture du cahier).
void Promise.all([
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-Regular.ttf'), weight: '400' }),
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-Medium.ttf'), weight: '500' }),
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-SemiBold.ttf'), weight: '600' }),
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-SemiBold.ttf'), weight: '700' }),
  loadFont({ family: fonts.hand, url: staticFile('fonts/Caveat.ttf'), weight: '400 700' }),
]);

const defaults: MainProps = { showSafeZone: false, musicVolume: 0.62, sfxVolume: 1 };

const cart = Object.fromEntries(heroSale.lines.map((l) => [l.id, l.qty]));

/** Miniature verticale : promesse, logo, téléphone, badges. */
const Thumbnail: React.FC = () => (
  <Backdrop color={brand.cacaoDeep} discs={[{ x: 820, y: 1500, r: 640, color: brand.cacaoGlow, drift: 0 }]}>
    <PhoneStage width={620} x={640} y={1620} keys={[{ at: 0, scale: 1, fx: 206, fy: 300, rotate: -7 }]}>
      <SellScreen qty={cart} />
    </PhoneStage>
    <AbsoluteFill style={{ padding: '230px 90px 0', display: 'flex', flexDirection: 'column', gap: 40 }}>
      <Lockup start={-80} size={130} />
      <Headline text="Votre commerce *sous contrôle*" start={-80} size={124} color={brand.cream} accentColor={brand.gold} />
      <div style={{ display: 'flex', gap: 18, alignItems: 'center', fontFamily: fonts.sans, fontSize: 40, fontWeight: 500, color: brand.cream }}>
        <span style={{ background: brand.gold, color: brand.cacaoDeep, fontWeight: 600, borderRadius: 40, padding: '6px 24px' }}>{copy.cta.free}</span>
        <Icon name="wifiOff" size={44} color={brand.gold} stroke={2.2} />
        Fonctionne sans Internet
      </div>
      <StoreBadges height={86} start={-80} />
    </AbsoluteFill>
  </Backdrop>
);

/** Miniature horizontale (YouTube, LinkedIn). */
const ThumbnailWide: React.FC = () => (
  <Backdrop color={brand.cacaoDeep} discs={[{ x: 1010, y: 420, r: 380, color: brand.cacaoGlow, drift: 0 }]}>
    <PhoneStage width={330} x={1010} y={380} keys={[{ at: 0, scale: 1, fx: 206, fy: 380, rotate: -7 }]}>
      <SellScreen qty={cart} />
    </PhoneStage>
    <AbsoluteFill style={{ padding: '70px 0 0 80px', display: 'flex', flexDirection: 'column', gap: 26, width: 760 }}>
      <Lockup start={-80} size={84} />
      <Headline text="Votre commerce *sous contrôle*" start={-80} size={78} color={brand.cream} accentColor={brand.gold} maxWidth={720} />
      <div style={{ display: 'flex', gap: 14, alignItems: 'center', fontFamily: fonts.sans, fontSize: 28, fontWeight: 500, color: brand.cream }}>
        <span style={{ background: brand.gold, color: brand.cacaoDeep, fontWeight: 600, borderRadius: 30, padding: '4px 18px' }}>{copy.cta.free}</span>
        <Icon name="wifiOff" size={30} color={brand.gold} stroke={2.2} />
        Fonctionne sans Internet
      </div>
      <StoreBadges height={60} start={-80} gap={16} />
    </AbsoluteFill>
  </Backdrop>
);

export const Root: React.FC = () => (
  <>
    <Composition id="MaCaisseVertical" component={Main} durationInFrames={DURATION} fps={FPS} width={1080} height={1920} defaultProps={defaults} />
    <Composition id="MaCaisseHorizontal" component={Main} durationInFrames={DURATION} fps={FPS} width={1920} height={1080} defaultProps={defaults} />
    <Still id="MiniatureVerticale" component={Thumbnail} width={1080} height={1920} />
    <Still id="MiniatureHorizontale" component={ThumbnailWide} width={1280} height={720} />
  </>
);
