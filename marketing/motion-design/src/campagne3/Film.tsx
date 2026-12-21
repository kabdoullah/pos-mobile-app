/** Campagne 3 : le film (35, 30 ou 15 s), ses raccords et sa bande-son. */
import React from 'react';
import { AbsoluteFill, Freeze, Sequence, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { Audio } from '@remotion/media';
import { ease, easeInOut } from '../lib/motion';
import { CUTS, CutContext, toCut, toScene, useCut, type CutId, type Part, type SceneKey } from './cuts';
import { useLayout3 } from './layout';
import { S4, S4_SHORT, S5, SCENES, TOUCH } from './scenes';
import { Settle } from './Settle';
import { Subtitles, VoiceTrack, duck } from './Voix';

export type Film3Props = { cut: CutId; showSafeZone: boolean; musicVolume: number; sfxVolume: number; voice: boolean };

/** Durée d'un raccord : la scène sortante reste dessous pendant ce temps. */
const JOIN = 13;

/** Entrée d'une scène : feuille de papier qui monte, ou ouverture ronde (rappel de l'onde). */
const ENTER: Partial<Record<SceneKey, 'up' | 'iris'>> = { sync: 'up', pocket: 'iris', cta: 'up' };

const Enter: React.FC<{ scene: SceneKey; children: React.ReactNode }> = ({ scene, children }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const L = useLayout3();
  const kind = ENTER[scene];
  if (!kind || frame >= JOIN) return <AbsoluteFill>{children}</AbsoluteFill>;
  const p = ease(frame, 0, JOIN, 0, 1, easeInOut);
  if (kind === 'iris') {
    return <AbsoluteFill style={{ clipPath: `circle(${p * Math.hypot(width, height)}px at ${L.sync.phone.x}px ${L.sync.phone.y}px)` }}>{children}</AbsoluteFill>;
  }
  return <AbsoluteFill style={{ transform: `translateY(${(1 - p) * 100}%)`, boxShadow: '0 0 90px 10px rgba(60,24,6,0.55)' }}>{children}</AbsoluteFill>;
};

const Remap: React.FC<{ map: [number, number][]; children: React.ReactNode }> = ({ map, children }) => (
  <Freeze frame={toScene(map, useCurrentFrame())}>{children}</Freeze>
);

/* Effets sonores, en images de scène ; ceux qui tombent hors du montage sont ignorés. */
type Cue = [at: number, sfx: string, volume: number];
const cuesOf = (scene: SceneKey, cut: CutId): Cue[] => {
  const s4 = cut === '15' ? S4_SHORT : S4;
  switch (scene) {
    case 'activity':
      return [[14, 'coin', 0.35], [34, 'coin', 0.35], [54, 'coin', 0.35], [94, 'coin', 0.35]];
    case 'cut':
      return [[7, 'drop1', 0.9], [14, 'drop2', 0.9], [21, 'drop3', 0.9], [28, 'drop4', 1]];
    case 'reveal':
      return [[TOUCH, 'tap', 0.8], [TOUCH + 2, 'wave', 0.9]];
    case 'sell':
      return [
        ...[s4.eau1, s4.eau2, s4.checkout, s4.cash, s4.validate, s4.print].map((f): Cue => [f, 'tap', 0.6]),
        [s4.validate + 7, 'sale', 0.8], [s4.stock, 'pop', 0.6], [s4.stock + 24, 'tick', 0.7], [s4.print + 4, 'printer', 0.6], [s4.done + 8, 'pop', 0.7],
      ];
    case 'sync':
      return [[0, 'sheet', 0.5], ...[1, 2, 3, 4].map((n): Cue => [4 + n * 6, `rise${n}`, 0.7]), ...S5.go.map((g, i): Cue => [g + S5.fly, `sent${i + 1}`, 0.7])];
    case 'pocket':
      return [[0, 'sheet', 0.4], [6, 'unfold', 0.6], ...[0, 1, 2, 3].map((i): Cue => [18 + i * 5, 'pop', 0.45])];
    case 'cta':
      return [[0, 'sheet', 0.5], ...[1, 2, 3, 4].map((n): Cue => [8 + n * 5, `drop${n}`, 0.8]), [40, 'logo', 0.9]];
  }
};

const Soundtrack: React.FC<{ parts: Part[]; musicVolume: number; sfxVolume: number; voice: boolean }> = ({ parts, musicVolume, sfxVolume, voice }) => {
  const cut = useCut();
  return (
    <>
      <Audio src={staticFile(`audio/campagne3/theme-${cut}s.wav`)} volume={(f) => musicVolume * (voice ? duck(cut, f, 0.15) : 1)} />
      {parts.flatMap((part) =>
        cuesOf(part.scene, cut).map(([at, sfx, volume], i) => {
          const f = toCut(part.map, at);
          return f === null ? null : (
            <Sequence key={`${part.scene}-${i}`} name={sfx} from={part.from + f} durationInFrames={75} layout="none">
              <Audio src={staticFile(`audio/campagne3/sfx/${sfx}.wav`)} volume={(x) => volume * sfxVolume * (voice ? duck(cut, part.from + f + x, 0.18) : 1)} />
            </Sequence>
          );
        }),
      )}
    </>
  );
};

const SafeZone: React.FC = () => {
  const { width, height } = useVideoConfig();
  const inset = height > width ? { left: 90, right: 140, top: 250, bottom: 440 } : { left: 60, right: 60, top: 45, bottom: 45 };
  return <div style={{ position: 'absolute', ...inset, border: '3px dashed rgba(255,0,80,0.9)' }} />;
};

export const Film3: React.FC<Film3Props> = ({ cut, showSafeZone, musicVolume, sfxVolume, voice }) => {
  const parts = CUTS[cut];
  return (
    <CutContext.Provider value={cut}>
      <AbsoluteFill style={{ background: '#000' }}>
        {parts.map((part, i) => {
          const { C } = SCENES.find((s) => s.key === part.scene)!;
          const next = parts[i + 1];
          return (
            <Sequence key={part.scene} name={part.scene} from={part.from} durationInFrames={part.len + (next && ENTER[next.scene] ? JOIN : 0)}>
              <Enter scene={part.scene}>
                <Remap map={part.map}><C /></Remap>
              </Enter>
            </Sequence>
          );
        })}
        <Settle />
        <Soundtrack parts={parts} musicVolume={musicVolume} sfxVolume={sfxVolume} voice={voice} />
        {voice ? <VoiceTrack /> : null}
        {voice ? <Subtitles /> : null}
        {showSafeZone ? <SafeZone /> : null}
      </AbsoluteFill>
    </CutContext.Provider>
  );
};
