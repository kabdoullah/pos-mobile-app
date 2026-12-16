/**
 * Le film complet : huit scènes enchaînées (chacune déborde de
 * `TRANSITION` images sous la suivante, qui se dévoile par-dessus), la bande
 * son et, en option, le calque des zones de sécurité des réseaux sociaux.
 */
import React from 'react';
import { AbsoluteFill, Sequence, staticFile } from 'remotion';
import { Audio } from '@remotion/media';
import { abs, actions, DURATION, SCENE_ORDER, scenes, TRANSITION, type SceneName } from './config/timeline';
import { useFormat } from './lib/motion';
import { SceneCash, SceneCta, SceneHook, SceneOffline, SceneReceipt, SceneReveal, SceneSale, SceneStock } from './scenes/Scenes';

const SCENES: Record<SceneName, React.FC> = {
  hook: SceneHook,
  reveal: SceneReveal,
  sale: SceneSale,
  stock: SceneStock,
  cash: SceneCash,
  receipt: SceneReceipt,
  offline: SceneOffline,
  cta: SceneCta,
};

// Alias `type` (et non `interface`) : Remotion exige des props indexables.
export type MainProps = {
  /** Affiche les zones masquées par l'interface de TikTok / Reels (studio). */
  showSafeZone: boolean;
  /** Volume de la musique (0–1). */
  musicVolume: number;
  /** Volume des effets sonores (0–1). */
  sfxVolume: number;
};

/* ------------------------------------------------------------------ */
/* Bande son : musique + effets calés sur les actions de la timeline   */
/* ------------------------------------------------------------------ */

type Sfx = 'tap' | 'scan' | 'success' | 'whoosh' | 'pencil' | 'printer' | 'drawer' | 'notif' | 'offline' | 'online' | 'tick' | 'pop' | 'impact';

interface Cue {
  frame: number;
  sfx: Sfx;
  volume: number;
}

const cues = (): Cue[] => {
  const s = actions.sale;
  const c = actions.cash;
  const r = actions.receipt;
  const o = actions.offline;
  const list: Cue[] = [
    { frame: abs('hook', actions.hook.write[0] ?? 4), sfx: 'pencil', volume: 0.45 },
    { frame: abs('hook', actions.hook.scratch), sfx: 'pencil', volume: 0.35 },
    { frame: abs('reveal', actions.reveal.logo + 18), sfx: 'pop', volume: 0.7 },
    ...[s.tapHuile, s.tapScanner, s.tapEau1, s.tapEau2, s.tapEncaisser, s.tap5000, s.tapValider].map((f) => ({
      frame: abs('sale', f),
      sfx: 'tap' as const,
      volume: 0.8,
    })),
    { frame: abs('sale', s.beep), sfx: 'scan', volume: 0.55 },
    { frame: abs('sale', s.sheetIn + 4), sfx: 'success', volume: 0.7 },
    { frame: abs('stock', actions.stock.decrement), sfx: 'tick', volume: 0.9 },
    { frame: abs('stock', actions.stock.lowStock), sfx: 'tick', volume: 0.9 },
    { frame: abs('stock', actions.stock.popOut), sfx: 'pop', volume: 0.55 },
    { frame: abs('cash', c.sale), sfx: 'drawer', volume: 0.6 },
    { frame: abs('cash', c.close - 6), sfx: 'tap', volume: 0.8 },
    { frame: abs('cash', c.gap), sfx: 'success', volume: 0.65 },
    { frame: abs('receipt', r.tapPrint), sfx: 'tap', volume: 0.8 },
    { frame: abs('receipt', r.printStart), sfx: 'printer', volume: 0.55 },
    { frame: abs('receipt', r.tapWhatsApp), sfx: 'tap', volume: 0.8 },
    { frame: abs('receipt', r.bubble + 4), sfx: 'notif', volume: 0.6 },
    { frame: abs('offline', o.drop), sfx: 'offline', volume: 0.7 },
    ...[o.tapPlus, o.tapEncaisser, o.tapExact, o.tapValider].map((f) => ({ frame: abs('offline', f), sfx: 'tap' as const, volume: 0.7 })),
    { frame: abs('offline', o.saved + 4), sfx: 'success', volume: 0.45 },
    { frame: abs('offline', o.back), sfx: 'online', volume: 0.7 },
    { frame: abs('cta', actions.cta.logo + 18), sfx: 'pop', volume: 0.6 },
    { frame: abs('cta', actions.cta.badges), sfx: 'tick', volume: 0.7 },
    { frame: abs('cta', actions.cta.badges + 5), sfx: 'tick', volume: 0.7 },
  ];
  // Un souffle à chaque changement de scène (révélation et CTA sont portés par la musique).
  for (const name of ['sale', 'stock', 'cash', 'receipt', 'offline'] as const) {
    list.push({ frame: scenes[name].from - 4, sfx: 'whoosh', volume: 0.5 });
  }
  return list;
};

const Soundtrack: React.FC<{ musicVolume: number; sfxVolume: number }> = ({ musicVolume, sfxVolume }) => (
  <>
    <Audio src={staticFile('audio/music/ma-caisse-theme.wav')} volume={musicVolume} />
    {cues().map((cue, i) => (
      <Sequence key={`${cue.sfx}-${cue.frame}-${i}`} from={cue.frame} durationInFrames={90} layout="none">
        <Audio src={staticFile(`audio/sfx/${cue.sfx}.wav`)} volume={cue.volume * sfxVolume} />
      </Sequence>
    ))}
  </>
);

/* ------------------------------------------------------------------ */
/* Zones de sécurité (aide au cadrage, jamais rendue par défaut)       */
/* ------------------------------------------------------------------ */

const SafeZone: React.FC = () => {
  const { vertical } = useFormat();
  if (!vertical) return null;
  const veil = 'rgba(255,0,80,0.22)';
  return (
    <AbsoluteFill style={{ pointerEvents: 'none' }}>
      <div style={{ position: 'absolute', left: 0, right: 0, top: 0, height: 220, background: veil }} />
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: 440, background: veil }} />
      <div style={{ position: 'absolute', right: 0, top: 220, bottom: 440, width: 140, background: veil }} />
      <div style={{ position: 'absolute', left: 90, right: 140, top: 250, bottom: 440, border: '3px dashed rgba(255,0,80,0.8)' }} />
    </AbsoluteFill>
  );
};

/* ------------------------------------------------------------------ */
/* Film                                                                */
/* ------------------------------------------------------------------ */

export const Main: React.FC<MainProps> = ({ showSafeZone, musicVolume, sfxVolume }) => (
  <AbsoluteFill style={{ backgroundColor: '#000' }}>
    {SCENE_ORDER.map((name, i) => {
      const sc = scenes[name];
      const last = i === SCENE_ORDER.length - 1;
      const Scene = SCENES[name];
      return (
        <Sequence key={name} name={name} from={sc.from} durationInFrames={last ? DURATION - sc.from : sc.duration + TRANSITION}>
          <Scene />
        </Sequence>
      );
    })}
    <Soundtrack musicVolume={musicVolume} sfxVolume={sfxVolume} />
    {showSafeZone ? <SafeZone /> : null}
  </AbsoluteFill>
);
