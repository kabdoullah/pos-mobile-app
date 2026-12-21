/**
 * Voix off de la campagne 3 : sons, sous-titres et baisse de la musique.
 * `voix.json` est écrit par `scripts/voix-off.py` (npm run c3:voix).
 */
import React from 'react';
import { Sequence, interpolate, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { Audio } from '@remotion/media';
import { CUTS, useCut, type CutId } from './cuts';
import { c3, fonts } from './theme';
import voix from './voix.json';

const FPS = 30;
interface Line { fichier: string; debut: number; duree: number; sousTitres: { texte: string; de: number; a: number }[] }
const placed = (cut: CutId): Line[] => voix.montages[cut];

/** Passages parlés, en images ; deux phrases séparées de moins de 0,6 s n'en font qu'un. */
const spans = (cut: CutId): [number, number][] =>
  placed(cut).reduce<[number, number][]>((acc, line) => {
    const [a, b] = [line.debut * FPS, (line.debut + line.duree) * FPS];
    const last = acc[acc.length - 1];
    if (last && a - last[1] < 0.6 * FPS) last[1] = b;
    else acc.push([a, b]);
    return acc;
  }, []);

/** Volume du fond sous la voix : descend à `floor` juste avant la phrase, remonte après. */
export const duck = (cut: CutId, frame: number, floor: number): number =>
  Math.min(1, ...spans(cut).map(([a, b]) => interpolate(frame, [a - 7, a, b, b + 14], [1, floor, floor, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' })));

export const VoiceTrack: React.FC = () => (
  <>
    {placed(useCut()).map(({ fichier, debut, duree }) => (
      <Sequence key={fichier} name={`voix ${fichier}`} from={Math.round(debut * FPS)} durationInFrames={Math.ceil(duree * FPS) + 3} layout="none">
        <Audio src={staticFile(`audio/campagne3/voix/${fichier}`)} />
      </Sequence>
    ))}
  </>
);

/** Sous-titres ; absents de l'écran final, où le texte dit est déjà affiché en grand. */
export const Subtitles: React.FC = () => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const cut = useCut();
  const end = CUTS[cut].find((p) => p.scene === 'cta')!.from;
  if (frame >= end) return null;
  const t = frame / FPS;
  const all = placed(cut).flatMap(({ debut, sousTitres }) => sousTitres.map((s) => ({ ...s, de: debut + s.de, a: debut + s.a })));
  const i = all.findIndex((s, k) => t >= s.de - 0.05 && t < Math.min(s.a + 0.35, (all[k + 1]?.de ?? Infinity) - 0.05));
  if (i < 0) return null;
  const wide = width > height;
  const box: React.CSSProperties = wide ? { left: 110, top: 770, justifyContent: 'flex-start' } : { left: 0, right: 0, top: height > width ? 1396 : 984, justifyContent: 'center' };
  return (
    <div style={{ position: 'absolute', display: 'flex', ...box }}>
      <span style={{ fontFamily: fonts.app, fontWeight: 600, fontSize: height > width ? 50 : 42, lineHeight: 1.2, letterSpacing: '-0.015em', color: c3.cream, background: 'rgba(43,20,9,0.9)', borderRadius: 18, padding: '10px 28px 12px', whiteSpace: 'nowrap' }}>{all[i]!.texte}</span>
    </div>
  );
};
