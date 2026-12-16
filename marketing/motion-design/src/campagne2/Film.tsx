/**
 * Campagne 2 « Le compte » : le film complet (35 s). Chaque scène déborde de
 * quelques images sous la suivante, qui gère sa propre entrée.
 */
import React from 'react';
import { AbsoluteFill, Sequence, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { Audio } from '@remotion/media';
import { DURATION, SCENES, SceneControl, SceneCta, SceneHook, SceneMagnet, T } from './scenes';
import { ease } from '../lib/motion';

export type FilmProps = {
  /** Calque des zones masquées par TikTok / Reels / Shorts (studio et contrôles). */
  showSafeZone: boolean;
  musicVolume: number;
  sfxVolume: number;
};

type Cue = { frame: number; sfx: string; volume: number };

/** Effets sonores, calés sur les actions des scènes (images relatives à chaque scène). */
const cues = (): Cue[] => {
  const c: Cue[] = [];
  const add = (scene: keyof typeof T, frame: number, sfx: string, volume = 1): void => {
    c.push({ frame: T[scene].from + frame, sfx, volume });
  };
  [0, 8, 16].forEach((f) => add('hook', f, 'count', 0.7));
  add('hook', 30, 'stop', 0.8);
  [0, 5, 10, 15, 20, 25].forEach((f) => add('problems', f, 'paper', 0.3));
  [0, 1, 2, 3, 4, 5].forEach((k) => {
    add('magnet', 12 + k * 4, 'magnet', 0.35);
    add('magnet', 34 + k * 4, `land${k + 1}`, 0.6);
  });
  add('magnet', 90, 'logo', 0.6);
  [10, 18, 26, 40, 192].forEach((f) => add('control', f, 'tap', 0.6));
  add('control', 42, 'sale', 0.8);
  add('control', 48, 'coin', 0.5);
  add('control', 90, 'low', 0.6);
  add('control', 130, 'tally', 0.6);
  add('control', 196, 'printer', 0.55);
  add('offline', 8, 'netdown', 0.7);
  [30, 36, 44, 58].forEach((f) => add('offline', f, 'tap', 0.6));
  add('offline', 60, 'sale', 0.6);
  add('offline', 105, 'netup', 0.8);
  add('offline', 128, 'sync', 0.7);
  add('access', 4, 'pencil', 0.6);
  add('access', 48, 'pencil', 0.6);
  add('cta', 60, 'logo', 0.7);
  return c;
};

const Soundtrack: React.FC<{ musicVolume: number; sfxVolume: number; music?: string; list?: Cue[] }> = ({ musicVolume, sfxVolume, music = 'theme', list = cues() }) => (
  <>
    <Audio src={staticFile(`audio/campagne2/${music}.wav`)} volume={musicVolume} />
    {list.map((cue, i) => (
      <Sequence key={`${cue.sfx}-${cue.frame}-${i}`} from={cue.frame} durationInFrames={75} layout="none">
        <Audio src={staticFile(`audio/campagne2/sfx/${cue.sfx}.wav`)} volume={cue.volume * sfxVolume} />
      </Sequence>
    ))}
  </>
);

const OVERLAP = 10;

const SafeZone: React.FC = () => {
  const veil = 'rgba(255,0,80,0.20)';
  const { width, height } = useVideoConfig();
  if (width >= height) {
    // Carré et horizontal : simple marge de 60 px (fils Instagram, Facebook, YouTube).
    return <AbsoluteFill style={{ pointerEvents: 'none', border: '60px solid rgba(255,0,80,0.16)' }} />;
  }
  return (
    <AbsoluteFill style={{ pointerEvents: 'none' }}>
      <div style={{ position: 'absolute', left: 0, right: 0, top: 0, height: 220, background: veil }} />
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: 440, background: veil }} />
      <div style={{ position: 'absolute', right: 0, top: 220, bottom: 440, width: 140, background: veil }} />
      <div style={{ position: 'absolute', left: 90, right: 140, top: 250, bottom: 440, border: '3px dashed rgba(255,0,80,0.8)' }} />
    </AbsoluteFill>
  );
};

export const Film: React.FC<FilmProps> = ({ showSafeZone, musicVolume, sfxVolume }) => (
  <AbsoluteFill style={{ background: '#000' }}>
    {SCENES.map(({ key, C }, i) => {
      const t = T[key];
      const last = i === SCENES.length - 1;
      return (
        <Sequence key={key} name={key} from={t.from} durationInFrames={last ? DURATION - t.from : t.len + OVERLAP}>
          <C />
        </Sequence>
      );
    })}
    <Soundtrack musicVolume={musicVolume} sfxVolume={sfxVolume} />
    {showSafeZone ? <SafeZone /> : null}
  </AbsoluteFill>
);

export { DURATION };

/* ------------------------------------------------------------------ */
/* Version courte (15 s) : accroche, aimant, vente, encaissements, CTA  */
/* ------------------------------------------------------------------ */

export const CUT15 = 450;
const CUT = {
  hook: { from: 0, len: 105 },
  magnet: { from: 105, len: 120 },
  sale: { from: 225, len: 60, offset: 0 },
  revenue: { from: 285, len: 60, offset: 122 },
  cta: { from: 345, len: 105, offset: 45 },
} as const;

/** Fondu d'entrée d'un extrait (les scènes extraites n'ont pas leur propre entrée). */
const FadeIn: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const frame = useCurrentFrame();
  return <AbsoluteFill style={{ opacity: ease(frame, 0, 8, 0, 1) }}>{children}</AbsoluteFill>;
};

const cutCues = (): Cue[] => {
  const c: Cue[] = [];
  const add = (from: number, frame: number, sfx: string, volume = 1): void => {
    c.push({ frame: from + frame, sfx, volume });
  };
  [0, 8, 16].forEach((f) => add(CUT.hook.from, f, 'count', 0.7));
  add(CUT.hook.from, 30, 'stop', 0.8);
  [0, 2, 4].forEach((f) => add(CUT.magnet.from, f, 'paper', 0.3));
  [0, 1, 2, 3, 4, 5].forEach((k) => {
    add(CUT.magnet.from, 12 + k * 4, 'magnet', 0.35);
    add(CUT.magnet.from, 34 + k * 4, `land${k + 1}`, 0.6);
  });
  add(CUT.magnet.from, 90, 'logo', 0.6);
  [10, 18, 26, 40].forEach((f) => add(CUT.sale.from, f, 'tap', 0.6));
  add(CUT.sale.from, 42, 'sale', 0.8);
  add(CUT.sale.from, 48, 'coin', 0.5);
  add(CUT.revenue.from, 130 - CUT.revenue.offset, 'tally', 0.6);
  add(CUT.cta.from, 60 - CUT.cta.offset, 'logo', 0.7);
  return c;
};

export const Cut15: React.FC<FilmProps> = ({ showSafeZone, musicVolume, sfxVolume }) => (
  <AbsoluteFill style={{ background: '#000' }}>
    <Sequence name="hook" from={CUT.hook.from} durationInFrames={CUT.hook.len + OVERLAP}>
      <SceneHook />
    </Sequence>
    <Sequence name="magnet" from={CUT.magnet.from} durationInFrames={CUT.magnet.len + OVERLAP}>
      <SceneMagnet fromHook />
    </Sequence>
    {[CUT.sale, CUT.revenue].map((part) => (
      <Sequence key={part.from} name={`control+${part.offset}`} from={part.from} durationInFrames={part.len + OVERLAP}>
        <FadeIn>
          <Sequence from={-part.offset} layout="none">
            <SceneControl />
          </Sequence>
        </FadeIn>
      </Sequence>
    ))}
    <Sequence name="cta" from={CUT.cta.from} durationInFrames={CUT.cta.len}>
      <FadeIn>
        <Sequence from={-CUT.cta.offset} layout="none">
          <SceneCta skipClaim />
        </Sequence>
      </FadeIn>
    </Sequence>
    <Soundtrack musicVolume={musicVolume} sfxVolume={sfxVolume} music="theme-15s" list={cutCues()} />
    {showSafeZone ? <SafeZone /> : null}
  </AbsoluteFill>
);
