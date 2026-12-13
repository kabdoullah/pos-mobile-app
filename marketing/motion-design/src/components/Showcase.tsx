/**
 * Objets de mise en scène : logo animé, badges des stores, imprimante et
 * ticket thermique, bulle de message, cahier de l'accroche, indicateur réseau.
 */
import React from 'react';
import { Img, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { demoStore, formatNumber, heroSale, heroSaleTotal, productById } from '../config/content';
import { app, brand, fonts, springs } from '../config/theme';
import { ease, easeInOut, springAt } from '../lib/motion';
import { Icon, StatusDot } from './primitives';

/* ------------------------------------------------------------------ */
/* Logo : la caisse enregistreuse de l'icône, redessinée en vectoriel   */
/* ------------------------------------------------------------------ */

/**
 * Pictogramme de l'icône officielle (grille 512). `start` = image de début
 * de la construction ; négatif = logo déjà construit.
 */
export const AnimatedLogo: React.FC<{ size: number; start: number; tile?: boolean }> = ({ size, start, tile = true }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const f = frame - start;
  const sp = (at: number, cfg: { damping: number; stiffness: number; mass: number } = springs.pop): number => springAt(f, fps, at, cfg);
  const tileP = sp(0, springs.soft);
  const drawer = sp(2);
  const body = sp(6);
  const receipt = sp(12, springs.soft);
  const flag = sp(18);
  const keyPos = [
    [190, 252, 22],
    [236, 252, 22],
    [281, 252, 22],
    [180, 277, 24],
    [236, 277, 22],
    [290, 277, 24],
  ] as const;
  const bg = brand.cacaoIcon;
  const cream = brand.cream;
  const clipId = `above-body-${size}`;
  return (
    <svg width={size} height={size} viewBox="0 0 512 512" style={{ display: 'block', overflow: 'visible', flexShrink: 0 }}>
      <defs>
        <clipPath id={clipId}>
          <rect x={0} y={0} width={512} height={230} />
        </clipPath>
      </defs>
      {tile ? (
        <rect
          x={0}
          y={0}
          width={512}
          height={512}
          rx={112}
          fill={bg}
          style={{ transformOrigin: '256px 256px', transform: `scale(${0.6 + 0.4 * tileP})`, opacity: Math.min(1, tileP * 2) }}
        />
      ) : null}
      <g clipPath={`url(#${clipId})`}>
        <g style={{ transform: `translateY(${(1 - receipt) * 110}px)` }}>
          <path d="M178 228V140l10.5-9 10.5 9 10.5-9 10.5 9 10.5-9 10.5 9 10.5-9 10.5 9V228z" fill={cream} />
          <rect x={194} y={158} width={46} height={9} fill={bg} />
          <rect x={194} y={181} width={30} height={9} fill={bg} />
        </g>
      </g>
      <g style={{ transformOrigin: '318px 232px', transform: `rotate(${(1 - flag) * -70}deg) scale(${Math.max(0, flag)})` }}>
        <rect x={309} y={200} width={18} height={32} fill={cream} />
        <path d="M284 166L351 150V196L284 210Z" fill={brand.gold} />
      </g>
      <g style={{ transformOrigin: '256px 302px', transform: `translateY(${(1 - body) * -40}px) scale(${0.85 + 0.15 * body})`, opacity: Math.min(1, body * 2) }}>
        <path d="M160 228H352L374 302H138Z" fill={cream} />
        {keyPos.map(([x, y, w], i) => (
          <rect key={i} x={x} y={y} width={w} height={14} fill={bg} style={{ opacity: Math.min(1, sp(9 + i * 1.2) * 1.5) }} />
        ))}
      </g>
      <g style={{ transform: `translateY(${(1 - drawer) * 50}px)`, opacity: Math.min(1, drawer * 2) }}>
        <rect x={142} y={314} width={228} height={62} rx={12} fill={cream} />
        <rect x={222} y={339} width={68} height={12} fill={bg} />
      </g>
    </svg>
  );
};

/** Logo + nom, côte à côte. */
export const Lockup: React.FC<{ start: number; size: number; color?: string; textStart?: number }> = ({
  start,
  size,
  color = brand.cream,
  textStart,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const t = springAt(frame, fps, textStart ?? start + 10, springs.soft);
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: size * 0.22 }}>
      <AnimatedLogo size={size} start={start} />
      <div style={{ overflow: 'hidden', padding: `0 ${size * 0.1}px ${size * 0.1}px 0` }}>
        <div
          style={{
            fontFamily: fonts.sans,
            fontWeight: 600,
            fontSize: size * 0.72,
            letterSpacing: '-0.03em',
            color,
            lineHeight: 1.05,
            transform: `translateX(${(1 - t) * -60}px)`,
            opacity: Math.min(1, t * 1.4),
            whiteSpace: 'nowrap',
          }}
        >
          Ma Caisse
        </div>
      </div>
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Badges officiels (FR)                                               */
/* ------------------------------------------------------------------ */

/** Badges officiels Google Play et App Store, à la même hauteur (règles des deux stores). */
export const StoreBadges: React.FC<{ height: number; start: number; gap?: number }> = ({ height, start, gap = 24 }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const badges = [
    { src: staticFile('badges/google-play-fr.png'), ratio: 646 / 250, alt: 'Disponible sur Google Play' },
    { src: staticFile('badges/app-store-fr.svg'), ratio: 126.50751 / 40, alt: 'Télécharger dans l’App Store' },
  ];
  return (
    <div style={{ display: 'flex', gap, alignItems: 'center' }}>
      {badges.map((b, i) => {
        const p = springAt(frame, fps, start + i * 5, springs.pop);
        return (
          <Img
            key={b.alt}
            src={b.src}
            alt={b.alt}
            style={{
              height,
              width: height * b.ratio,
              transform: `translateY(${(1 - p) * 40}px) scale(${0.85 + 0.15 * p})`,
              opacity: Math.min(1, Math.max(0, p * 1.5)),
            }}
          />
        );
      })}
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Imprimante thermique Bluetooth générique et ticket 58 mm             */
/* ------------------------------------------------------------------ */

const padLine = (left: string, right: string, width = 32): string =>
  `${left}${' '.repeat(Math.max(1, width - left.length - right.length))}${right}`;
const plain = (v: number): string => formatNumber(v).replace(/ /g, ' ');

/** Lignes du ticket, au format de `ReceiptFormatter` (32 colonnes). */
export const receiptLines = (): { text: string; bold?: boolean; center?: boolean }[] => [
  { text: demoStore.name, bold: true, center: true },
  { text: demoStore.city, center: true },
  { text: '' },
  { text: `Date : ${demoStore.date}` },
  { text: `Reçu N° ${String(demoStore.receiptNumber).padStart(6, '0')}` },
  { text: `Vendeur : ${demoStore.seller}` },
  { text: '-'.repeat(32) },
  { text: `${heroSale.lines.length} articles` },
  ...heroSale.lines.flatMap((l) => {
    const p = productById(l.id);
    return [{ text: p.name }, { text: padLine(`  ${l.qty} x ${plain(p.price)}`, plain(p.price * l.qty)) }];
  }),
  { text: '-'.repeat(32) },
  { text: '='.repeat(32) },
  { text: padLine('TOTAL', plain(heroSaleTotal)), bold: true },
  { text: '-'.repeat(32) },
  { text: 'Mode : Espèces' },
  { text: '-'.repeat(32) },
  { text: 'Merci de votre visite !', center: true },
];

const RECEIPT_FONT = 15.5;
const RECEIPT_LINE = Math.round(RECEIPT_FONT * 1.42);
export const RECEIPT_W = 340;
export const RECEIPT_H = receiptLines().length * RECEIPT_LINE + 64;

const TEAR = `polygon(0 0, 100% 0, 100% calc(100% - 8px), ${Array.from(
  { length: 18 },
  (_, i) => `${100 - (i + 0.5) * (100 / 18)}% ${i % 2 === 0 ? '100%' : 'calc(100% - 8px)'}`,
).join(', ')}, 0 calc(100% - 8px))`;

/** Papier du ticket (contenu complet), bord déchiré en bas. */
export const ReceiptPaper: React.FC<{ style?: React.CSSProperties; torn?: boolean }> = ({ style, torn = true }) => (
  <div
    style={{
      width: RECEIPT_W,
      height: RECEIPT_H,
      background: '#FFFEFB',
      padding: '26px 24px 0',
      fontFamily: fonts.mono,
      fontSize: RECEIPT_FONT,
      lineHeight: `${RECEIPT_LINE}px`,
      color: '#1E1E1C',
      whiteSpace: 'pre',
      position: 'relative',
      clipPath: torn ? TEAR : undefined,
      ...style,
    }}
  >
    {receiptLines().map((l, i) => (
      <div key={i} style={{ fontWeight: l.bold ? 700 : 400, textAlign: l.center ? 'center' : 'left' }}>
        {l.text || ' '}
      </div>
    ))}
  </div>
);

/** Imprimante thermique générique ; le ticket sort par le haut entre `printStart` et `printEnd`. */
export const ThermalPrinter: React.FC<{ printStart: number; printEnd: number }> = ({ printStart, printEnd }) => {
  const frame = useCurrentFrame();
  const visible = ease(frame, printStart, printEnd, 0, RECEIPT_H, (t) => t);
  const shake = frame > printStart && frame < printEnd ? Math.sin(frame * 2.7) * 0.8 : 0;
  const led = frame > printStart && frame < printEnd && Math.floor(frame / 3) % 2 === 0;
  return (
    <div style={{ position: 'relative', width: 380, height: 220 }}>
      <div style={{ position: 'absolute', left: (380 - RECEIPT_W) / 2, bottom: 196, width: RECEIPT_W, height: RECEIPT_H, overflow: 'hidden' }}>
        <ReceiptPaper style={{ position: 'absolute', left: 0, top: RECEIPT_H - visible }} torn={frame >= printEnd} />
      </div>
      <div
        style={{
          position: 'absolute',
          left: 0,
          bottom: 0,
          width: 380,
          height: 220,
          borderRadius: 34,
          background: 'linear-gradient(180deg, #3B3C39 0%, #262724 100%)',
          boxShadow: '0 40px 70px -20px rgba(0,0,0,0.55), inset 0 1.5px 0 rgba(255,255,255,0.12)',
          transform: `translateY(${shake}px)`,
        }}
      >
        <div style={{ position: 'absolute', left: 14, right: 14, top: 16, height: 16, borderRadius: 8, background: '#141513' }} />
        <div style={{ position: 'absolute', left: 30, bottom: 34, display: 'flex', alignItems: 'center', gap: 12, color: '#B9BBB3', fontFamily: fonts.sans, fontSize: 19 }}>
          <span style={{ width: 12, height: 12, borderRadius: 6, background: led ? '#4BD07A' : '#2F6B42', boxShadow: led ? '0 0 10px #4BD07A' : undefined }} />
          <Icon name="bluetooth" size={22} color="#B9BBB3" />
          58 mm
        </div>
        <div style={{ position: 'absolute', right: 30, bottom: 30, width: 46, height: 46, borderRadius: 23, background: '#1C1D1B', boxShadow: 'inset 0 1px 0 rgba(255,255,255,0.1)' }} />
      </div>
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Reçu WhatsApp (texte de `receipt_text.dart`) dans une bulle neutre   */
/* ------------------------------------------------------------------ */

/** Lignes du reçu texte ; `*…*` = gras. */
const whatsappLines = (): string[] => [
  `*${demoStore.name}*`,
  '',
  `Reçu n° ${String(demoStore.receiptNumber).padStart(6, '0')}`,
  demoStore.date,
  `Vendeur : ${demoStore.seller}`,
  '',
  ...heroSale.lines.map((l) => {
    const p = productById(l.id);
    return `${p.name} × ${l.qty} : ${formatNumber(p.price * l.qty)} FCFA`;
  }),
  '',
  `*Total : ${formatNumber(heroSaleTotal)} FCFA*`,
  'Paiement : Espèces',
  '',
  'Merci de votre visite !',
];

export const ChatBubble: React.FC<{ width?: number; fontSize?: number }> = ({ width = 470, fontSize = 21 }) => (
  <div
    style={{
      position: 'relative',
      width,
      background: '#FFFFFF',
      borderRadius: '22px 22px 6px 22px',
      padding: '22px 26px 16px',
      fontFamily: fonts.sans,
      fontSize,
      lineHeight: 1.42,
      color: '#1F2421',
      boxShadow: '0 30px 60px -20px rgba(24,14,8,0.5)',
    }}
  >
    {whatsappLines().map((l, i) => {
      const bold = l.startsWith('*') && l.endsWith('*');
      return (
        <div key={i} style={{ fontWeight: bold ? 600 : 400, height: l ? undefined : fontSize * 0.55, whiteSpace: 'nowrap' }}>
          {bold ? l.slice(1, -1) : l}
        </div>
      );
    })}
    <div style={{ display: 'flex', justifyContent: 'flex-end', alignItems: 'center', gap: 6, fontSize: fontSize * 0.72, color: '#7B827D', marginTop: 4 }}>
      09:42
      <svg width={22} height={14} viewBox="0 0 22 14">
        <path d="M1.5 7.5l3.5 3.5L12 3.5M8.5 11l1 0.8L17 3.5" fill="none" stroke="#3E9BD6" strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round" />
      </svg>
    </div>
  </div>
);

/* ------------------------------------------------------------------ */
/* Cahier de l'accroche                                                */
/* ------------------------------------------------------------------ */

/** Page de cahier ligné ; `lineGap` = interligne principal. */
export const NotebookPage: React.FC<{
  width: number;
  height: number;
  firstLine: number;
  lineGap: number;
  children?: React.ReactNode;
  marginX: number;
}> = ({ width, height, firstLine, lineGap, children, marginX }) => {
  const lines: number[] = [];
  for (let y = firstLine % lineGap; y < height; y += lineGap) lines.push(y);
  const small = lineGap / 4;
  const grid: number[] = [];
  for (let y = firstLine % small; y < height; y += small) grid.push(y);
  return (
    <div style={{ position: 'absolute', left: 0, top: 0, width, height, background: '#FBF7EE', overflow: 'hidden' }}>
      {grid.map((y) => (
        <div key={`g${y}`} style={{ position: 'absolute', left: 0, right: 0, top: y, height: 1, background: 'rgba(120,150,190,0.16)' }} />
      ))}
      {lines.map((y) => (
        <div key={y} style={{ position: 'absolute', left: 0, right: 0, top: y, height: 2.5, background: 'rgba(96,130,180,0.55)' }} />
      ))}
      <div style={{ position: 'absolute', top: 0, bottom: 0, left: marginX, width: 3, background: 'rgba(214,92,92,0.55)' }} />
      {children}
    </div>
  );
};

/** Écriture manuscrite qui se trace de gauche à droite ; rature facultative. */
export const Handwriting: React.FC<{
  text: string;
  at: number;
  dur?: number;
  size: number;
  color?: string;
  style?: React.CSSProperties;
  strikeAt?: number;
}> = ({ text, at, dur = 12, size, color = '#25336A', style, strikeAt }) => {
  const frame = useCurrentFrame();
  const p = ease(frame, at, at + dur, 0, 1, (t) => t);
  const strike = strikeAt === undefined ? 0 : ease(frame, strikeAt, strikeAt + 8, 0, 1, easeInOut);
  return (
    <div style={{ position: 'absolute', fontFamily: fonts.hand, fontWeight: 600, fontSize: size, color, whiteSpace: 'nowrap', lineHeight: 1, ...style }}>
      <span style={{ clipPath: `inset(-30% ${(1 - p) * 100}% -30% -5%)`, display: 'inline-block', paddingRight: '0.25em', marginRight: '-0.25em' }}>{text}</span>
      {strike > 0 ? (
        <svg style={{ position: 'absolute', left: -12, top: 0, overflow: 'visible' }} width={10} height={10}>
          <path
            d={`M0 ${size * 0.62} C ${size * 0.8} ${size * 0.3}, ${size * 1.6} ${size * 0.8}, ${size * text.length * 0.47} ${size * 0.42}`}
            stroke="#C0392B"
            strokeWidth={size * 0.075}
            fill="none"
            strokeLinecap="round"
            pathLength={1}
            strokeDasharray={1}
            strokeDashoffset={1 - strike}
          />
        </svg>
      ) : null}
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Indicateur réseau grand format (scène hors ligne)                   */
/* ------------------------------------------------------------------ */

export type NetState = 'online' | 'offline' | 'syncing' | 'synced';

const NET = {
  online: { icon: 'wifi', label: 'En ligne', color: app.success, bg: app.successSubtle },
  offline: { icon: 'wifiOff', label: 'Hors ligne', color: app.warning, bg: app.warningSubtle },
  syncing: { icon: 'sync', label: 'Synchro…', color: app.neutral, bg: '#ECEBE6' },
  synced: { icon: 'check', label: 'À jour', color: app.success, bg: app.successSubtle },
} as const;

export const NetworkPill: React.FC<{ state: NetState; size?: number }> = ({ state, size = 40 }) => {
  const frame = useCurrentFrame();
  const cfg = NET[state];
  return (
    <div
      style={{
        display: 'inline-flex',
        alignItems: 'center',
        gap: size * 0.4,
        padding: `${size * 0.32}px ${size * 0.62}px`,
        borderRadius: size * 2,
        background: cfg.bg,
        color: cfg.color,
        fontFamily: fonts.sans,
        fontWeight: 600,
        fontSize: size,
        whiteSpace: 'nowrap',
      }}
    >
      <Icon
        name={cfg.icon}
        size={size * 1.1}
        color={cfg.color}
        stroke={2.2}
        style={state === 'syncing' ? { transform: `rotate(${frame * 14}deg)` } : undefined}
      />
      {cfg.label}
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Étapes de la caisse                                                 */
/* ------------------------------------------------------------------ */

export const StepTrack: React.FC<{ steps: readonly string[]; activeAt: number[]; size?: number; idle?: string; active?: string }> = ({
  steps,
  activeAt,
  size = 34,
  idle = 'rgba(42,29,21,0.32)',
  active = brand.ink,
}) => {
  const frame = useCurrentFrame();
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: size * 0.4, fontFamily: fonts.sans, fontSize: size, fontWeight: 600, whiteSpace: 'nowrap' }}>
      {steps.map((s, i) => {
        const at = activeAt[i] ?? 99999;
        const p = ease(frame, at, at + 10, 0, 1);
        const on = p > 0.5;
        return (
          <React.Fragment key={s}>
            {i > 0 ? (
              <div style={{ width: size * 0.7, height: 3, borderRadius: 2, background: idle, overflow: 'hidden' }}>
                <div style={{ width: `${p * 100}%`, height: '100%', background: app.action }} />
              </div>
            ) : null}
            <span style={{ color: on ? active : idle, display: 'inline-flex', alignItems: 'center', gap: size * 0.28 }}>
              <span
                style={{
                  width: size * 0.4,
                  height: size * 0.4,
                  borderRadius: '50%',
                  boxSizing: 'border-box',
                  background: on ? app.action : 'transparent',
                  border: `3px solid ${on ? app.action : idle}`,
                  transform: `scale(${1 + Math.sin(p * Math.PI) * 0.4})`,
                }}
              />
              {s}
            </span>
          </React.Fragment>
        );
      })}
    </div>
  );
};

/** Étiquette sous un objet (« Imprimante Bluetooth », « Envoyé par WhatsApp »). */
export const Label: React.FC<{ children: React.ReactNode; color?: string; size?: number; dot?: string; icon?: 'bluetooth' | 'message' }> = ({
  children,
  color = brand.cream,
  size = 30,
  dot,
  icon,
}) => (
  <div style={{ fontFamily: fonts.sans, fontSize: size, fontWeight: 500, color, whiteSpace: 'nowrap', display: 'flex', alignItems: 'center', gap: size * 0.35 }}>
    {icon ? <Icon name={icon} size={size * 1.1} color={color} stroke={2} /> : null}
    {dot ? <StatusDot color={dot} label={children} size={size} /> : children}
  </div>
);
