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
import { CUT15, Cut15, Film as Campagne2Film, DURATION as C2_DURATION, type FilmProps as C2Props } from './campagne2/Film';
import { Thumbnail2 } from './campagne2/Thumbnail';
import { Film3, type Film3Props } from './campagne3/Film';
import { cutLength, type CutId } from './campagne3/cuts';
import { Thumbnail3 } from './campagne3/Thumbnail';
import { MiniatureTutoriel, Tutoriel, chapitres, dureeTotale, verticales } from './tutoriel/Film';
import { fonts as c2fonts } from './campagne2/theme';

// Polices embarquées (Inter = police de l'app, Caveat = écriture du cahier).
void Promise.all([
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-Regular.ttf'), weight: '400' }),
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-Medium.ttf'), weight: '500' }),
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-SemiBold.ttf'), weight: '600' }),
  loadFont({ family: fonts.sans, url: staticFile('fonts/Inter-SemiBold.ttf'), weight: '700' }),
  loadFont({ family: fonts.hand, url: staticFile('fonts/Caveat.ttf'), weight: '400 700' }),
  // Campagne 2 : Inter variable pour les titres (graisses 700–800).
  loadFont({ family: c2fonts.display, url: staticFile('fonts/InterVariable.ttf'), weight: '100 900' }),
]);

const defaults: MainProps = { showSafeZone: false, musicVolume: 0.62, sfxVolume: 1 };

const c2defaults: C2Props = { showSafeZone: false, musicVolume: 0.62, sfxVolume: 1 };

const c3defaults = (cut: CutId, voice: boolean): Film3Props => ({ cut, showSafeZone: false, musicVolume: 0.7, sfxVolume: 1, voice });
const C3_FILMS: { id: string; cut: CutId; width: number; height: number }[] = [
  { id: 'Campagne3Vertical', cut: '35', width: 1080, height: 1920 },
  { id: 'Campagne3Carre', cut: '35', width: 1080, height: 1080 },
  { id: 'Campagne3Horizontal', cut: '35', width: 1920, height: 1080 },
  { id: 'Campagne3Court15Vertical', cut: '15', width: 1080, height: 1920 },
  { id: 'Campagne3Statut30Vertical', cut: '30', width: 1080, height: 1920 },
];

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
    <Composition id="Campagne2Vertical" component={Campagne2Film} durationInFrames={C2_DURATION} fps={30} width={1080} height={1920} defaultProps={c2defaults} />
    <Composition id="Campagne2Carre" component={Campagne2Film} durationInFrames={C2_DURATION} fps={30} width={1080} height={1080} defaultProps={c2defaults} />
    <Composition id="Campagne2Horizontal" component={Campagne2Film} durationInFrames={C2_DURATION} fps={30} width={1920} height={1080} defaultProps={c2defaults} />
    <Composition id="Campagne2Court15Vertical" component={Cut15} durationInFrames={CUT15} fps={30} width={1080} height={1920} defaultProps={c2defaults} />
    <Composition id="Campagne2Court15Carre" component={Cut15} durationInFrames={CUT15} fps={30} width={1080} height={1080} defaultProps={c2defaults} />
    <Still id="Campagne2MiniatureVerticale" component={Thumbnail2} width={1080} height={1920} />
    <Still id="Campagne2MiniatureHorizontale" component={Thumbnail2} width={1280} height={720} />
    {C3_FILMS.flatMap((f) => [{ ...f, voice: false }, { ...f, id: `${f.id}Voix`, voice: true }]).map(({ id, cut, width, height, voice }) => (
      <Composition key={id} id={id} component={Film3} durationInFrames={cutLength(cut)} fps={30} width={width} height={height} defaultProps={c3defaults(cut, voice)} />
    ))}
    <Composition id="Tutoriel" component={Tutoriel} durationInFrames={dureeTotale} fps={30} width={1920} height={1080} defaultProps={{ n: 0 }} />
    {chapitres.map((c) => (
      <Composition key={c.n} id={`TutorielChapitre${c.n}`} component={Tutoriel} durationInFrames={c.duree} fps={30} width={1920} height={1080} defaultProps={{ n: c.n }} />
    ))}
    {verticales.map((c) => (
      <Composition key={c.slug} id={`TutorielVertical-${c.slug}`} component={Tutoriel} durationInFrames={c.duree} fps={30} width={1080} height={1920} defaultProps={{ n: 0, slug: c.slug }} />
    ))}
    <Still id="TutorielMiniature" component={MiniatureTutoriel} width={1280} height={720} />
    <Still id="Campagne3MiniatureVerticale" component={Thumbnail3} width={1080} height={1920} />
    <Still id="Campagne3MiniatureHorizontale" component={Thumbnail3} width={1280} height={720} />
  </>
);
