/** Campagne 3 « Le commerce continue » : les sept scènes (images relatives à chaque scène). */
import React from 'react';
import { AbsoluteFill, useCurrentFrame, useVideoConfig } from 'remotion';
import { Tap } from '../components/primitives';
import { Lockup, StoreBadges } from '../components/Showcase';
import { formatNumber, francs } from '../campagne2/data';
import { Grain } from '../campagne2/kit';
import { Phone, PhoneStage, SW, phoneH, type Cam } from '../campagne2/phone';
import { SELL_CHECKOUT, SellScreen, sellPlus } from '../campagne2/screens';
import { ease, easeIn, easeInOut, springAt } from '../lib/motion';
import { useCut } from './cuts';
import { TOTAL, pendingSales, stockBefore, stockSold } from './data';
import { useLayout3 } from './layout';
import { PrinterC3 } from './receipt';
import { CASH_10000, Checkout, DoneSheet, OFF, ON, PRINT, StatusOverride, SyncScreen, VALIDATE } from './screens';
import { T, c3, fonts, ui, worldColor } from './theme';
import { Say } from './Type';
import { FREEZE, Item, World } from './World';

const heavy = { damping: 16, stiffness: 90, mass: 1 };
const hop = { damping: 12, stiffness: 150, mass: 0.8 };
const CENTER: Cam[] = [{ at: 0, scale: 1, fx: SW / 2, fy: 437 }];

/** Colonne `i` : enfoncement en marche d'escalier, un choc toutes les 7 images. */
const sink = (frame: number, i: number, at = 0): number => 1 - ease(frame, at + (3 - i) * 7, at + (3 - i) * 7 + 7, 0, 1, easeIn);

/** Vendre, hors ligne. */
const SellOff: React.FC<{ qty: Record<string, number>; press?: number }> = ({ qty, press = 0 }) => (
  <>
    <SellScreen qty={qty} net="offline" pressCheckout={press} />
    <StatusOverride net={OFF} />
  </>
);

/* 1 — Une journée de commerce */
export const SceneActivity: React.FC = () => {
  const frame = useCurrentFrame();
  const L = useLayout3();
  const short = useCut() === '15';
  return (
    <AbsoluteFill>
      <World t={frame + 6} cold={0} yaw={ease(frame, 0, 120, 9, -5, easeInOut)} width={L.world.w} cx={L.world.cx} ground={L.world.ground} />
      <div style={{ position: 'absolute', ...L.title }}>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Les clients *arrivent.*" start={short ? 81 : 2} exit={short ? undefined : 54} size={L.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
        {short ? null : <div style={{ position: 'absolute', inset: 0 }}><Say text="Les ventes *s’enchaînent.*" start={62} size={L.size} color={c3.ink} accent={c3.accentOnWarm} /></div>}
      </div>
      <Grain opacity={0.08} />
    </AbsoluteFill>
  );
};

/* 2 — La coupure : tout se fige, seule la caméra continue */
export const SceneCut: React.FC = () => {
  const frame = useCurrentFrame();
  const L = useLayout3();
  const short = useCut() === '15';
  const t = Math.min(FREEZE, frame + 126);
  const cold = ease(frame, 16, 24, 0, 1);
  return (
    <AbsoluteFill>
      <World t={t} cold={cold} bars={[0, 1, 2, 3].map((i) => sink(frame, i))} yaw={ease(frame, 0, 120, -5, 17, easeInOut)} pitch={ease(frame, 20, 120, 0, -3, easeInOut)} width={L.world.w * ease(frame, 20, 120, 1, 1.1, easeInOut)} cx={L.world.cx} ground={L.world.ground} />
      <div style={{ position: 'absolute', ...L.title }}>
        <div style={{ position: 'absolute', inset: 0 }}><Say hang text="Plus de *connexion Internet ?*" start={20} exit={short ? undefined : 66} size={L.size * 1.04} color={c3.coldInk} accent={c3.accentOnCold} /></div>
        {short ? null : <div style={{ position: 'absolute', inset: 0 }}><Say hang text="Et vos clients qui *attendent ?*" start={78} size={L.size} color={c3.coldInk} accent={c3.accentOnCold} /></div>}
      </div>
      <Grain opacity={0.1} />
    </AbsoluteFill>
  );
};

/* 3 — La révélation : un doigt, une onde, le monde repart */
export const TOUCH = 60;
export const SceneReveal: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps, width, height } = useVideoConfig();
  const L = useLayout3();
  const rise = springAt(frame, fps, 0, heavy);
  const plus = sellPlus('riz');
  const s = (L.phone.w * 0.94) / SW;
  const phoneY = L.phone.y + (1 - rise) * height * 0.7;
  const tap = { x: L.phone.x + (plus.x - SW / 2) * s, y: L.phone.y + (plus.y - 437) * s };
  const r = ease(frame, TOUCH, TOUCH + 44, 0, Math.hypot(width, height) * 1.05, easeInOut);
  const yaw = ease(frame, 0, 160, 17, 0, easeInOut);
  const common = { yaw, bars: [0, 0, 0, 0], width: L.world.w * 1.1, cx: L.world.cx, ground: L.world.ground };
  return (
    <AbsoluteFill style={{ background: c3.coldSky }}>
      <World t={FREEZE} cold={1} pitch={-3} {...common} />
      {r > 0 ? (
        <>
          <AbsoluteFill style={{ clipPath: `circle(${r}px at ${tap.x}px ${tap.y}px)` }}>
            <World t={FREEZE + Math.max(0, frame - TOUCH - 6)} cold={0} pitch={-3} {...common} />
          </AbsoluteFill>
          <div style={{ position: 'absolute', left: tap.x - r, top: tap.y - r, width: r * 2, height: r * 2, borderRadius: '50%', boxShadow: `0 0 0 10px #FFF6E0, 0 0 70px 34px rgba(255,214,140,0.85), inset 0 0 120px 40px rgba(255,226,160,0.75)`, opacity: ease(frame, TOUCH + 26, TOUCH + 44, 1, 0) }} />
        </>
      ) : null}
      <div style={{ position: 'absolute', left: L.phone.x - L.phone.w, top: phoneY - L.phone.w, width: L.phone.w * 2, height: L.phone.w * 2, borderRadius: '50%', background: 'radial-gradient(circle, rgba(255,231,180,0.75) 0%, rgba(255,231,180,0) 66%)', opacity: rise * (r > 0 ? 0.5 : 1) }} />
      <PhoneStage width={L.phone.w} x={L.phone.x} y={phoneY} keys={CENTER}>
        <SellOff qty={frame >= TOUCH ? { riz: 1 } : {}} />
        <Tap x={plus.x} y={plus.y} at={TOUCH} />
      </PhoneStage>
      <div style={{ position: 'absolute', ...L.title }}>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Avec *Ma Caisse…*" start={12} exit={TOUCH + 6} size={L.size} color={c3.coldInk} accent={c3.accentOnCold} /></div>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Votre commerce *continue.*" start={TOUCH + 24} exit={150} size={L.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
      </div>
      <Grain opacity={0.08} />
    </AbsoluteFill>
  );
};

/** Fond de la scène 4 : la boutique de la scène 3 passe à l'arrière-plan ; les barres restent éteintes. */
const LiveBack: React.FC<{ t: number; p: number }> = ({ t, p }) => {
  const L = useLayout3();
  return (
    <AbsoluteFill style={{ filter: `blur(${16 * p}px) saturate(0.95)`, transform: `scale(${1 + 0.06 * p})` }}>
      <World t={t} cold={0} bars={[0, 0, 0, 0]} yaw={-4 * p} pitch={-3 * (1 - p)} width={L.world.w * (1.1 + 0.35 * p)} cx={L.world.cx} ground={L.world.ground + L.world.w * 0.16 * p} />
    </AbsoluteFill>
  );
};

/** Ligne de l'onglet Stock, agrandie : le stock du riz passe de 8 à 7. */
const StockCard: React.FC<{ at: number; exit: number }> = ({ at, exit }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout3();
  const p = springAt(frame, fps, at, hop);
  const out = ease(frame, exit, exit + 9, 0, 1, easeIn);
  const roll = ease(frame, at + 16, at + 26, 0, 1, easeInOut);
  if (frame < at || out >= 1) return null;
  return (
    <div style={{ position: 'absolute', left: L.card.x, top: L.card.y, transform: `translate(-50%,-50%) scale(${L.card.scale * (0.7 + 0.3 * p)}) rotate(${-2.5 * p}deg)`, opacity: Math.min(1, p * 2) * (1 - out), width: 880, height: 230, borderRadius: 28, background: ui.surface, boxShadow: '0 50px 80px -20px rgba(84,34,10,0.55)', display: 'flex', alignItems: 'center', gap: 34, padding: '0 46px', boxSizing: 'border-box', fontFamily: fonts.app, color: ui.text }}>
      <svg width={120} height={150} viewBox="-50 -108 100 116"><Item id="riz" c={(x) => x} /></svg>
      <div style={{ flex: 1 }}>
        <div style={{ fontSize: 46, fontWeight: 600, letterSpacing: -0.8 }}>Riz parfumé 5 kg</div>
        <div style={{ marginTop: 12, fontSize: 34, color: ui.success, fontWeight: 500, display: 'flex', alignItems: 'center', gap: 14 }}>
          <span style={{ width: 18, height: 18, borderRadius: 9, background: ui.success }} />
          Disponible
        </div>
      </div>
      <div style={{ height: 130, overflow: 'hidden', fontSize: 124, fontWeight: 600, lineHeight: '130px', fontFeatureSettings: '"tnum" 1' }}>
        <div style={{ transform: `translateY(${-130 * roll}px)` }}>
          <div>{stockBefore.riz}</div>
          <div style={{ color: c3.accentOnWarm }}>{stockSold.riz}</div>
        </div>
      </div>
    </div>
  );
};

/* 4 — Continuez à vendre */
export const S4 = { eau1: 12, eau2: 22, checkout: 40, cash: 62, validate: 84, stock: 104, receipt: 156, print: 164, done: 206 };
/** Montage de 15 s : la vente seule, sans le stock ni le reçu. */
export const S4_SHORT: typeof S4 = { ...S4, stock: 9999, receipt: 9999, print: 9999, done: 96 };
export const SceneSell: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps, width, height } = useVideoConfig();
  const wide = width > height;
  const L = useLayout3();
  const S = useCut() === '15' ? S4_SHORT : S4;
  const qty = { riz: 1, eau: frame >= S.eau2 ? 2 : frame >= S.eau1 ? 1 : 0 };
  const toCheckout = ease(frame, S.checkout + 4, S.checkout + 14, 0, 1, easeInOut);
  const back = frame >= S.validate + 6;
  const sheet = springAt(frame, fps, S.validate + 8, { damping: 22, stiffness: 170, mass: 0.8 });
  const press = (at: number): number => (frame >= at && frame < at + 5 ? 1 : 0);
  const out = ease(frame, S.print + 4, S.print + 34, 0, 1, easeInOut);
  const printerIn = springAt(frame, fps, S.receipt - 4, heavy);
  const dive = ease(frame, 0, 18, 0, 1, easeInOut);
  const w0 = L.phone.w / L.phone4.w;
  return (
    <AbsoluteFill>
      <LiveBack t={FREEZE + 94 + frame} p={dive} />
      <PhoneStage width={L.phone4.w} x={L.phone4.x + ease(frame, S.receipt - 6, S.receipt + 14, 0, L.phone4.shift, easeInOut)} y={L.phone.y + (L.phone4.y - L.phone.y) * dive} keys={[{ at: 0, scale: w0 + (1 - w0) * dive, fx: SW / 2, fy: 437 }]}>
        {back ? <SellOff qty={{}} /> : (
          <>
            <SellOff qty={qty} press={press(S.checkout)} />
            {toCheckout > 0 ? (
              <div style={{ position: 'absolute', inset: 0, transform: `translateX(${(1 - toCheckout) * 100}%)`, zIndex: 160 }}>
                <Checkout net={OFF} received={frame >= S.cash} press={press(S.validate)} />
              </div>
            ) : null}
          </>
        )}
        {back ? <DoneSheet rise={sheet} printed={out >= 1} press={press(S.print)} /> : null}
        <div style={{ position: 'absolute', inset: 0, zIndex: 190 }}>
          <Tap {...sellPlus('eau')} at={S.eau1} />
          <Tap {...sellPlus('eau')} at={S.eau2} />
          <Tap {...SELL_CHECKOUT} at={S.checkout} />
          <Tap {...CASH_10000} at={S.cash} />
          <Tap {...VALIDATE} at={S.validate} />
          <Tap {...PRINT} at={S.print} />
        </div>
      </PhoneStage>
      <StockCard at={S.stock} exit={S.receipt - 8} />
      {frame > S.receipt - 6 ? <PrinterC3 out={out} scale={L.printer.scale} x={L.printer.x} y={L.printer.y + (1 - printerIn) * 900} /> : null}
      <div style={{ position: 'absolute', ...L.title }}>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Enregistrez *vos ventes.*" start={8} exit={Math.min(S.stock, S.done) - 10} size={L.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Suivez *votre stock.*" start={S.stock} exit={S.receipt - 10} size={L.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Remettez *vos reçus.*" start={S.receipt} exit={S.done - 8} size={L.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
        {frame >= S.done ? (
          <div style={{ position: 'absolute', inset: 0 }}>
            <Say text="Vente *enregistrée*" start={S.done} size={L.size} color={c3.ink} accent={ui.success} style={{ maxWidth: wide ? 700 : undefined }} />
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: 18, marginTop: 24, padding: '14px 32px', borderRadius: 60, background: ui.surface, fontFamily: fonts.app, fontWeight: 600, fontSize: L.size * 0.4, color: ui.warning, transform: `scale(${springAt(frame, fps, S.done + 8, hop)})`, transformOrigin: '0 50%', boxShadow: '0 18px 30px -10px rgba(84,34,10,0.45)' }}>
              <span style={{ width: 22, height: 22, borderRadius: 11, background: ui.warning }} />
              Hors ligne
            </div>
          </div>
        ) : null}
      </div>
      <Grain opacity={0.06} />
    </AbsoluteFill>
  );
};

/** Colonnes du réseau à plat, au premier rôle (scènes 5 et 7). */
const BigColumns: React.FC<{ levels: number[]; ground: number; cols: { x: number; w: number; h: number }[]; cold: number }> = ({ levels, ground, cols, cold }) => (
  <div style={{ position: 'absolute', left: 0, right: 0, top: 0, height: ground, overflow: 'hidden' }}>
    {cols.map((c, i) => (
      <div key={i} style={{ position: 'absolute', left: c.x, top: ground - c.h * levels[i]!, width: c.w, height: c.h + 80, borderRadius: c.w * 0.18, background: `linear-gradient(90deg, ${worldColor('#FFFFFF', cold)} 0%, ${worldColor(c3.cream, cold)} 30%, ${worldColor('#F3D5A6', cold)} 100%)`, boxShadow: '0 20px 40px rgba(84,34,10,0.3)' }} />
    ))}
  </div>
);

/** Petit ticket d'une vente en attente. */
const Ticket: React.FC<{ time: string; amount: number; sent: boolean; w: number }> = ({ time, amount, sent, w }) => (
  <div style={{ width: w, padding: `${w * 0.09}px ${w * 0.09}px ${w * 0.1}px`, boxSizing: 'border-box', background: '#FFFEFA', borderRadius: w * 0.05, boxShadow: '0 22px 34px -10px rgba(84,34,10,0.5)', fontFamily: fonts.app, color: ui.text }}>
    <div style={{ fontSize: w * 0.105, fontWeight: 500, color: ui.textSecondary }}>Vente · {time}</div>
    <div style={{ fontFamily: fonts.display, fontSize: w * 0.225, fontWeight: 800, letterSpacing: '-0.03em', margin: `${w * 0.02}px 0 ${w * 0.04}px`, whiteSpace: 'nowrap' }}>{francs(amount)}</div>
    <div style={{ display: 'flex', alignItems: 'center', gap: w * 0.05, fontSize: w * 0.105, fontWeight: 600, color: sent ? ui.success : ui.warning }}>
      <span style={{ width: w * 0.07, height: w * 0.07, borderRadius: '50%', background: sent ? ui.success : ui.warning }} />
      {sent ? 'Envoyée' : 'En attente'}
    </div>
  </div>
);

/* 5 — Le retour du réseau */
export const S5 = { rise: 0, go: [44, 58, 72], fly: 20 } as const;
export const SceneSync: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L = useLayout3().sync;
  const T0 = useLayout3();
  const levels = [0, 1, 2, 3].map((i) => springAt(frame, fps, S5.rise + 4 + i * 6, { damping: 13, stiffness: 120, mass: 0.9 }));
  const landed = S5.go.map((g) => frame >= g + S5.fly);
  const pending = 3 - landed.filter(Boolean).length;
  const online = frame >= 24;
  return (
    <AbsoluteFill style={{ background: `linear-gradient(180deg, ${c3.sky} 0%, ${c3.sky} 50%, ${c3.skyDeep} 100%)` }}>
      <div style={{ position: 'absolute', left: L.sun.x, top: L.sun.y, width: L.sun.d, height: L.sun.d, borderRadius: '50%', background: c3.sun }} />
      <BigColumns levels={levels} ground={L.ground} cols={L.cols} cold={0} />
      <div style={{ position: 'absolute', left: 0, right: 0, top: L.ground, bottom: 0, background: `linear-gradient(180deg, ${c3.ground}, ${c3.groundDark})` }} />
      <PhoneStage width={L.phone.w} x={L.phone.x} y={L.phone.y} keys={[{ at: 0, scale: 1, fx: SW / 2, fy: 437, rotate: -4 }]}>
        <SyncScreen net={online ? ON : { ...OFF, time: '12:26' }} pending={pending} online={online} sending={frame >= S5.go[0] - 6 && pending > 0} />
      </PhoneStage>
      {pendingSales.map((sale, i) => {
        const col = L.cols[i + 1]!;
        const p = ease(frame, S5.go[i]!, S5.go[i]! + S5.fly, 0, 1, easeInOut);
        const x0 = L.phone.x + (i - 1) * L.ticket * 0.42;
        const y0 = L.phone.y - phoneH(L.phone.w) * 0.1 + i * 26;
        const x1 = col.x + col.w / 2;
        const y1 = L.ground - col.h * levels[i + 1]! - L.ticket * 0.3;
        const x = x0 + (x1 - x0) * p;
        const y = y0 + (y1 - y0) * p - 4 * 130 * p * (1 - p);
        const show = springAt(frame, fps, 26 + i * 4, hop);
        return (
          <div key={sale.time} style={{ position: 'absolute', left: x, top: y, transform: `translate(-50%,-50%) rotate(${(1 - p) * (i - 1) * 9 + p * (i % 2 ? 3 : -3)}deg) scale(${show})` }}>
            <Ticket {...sale} sent={landed[i]!} w={L.ticket} />
          </div>
        );
      })}
      <div style={{ position: 'absolute', ...T0.title }}>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Internet *revient ?*" start={2} exit={40} size={T0.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Vos données *se synchronisent.*" start={48} size={T0.size * 0.94} color={c3.ink} accent={c3.accentOnWarm} /></div>
      </div>
      <Grain opacity={0.07} />
    </AbsoluteFill>
  );
};

/** Étiquette en papier autour du téléphone (scène 6). */
const Tag: React.FC<{ x: number; y: number; at: number; rot: number; scale: number; label: string; value: string; color: string }> = ({ x, y, at, rot, scale, label, value, color }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = springAt(frame, fps, at, hop);
  const float = Math.sin((frame + at * 7) / 18) * 7;
  return (
    <div style={{ position: 'absolute', left: x, top: y + float, transform: `translate(-50%,-50%) rotate(${rot}deg) scale(${p * scale})`, background: '#FFFEFA', borderRadius: 24, padding: '20px 30px 22px 26px', borderLeft: `14px solid ${color}`, boxShadow: '0 30px 44px -14px rgba(84,34,10,0.5)', whiteSpace: 'nowrap' }}>
      <div style={{ fontFamily: fonts.app, fontSize: 28, fontWeight: 500, color: ui.textSecondary }}>{label}</div>
      <div style={{ fontFamily: fonts.display, fontSize: 50, fontWeight: 820, letterSpacing: '-0.03em', color: c3.ink }}>{value}</div>
    </div>
  );
};

/* 6 — Votre téléphone devient votre caisse : la boutique tient dans l'écran */
export const ScenePocket: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const L0 = useLayout3();
  const short = useCut() !== '35';
  const free = short ? 52 : 98;
  const L = L0.pocket;
  const up = springAt(frame, fps, 4, { damping: 14, stiffness: 80, mass: 1 });
  const h = phoneH(L.w);
  return (
    <AbsoluteFill style={{ background: `radial-gradient(circle at ${L.cx}px ${L.cy - 160}px, ${c3.sun} 0%, ${c3.sky} 46%, ${c3.skyDeep} 100%)` }}>
      <div style={{ position: 'absolute', left: L.cx - L.w / 2, top: L.cy - h / 2, width: L.w, height: h, perspective: 2000, perspectiveOrigin: '50% -10%' }}>
        <div style={{ transform: 'rotateX(63deg) rotateZ(-24deg)', transformOrigin: '50% 50%' }}>
          <Phone width={L.w}>
            <SellScreen qty={{}} />
          </Phone>
        </div>
      </div>
      <div style={{ position: 'absolute', inset: 0, transformOrigin: `${L.cx}px ${L.cy + L.lift}px`, transform: `scaleY(${up}) scale(${0.9 + 0.1 * up})` }}>
        <World bare columns={false} people={false} t={FREEZE + 40 + frame} cold={0} yaw={-14 + ease(frame, 0, 140, 0, 12, easeInOut)} width={L.shop} cx={L.cx} ground={L.cy + L.lift} />
      </div>
      {L.tags.map((tag, i) => (
        <Tag key={i} {...tag} at={16 + i * 5} label={['Vente', 'Stock · Riz 5 kg', 'Espèces', 'Reçu'][i]!} value={[`+ ${francs(TOTAL)}`, formatNumber(stockSold.riz!), francs(10000), 'Imprimé'][i]!} color={[c3.terracotta, c3.teal, c3.gold, c3.cacao][i]!} />
      ))}
      <div style={{ position: 'absolute', ...L0.title }}>
        <div style={{ position: 'absolute', inset: 0 }}><Say text="Une caisse dans *votre poche.*" start={4} exit={short ? 40 : 44} size={L0.size} color={c3.ink} accent={c3.accentOnWarm} /></div>
        {short ? null : <div style={{ position: 'absolute', inset: 0 }}><Say text="Simple. Accessible. *Fiable.*" start={57} exit={87} stagger={6} size={L0.size} color={c3.ink} accent={c3.accentOnWarm} /></div>}
        {frame >= free - 2 ? (
          <div style={{ position: 'absolute', inset: 0 }}>
            <Say text="Commencez *gratuitement.*" start={free} size={L0.size} color={c3.ink} accent={c3.accentOnWarm} />
            <div style={{ marginTop: 22, fontFamily: fonts.app, fontSize: L0.size * 0.34, fontWeight: 500, color: c3.cacao, opacity: ease(frame, free + 10, free + 20) }}>Formule Découverte gratuite · formules payantes disponibles</div>
          </div>
        ) : null}
      </div>
      <Grain opacity={0.07} />
    </AbsoluteFill>
  );
};

/* 7 — Appel à l'action : les barres tombent, le téléphone reste */
export const SETTLED = 60;
export const SceneCta: React.FC = () => {
  const frame = useCurrentFrame();
  const L = useLayout3().cta;
  const levels = [0, 1, 2, 3].map((i) => 1 - 0.93 * ease(frame, 6 + (3 - i) * 5, 13 + (3 - i) * 5, 0, 1, easeIn));
  const thud = frame > 27 && frame < 36 ? Math.sin((frame - 27) * 1.6) * 5 * (1 - (frame - 27) / 9) : 0;
  return (
    <AbsoluteFill style={{ background: `linear-gradient(180deg, ${c3.sky} 0%, ${c3.sky} 40%, ${c3.skyDeep} 100%)` }}>
      <div style={{ position: 'absolute', left: L.phone.cx - L.sun / 2, top: L.ground - L.sun * 0.86, width: L.sun, height: L.sun, borderRadius: '50%', background: c3.sun }} />
      <BigColumns levels={levels} ground={L.ground} cols={L.cols} cold={ease(frame, 6, 28)} />
      <div style={{ position: 'absolute', left: 0, right: 0, top: L.ground, bottom: 0, background: `linear-gradient(180deg, ${c3.cacao}, ${c3.cacaoDeep})` }} />
      <div style={{ position: 'absolute', left: L.phone.cx - L.phone.w / 2, top: L.ground - phoneH(L.phone.w) + 22 + thud }}>
        <Phone width={L.phone.w}><SellOff qty={{ eau: 2, riz: 1 }} /></Phone>
      </div>
      <div style={{ position: 'absolute', ...L.claim }}>
        <Say text="Le réseau s’arrête." start={2} size={L.s1} color={c3.ink} accent={c3.ink} align={L.align} weight={700} />
        <Say text="*Pas votre commerce.*" start={24} stagger={2} size={L.s2} color={c3.ink} accent={c3.accentOnWarm} align={L.align} style={{ marginTop: 10 }} />
      </div>
      <div style={{ position: 'absolute', ...L.block, display: 'flex', flexDirection: 'column', alignItems: L.align === 'center' ? 'center' : 'flex-start', gap: L.gap }}>
        <Lockup start={34} size={L.logo} />
        <Say text="Téléchargez maintenant." start={38} stagger={2} size={L.s3} color={c3.cream} accent={c3.accentOnCold} align={L.align} weight={760} />
        <StoreBadges height={L.badge} start={40} />
      </div>
      <Grain opacity={0.06} />
    </AbsoluteFill>
  );
};

export const SCENES = [
  { key: 'activity', C: SceneActivity },
  { key: 'cut', C: SceneCut },
  { key: 'reveal', C: SceneReveal },
  { key: 'sell', C: SceneSell },
  { key: 'sync', C: SceneSync },
  { key: 'pocket', C: ScenePocket },
  { key: 'cta', C: SceneCta },
] as const satisfies readonly { key: keyof typeof T; C: React.FC }[];
