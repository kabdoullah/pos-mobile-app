/**
 * Les huit scènes du film. Chaque scène s'adapte au format (vertical 9:16 ou
 * horizontal 16:9) via `useFormat()`. Minutage : src/config/timeline.json.
 */
import React from 'react';
import { AbsoluteFill, useCurrentFrame, useVideoConfig } from 'remotion';
import { cashDay, copy, heroSale, heroSaleTotal, productById } from '../config/content';
import { actions, TRANSITION } from '../config/timeline';
import { app, brand, fonts, springs } from '../config/theme';
import { ease, easeInOut, popStyle, springAt, useFormat, type Format } from '../lib/motion';
import { PhoneStage, type CamKey } from '../components/Phone';
import { Backdrop, Headline, StatusDot, Tap } from '../components/primitives';
import {
  ChatBubble,
  Handwriting,
  Label,
  Lockup,
  NetworkPill,
  NotebookPage,
  StepTrack,
  StoreBadges,
  ThermalPrinter,
  type NetState,
} from '../components/Showcase';
import {
  CASH,
  CashScreen,
  CHECKOUT,
  CheckoutScreen,
  CloseCashScreen,
  Push,
  Rise,
  SaleDoneSheet,
  ScannerScreen,
  SELL,
  SellScreen,
  SHEET,
  StockScreen,
  STOCK,
  type SyncState,
} from '../screens/AppScreens';

/* ------------------------------------------------------------------ */
/* Mise en page commune                                                */
/* ------------------------------------------------------------------ */

const layout = (f: Format) =>
  f.vertical
    ? { x: 90, top: 250, col: 900, title: 92, sub: 52, phoneW: 560, ax: 540, ay: 1210 }
    : { x: 130, top: 270, col: 760, title: 76, sub: 42, phoneW: 410, ax: 1430, ay: 540 };

/** Entrée d'une scène par-dessus la précédente. */
const Enter: React.FC<{ kind: 'wipe' | 'circle' | 'fade'; origin?: { x: number; y: number }; children: React.ReactNode }> = ({
  kind,
  origin,
  children,
}) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const p = ease(frame, 0, TRANSITION, 0, 1, easeInOut);
  if (kind === 'fade') return <AbsoluteFill style={{ opacity: p }}>{children}</AbsoluteFill>;
  if (kind === 'circle') {
    const o = origin ?? { x: width / 2, y: height / 2 };
    const r = Math.hypot(Math.max(o.x, width - o.x), Math.max(o.y, height - o.y));
    return <AbsoluteFill style={{ clipPath: p >= 1 ? undefined : `circle(${p * r}px at ${o.x}px ${o.y}px)` }}>{children}</AbsoluteFill>;
  }
  const edge = (1 - p) * height;
  return (
    <AbsoluteFill>
      <AbsoluteFill style={{ clipPath: p >= 1 ? undefined : `inset(${edge}px 0 0 0)`, transform: `translateY(${(1 - p) * 120}px)` }}>
        {children}
      </AbsoluteFill>
      {p > 0 && p < 1 ? <div style={{ position: 'absolute', left: 0, right: 0, top: edge - 6, height: 12, background: brand.gold }} /> : null}
    </AbsoluteFill>
  );
};

/** Bandeau du haut (vertical) : le téléphone passe dessous lors des rapprochements. */
const TopBand: React.FC<{ color: string; height: number }> = ({ color, height }) => (
  <div
    style={{
      position: 'absolute',
      left: 0,
      right: 0,
      top: 0,
      height,
      background: `linear-gradient(180deg, ${color} 0%, ${color} calc(100% - 90px), ${color}00 100%)`,
    }}
  />
);

/* ------------------------------------------------------------------ */
/* 1. Accroche — le cahier                                             */
/* ------------------------------------------------------------------ */

export const SceneHook: React.FC = () => {
  const frame = useCurrentFrame();
  const f = useFormat();
  const a = actions.hook;
  const v = f.vertical;
  const lineGap = v ? 204 : 120;
  const firstLine = v ? 760 : 300;
  const size = v ? 92 : 70;
  const rows = v ? [760, 964, 1168, 1372] : [420, 540, 660, 780];
  const left = v ? 190 : 1010;
  const right = v ? 110 : 140;
  const fade = ease(frame, a.clear, a.clear + 12, 1, 0);
  const zoom = ease(frame, 0, 140, 1, 1.05, (t) => t);
  const entries: [string, string][] = [
    ['Riz 5 kg', '4 500'],
    ['Huile 1 L', '1 500'],
    ['Sucre', '1 000'],
  ];
  const w = a.write;
  const swoosh = ease(frame, a.punch + 14, a.punch + 28, 0, 1, easeInOut);
  return (
    <AbsoluteFill style={{ backgroundColor: '#FBF7EE' }}>
      <AbsoluteFill style={{ transform: `scale(${zoom}) rotate(${ease(frame, 0, 140, -0.6, 0)}deg)`, transformOrigin: '50% 60%' }}>
        <NotebookPage width={f.width} height={f.height} firstLine={firstLine} lineGap={lineGap} marginX={v ? 150 : 960}>
          <div style={{ opacity: fade }}>
            {entries.map(([label, amount], i) => (
              <React.Fragment key={label}>
                <Handwriting text={label} at={w[i] ?? 0} size={size} style={{ left, top: (rows[i] ?? 0) - size * 0.95 }} />
                <Handwriting text={amount} at={(w[i] ?? 0) + 7} dur={8} size={size} style={{ right, top: (rows[i] ?? 0) - size * 0.95 }} />
              </React.Fragment>
            ))}
            <Handwriting text="Total =" at={w[3] ?? 40} size={size} style={{ left, top: (rows[3] ?? 0) - size * 0.95 }} />
            <Handwriting
              text="7 300"
              at={(w[3] ?? 40) + 8}
              dur={8}
              size={size}
              strikeAt={a.scratch}
              style={{ left: left + size * 3.4, top: (rows[3] ?? 0) - size * 0.95 }}
            />
            <Handwriting
              text="7 000 ?"
              at={a.rewrite}
              dur={10}
              size={size}
              color="#C0392B"
              style={{ right, top: (rows[3] ?? 0) - size * 1.05, transform: 'rotate(-4deg)' }}
            />
          </div>
        </NotebookPage>
      </AbsoluteFill>
      <div style={{ position: 'absolute', left: v ? 90 : 130, top: v ? 250 : 300, width: v ? 900 : 780 }}>
        <Headline text={copy.hook.lead} start={-40} size={v ? 88 : 72} color={brand.ink} exit={a.clear + 4} />
        <div style={{ position: 'relative', marginTop: v ? 8 : 6, display: 'inline-block' }}>
          <Headline text={copy.hook.punch} start={a.punch} size={v ? 112 : 96} stagger={3} color={brand.ink} accentColor={app.actionText} exit={a.clear + 8} />
          <svg
            width={v ? 400 : 340}
            height={40}
            viewBox="0 0 560 40"
            style={{ position: 'absolute', left: v ? 400 : 345, bottom: v ? -14 : -12, overflow: 'visible', opacity: fade }}
          >
            <path
              d="M6 26 C 120 8, 300 6, 552 20"
              stroke={brand.gold}
              strokeWidth={14}
              fill="none"
              strokeLinecap="round"
              pathLength={1}
              strokeDasharray={1}
              strokeDashoffset={1 - swoosh}
            />
          </svg>
        </div>
      </div>
    </AbsoluteFill>
  );
};

/* ------------------------------------------------------------------ */
/* 2. Révélation — Ma Caisse                                           */
/* ------------------------------------------------------------------ */

export const SceneReveal: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = useFormat();
  const v = f.vertical;
  const a = actions.reveal;
  const L = layout(f);
  const keys: CamKey[] = v
    ? [
        { at: 0, scale: 2.056, fx: 206, fy: 382.6 },
        { at: a.zoomOut, scale: 1, fx: 206, fy: 330, dur: 34 },
      ]
    : [
        { at: 0, scale: 1.651, fx: 206, fy: 378 },
        { at: a.zoomOut, scale: 1, fx: 206, fy: 446, dur: 34 },
      ];
  const discover = springAt(frame, fps, a.discover, springs.soft);
  return (
    <Enter kind="fade">
      <Backdrop color={brand.cacaoDeep} discs={[{ x: v ? 540 : 1430, y: v ? 1300 : 560, r: v ? 620 : 520, color: brand.cacaoGlow }]}>
        <PhoneStage width={L.phoneW} x={L.ax} y={L.ay} keys={keys}>
          <SellScreen qty={{}} />
        </PhoneStage>
        <div
          style={{
            position: 'absolute',
            left: v ? 0 : 130,
            right: v ? 0 : undefined,
            top: v ? 250 : 300,
            display: 'flex',
            flexDirection: 'column',
            alignItems: v ? 'center' : 'flex-start',
            gap: v ? 26 : 30,
          }}
        >
          <div style={{ fontFamily: fonts.sans, fontSize: v ? 50 : 44, fontWeight: 500, color: brand.cream, opacity: 0.82, ...popStyle(discover, 24) }}>
            {copy.reveal.discover}
          </div>
          <Lockup start={a.logo} size={150} textStart={a.wordmark} />
          <div style={{ display: 'flex', flexDirection: v ? 'row' : 'column', gap: v ? 16 : 0, marginTop: v ? 6 : 14 }}>
            {copy.reveal.tagline.map((t, i) => (
              <Headline key={t} text={t} start={a.tagline + i * 10} size={v ? 50 : 52} weight={500} color={brand.gold} tracking={-0.01} />
            ))}
          </div>
        </div>
      </Backdrop>
    </Enter>
  );
};

/* ------------------------------------------------------------------ */
/* 3. Vente                                                            */
/* ------------------------------------------------------------------ */

export const SceneSale: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = useFormat();
  const v = f.vertical;
  const L = layout(f);
  const a = actions.sale;
  const qty: Record<string, number> = {};
  if (frame >= a.tapHuile + 2) qty.huile = 1;
  if (frame >= a.scannerOut + 6) qty.sucre = 1;
  if (frame >= a.tapEau1 + 2) qty.eau = 1;
  if (frame >= a.tapEau2 + 2) qty.eau = 2;
  const flash =
    frame >= a.tapEau1 ? { id: 'eau', at: a.tapEau1 } : frame >= a.scannerOut ? { id: 'sucre', at: a.scannerOut + 6 } : { id: 'huile', at: a.tapHuile };
  const scannerOut = ease(frame, a.scannerOut, a.scannerOut + 10, 0, 1, easeInOut);
  const sell = <SellScreen qty={qty} flash={flash} pressEncaisser={a.tapEncaisser} />;
  const withScanner =
    frame < a.scannerOut ? (
      <Rise at={a.scannerIn} from={sell} to={<ScannerScreen detectAt={a.beep} />} dur={10} />
    ) : (
      <>
        {sell}
        {scannerOut < 1 ? (
          <div style={{ position: 'absolute', inset: 0, transform: `translateY(${scannerOut * 100}%)` }}>
            <ScannerScreen detectAt={a.beep} />
          </div>
        ) : null}
      </>
    );
  const checkout = <CheckoutScreen lines={heroSale.lines} received={heroSale.received} chipAt={a.tap5000} pressValider={a.tapValider} />;
  const keys: CamKey[] = [
    { at: 0, scale: 1, fx: 206, fy: 430 },
    { at: 6, scale: 1.32, fx: 206, fy: 330, dur: 14 },
    { at: 28, scale: 1.4, fx: 250, fy: 190, dur: 10 },
    { at: a.scannerIn, scale: 1.08, fx: 206, fy: 420, dur: 12 },
    { at: a.scannerOut, scale: 1.32, fx: 206, fy: 400, dur: 14 },
    { at: 108, scale: 1.3, fx: 230, fy: 690, dur: 12 },
    { at: a.checkoutIn, scale: 1.02, fx: 206, fy: 470, dur: 14 },
    { at: 134, scale: 1.32, fx: 206, fy: 730, dur: 10 },
    { at: a.sheetIn - 2, scale: 1.1, fx: 206, fy: 610, dur: 14 },
  ];
  const beats = copy.sale.beats;
  const beatAt = [a.simple, a.rapide, a.efficace];
  return (
    <Enter kind="wipe">
      <Backdrop color={brand.paper} discs={[{ x: v ? 540 : 1430, y: v ? 1250 : 540, r: v ? 560 : 470, color: '#F3E6D8' }]}>
        <PhoneStage width={L.phoneW} x={L.ax} y={L.ay} keys={keys}>
          <Push at={a.checkoutIn} from={withScanner} to={checkout} />
          <SaleDoneSheet at={a.sheetIn} total={heroSaleTotal} change={heroSale.received - heroSaleTotal} />
          <Tap x={SELL.plusX} y={SELL.rowCenter(1)} at={a.tapHuile} />
          <Tap x={SELL.scanner.x} y={SELL.scanner.y} at={a.tapScanner} />
          <Tap x={SELL.plusX} y={SELL.rowCenter(0)} at={a.tapEau1} />
          <Tap x={SELL.stepperPlusX} y={SELL.rowCenter(0)} at={a.tapEau2} />
          <Tap x={SELL.encaisser.x} y={SELL.encaisser.y} at={a.tapEncaisser} />
          <Tap x={CHECKOUT.chip5000.x} y={CHECKOUT.chip5000.y} at={a.tap5000} />
          <Tap x={CHECKOUT.valider.x} y={CHECKOUT.valider.y} at={a.tapValider} />
        </PhoneStage>
        {v ? <TopBand color={brand.paper} height={560} /> : null}
        <div style={{ position: 'absolute', left: L.x, top: L.top, width: L.col }}>
          <Headline text={copy.sale.title} start={a.title} size={L.title} exit={a.simple - 8} />
        </div>
        <div style={{ position: 'absolute', left: L.x, top: L.top, width: L.col, display: 'flex', flexWrap: 'wrap', columnGap: L.title * 0.3 }}>
          {beats.map((b, i) => {
            const p = springAt(frame, fps, beatAt[i] ?? 0, springs.pop);
            return (
              <div
                key={b}
                style={{
                  fontFamily: fonts.sans,
                  fontWeight: 600,
                  fontSize: L.title * 1.12,
                  letterSpacing: '-0.03em',
                  lineHeight: 1.08,
                  color: i === beats.length - 1 ? app.actionText : brand.ink,
                  opacity: Math.min(1, Math.max(0, p * 1.5)),
                  transform: `translateY(${(1 - p) * 50}px) scale(${0.9 + 0.1 * p})`,
                  transformOrigin: 'left bottom',
                }}
              >
                {b}
              </div>
            );
          })}
        </div>
      </Backdrop>
    </Enter>
  );
};

/* ------------------------------------------------------------------ */
/* 4. Stock                                                            */
/* ------------------------------------------------------------------ */

export const SceneStock: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = useFormat();
  const v = f.vertical;
  const L = layout(f);
  const a = actions.stock;
  const sugar = productById('sucre');
  const from = sugar.stock ?? 5;
  const keys: CamKey[] = [
    { at: 0, scale: 1, fx: 206, fy: 446 },
    { at: 10, scale: 1.3, fx: 206, fy: STOCK.rowCenter(5) - 60, dur: 18 },
    { at: a.popOut, scale: 1.05, fx: 206, fy: 420, dur: 16 },
  ];
  const pop = springAt(frame, fps, a.popOut, springs.soft);
  const dim = ease(frame, a.popOut, a.popOut + 12, 0, 0.35);
  return (
    <Enter kind="circle" origin={v ? { x: 540, y: 1260 } : { x: 1430, y: 560 }}>
      <Backdrop color={brand.cacaoDeep} discs={[{ x: v ? 540 : 1430, y: v ? 1300 : 560, r: v ? 600 : 500, color: brand.cacaoGlow }]}>
        <PhoneStage width={L.phoneW} x={L.ax} y={L.ay} keys={keys}>
          <StockScreen sugar={{ from, to: from - 1, at: a.decrement }} lowAt={a.lowStock} />
          <div style={{ position: 'absolute', inset: 0, background: `rgba(20,12,8,${dim})`, zIndex: 80 }} />
        </PhoneStage>
        {v ? <TopBand color={brand.cacaoDeep} height={560} /> : null}
        <div style={{ position: 'absolute', left: L.x, top: L.top, width: L.col }}>
          <Headline text={copy.stock.title} start={a.title} size={L.title} color={brand.cream} accentColor={brand.gold} />
          <div style={{ marginTop: v ? 22 : 26 }}>
            <Headline text={copy.stock.subtitle} start={a.subtitle} size={L.sub} weight={500} color={brand.gold} tracking={-0.01} />
          </div>
        </div>
        {/* La ligne du produit « sort » du téléphone */}
        <div
          style={{
            position: 'absolute',
            left: v ? 90 : 820,
            top: v ? 1040 : 640,
            width: v ? 900 : 640,
            opacity: Math.min(1, Math.max(0, pop * 1.6)),
            transform: `translateY(${(1 - pop) * 120}px) scale(${0.9 + 0.1 * pop}) rotate(${(1 - pop) * 3 - 1.2}deg)`,
          }}
        >
          <div
            style={{
              background: app.surface,
              borderRadius: 26,
              padding: v ? '34px 40px' : '28px 32px',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              boxShadow: '0 40px 80px -24px rgba(0,0,0,0.55)',
              fontFamily: fonts.sans,
              color: app.textPrimary,
            }}
          >
            <div>
              <div style={{ fontSize: v ? 44 : 34, fontWeight: 600, letterSpacing: '-0.01em' }}>{sugar.name}</div>
              <div style={{ marginTop: 12 }}>
                <StatusDot color={app.warning} label="Stock bas" size={v ? 36 : 28} />
              </div>
            </div>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontSize: v ? 84 : 64, fontWeight: 600, lineHeight: 1 }}>{from - 1}</div>
              <div style={{ fontSize: v ? 28 : 22, color: app.textSecondary }}>en stock</div>
            </div>
          </div>
        </div>
      </Backdrop>
    </Enter>
  );
};

/* ------------------------------------------------------------------ */
/* 5. Caisse                                                           */
/* ------------------------------------------------------------------ */

export const SceneCash: React.FC = () => {
  const f = useFormat();
  const v = f.vertical;
  const L = layout(f);
  const a = actions.cash;
  const salesAfter = cashDay.cashSalesBefore + heroSaleTotal;
  const keys: CamKey[] = [
    { at: 0, scale: 1, fx: 206, fy: 446 },
    { at: 8, scale: 1.32, fx: 206, fy: 300, dur: 16 },
    { at: a.close - 14, scale: 1.25, fx: 206, fy: 720, dur: 10 },
    { at: a.close + 2, scale: 1.08, fx: 206, fy: 440, dur: 14 },
    { at: a.gap - 6, scale: 1.34, fx: 206, fy: 560, dur: 14 },
  ];
  return (
    <Enter kind="wipe">
      <Backdrop color={brand.paper} discs={[{ x: v ? 540 : 1430, y: v ? 1320 : 560, r: v ? 560 : 470, color: '#F3E6D8' }]}>
        <PhoneStage width={L.phoneW} x={L.ax} y={v ? L.ay + 70 : L.ay} keys={keys}>
          <Push
            at={a.close}
            from={<CashScreen saleAt={a.sale} amount={heroSaleTotal} pressClose={a.close - 6} />}
            to={<CloseCashScreen at={a.close} gapAt={a.gap} sales={salesAfter} />}
          />
          <Tap x={CASH.close.x} y={CASH.close.y} at={a.close - 6} />
        </PhoneStage>
        {v ? <TopBand color={brand.paper} height={700} /> : null}
        <div style={{ position: 'absolute', left: L.x, top: L.top, width: L.col }}>
          <Headline text={copy.cash.title} start={a.title} size={v ? 84 : L.title} />
          <div style={{ marginTop: v ? 36 : 40 }}>
            <StepTrack steps={copy.cash.steps} activeAt={[a.open, a.sale, a.close, a.gap]} size={v ? 32 : 30} />
          </div>
        </div>
      </Backdrop>
    </Enter>
  );
};

/* ------------------------------------------------------------------ */
/* 6. Reçus                                                            */
/* ------------------------------------------------------------------ */

export const SceneReceipt: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = useFormat();
  const v = f.vertical;
  const a = actions.receipt;
  const bubble = springAt(frame, fps, a.bubble, springs.soft);
  const printerLabel = ease(frame, a.printStart + 6, a.printStart + 18, 0, 1);
  // L'imprimante s'efface quand le reçu part sur WhatsApp.
  const printerAway = ease(frame, a.tapWhatsApp, a.tapWhatsApp + 12, 0, 1, easeInOut);
  const phone = v ? { w: 470, x: 320, y: 1180 } : { w: 380, x: 1540, y: 560 };
  const printer = v ? { left: 600, top: 1180, scale: 0.98 } : { left: 900, top: 760, scale: 0.8 };
  const keys: CamKey[] = [
    { at: 0, scale: 1, fx: 206, fy: 560, rotate: -3 },
    { at: 10, scale: 1.12, fx: 206, fy: 650, rotate: -3, dur: 12 },
    { at: a.tapWhatsApp - 12, scale: 1.12, fx: 206, fy: 700, rotate: -3, dur: 10 },
  ];
  return (
    <Enter kind="circle" origin={v ? { x: 540, y: 1100 } : { x: 960, y: 540 }}>
      <Backdrop color={brand.cacaoDeep} discs={[{ x: v ? 800 : 1100, y: v ? 1200 : 520, r: v ? 520 : 460, color: brand.cacaoGlow }]}>
        <PhoneStage width={phone.w} x={phone.x} y={phone.y} keys={keys}>
          <CheckoutScreen lines={heroSale.lines} received={heroSale.received} chipAt={-40} />
          <SaleDoneSheet at={-40} total={heroSaleTotal} change={heroSale.received - heroSaleTotal} pressPrint={a.tapPrint} pressWhatsApp={a.tapWhatsApp} />
          <Tap x={SHEET.print.x} y={SHEET.print.y} at={a.tapPrint} />
          <Tap x={SHEET.whatsapp.x} y={SHEET.whatsapp.y} at={a.tapWhatsApp} />
        </PhoneStage>
        <div
          style={{
            position: 'absolute',
            left: printer.left,
            top: printer.top,
            width: 380,
            opacity: 1 - printerAway,
            transform: `translateY(${printerAway * 160}px) scale(${printer.scale * (1 - 0.1 * printerAway)})`,
            transformOrigin: '50% 0',
          }}
        >
          <ThermalPrinter printStart={a.printStart} printEnd={a.printEnd} />
          <div style={{ marginTop: 26, display: 'flex', justifyContent: 'center', opacity: printerLabel }}>
            <Label icon="bluetooth" size={30}>
              {copy.receipt.print}
            </Label>
          </div>
        </div>
        <div
          style={{
            position: 'absolute',
            left: v ? 430 : 900,
            top: v ? 900 : 300,
            opacity: Math.min(1, Math.max(0, bubble * 1.5)),
            transform: `translateY(${(1 - bubble) * 140}px) scale(${0.92 + 0.08 * bubble})`,
          }}
        >
          <div style={{ marginBottom: 16 }}>
            <Label icon="message" color={brand.gold} size={v ? 32 : 28}>
              {copy.receipt.whatsapp}
            </Label>
          </div>
          <ChatBubble width={v ? 510 : 440} fontSize={v ? 24 : 19} />
        </div>
        {v ? <TopBand color={brand.cacaoDeep} height={620} /> : null}
        <div style={{ position: 'absolute', left: v ? 90 : 130, top: v ? 250 : 120, width: v ? 900 : 720 }}>
          <Headline text={copy.receipt.title} start={a.title} size={v ? 88 : 68} color={brand.cream} accentColor={brand.gold} />
        </div>
      </Backdrop>
    </Enter>
  );
};

/* ------------------------------------------------------------------ */
/* 7. Hors ligne                                                       */
/* ------------------------------------------------------------------ */

export const SceneOffline: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = useFormat();
  const v = f.vertical;
  const L = layout(f);
  const a = actions.offline;
  const offline = frame >= a.drop && frame < a.back;
  const off = ease(frame, a.drop, a.drop + 10, 0, 1) * ease(frame, a.back, a.back + 16, 1, 0);
  const net: NetState = frame < a.drop ? 'online' : frame < a.back ? 'offline' : frame < a.synced ? 'syncing' : 'synced';
  const sync: SyncState = frame < a.drop ? 'ok' : frame < a.back ? 'offline' : frame < a.synced ? 'syncing' : 'ok';
  const qty: Record<string, number> = frame >= a.tapPlus + 2 ? { eau: 1 } : {};
  const pill = springAt(frame, fps, a.drop, springs.pop);
  const synced = springAt(frame, fps, a.synced - 6, springs.soft);
  const eau = productById('eau');
  const keys: CamKey[] = [
    { at: 0, scale: 1, fx: 206, fy: 446 },
    { at: 8, scale: 1.25, fx: 206, fy: 300, dur: 14 },
    { at: a.tapEncaisser - 8, scale: 1.22, fx: 220, fy: 600, dur: 10 },
    { at: a.checkoutIn + 2, scale: 1.25, fx: 206, fy: 720, dur: 10 },
    { at: a.saved, scale: 1.12, fx: 206, fy: 560, dur: 14 },
  ];
  return (
    <Enter kind="wipe">
      <AbsoluteFill style={{ filter: `saturate(${1 - 0.8 * off})` }}>
        <Backdrop color={brand.paper} discs={[{ x: v ? 540 : 1430, y: v ? 1320 : 560, r: v ? 560 : 470, color: '#F3E6D8' }]}>
          <PhoneStage width={L.phoneW} x={L.ax} y={v ? L.ay + 90 : L.ay} keys={keys}>
            <Push
              at={a.checkoutIn}
              from={<SellScreen qty={qty} sync={sync} online={!offline} flash={{ id: 'eau', at: a.tapPlus }} pressEncaisser={a.tapEncaisser} />}
              to={<CheckoutScreen lines={[{ id: 'eau', qty: 1 }]} received={eau.price} chipAt={a.tapExact} chipIndex={0} pressValider={a.tapValider} />}
            />
            <SaleDoneSheet at={a.saved} total={eau.price} change={0} pending syncedAt={a.synced} receiptNumber={129} />
            <Tap x={SELL.plusX} y={SELL.rowCenter(0)} at={a.tapPlus} />
            <Tap x={SELL.encaisser.x} y={SELL.encaisser.y} at={a.tapEncaisser} />
            <Tap x={CHECKOUT.chipExact.x} y={CHECKOUT.chipExact.y} at={a.tapExact} />
            <Tap x={CHECKOUT.valider.x} y={CHECKOUT.valider.y} at={a.tapValider} />
          </PhoneStage>
          {v ? <TopBand color={brand.paper} height={820} /> : null}
        </Backdrop>
      </AbsoluteFill>
      <div style={{ position: 'absolute', left: L.x, top: L.top, width: L.col }}>
        <Headline text={copy.offline.title} start={a.title} size={L.title} accentColor={app.actionText} />
        <div style={{ marginTop: v ? 22 : 24 }}>
          <Headline text={copy.offline.subtitle} start={a.subtitle} size={L.sub} weight={500} color={brand.ink} tracking={-0.01} />
        </div>
        <div style={{ marginTop: 36, display: 'flex', alignItems: 'center', gap: 24, flexWrap: 'wrap' }}>
          <div style={{ transform: `scale(${0.86 + 0.14 * pill})`, transformOrigin: 'left center' }}>
            <NetworkPill state={net} size={v ? 38 : 32} />
          </div>
          <div
            style={{
              fontFamily: fonts.sans,
              fontSize: v ? 30 : 26,
              fontWeight: 500,
              color: app.textSecondary,
              opacity: Math.min(1, Math.max(0, synced * 1.4)),
              transform: `translateY(${(1 - synced) * 16}px)`,
            }}
          >
            {copy.offline.synced}
          </div>
        </div>
      </div>
    </Enter>
  );
};

/* ------------------------------------------------------------------ */
/* 8. Appel à l'action                                                 */
/* ------------------------------------------------------------------ */

export const SceneCta: React.FC = () => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = useFormat();
  const v = f.vertical;
  const a = actions.cta;
  const phone = springAt(frame, fps, a.phone, springs.soft);
  const dl = springAt(frame, fps, a.download, springs.soft);
  const sig = springAt(frame, fps, a.signature, springs.soft);
  const keys: CamKey[] = [{ at: 0, scale: 1, fx: 206, fy: v ? 160 : 446, rotate: v ? -6 : -7 }];
  return (
    <Enter kind="circle" origin={v ? { x: 540, y: 960 } : { x: 960, y: 540 }}>
      <Backdrop color={brand.cacaoDeep} discs={[{ x: v ? 540 : 1450, y: v ? 1700 : 560, r: v ? 700 : 520, color: brand.cacaoGlow }]}>
        <div style={{ position: 'absolute', inset: 0, transform: `translateY(${(1 - phone) * (v ? 500 : 700)}px)` }}>
          <PhoneStage width={v ? 560 : 420} x={v ? 560 : 1450} y={v ? 1420 : 560} keys={keys}>
            <SellScreen qty={{}} />
          </PhoneStage>
        </div>
        <div
          style={{
            position: 'absolute',
            left: v ? 0 : 130,
            right: v ? 0 : undefined,
            top: v ? 250 : 150,
            width: v ? undefined : 900,
            display: 'flex',
            flexDirection: 'column',
            alignItems: v ? 'center' : 'flex-start',
          }}
        >
          <Headline text={copy.cta.tagline} start={a.tagline} size={v ? 74 : 64} color={brand.cream} align={v ? 'center' : 'left'} maxWidth={v ? 900 : 860} />
          <div style={{ marginTop: v ? 54 : 44 }}>
            <Lockup start={a.logo} size={v ? 120 : 110} textStart={a.wordmark} />
          </div>
          <div
            style={{
              marginTop: v ? 54 : 44,
              display: 'flex',
              flexDirection: v ? 'column' : 'row',
              alignItems: 'center',
              gap: v ? 18 : 20,
              ...popStyle(dl, 30),
            }}
          >
            <span
              style={{
                fontFamily: fonts.sans,
                fontWeight: 600,
                fontSize: v ? 36 : 30,
                color: brand.cacaoDeep,
                background: brand.gold,
                borderRadius: 40,
                padding: v ? '8px 26px' : '6px 20px',
              }}
            >
              {copy.cta.free}
            </span>
            <span style={{ fontFamily: fonts.sans, fontWeight: 500, fontSize: v ? 42 : 36, color: brand.cream, whiteSpace: 'nowrap' }}>{copy.cta.download}</span>
          </div>
          <div style={{ marginTop: v ? 40 : 36 }}>
            <StoreBadges height={v ? 96 : 84} start={a.badges} />
          </div>
          <div
            style={{
              marginTop: v ? 48 : 46,
              fontFamily: fonts.sans,
              fontWeight: 500,
              fontSize: v ? 36 : 32,
              color: brand.gold,
              letterSpacing: '-0.005em',
              whiteSpace: 'nowrap',
              ...popStyle(sig, 20),
            }}
          >
            {copy.cta.signature}
          </div>
        </div>
      </Backdrop>
    </Enter>
  );
};
