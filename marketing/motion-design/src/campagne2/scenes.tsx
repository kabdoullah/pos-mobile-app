/**
 * Campagne 2 « Le compte » : les sept scènes, pour les trois formats
 * (vertical, carré, horizontal ; positions dans `layout.ts`).
 * Chaque scène lit l'image relative à son début (`<Sequence>` dans Film.tsx).
 */
import React from 'react';
import { AbsoluteFill, Sequence, interpolate, useCurrentFrame, useVideoConfig } from 'remotion';
import { Tap } from '../components/primitives';
import { AnimatedLogo, StoreBadges } from '../components/Showcase';
import { Printer, receiptFor } from './receipt';
import { ease, easeIn, easeInOut, easeOut, springAt } from '../lib/motion';
import { afterHero, beforeHero, fcfa, francs, heroSale, morningSales, offlineSale, saleTotal, stockAfter, summarize, formatNumber, products } from './data';
import { Dot, Light, Line, Night, Odometer, Scrap, SignalGlyph, Title } from './kit';
import { Phone, PhoneStage, SW, camAt, phoneH, screenToCanvas, type Cam } from './phone';
import {
  CHECKOUT_VALIDATE,
  CheckoutScreen,
  HIST_ROW_Y,
  HistoryScreen,
  HomeScreen,
  SELL_CHECKOUT,
  SHEET_PRINT,
  SaleDoneSheet,
  SellScreen,
  StockScreen,
  sellPlus,
} from './screens';
import { c2, fonts, ui } from './theme';
import { useKind, useLayout } from './layout';

/** Début et durée de chaque scène (images à 30 i/s, 1 temps = 15 images). */
export const T = {
  hook: { from: 0, len: 105 },
  problems: { from: 105, len: 165 },
  magnet: { from: 270, len: 120 },
  control: { from: 390, len: 240 },
  offline: { from: 630, len: 150 },
  access: { from: 780, len: 120 },
  cta: { from: 900, len: 150 },
} as const;
export const DURATION = 1050;

const pop = { damping: 15, stiffness: 160, mass: 0.8 };
const soft = { damping: 26, stiffness: 120, mass: 1 };
const NBSP = ' ';
const CENTER: Cam[] = [{ at: 0, scale: 1, fx: SW / 2, fy: 437 }];

/** Écran suivant qui glisse par la droite (navigation « push » de l'app). */
const Push: React.FC<{ at: number; from: React.ReactNode; to: React.ReactNode; dur?: number }> = ({ at, from, to, dur = 12 }) => {
  const frame = useCurrentFrame();
  const p = ease(frame, at, at + dur, 0, 1, easeInOut);
  if (p <= 0) return <>{from}</>;
  if (p >= 1) return <>{to}</>;
  return (
    <>
      <div style={{ position: 'absolute', inset: 0, transform: `translateX(${-p * 30}%)` }}>{from}</div>
      <div style={{ position: 'absolute', inset: 0, transform: `translateX(${(1 - p) * 100}%)`, boxShadow: '-12px 0 30px rgba(0,0,0,0.12)' }}>{to}</div>
    </>
  );
};

/** Entrée d'une scène : fondu court (les scènes s'enchaînent sur un temps). */
const Enter: React.FC<{ children: React.ReactNode; dur?: number }> = ({ children, dur = 8 }) => {
  const frame = useCurrentFrame();
  return <AbsoluteFill style={{ opacity: ease(frame, 0, dur, 0, 1) }}>{children}</AbsoluteFill>;
};

/* ================================================================== */
/* Scène 1 — Accroche : compteurs financiers, puis la question         */
/* ================================================================== */

/** Les trois ventes de la matinée de démonstration (08:12, 09:30, 10:52). */
const HOOK = [
  { amount: 6000, time: '08:12' },
  { amount: 3500, time: '09:30' },
  { amount: 7000, time: '10:52' },
];
const HOOK_STOP = 30;
const HOOK_AT = (i: number): number => i * 8;

export const SceneHook: React.FC = () => {
  const frame = useCurrentFrame();
  const L = useLayout();
  const h = L.hook;
  const stop = ease(frame, HOOK_STOP, HOOK_STOP + 10, 0, 1, easeOut);
  return (
    <Night glow={{ x: L.W / 2, y: h.y + 40, r: Math.max(L.W, L.H) * 0.45 }}>
      <div style={{ position: 'absolute', left: 0, right: 0, top: h.y + h.size * 1.25, height: 2, background: c2.chalkFaint, opacity: 1 - stop * 0.7 }}>
        {Array.from({ length: Math.ceil(L.W / 60) + 6 }, (_, i) => {
          const span = (Math.ceil(L.W / 60) + 6) * 60;
          const x = (((i * 60 - Math.min(frame, HOOK_STOP) * 14) % span) + span) % span;
          return <div key={i} style={{ position: 'absolute', left: x - 180, top: -10, width: 2, height: i % 4 === 0 ? 22 : 10, background: c2.chalkFaint }} />;
        })}
      </div>
      {HOOK.map((item, i) => {
        const start = HOOK_AT(i);
        if (frame < start - 1) return null;
        const later = HOOK.filter((_, j) => j > i && frame >= HOOK_AT(j)).length;
        const lift = HOOK.slice(i + 1).reduce((acc, _, k) => acc + ease(frame, HOOK_AT(i + 1 + k), HOOK_AT(i + 1 + k) + 6, 0, 1, easeOut), 0);
        const fade = Math.max(0, 1 - later * 0.55) * (1 - stop * 0.82);
        return (
          <div
            key={item.time}
            style={{
              position: 'absolute',
              left: 0,
              right: 0,
              top: h.y - lift * h.lift,
              display: 'flex',
              flexDirection: 'column',
              alignItems: 'center',
              transform: `scale(${(1 - lift * 0.3) * (1 - stop * 0.08)})`,
              opacity: fade * ease(frame, start - 1, start + 3, 0, 1),
              filter: stop > 0 ? `blur(${stop * 5}px)` : undefined,
            }}
          >
            <div style={{ fontFamily: fonts.display, fontWeight: 600, fontSize: h.label, letterSpacing: '0.18em', color: c2.chalkSoft, marginBottom: h.label * 0.5, fontFeatureSettings: '"tnum" 1' }}>VENTE · {item.time}</div>
            <Odometer from={0} to={item.amount} start={start} end={start + 9} size={h.size} suffix="F" weight={780} />
          </div>
        );
      })}
      <div style={{ position: 'absolute', left: h.text.left, width: h.text.width, top: h.text.top }}>
        <Line start={HOOK_STOP + 4}>
          <div style={{ fontFamily: fonts.display, fontWeight: 500, fontSize: h.lead, color: c2.chalkSoft, letterSpacing: '-0.02em' }}>Vous vendez tous les jours…</div>
        </Line>
        <Title text={`Mais savez-vous combien vous *gagnez${NBSP}?*`} start={HOOK_STOP + 15} size={h.q} weight={800} maxWidth={h.text.width} style={{ marginTop: h.lead * 0.65 }} />
      </div>
    </Night>
  );
};

/* ================================================================== */
/* Scène 2 — Les problèmes : un désordre qui s'accumule               */
/* ================================================================== */

const QUESTIONS = [
  { text: `Des ventes *oubliées${NBSP}?*`, rot: -2.2, at: 8 },
  { text: `Des erreurs de *caisse${NBSP}?*`, rot: 1.8, at: 45 },
  { text: `Des ruptures de stock *imprévues${NBSP}?*`, rot: -1.6, at: 83 },
  { text: `Des heures passées à faire les *comptes${NBSP}?*`, rot: 1.4, at: 120 },
];

/** Le désordre à l'image `t` de la scène 2 ; `collapse` (0–1) le fait reculer. */
const Chaos: React.FC<{ t: number; collapse?: number; hideScraps?: boolean }> = ({ t, collapse = 0, hideScraps = false }) => {
  const { fps } = useVideoConfig();
  const L = useLayout();
  const drift = (k: number): string => `translate(${Math.sin(t / 50 + k) * 6}px, ${Math.cos(t / 60 + k * 1.7) * 5}px)`;
  return (
    <AbsoluteFill style={{ transform: `rotate(${Math.sin(t / 70) * 0.35}deg)` }}>
      {hideScraps
        ? null
        : L.scraps.map((s, i) => {
            const p = springAt(t, fps, i * 5, pop);
            const sale = morningSales[i];
            if (!sale) return null;
            return (
              <div
                key={i}
                style={{
                  position: 'absolute',
                  left: s.x,
                  top: s.y,
                  transform: `${drift(i)} rotate(${s.rot + (1 - p) * 20}deg) scale(${(0.6 + 0.4 * p) * s.depth})`,
                  transformOrigin: '0 0',
                  opacity: Math.min(1, p * 1.5),
                  filter: `blur(${(1 - s.depth) * 4}px)`,
                }}
              >
                <Scrap amount={francs(saleTotal(sale))} note={sale.time} width={s.w} />
              </div>
            );
          })}
      {QUESTIONS.map((q, i) => {
        const pos = L.questions[i];
        if (!pos) return null;
        const p = springAt(t, fps, q.at, soft);
        const next = QUESTIONS[i + 1];
        const dim = next ? ease(t, next.at, next.at + 12, 0, 1) : 0;
        return (
          <div
            key={q.text}
            style={{
              position: 'absolute',
              left: pos.x,
              width: pos.w,
              top: pos.y,
              transform: `rotate(${q.rot}deg) scale(${(1 - dim * 0.04) * (1 - collapse * 0.18)}) translateY(${(1 - p) * 30 - collapse * 60}px)`,
              opacity: (1 - dim * 0.5) * (1 - collapse),
              filter: dim + collapse > 0 ? `blur(${dim * 1.6 + collapse * 14}px)` : undefined,
              transformOrigin: '30% 50%',
            }}
          >
            <Title text={q.text} start={q.at} size={pos.size} weight={800} accent={c2.red} maxWidth={pos.w} />
            <Motif index={i} t={t} scale={L.motif} />
          </div>
        );
      })}
    </AbsoluteFill>
  );
};

/** Petit détail sous chaque question. */
const Motif: React.FC<{ index: number; t: number; scale: number }> = ({ index, t, scale }) => {
  const q = QUESTIONS[index];
  if (!q) return null;
  const a = q.at + 10;
  const k = scale;
  const style: React.CSSProperties = {
    marginTop: 18 * k,
    fontFamily: fonts.display,
    fontWeight: 600,
    fontSize: 44 * k,
    color: c2.chalkSoft,
    display: 'flex',
    alignItems: 'center',
    gap: 18 * k,
    fontFeatureSettings: '"tnum" 1',
    opacity: ease(t, a, a + 10, 0, 1),
    whiteSpace: 'nowrap',
  };
  if (index === 0) {
    const gone = ease(t, a + 8, a + 30, 0, 1);
    return (
      <div style={style}>
        <span style={{ fontFamily: fonts.hand, fontSize: 58 * k, fontWeight: 700, color: c2.scrap, opacity: 1 - gone * 0.88, filter: `blur(${gone * 3}px)` }}>Vente de 10:05 · 2 700 F</span>
        <span style={{ fontSize: 34 * k, color: c2.red, opacity: gone }}>non notée</span>
      </div>
    );
  }
  if (index === 1) {
    const strike = ease(t, a + 6, a + 16, 0, 1);
    return (
      <div style={style}>
        <span>Compté</span>
        <span style={{ color: c2.chalk }}>45 000 F</span>
        <span style={{ color: c2.red, fontSize: 52 * k }}>≠</span>
        <span style={{ position: 'relative', color: c2.chalk }}>
          47 500 F
          <span style={{ position: 'absolute', left: -4, top: '52%', height: 4 * k, width: `${strike * 104}%`, background: c2.red, borderRadius: 2 }} />
        </span>
      </div>
    );
  }
  if (index === 2) {
    return (
      <div style={style}>
        <span>Sucre en morceaux :</span>
        <Odometer from={3} to={0} start={a + 4} end={a + 22} size={52 * k} color={c2.red} weight={800} easing={(x) => x} />
      </div>
    );
  }
  const minutes = ease(t, a, a + 34, 21 * 60 + 47, 23 * 60 + 58, easeInOut);
  const hh = Math.floor(minutes / 60);
  const mm = Math.floor(minutes % 60);
  return (
    <div style={style}>
      <span style={{ color: c2.chalk, fontSize: 52 * k }}>
        {hh}:{String(mm).padStart(2, '0')}
      </span>
      <span>et toujours pas fini</span>
    </div>
  );
};

export const SceneProblems: React.FC = () => {
  const frame = useCurrentFrame();
  const L = useLayout();
  return (
    <Night glow={{ x: L.W / 2, y: L.H / 2, r: Math.max(L.W, L.H) * 0.52, color: 'rgba(238,106,95,0.06)' }}>
      <Chaos t={frame} />
    </Night>
  );
};

/* ================================================================== */
/* Scène 3 — La solution : l'aimant (signature de la campagne)        */
/* ================================================================== */

/** Historique : la plus récente en haut ; les notes se rangent dans l'ordre chronologique. */
const HIST = [...morningSales].reverse();
const FLIGHT = { first: 12, gap: 4, dur: 22 };
const launchOf = (chrono: number): number => FLIGHT.first + chrono * FLIGHT.gap;

const bezier = (a: { x: number; y: number }, c: { x: number; y: number }, b: { x: number; y: number }, t: number): { x: number; y: number } => ({
  x: (1 - t) ** 2 * a.x + 2 * (1 - t) * t * c.x + t ** 2 * b.x,
  y: (1 - t) ** 2 * a.y + 2 * (1 - t) * t * c.y + t ** 2 * b.y,
});
/** Départ lent (arrachement), accélération, arrivée nette : « aimanté ». */
const flightEase = (u: number): number => interpolate(u, [0, 1], [0, 1], { easing: (x) => (x < 0.5 ? 4 * x ** 3 : 1 - (-2 * x + 2) ** 3 / 2) });

/**
 * @param fromHook version courte (15 s) : la scène suit directement l'accroche,
 *   sans les questions ; les notes tombent d'abord sur la table.
 */
export const SceneMagnet: React.FC<{ fromHook?: boolean }> = ({ fromHook = false }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout();
  const M = L.magnet;
  const rise = springAt(frame, fps, 4, soft);
  const reveal = ease(frame, 10, 44, 0, 1, easeInOut);
  const radius = reveal * Math.hypot(L.W, L.H) * 1.15;
  const phoneY = M.phone.y + (1 - rise) * (L.H - M.phone.y + phoneH(M.phone.w) / 2);
  const stage = { width: M.phone.w, x: M.phone.x, y: phoneY };
  const cam = camAt(frame, CENTER);
  const collapse = ease(frame, 4, 26, 0, 1, easeIn);
  const logoPhase = ease(frame, 84, 100, 0, 1, easeInOut);

  const visible = HIST.map((_, row) => {
    const chrono = HIST.length - 1 - row;
    return ease(frame, launchOf(chrono) + FLIGHT.dur - 2, launchOf(chrono) + FLIGHT.dur + 3, 0, 1);
  });
  const flash = HIST.map((_, row) => {
    const land = launchOf(HIST.length - 1 - row) + FLIGHT.dur;
    return frame >= land ? Math.max(0, 1 - (frame - land) / 16) : 0;
  });
  const totalAt = (f: number): number =>
    morningSales.reduce((t, s, chrono) => t + saleTotal(s) * ease(f, launchOf(chrono) + FLIGHT.dur - 1, launchOf(chrono) + FLIGHT.dur + 7, 0, 1, easeOut), 0);
  const countNow = morningSales.filter((_, chrono) => frame >= launchOf(chrono) + FLIGHT.dur).length;
  const center = M.align === 'center';

  return (
    <AbsoluteFill>
      <Night glow={{ x: L.W / 2, y: L.H / 2, r: Math.max(L.W, L.H) * 0.52, color: 'rgba(238,106,95,0.05)' }}>
        {fromHook ? null : (
          // Le désordre continue là où la scène 2 l'a laissé (même horloge pour les titres).
          <Sequence from={-T.problems.len} layout="none">
            <Chaos t={T.problems.len + frame} collapse={collapse} hideScraps />
          </Sequence>
        )}
      </Night>
      <AbsoluteFill style={{ clipPath: `circle(${radius}px at ${M.phone.x}px ${phoneY - 100}px)` }}>
        <Light />
      </AbsoluteFill>
      <div
        style={{
          position: 'absolute',
          left: M.phone.x - M.phone.w,
          top: phoneY - M.phone.w * 1.18,
          width: M.phone.w * 2,
          height: M.phone.w * 2,
          borderRadius: '50%',
          background: 'radial-gradient(circle, rgba(227,169,121,0.34) 0%, rgba(227,169,121,0) 60%)',
          opacity: ease(frame, 8, 20, 0, 1) * (1 - ease(frame, 44, 64, 0, 1)),
        }}
      />
      <div style={{ position: 'absolute', inset: 0, transform: `scale(${1 - logoPhase * 0.05})`, transformOrigin: `${M.phone.x}px ${L.H * 0.8}px` }}>
        <PhoneStage width={stage.width} x={stage.x} y={stage.y} keys={CENTER} shadow="light">
          <HistoryScreen
            sales={HIST}
            visible={visible}
            flash={flash}
            count={`${countNow}${NBSP}vente${countNow > 1 ? 's' : ''}`}
            total={<Odometer value={totalAt} from={0} to={beforeHero.revenue} start={0} end={1} size={16} color={ui.text} weight={600} font={fonts.app} suffix="FCFA" />}
          />
        </PhoneStage>
      </div>
      {morningSales.map((sale, chrono) => {
        const s = L.scraps[chrono];
        if (!s) return null;
        const row = HIST.length - 1 - chrono;
        const launch = launchOf(chrono);
        if (frame > launch + FLIGHT.dur + 2) return null;
        const raw = ease(frame, launch, launch + FLIGHT.dur, 0, 1, (x) => x);
        const p = flightEase(raw);
        const startPt = { x: s.x + (s.w * s.depth) / 2, y: s.y + 60 };
        const target = screenToCanvas({ x: 330, y: HIST_ROW_Y(row) + 19 }, stage, cam);
        const ctrl = { x: (startPt.x + target.x) / 2 + (startPt.x < target.x ? -260 : 260), y: Math.min(startPt.y, target.y) - 220 };
        const pt = bezier(startPt, ctrl, target, p);
        const morph = ease(raw, 0.35, 0.75, 0, 1);
        const shiver = ease(frame, launch - 8, launch, 0, 1) * (1 - raw);
        const trail = Array.from({ length: 14 }, (_, k) => bezier(startPt, ctrl, target, Math.max(0, p - k * 0.03)));
        const drop = fromHook ? springAt(frame, fps, chrono * 2, pop) : 1;
        const scale = (s.depth * (1 - morph) + (0.62 * M.phone.w) / 560 * morph) * (0.6 + 0.4 * drop);
        const rot = s.rot * (1 - p) + Math.sin(frame * 1.4) * shiver * 1.5 + (1 - drop) * 20;
        return (
          <React.Fragment key={chrono}>
            {raw > 0 && raw < 1 ? (
              <svg width={L.W} height={L.H} style={{ position: 'absolute', left: 0, top: 0, overflow: 'visible', pointerEvents: 'none' }}>
                <polyline
                  points={trail.map((q) => `${q.x},${q.y}`).join(' ')}
                  fill="none"
                  stroke={c2.gold}
                  strokeWidth={7}
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  opacity={0.6 * Math.sin(raw * Math.PI)}
                  style={{ filter: 'drop-shadow(0 0 10px rgba(227,169,121,0.7))' }}
                />
              </svg>
            ) : null}
            <div
              style={{
                position: 'absolute',
                left: pt.x,
                top: pt.y,
                transform: `translate(-50%, -50%) rotate(${rot}deg) scale(${scale})`,
                opacity: Math.min(1, drop * 1.5) * (1 - ease(frame, launch + FLIGHT.dur - 1, launch + FLIGHT.dur + 2, 0, 1)),
              }}
            >
              <div style={{ position: 'relative' }}>
                <div style={{ opacity: 1 - morph }}>
                  <Scrap amount={francs(saleTotal(sale))} note={sale.time} width={s.w} />
                </div>
                <div
                  style={{
                    position: 'absolute',
                    left: '50%',
                    top: '50%',
                    transform: 'translate(-50%, -50%)',
                    opacity: morph,
                    background: ui.surface,
                    borderRadius: 14,
                    padding: '14px 26px',
                    fontFamily: fonts.app,
                    fontWeight: 600,
                    fontSize: 34,
                    color: ui.text,
                    whiteSpace: 'nowrap',
                    boxShadow: `0 10px 30px -8px rgba(57,132,119,0.45), 0 0 0 2px ${ui.performanceMuted}`,
                    fontFeatureSettings: '"tnum" 1',
                  }}
                >
                  {fcfa(saleTotal(sale))}
                </div>
              </div>
            </div>
          </React.Fragment>
        );
      })}
      <div style={{ position: 'absolute', left: M.text.left, width: M.text.width, top: M.text.top }}>
        <Title text={`Et si tout devenait plus *simple${NBSP}?*`} start={36} size={M.size} weight={800} color={c2.ink} accent={ui.action} exit={84} maxWidth={M.text.width} />
      </div>
      <div
        style={{
          position: 'absolute',
          left: center ? 0 : M.text.left,
          width: center ? L.W : M.text.width,
          top: center ? 250 : M.text.top - M.logo * 0.2,
          display: 'flex',
          flexDirection: 'column',
          alignItems: center ? 'center' : 'flex-start',
          gap: 26,
        }}
      >
        {frame >= 90 ? <AnimatedLogo size={M.logo} start={90} /> : <div style={{ height: M.logo }} />}
        <Title text="Découvrez *Ma Caisse*." start={97} size={M.brand} weight={800} color={c2.ink} accent={ui.action} align={center ? 'center' : 'left'} maxWidth={center ? undefined : M.text.width} />
      </div>
    </AbsoluteFill>
  );
};

/* ================================================================== */
/* Scène 4 — Reprenez le contrôle                                      */
/* ================================================================== */

/** Calque des taps, au-dessus de toutes les couches de l'écran (feuilles à zIndex 70-80). */
const TapLayer: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <div style={{ position: 'absolute', inset: 0, zIndex: 300, pointerEvents: 'none' }}>{children}</div>
);

export const SceneControl: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout();
  const C = L.control;
  const keys: Cam[] = [
    { at: 0, scale: 1, fx: SW / 2, fy: 437 },
    { at: 66, scale: 1.06, fx: SW / 2, fy: 480, dur: 20 },
    { at: 122, scale: 1, fx: SW / 2, fy: 437, dur: 14 },
    { at: 140, scale: 1.2, fx: SW / 2, fy: 330, dur: 20 },
    C.receiptZoom ? { at: 182, scale: 0.78, fx: SW / 2, fy: 560, dur: 18 } : { at: 182, scale: 1, fx: SW / 2, fy: 437, dur: 18 },
  ];
  const shiftX = ease(frame, 182, 200, 0, C.shiftX, easeInOut);
  const qty = { huile: frame >= 10 ? 1 : 0, sucre: frame >= 18 ? 1 : 0 };
  const sheetRise = springAt(frame, fps, 42, soft);
  const press = (at: number): number => (frame >= at && frame < at + 6 ? 1 : 0);
  const all = [...morningSales, heroSale];
  const stocks = Object.fromEntries(products.map((p) => [p.id, stockAfter(p.id, all)]));

  const sellFlow = (
    <Push
      at={28}
      from={<SellScreen qty={qty} pressCheckout={press(26)} />}
      to={
        <>
          <CheckoutScreen sale={heroSale} pressValidate={press(40)} />
          {frame >= 42 ? (
            <div style={{ position: 'absolute', inset: 0 }}>
              <SellScreen qty={{}} />
              <SaleDoneSheet sale={heroSale} receiptNo={7} rise={sheetRise} />
            </div>
          ) : null}
        </>
      }
    />
  );
  const stockScreen = (
    <StockScreen
      stocks={stocks}
      sugar={<Odometer from={5} to={4} start={82} end={90} size={18} color={ui.text} weight={600} font={fonts.app} />}
      sugarLow={ease(frame, 90, 98, 0, 1)}
      lowCount={frame >= 94 ? 1 : 0}
      highlight={ease(frame, 80, 90, 0, 1) * (1 - ease(frame, 112, 120, 0, 1))}
    />
  );
  const home = (
    <HomeScreen
      summary={afterHero}
      sales={all}
      revenue={<Odometer from={beforeHero.revenue} to={afterHero.revenue} start={130} end={148} size={32} color={ui.brand} weight={600} font={fonts.app} suffix="FCFA" />}
      profit={<Odometer from={beforeHero.profit} to={afterHero.profit} start={142} end={160} size={24} color={ui.performanceText} weight={600} font={fonts.app} suffix="FCFA" />}
      count={frame >= 138 ? afterHero.count : beforeHero.count}
      average={fcfa(frame >= 138 ? afterHero.average : beforeHero.average)}
      cashShare={ease(frame, 130, 150, beforeHero.cash / beforeHero.revenue, afterHero.cash / afterHero.revenue)}
      glowProfit={ease(frame, 158, 164, 0, 1) * (1 - ease(frame, 172, 180, 0, 1))}
    />
  );
  const receipt = (
    <div style={{ position: 'absolute', inset: 0 }}>
      <SellScreen qty={{}} />
      <SaleDoneSheet sale={heroSale} receiptNo={7} printed={frame >= 202} pressPrint={press(192)} />
    </div>
  );

  const screen =
    frame < 62 ? sellFlow : frame < 122 ? <Push at={62} from={sellFlow} to={stockScreen} /> : frame < 182 ? <Push at={122} from={stockScreen} to={home} /> : <Push at={182} from={home} to={receipt} dur={10} />;

  const titles = [
    { text: 'Chaque vente *enregistrée*.', at: 4, exit: 56 },
    { text: 'Votre stock *à jour*.', at: 62, exit: 116 },
    { text: 'Vos encaissements *sous contrôle*.', at: 122, exit: 176 },
    { text: 'Vos reçus en *quelques secondes*.', at: 184, exit: undefined },
  ];
  const chip = springAt(frame, fps, 46, pop);
  const chipOut = ease(frame, 56, 62, 0, 1);
  const printerIn = ease(frame, 184, 200, 0, 1, easeOut);

  return (
    <Enter>
      <Light>
        {titles.map((t) => (
          <div key={t.text} style={{ position: 'absolute', left: L.text.left, width: L.text.width, top: L.text.top }}>
            <Title text={t.text} start={t.at} size={L.title} weight={800} color={c2.ink} accent={ui.action} exit={t.exit} maxWidth={L.text.width} />
          </div>
        ))}
        <div style={{ position: 'absolute', left: C.note.left, width: C.note.width, top: C.note.top }}>
          <Line start={150} exit={176}>
            <div style={{ fontFamily: fonts.display, fontWeight: 500, fontSize: C.note.size, color: c2.inkSoft, lineHeight: 1.3 }}>Bénéfice estimé : vos ventes moins le prix d’achat des articles vendus.</div>
          </Line>
        </div>
        <div style={{ position: 'absolute', inset: 0, transform: `translateX(${shiftX}px)` }}>
          <PhoneStage width={L.phone.w} x={L.phone.x} y={L.phone.y} keys={keys}>
            {screen}
            <TapLayer>
              <Tap x={sellPlus('huile').x} y={sellPlus('huile').y} at={10} />
              <Tap x={sellPlus('sucre').x} y={sellPlus('sucre').y} at={18} />
              <Tap x={SELL_CHECKOUT.x} y={SELL_CHECKOUT.y} at={26} />
              <Tap x={CHECKOUT_VALIDATE.x} y={CHECKOUT_VALIDATE.y} at={40} />
              <Tap x={SHEET_PRINT.x} y={SHEET_PRINT.y} at={192} />
            </TapLayer>
          </PhoneStage>
        </div>
        <div style={{ position: 'absolute', left: C.chip.x, top: C.chip.y - chip * 40, transform: `scale(${(0.7 + 0.3 * chip) * (L.title / 100)})`, transformOrigin: '0 0', opacity: Math.min(1, chip * 1.5) * (1 - chipOut) }}>
          <div style={{ background: ui.performance, color: '#fff', fontFamily: fonts.display, fontWeight: 700, fontSize: 52, padding: '14px 30px', borderRadius: 40, boxShadow: '0 20px 40px -12px rgba(57,132,119,0.6)', fontFeatureSettings: '"tnum" 1', whiteSpace: 'nowrap' }}>
            +{NBSP}
            {formatNumber(saleTotal(heroSale))}
            {NBSP}F
          </div>
        </div>
        <div
          style={{
            position: 'absolute',
            left: C.printer.x,
            top: C.printer.y,
            transform: C.shiftX ? `translateX(${(1 - printerIn) * 600}px) scale(${C.printer.scale})` : `translateY(${(1 - printerIn) * 80}px) scale(${C.printer.scale})`,
            opacity: C.shiftX ? 1 : printerIn,
            transformOrigin: '0 0',
          }}
        >
          <Printer lines={receiptFor(heroSale, 7, '16/12/2026 11:41')} printStart={196} printEnd={228} />
          <div style={{ marginTop: 26, fontFamily: fonts.display, fontWeight: 600, fontSize: 30, color: c2.inkSoft, width: 380, textAlign: 'center' }}>Ticket ou WhatsApp</div>
        </div>
      </Light>
    </Enter>
  );
};

/* ================================================================== */
/* Scène 5 — Même sans Internet                                       */
/* ================================================================== */

export const SceneOffline: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout();
  const O = L.offline;
  const drop = [6, 10, 14, 18].map((a) => 1 - ease(frame, a, a + 8, 0, 1, easeIn));
  const back = [105, 109, 113, 117].map((a) => springAt(frame, fps, a, pop));
  const levels = drop.map((d, i) => Math.min(1, d + (back[i] ?? 0)));
  const offline = frame >= 20 && frame < 109;
  const syncing = frame >= 109 && frame < 128;
  const net = offline ? 'offline' : syncing ? 'syncing' : null;
  const wifi = Math.min(1, 1 - ease(frame, 6, 18, 0, 1) + ease(frame, 105, 117, 0, 1));
  const qty = { eau: frame >= 36 ? 2 : frame >= 30 ? 1 : 0 };
  const press = (at: number): number => (frame >= at && frame < at + 6 ? 1 : 0);
  const sheetRise = springAt(frame, fps, 60, soft);
  const synced = ease(frame, 128, 136, 0, 1);
  const state = frame < 20 ? null : offline ? 'off' : frame < 130 ? 'back' : 'synced';
  const glyphColor = frame < 20 || !offline ? ui.success : ui.warning;

  const screen = (
    <Push
      at={46}
      from={<SellScreen qty={qty} net={net} bars={levels} wifi={wifi} time="11:58" pressCheckout={press(44)} />}
      to={
        <>
          <CheckoutScreen sale={offlineSale} pressValidate={press(58)} bars={levels} wifi={wifi} time="11:58" />
          {frame >= 60 ? (
            <div style={{ position: 'absolute', inset: 0 }}>
              <SellScreen qty={{}} net={net} bars={levels} wifi={wifi} time="11:58" />
              <SaleDoneSheet sale={offlineSale} receiptNo={8} pending synced={synced} rise={sheetRise} />
            </div>
          ) : null}
        </>
      }
    />
  );

  return (
    <Enter>
      <Light tint="#ECEAE4">
        <div style={{ position: 'absolute', left: O.text.left, width: O.text.width, top: O.text.top }}>
          <Title text={`Internet *coupé${NBSP}?*`} start={4} size={O.size} weight={800} color={c2.ink} accent={ui.warning} exit={84} maxWidth={O.text.width} />
          <Title text="Votre commerce *continue*." start={50} size={O.size} weight={800} color={c2.ink} accent={ui.action} exit={84} maxWidth={O.text.width} style={{ marginTop: 14 }} />
        </div>
        <div style={{ position: 'absolute', left: O.text.left, width: O.text.width, top: O.text.top }}>
          <Title text="Ma Caisse fonctionne même *hors ligne*." start={98} size={O.size} weight={800} color={c2.ink} accent={ui.action} maxWidth={O.text.width} />
        </div>
        <div style={{ position: 'absolute', left: O.signal.x, top: O.signal.y, width: 150, display: 'flex', flexDirection: 'column', alignItems: L.W === 1080 && L.H === 1920 ? 'center' : 'flex-start', gap: 16 }}>
          <div style={{ width: 150, height: 150, borderRadius: 34, background: ui.surface, boxShadow: '0 20px 40px -18px rgba(40,28,18,0.35)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
            <SignalGlyph size={92} levels={levels} color={glyphColor} />
          </div>
          <div style={{ position: 'relative', height: 34, width: 300, display: 'flex', justifyContent: L.H === 1920 ? 'center' : 'flex-start', fontFamily: fonts.app }}>
            {state === 'off' ? <Dot color={ui.warning} label="Hors ligne" size={26} weight={600} /> : null}
            {state === 'back' ? <Dot color={ui.success} label="Connexion rétablie" size={26} weight={600} /> : null}
            {state === 'synced' ? <Dot color={ui.success} label="Synchronisé" size={26} weight={600} /> : null}
          </div>
        </div>
        <PhoneStage width={L.phone.w} x={L.phone.x} y={L.H === 1920 ? 1380 : L.phone.y} keys={CENTER}>
          {screen}
          <TapLayer>
            <Tap x={sellPlus('eau').x} y={sellPlus('eau').y} at={30} />
            <Tap x={sellPlus('eau').x + 2} y={sellPlus('eau').y} at={36} />
            <Tap x={SELL_CHECKOUT.x} y={SELL_CHECKOUT.y} at={44} />
            <Tap x={CHECKOUT_VALIDATE.x} y={CHECKOUT_VALIDATE.y} at={58} />
          </TapLayer>
        </PhoneStage>
      </Light>
    </Enter>
  );
};

/* ================================================================== */
/* Scène 6 — Accessible à tous                                         */
/* ================================================================== */

const REGISTER_PATHS = [
  'M120 520 H600 V640 H120 Z',
  'M150 520 L190 330 H530 L570 520',
  'M230 330 V250 H490 V330',
  'M210 380 H290 M330 380 H410 M450 380 H510 M210 440 H290 M330 440 H410 M450 440 H510',
  'M300 580 H420',
  'M260 250 V150 H460 V250',
];
const PHONE_PATH = 'M250 120 H470 A40 40 0 0 1 510 160 V600 A40 40 0 0 1 470 640 H250 A40 40 0 0 1 210 600 V160 A40 40 0 0 1 250 120 Z';

export const SceneAccess: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout();
  const A = L.access;
  const draw = ease(frame, 4, 26, 0, 1, easeOut);
  const undraw = ease(frame, 34, 50, 0, 1, easeIn);
  const phoneDraw = ease(frame, 48, 68, 0, 1, easeOut);
  const fill = springAt(frame, fps, 64, soft);
  const k = A.phoneW / 300;
  const pw = A.phoneW;
  const center = A.cta.align === 'center';
  return (
    <Enter>
      <Light>
        <div style={{ position: 'absolute', left: L.text.left, width: L.text.width, top: L.text.top }}>
          <Title text="Pas besoin d’une caisse *coûteuse*." start={4} size={L.title * 0.96} weight={800} color={c2.ink} accent={ui.action} exit={34} maxWidth={L.text.width} />
        </div>
        <div style={{ position: 'absolute', left: L.text.left, width: L.text.width, top: L.text.top }}>
          <Title text="Votre smartphone *suffit* pour commencer." start={47} size={L.title * 0.96} weight={800} color={c2.ink} accent={ui.action} maxWidth={L.text.width} />
        </div>
        <svg width={720 * k} height={760 * k} viewBox="0 0 720 760" style={{ position: 'absolute', left: A.center.x - 360 * k, top: A.center.y - 380 * k, overflow: 'visible' }}>
          {REGISTER_PATHS.map((d) => (
            <path key={d} d={d} fill="none" stroke={c2.ink} strokeWidth={7} strokeLinecap="round" strokeLinejoin="round" pathLength={1} strokeDasharray={1} strokeDashoffset={1 - draw + undraw} opacity={0.85 * (1 - undraw * 0.6)} />
          ))}
          <path d={PHONE_PATH} fill="none" stroke={ui.action} strokeWidth={9} strokeLinecap="round" pathLength={1} strokeDasharray={1} strokeDashoffset={1 - phoneDraw} opacity={1 - fill} />
        </svg>
        <div style={{ position: 'absolute', left: A.center.x - pw / 2, top: A.center.y - phoneH(pw) / 2, transform: `scale(${0.9 + 0.1 * fill})`, transformOrigin: '50% 50%', opacity: fill }}>
          <Phone width={pw}>
            <HomeScreen summary={afterHero} sales={[...morningSales, heroSale]} />
          </Phone>
        </div>
        <div style={{ position: 'absolute', left: A.cta.left, width: A.cta.width, top: A.cta.top, display: 'flex', flexDirection: 'column', alignItems: center ? 'center' : 'flex-start', gap: 18 }}>
          <Title text="Commencez *gratuitement*." start={78} size={A.cta.size} weight={800} color={c2.ink} accent={ui.action} align={center ? 'center' : 'left'} maxWidth={A.cta.width} />
          <Line start={88}>
            <div style={{ fontFamily: fonts.display, fontWeight: 500, fontSize: A.cta.size * 0.33, color: c2.inkSoft, textAlign: center ? 'center' : 'left' }}>Formule Découverte gratuite · formules payantes disponibles</div>
          </Line>
        </div>
      </Light>
    </Enter>
  );
};

/* ================================================================== */
/* Scène 7 — Appel à l'action                                          */
/* ================================================================== */

/** @param skipClaim version courte : on entre directement dans la composition finale. */
export const SceneCta: React.FC<{ skipClaim?: boolean }> = ({ skipClaim = false }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout();
  const kind = useKind();
  const P = L.cta;
  const final = ease(frame, 56, 76, 0, 1, easeInOut);
  const rise = springAt(frame, fps, 4, soft);
  const day = summarize([...morningSales, heroSale, offlineSale]);
  const phoneW = P.start.w + (P.end.w - P.start.w) * final;
  const cx = P.start.cx + (P.end.cx - P.start.cx) * final;
  const phoneTop = P.start.top + (P.end.top - P.start.top) * final + (1 - rise) * L.H * 0.4;
  const iris = ease(frame, 0, 14, 0, 1, easeOut);
  const B = P.block;
  const vertical = kind === 'v';
  return (
    <AbsoluteFill style={{ clipPath: `circle(${iris * Math.hypot(L.W, L.H) * 0.6}px at ${L.W / 2}px ${L.H / 2}px)` }}>
      <Night glow={{ x: L.W / 2, y: L.H * 0.57, r: Math.max(L.W, L.H) * 0.52, color: 'rgba(227,169,121,0.16)' }}>
        <div style={{ position: 'absolute', left: 0, right: 0, top: P.claim.top, display: skipClaim ? 'none' : 'flex', flexDirection: 'column', alignItems: 'center', gap: 10 }}>
          <Title text="Moins de stress." start={6} size={P.claim.size} weight={800} align="center" exit={46} />
          <Title text="Plus de *contrôle*." start={24} size={P.claim.size} weight={800} align="center" exit={47} />
        </div>
        <div style={{ position: 'absolute', left: cx - phoneW / 2, top: phoneTop, perspective: 1800 }}>
          <div style={{ transform: `rotateY(${-16 + final * 8}deg) rotateX(${6 - final * 2}deg) rotateZ(${2 - final}deg)`, transformStyle: 'preserve-3d' }}>
            <Phone width={phoneW} shadow="night">
              <HomeScreen summary={day} sales={[...morningSales, heroSale, offlineSale]} time="12:05" />
            </Phone>
          </div>
        </div>
        {frame >= 60 ? (
          <div
            style={{
              position: 'absolute',
              left: B.left,
              width: B.width,
              top: B.top,
              display: 'flex',
              flexDirection: 'column',
              alignItems: vertical ? 'center' : 'flex-start',
              gap: vertical ? 22 : B.tagline * 0.6,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: B.logo * 0.23 }}>
              <AnimatedLogo size={B.logo} start={60} />
              <span
                style={{
                  fontFamily: fonts.display,
                  fontWeight: 760,
                  fontSize: B.brand,
                  color: c2.cream,
                  letterSpacing: '-0.035em',
                  whiteSpace: 'nowrap',
                  opacity: ease(frame, 68, 80, 0, 1),
                  transform: `translateX(${(1 - ease(frame, 68, 84, 0, 1, easeOut)) * -40}px)`,
                }}
              >
                Ma Caisse
              </span>
            </div>
            <Title text="Votre commerce *sous contrôle*." start={74} size={B.tagline} weight={600} align={vertical ? 'center' : 'left'} color={c2.chalkSoft} accent={c2.gold} maxWidth={B.width} />
            {vertical ? null : (
              <div style={{ marginTop: B.tagline * 0.9, display: 'flex', flexDirection: 'column', gap: B.cta * 0.45 }}>
                <Title text="Téléchargez *gratuitement*." start={84} size={B.cta} weight={800} maxWidth={B.width} />
                <StoreBadges height={B.badges} start={92} gap={B.badges * 0.28} />
              </div>
            )}
          </div>
        ) : null}
        {frame >= 60 && vertical && P.bottom ? (
          <div style={{ position: 'absolute', left: 0, right: 0, top: P.bottom.top, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 30 }}>
            <Title text="Téléchargez *gratuitement*." start={84} size={B.cta} weight={800} align="center" />
            <StoreBadges height={B.badges} start={92} gap={28} />
          </div>
        ) : null}
      </Night>
    </AbsoluteFill>
  );
};

export const SCENES = [
  { key: 'hook', C: SceneHook },
  { key: 'problems', C: SceneProblems },
  { key: 'magnet', C: SceneMagnet },
  { key: 'control', C: SceneControl },
  { key: 'offline', C: SceneOffline },
  { key: 'access', C: SceneAccess },
  { key: 'cta', C: SceneCta },
] as const;
