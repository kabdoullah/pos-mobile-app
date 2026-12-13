/**
 * Reproductions fidèles des écrans de Ma Caisse (1.7.0), dans un repère de
 * 412 × 892 dp. Libellés, couleurs et hiérarchie repris de l'app
 * (lib/features/**, captures store-assets/screenshots). Les écrans sont
 * « purs » : la scène leur passe l'état à afficher image par image.
 */
import React from 'react';
import { useCurrentFrame } from 'remotion';
import { cashDay, demoStore, fcfa, formatNumber, productById, type DemoProduct } from '../config/content';
import { app } from '../config/theme';
import { ease, easeInOut, easeOut } from '../lib/motion';
import { SCREEN_H, SCREEN_W, StatusBar } from '../components/Phone';
import { Icon, Roll, StatusDot, type IconName } from '../components/primitives';

/* ------------------------------------------------------------------ */
/* Briques communes                                                    */
/* ------------------------------------------------------------------ */

export type SyncState = 'ok' | 'offline' | 'pending' | 'syncing';

const SYNC: Record<SyncState, { label: string; color: string }> = {
  ok: { label: 'À jour', color: app.success },
  offline: { label: 'Hors ligne', color: app.warning },
  pending: { label: '1 en attente', color: app.neutral },
  syncing: { label: 'Synchro…', color: app.neutral },
};

export const SyncChip: React.FC<{ state: SyncState; size?: number }> = ({ state, size = 15 }) => (
  <StatusDot color={SYNC[state].color} label={SYNC[state].label} size={size} />
);

const Header: React.FC<{ title: string; back?: boolean; right?: React.ReactNode; color?: string }> = ({
  title,
  back,
  right,
  color = app.textPrimary,
}) => (
  <div
    style={{
      position: 'absolute',
      left: 0,
      top: 32,
      width: SCREEN_W,
      height: 64,
      display: 'flex',
      alignItems: 'center',
      padding: '0 24px',
      gap: 18,
      color,
      zIndex: 5,
    }}
  >
    {back ? <Icon name="back" size={24} color={color} /> : null}
    <span style={{ fontSize: 23, fontWeight: 600, letterSpacing: '-0.01em', flex: 1 }}>{title}</span>
    {right}
  </div>
);

const Overline: React.FC<{ children: React.ReactNode; style?: React.CSSProperties }> = ({ children, style }) => (
  <div style={{ fontSize: 13, fontWeight: 600, letterSpacing: '0.1em', color: app.textSecondary, ...style }}>{children}</div>
);

const SearchBar: React.FC<{ placeholder: string; top: number }> = ({ placeholder, top }) => (
  <div
    style={{
      position: 'absolute',
      left: 24,
      top,
      width: SCREEN_W - 48,
      height: 54,
      borderRadius: 12,
      backgroundColor: app.surfaceSunken,
      display: 'flex',
      alignItems: 'center',
      padding: '0 18px',
      gap: 14,
    }}
  >
    <Icon name="search" size={22} color={app.textSecondary} />
    <span style={{ flex: 1, fontSize: 16, color: app.textSecondary, whiteSpace: 'nowrap' }}>{placeholder}</span>
    <Icon name="scan" size={22} color={app.actionText} />
    <span style={{ fontSize: 16.5, fontWeight: 600, color: app.actionText }}>Scanner</span>
  </div>
);

const Tabs: React.FC<{ items: React.ReactNode[]; top: number; active?: number }> = ({ items, top, active = 0 }) => (
  <div
    style={{
      position: 'absolute',
      left: 0,
      top,
      width: SCREEN_W,
      height: 42,
      display: 'flex',
      gap: 26,
      padding: '0 24px',
      borderBottom: `1px solid ${app.border}`,
      whiteSpace: 'nowrap',
    }}
  >
    {items.map((it, i) => (
      <div
        key={i}
        style={{
          position: 'relative',
          fontSize: 15.5,
          fontWeight: i === active ? 600 : 400,
          color: i === active ? app.textPrimary : app.textSecondary,
          paddingTop: 8,
        }}
      >
        {it}
        {i === active ? (
          <div style={{ position: 'absolute', left: -10, right: -10, bottom: 0, height: 3, borderRadius: 2, backgroundColor: app.action }} />
        ) : null}
      </div>
    ))}
  </div>
);

const NAV: { icon: IconName; label: string }[] = [
  { icon: 'home', label: 'Accueil' },
  { icon: 'register', label: 'Vendre' },
  { icon: 'stock', label: 'Stock' },
  { icon: 'receipt', label: 'Historique' },
  { icon: 'settings', label: 'Paramètres' },
];

const BottomNav: React.FC<{ active: number }> = ({ active }) => (
  <div
    style={{
      position: 'absolute',
      left: 0,
      top: SCREEN_H - 74,
      width: SCREEN_W,
      height: 74,
      backgroundColor: app.surface,
      borderTop: `1px solid ${app.border}`,
      display: 'flex',
    }}
  >
    {NAV.map((n, i) => (
      <div
        key={n.label}
        style={{
          position: 'relative',
          flex: 1,
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          paddingTop: 12,
          gap: 4,
          color: i === active ? app.textPrimary : app.textSecondary,
          fontSize: 12.5,
          fontWeight: i === active ? 600 : 400,
        }}
      >
        {i === active ? <div style={{ position: 'absolute', top: -1, width: 38, height: 3, borderRadius: 2, backgroundColor: app.action }} /> : null}
        <Icon name={n.icon} size={24} color={i === active ? app.textPrimary : app.textSecondary} />
        {n.label}
      </div>
    ))}
  </div>
);

const Button: React.FC<{
  label: React.ReactNode;
  variant?: 'filled' | 'outlined' | 'text';
  style?: React.CSSProperties;
  icon?: IconName;
  pressed?: number;
}> = ({ label, variant = 'filled', style, icon, pressed = 0 }) => (
  <div
    style={{
      height: 56,
      borderRadius: 12,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      gap: 10,
      fontSize: 17,
      fontWeight: 600,
      whiteSpace: 'nowrap',
      transform: `scale(${1 - pressed * 0.03})`,
      ...(variant === 'filled'
        ? { backgroundColor: pressed > 0.3 ? '#86491F' : app.action, color: '#FFFFFF' }
        : variant === 'outlined'
          ? { border: `1.3px solid ${app.borderStrong}`, color: app.textPrimary, backgroundColor: pressed > 0.3 ? app.surfaceSunken : app.surface }
          : { color: app.actionText }),
      ...style,
    }}
  >
    {icon ? <Icon name={icon} size={21} color={variant === 'filled' ? '#FFFFFF' : app.textPrimary} /> : null}
    {label}
  </div>
);

/** Retour « pressé » bref autour d'une image de tap. */
export const usePress = (at: number | undefined): number => {
  const frame = useCurrentFrame();
  if (at === undefined) return 0;
  return ease(frame, at - 1, at + 1, 0, 1) * ease(frame, at + 4, at + 9, 1, 0);
};

/** Fond d'écran de l'app avec barre d'état. */
export const AppSurface: React.FC<{ children: React.ReactNode; online?: boolean; dark?: boolean }> = ({
  children,
  online = true,
  dark = false,
}) => (
  <div style={{ position: 'absolute', inset: 0, backgroundColor: dark ? app.camera : app.canvas }}>
    <StatusBar online={online} dark={dark} />
    {children}
  </div>
);

/* ------------------------------------------------------------------ */
/* Vendre                                                              */
/* ------------------------------------------------------------------ */

/** Produits affichés dans Vendre et Stock, par ordre alphabétique (comme l'app). */
export const LIST_IDS = ['eau', 'huile', 'pain', 'riz', 'savon', 'sucre'];

export const SELL = {
  rowCenter: (i: number): number => 222 + i * 78 + 39,
  plusX: 353,
  stepperPlusX: 365,
  scanner: { x: 330, y: 135 },
  encaisser: { x: 276, y: 778 },
} as const;

const Thumb: React.FC = () => (
  <div style={{ width: 50, height: 50, borderRadius: 11, backgroundColor: app.surfaceSunken, display: 'grid', placeItems: 'center', flexShrink: 0 }}>
    <Icon name="cube" size={26} color={app.textSecondary} stroke={1.6} />
  </div>
);

const isLow = (p: DemoProduct, stock = p.stock): boolean =>
  stock !== undefined && p.minStock !== undefined && stock <= p.minStock;

export const SellScreen: React.FC<{
  qty: Record<string, number>;
  sync?: SyncState;
  online?: boolean;
  /** Ligne qui vient d'être ajoutée (surbrillance brève). */
  flash?: { id: string; at: number };
  pressEncaisser?: number;
}> = ({ qty, sync = 'ok', online = true, flash, pressEncaisser }) => {
  const frame = useCurrentFrame();
  const count = Object.values(qty).reduce((s, q) => s + q, 0);
  const total = Object.entries(qty).reduce((s, [id, q]) => s + productById(id).price * q, 0);
  const pressed = usePress(pressEncaisser);
  return (
    <AppSurface online={online}>
      <Header
        title="Vendre"
        right={
          <span style={{ display: 'flex', alignItems: 'center', gap: 20 }}>
            <SyncChip state={sync} />
            <Icon name="printer" size={25} color={app.textPrimary} />
          </span>
        }
      />
      <SearchBar placeholder="Nom ou code-barres" top={108} />
      <Tabs items={['Tous', 'Alimentaire', 'Boissons', 'Hygiène', 'Divers']} top={178} />
      {LIST_IDS.map((id, i) => {
        const p = productById(id);
        const q = qty[id] ?? 0;
        const fl = flash && flash.id === id ? ease(frame, flash.at, flash.at + 4, 0, 1) * ease(frame, flash.at + 10, flash.at + 30, 1, 0) : 0;
        return (
          <div
            key={id}
            style={{
              position: 'absolute',
              left: 0,
              top: 222 + i * 78,
              width: SCREEN_W,
              height: 78,
              backgroundColor: fl > 0 ? `rgba(241,228,218,${fl})` : app.surface,
              borderBottom: `1px solid ${app.border}`,
              display: 'flex',
              alignItems: 'center',
              padding: '0 24px',
              gap: 16,
            }}
          >
            {q > 0 ? <div style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: 4, backgroundColor: app.action }} /> : null}
            <Thumb />
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 17, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{p.name}</div>
              <div style={{ fontSize: 14.5, color: app.textSecondary, marginTop: 3, whiteSpace: 'nowrap' }}>
                {fcfa(p.price)}
                {isLow(p) ? <span style={{ color: app.warning }}>{` · Stock bas · ${p.stock}`}</span> : null}
              </div>
            </div>
            {q > 0 ? (
              <div
                style={{
                  width: 138,
                  height: 52,
                  borderRadius: 12,
                  border: `1.3px solid ${app.borderStrong}`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  padding: '0 14px',
                  backgroundColor: app.surface,
                  flexShrink: 0,
                }}
              >
                <Icon name="trash" size={21} color={app.textPrimary} />
                <span style={{ fontSize: 17, fontWeight: 600 }}>{q}</span>
                <Icon name="plus" size={22} color={app.textPrimary} />
              </div>
            ) : (
              <div
                style={{
                  width: 58,
                  height: 52,
                  borderRadius: 12,
                  border: `1.3px solid ${app.border}`,
                  display: 'grid',
                  placeItems: 'center',
                  backgroundColor: app.surface,
                  flexShrink: 0,
                }}
              >
                <Icon name="plus" size={22} color={app.textPrimary} />
              </div>
            )}
          </div>
        );
      })}
      {count > 0 ? (
        <div
          style={{
            position: 'absolute',
            left: 0,
            top: SCREEN_H - 74 - 80,
            width: SCREEN_W,
            height: 80,
            backgroundColor: app.surface,
            borderTop: `1px solid ${app.border}`,
            display: 'flex',
            alignItems: 'center',
            padding: '0 24px',
            gap: 10,
          }}
        >
          <Icon name="chevronUp" size={22} color={app.textPrimary} stroke={2.2} />
          <span style={{ fontSize: 16.5, fontWeight: 600, width: 88, whiteSpace: 'nowrap' }}>
            {count} article{count > 1 ? 's' : ''}
          </span>
          <Button label={`Encaisser · ${fcfa(total)}`} style={{ flex: 1, fontSize: 16.5 }} pressed={pressed} />
        </div>
      ) : null}
      <BottomNav active={1} />
    </AppSurface>
  );
};

/* ------------------------------------------------------------------ */
/* Scanner                                                             */
/* ------------------------------------------------------------------ */

/** Code-barres dessiné (motif fixe, déterministe). */
export const Barcode: React.FC<{ width: number; height: number; color?: string }> = ({ width, height, color = '#1B1B1B' }) => {
  const pattern = [3, 1, 1, 2, 1, 3, 2, 1, 1, 1, 3, 2, 1, 2, 1, 1, 2, 3, 1, 1, 2, 1, 3, 1, 1, 2, 2, 1, 1, 3, 1, 2, 1, 1, 2, 1, 3, 1, 2, 1];
  const unit = width / pattern.reduce((s, v) => s + v, 0);
  const bars: React.ReactNode[] = [];
  let x = 0;
  pattern.forEach((w, i) => {
    if (i % 2 === 0) bars.push(<rect key={i} x={x} y={0} width={w * unit} height={height} fill={color} />);
    x += w * unit;
  });
  return (
    <svg width={width} height={height} viewBox={`0 0 ${width} ${height}`} style={{ display: 'block' }}>
      {bars}
    </svg>
  );
};

type Corner = { left?: number; right?: number; top?: number; bottom?: number; sides: [string, string]; radius: string };

const CORNERS: Corner[] = [
  { left: 0, top: 0, sides: ['borderTop', 'borderLeft'], radius: '14px 0 0 0' },
  { right: 0, top: 0, sides: ['borderTop', 'borderRight'], radius: '0 14px 0 0' },
  { left: 0, bottom: 0, sides: ['borderBottom', 'borderLeft'], radius: '0 0 0 14px' },
  { right: 0, bottom: 0, sides: ['borderBottom', 'borderRight'], radius: '0 0 14px 0' },
];

export const ScannerScreen: React.FC<{ detectAt: number }> = ({ detectAt }) => {
  const frame = useCurrentFrame();
  const detected = frame >= detectAt;
  const sweep = (Math.sin(frame / 4.2) + 1) / 2;
  const bracket = detected ? '#4BD07A' : '#FFFFFF';
  const box = { x: 66, y: 330, w: 280, h: 190 };
  const lock = ease(frame, detectAt, detectAt + 6, 0, 1);
  return (
    <AppSurface dark>
      {/* Produit filmé : paquet de sucre générique */}
      <div
        style={{
          position: 'absolute',
          left: 26,
          top: 190,
          width: 360,
          height: 480,
          borderRadius: 18,
          background: '#F2EFE8',
          transform: `rotate(-3deg) translateY(${sweep * 3}px)`,
          boxShadow: '0 30px 60px rgba(0,0,0,0.5)',
        }}
      >
        <div style={{ position: 'absolute', left: 0, right: 0, top: 0, height: 128, borderRadius: '18px 18px 0 0', background: '#2F6FB2' }} />
        <div style={{ position: 'absolute', left: 30, top: 26, color: '#FFFFFF', fontSize: 46, fontWeight: 600, letterSpacing: '0.04em' }}>SUCRE</div>
        <div style={{ position: 'absolute', left: 32, top: 86, color: '#DCE9F7', fontSize: 19 }}>en morceaux · 1 kg</div>
        <div style={{ position: 'absolute', left: 64, top: 160, width: 232, padding: 14, background: '#FFFFFF', borderRadius: 6 }}>
          <Barcode width={204} height={96} />
          <div style={{ fontFamily: 'Menlo, monospace', fontSize: 13.5, letterSpacing: '0.2em', textAlign: 'center', marginTop: 6, color: '#1B1B1B' }}>
            6 181234 567893
          </div>
        </div>
      </div>
      <div style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.38)' }} />
      <div style={{ position: 'absolute', left: 0, top: 0, width: SCREEN_W, height: 96, background: 'rgba(11,12,10,0.7)' }} />
      <Header title="Scanner code-barres" back color={app.onCamera} />
      <div style={{ position: 'absolute', left: box.x, top: box.y, width: box.w, height: box.h, transform: `scale(${1 - lock * 0.05})` }}>
        {CORNERS.map((c, i) => (
          <div
            key={i}
            style={{
              position: 'absolute',
              width: 44,
              height: 44,
              left: c.left,
              right: c.right,
              top: c.top,
              bottom: c.bottom,
              [c.sides[0]]: `4px solid ${bracket}`,
              [c.sides[1]]: `4px solid ${bracket}`,
              borderRadius: c.radius,
            }}
          />
        ))}
        {!detected ? (
          <div style={{ position: 'absolute', left: 14, right: 14, top: 18 + sweep * (box.h - 36), height: 2.5, background: '#E5533D', boxShadow: '0 0 12px #E5533D' }} />
        ) : null}
      </div>
    </AppSurface>
  );
};

/* ------------------------------------------------------------------ */
/* Encaisser                                                           */
/* ------------------------------------------------------------------ */

export const CHECKOUT = {
  chipExact: { x: 87, y: 700 },
  chip5000: { x: 206, y: 700 },
  valider: { x: 206, y: 836 },
} as const;

export const CheckoutScreen: React.FC<{
  lines: ReadonlyArray<{ id: string; qty: number }>;
  received?: number;
  chipAt?: number;
  /** Raccourci touché : 0 = Exact, 1 = 5 000, 2 = 10 000. */
  chipIndex?: number;
  pressValider?: number;
}> = ({ lines, received, chipAt, chipIndex = 1, pressValider }) => {
  const frame = useCurrentFrame();
  const total = lines.reduce((s, l) => s + productById(l.id).price * l.qty, 0);
  const shown = received !== undefined && chipAt !== undefined && frame >= chipAt;
  const change = shown && chipAt !== undefined ? Math.round(ease(frame, chipAt, chipAt + 12, 0, (received ?? 0) - total) / 50) * 50 : 0;
  const pressedChip = usePress(chipAt);
  const pressed = usePress(pressValider);
  const count = lines.reduce((s, l) => s + l.qty, 0);
  return (
    <AppSurface>
      <Header title="Encaisser" back right={<span style={{ fontSize: 16.5, fontWeight: 500, color: app.textSecondary }}>Vider</span>} />
      <div style={{ position: 'absolute', left: 24, right: 24, top: 112, display: 'flex', justifyContent: 'space-between', alignItems: 'baseline' }}>
        <Overline>ARTICLES · {count}</Overline>
        <span style={{ fontSize: 14, color: app.textSecondary }}>Touchez une ligne pour …</span>
      </div>
      {lines.map((l, i) => {
        const p = productById(l.id);
        return (
          <div
            key={l.id}
            style={{
              position: 'absolute',
              left: 0,
              top: 140 + i * 66,
              width: SCREEN_W,
              height: 66,
              backgroundColor: app.surface,
              borderBottom: `1px solid ${app.border}`,
              display: 'flex',
              justifyContent: 'space-between',
              padding: '11px 24px',
            }}
          >
            <div>
              <div style={{ fontSize: 16.5 }}>{p.name}</div>
              <div style={{ fontSize: 14, color: app.textSecondary, marginTop: 3 }}>
                {l.qty} × {fcfa(p.price)}
              </div>
            </div>
            <div style={{ fontSize: 16.5 }}>{fcfa(p.price * l.qty)}</div>
          </div>
        );
      })}
      <div style={{ position: 'absolute', left: 24, top: 358, display: 'flex', alignItems: 'center', gap: 12, color: app.actionText, fontSize: 16.5, fontWeight: 600 }}>
        <Icon name="tag" size={22} color={app.actionText} />
        Remise sur le total
      </div>
      <div style={{ position: 'absolute', left: 24, right: 24, top: 398, borderTop: `1px solid ${app.border}` }} />
      <div style={{ position: 'absolute', left: 24, right: 24, top: 412, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <span style={{ fontSize: 17 }}>Total</span>
        <span style={{ fontSize: 31, fontWeight: 600, letterSpacing: '-0.01em' }}>{fcfa(total)}</span>
      </div>
      <Overline style={{ position: 'absolute', left: 24, top: 476 }}>PAIEMENT</Overline>
      <div style={{ position: 'absolute', left: 24, top: 500, width: SCREEN_W - 48, height: 54, borderRadius: 12, backgroundColor: app.surfaceSunken, display: 'flex', padding: 4 }}>
        {['Espèces', 'Mobile money', 'Mixte'].map((m, i) => (
          <div
            key={m}
            style={{
              flex: 1,
              display: 'grid',
              placeItems: 'center',
              borderRadius: 9,
              fontSize: 16,
              fontWeight: i === 0 ? 600 : 400,
              color: i === 0 ? app.textPrimary : app.textSecondary,
              backgroundColor: i === 0 ? app.surface : 'transparent',
              boxShadow: i === 0 ? '0 1px 2px rgba(0,0,0,0.06)' : undefined,
            }}
          >
            {m}
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', left: 24, top: 570, fontSize: 15.5 }}>Montant reçu</div>
      <div
        style={{
          position: 'absolute',
          left: 24,
          top: 596,
          width: SCREEN_W - 48,
          height: 62,
          borderRadius: 12,
          border: `1.3px solid ${shown ? app.borderStrong : app.border}`,
          backgroundColor: app.surface,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          padding: '0 22px',
        }}
      >
        <span style={{ fontSize: 30, fontWeight: 600, color: shown ? app.textPrimary : app.textDisabled }}>{shown ? String(received) : '0'}</span>
        <span style={{ fontSize: 17, color: app.textSecondary }}>FCFA</span>
      </div>
      <div style={{ position: 'absolute', left: 24, top: 674, width: SCREEN_W - 48, display: 'flex', gap: 10 }}>
        {['Exact', '5 000', '10 000'].map((c, i) => (
          <div
            key={c}
            style={{
              flex: 1,
              height: 52,
              borderRadius: 12,
              display: 'grid',
              placeItems: 'center',
              fontSize: 16.5,
              backgroundColor: app.surface,
              border: i === chipIndex && shown ? `2.2px solid ${app.action}` : `1.3px solid ${app.border}`,
              transform: i === chipIndex ? `scale(${1 - pressedChip * 0.04})` : undefined,
            }}
          >
            {c}
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', left: 0, top: 740, width: SCREEN_W, height: SCREEN_H - 740, backgroundColor: app.surface, borderTop: `1px solid ${app.border}` }}>
        <div style={{ position: 'absolute', left: 24, right: 24, top: 10, height: 44, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <span style={{ fontSize: 16.5, color: app.textSecondary }}>À rendre au client</span>
          <span style={{ fontSize: 31, fontWeight: 600, letterSpacing: '-0.01em', color: shown ? app.textPrimary : app.textDisabled }}>{fcfa(change)}</span>
        </div>
        <Button label="Valider la vente" style={{ position: 'absolute', left: 24, right: 24, top: 68 }} pressed={pressed} />
      </div>
    </AppSurface>
  );
};

/* ------------------------------------------------------------------ */
/* Vente enregistrée (feuille de confirmation)                         */
/* ------------------------------------------------------------------ */

export const SHEET = {
  top: 418,
  print: { x: 206, y: 694 },
  whatsapp: { x: 206, y: 760 },
} as const;

export const SaleDoneSheet: React.FC<{
  /** Image d'apparition de la feuille. */
  at: number;
  total: number;
  change: number;
  pending?: boolean;
  /** Image où la vente hors ligne reçoit son numéro (synchronisée). */
  syncedAt?: number;
  receiptNumber?: number;
  pressPrint?: number;
  pressWhatsApp?: number;
}> = ({ at, total, change, pending: pendingProp = false, syncedAt, receiptNumber = demoStore.receiptNumber, pressPrint, pressWhatsApp }) => {
  const frame = useCurrentFrame();
  const pending = pendingProp && (syncedAt === undefined || frame < syncedAt);
  const p = ease(frame, at, at + 14, 0, 1, easeOut);
  const check = ease(frame, at + 6, at + 16, 0, 1);
  const pp = usePress(pressPrint);
  const pw = usePress(pressWhatsApp);
  if (p <= 0) return null;
  return (
    <>
      <div style={{ position: 'absolute', inset: 0, backgroundColor: `rgba(20,22,19,${0.42 * p})`, zIndex: 60 }} />
      <div
        style={{
          position: 'absolute',
          left: 0,
          top: SHEET.top,
          width: SCREEN_W,
          height: SCREEN_H - SHEET.top,
          backgroundColor: app.surface,
          borderRadius: '24px 24px 0 0',
          transform: `translateY(${(1 - p) * (SCREEN_H - SHEET.top)}px)`,
          zIndex: 61,
          padding: '14px 24px 0',
        }}
      >
        <div style={{ width: 40, height: 4, borderRadius: 2, backgroundColor: app.border, margin: '0 auto 16px' }} />
        <div style={{ width: 56, height: 56, borderRadius: 28, backgroundColor: app.successSubtle, display: 'grid', placeItems: 'center', transform: `scale(${0.6 + 0.4 * check})` }}>
          <svg width={30} height={30} viewBox="0 0 24 24">
            <path
              d="M5 12.5l4.5 4.5L19 7.5"
              fill="none"
              stroke={app.success}
              strokeWidth={2.6}
              strokeLinecap="round"
              strokeLinejoin="round"
              strokeDasharray={22}
              strokeDashoffset={22 * (1 - check)}
            />
          </svg>
        </div>
        <div style={{ fontSize: 21, fontWeight: 600, marginTop: 12 }}>Vente enregistrée</div>
        <div style={{ fontSize: 14.5, color: app.textSecondary, marginTop: 6, whiteSpace: 'nowrap' }}>
          {pending ? (
            <StatusDot color={app.neutral} size={13.5} weight={400} label="En attente de synchro · n° de reçu au retour du réseau" />
          ) : (
            `Reçu n° ${receiptNumber} · Espèces · ${fcfa(total)}`
          )}
        </div>
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            marginTop: 14,
            padding: '12px 0',
            borderTop: `1px solid ${app.border}`,
            borderBottom: `1px solid ${app.border}`,
          }}
        >
          <span style={{ fontSize: 16, color: app.textSecondary }}>À rendre au client</span>
          <span style={{ fontSize: 24, fontWeight: 600 }}>{fcfa(change)}</span>
        </div>
        <Button label="Imprimer le reçu" icon="printer" style={{ marginTop: 16 }} pressed={pp} />
        <Button label="Envoyer par WhatsApp" variant="outlined" icon="message" style={{ marginTop: 10 }} pressed={pw} />
        <Button label="Nouvelle vente" variant="text" style={{ marginTop: 2 }} />
      </div>
    </>
  );
};

/* ------------------------------------------------------------------ */
/* Stock                                                               */
/* ------------------------------------------------------------------ */

export const STOCK = {
  rowCenter: (i: number): number => 246 + i * 88 + 44,
} as const;

export const StockScreen: React.FC<{
  /** Stock affiché du sucre : avant, après, image du changement. */
  sugar: { from: number; to: number; at: number };
  lowAt: number;
}> = ({ sugar, lowAt }) => {
  const frame = useCurrentFrame();
  const sugarNow = frame >= sugar.at ? sugar.to : sugar.from;
  const lowBefore = LIST_IDS.filter((id) => id !== 'sucre' && isLow(productById(id))).length;
  const lowAfter = lowBefore + (isLow(productById('sucre'), sugar.to) ? 1 : 0);
  const value = LIST_IDS.reduce((s, id) => {
    const p = productById(id);
    const st = id === 'sucre' ? sugarNow : p.stock;
    return s + (st !== undefined && p.cost ? st * p.cost : 0);
  }, 0);
  const pulse = ease(frame, lowAt, lowAt + 20, 0, 1);
  return (
    <AppSurface>
      <Header
        title="Stock"
        right={
          <span style={{ display: 'flex', alignItems: 'center', gap: 8, color: app.actionText, fontSize: 17, fontWeight: 600 }}>
            <Icon name="plus" size={22} color={app.actionText} stroke={2.2} /> Produit
            <Icon name="more" size={24} color={app.textPrimary} style={{ marginLeft: 14 }} />
          </span>
        }
      />
      <div style={{ position: 'absolute', left: 24, right: 24, top: 104, display: 'flex', justifyContent: 'space-between', fontSize: 15.5 }}>
        <span style={{ color: app.textSecondary }}>{LIST_IDS.length} produits · valeur du stock</span>
        <span style={{ fontWeight: 500 }}>{fcfa(value)}</span>
      </div>
      <SearchBar placeholder="Rechercher un produit" top={136} />
      <Tabs
        top={202}
        items={[
          'Tous',
          <span key="low">
            Stock bas <Roll from={String(lowBefore)} to={String(lowAfter)} at={lowAt} />
          </span>,
          'Ruptures 0',
          'Catégorie',
        ]}
      />
      {LIST_IDS.map((id, i) => {
        const p = productById(id);
        const isSugar = id === 'sucre';
        const st = isSugar ? sugarNow : p.stock;
        const low = isSugar ? frame >= lowAt && isLow(p, sugar.to) : isLow(p);
        const status =
          st === undefined ? (
            <StatusDot color={app.neutral} label="Non suivi" size={15} weight={400} />
          ) : low ? (
            <StatusDot color={app.warning} label="Stock bas" size={15} />
          ) : (
            <StatusDot color={app.success} label="Disponible" size={15} />
          );
        const glow = isSugar && pulse > 0 && pulse < 1 ? 1 - pulse : 0;
        return (
          <div
            key={id}
            style={{
              position: 'absolute',
              left: 0,
              top: 246 + i * 88,
              width: SCREEN_W,
              height: 88,
              backgroundColor: glow > 0 ? `rgba(249,241,226,${glow})` : app.surface,
              borderBottom: `1px solid ${app.border}`,
              display: 'flex',
              alignItems: 'center',
              padding: '0 24px',
            }}
          >
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 17.5 }}>{p.name}</div>
              <div style={{ fontSize: 14.5, color: app.textSecondary, marginTop: 2, whiteSpace: 'nowrap' }}>
                Vente {formatNumber(p.price)}
                {p.cost ? ` · achat ${fcfa(p.cost)}` : ' FCFA'}
              </div>
              <div style={{ marginTop: 4 }}>{status}</div>
            </div>
            {st === undefined ? (
              <div style={{ width: 22, height: 2.5, backgroundColor: app.textPrimary, marginRight: 78 }} />
            ) : (
              <div style={{ display: 'flex', alignItems: 'center', gap: 22 }}>
                <div style={{ textAlign: 'right' }}>
                  <div style={{ fontSize: 24, fontWeight: 600, lineHeight: 1.1 }}>
                    {isSugar ? <Roll from={String(sugar.from)} to={String(sugar.to)} at={sugar.at} /> : st}
                  </div>
                  <div style={{ fontSize: 13.5, color: app.textSecondary }}>en stock</div>
                </div>
                <span style={{ fontSize: 16.5, fontWeight: 600, color: app.actionText }}>Ajuster</span>
              </div>
            )}
            {glow > 0 ? (
              <div style={{ position: 'absolute', left: 29, top: 67, width: 0, height: 0 }}>
                <div
                  style={{
                    position: 'absolute',
                    left: -24 * pulse,
                    top: -24 * pulse,
                    width: 48 * pulse,
                    height: 48 * pulse,
                    borderRadius: '50%',
                    border: `2px solid ${app.warning}`,
                    opacity: glow,
                  }}
                />
              </div>
            ) : null}
          </div>
        );
      })}
      <BottomNav active={2} />
    </AppSurface>
  );
};

/* ------------------------------------------------------------------ */
/* Ma caisse                                                           */
/* ------------------------------------------------------------------ */

const Row: React.FC<{ label: React.ReactNode; value: React.ReactNode; top: number; strong?: boolean; bg?: string }> = ({
  label,
  value,
  top,
  strong = false,
  bg,
}) => (
  <div
    style={{
      position: 'absolute',
      left: 0,
      right: 0,
      top,
      height: 56,
      padding: '0 24px',
      backgroundColor: bg,
    }}
  >
    <div
      style={{
        height: '100%',
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
        borderBottom: `1px solid ${app.border}`,
        fontSize: 16.5,
      }}
    >
      <span style={{ color: strong ? app.textPrimary : app.textSecondary, fontWeight: strong ? 600 : 400 }}>{label}</span>
      <span style={{ fontWeight: strong ? 600 : 400 }}>{value}</span>
    </div>
  </div>
);

export const CASH = { close: { x: 206, y: 842 } } as const;

export const CashScreen: React.FC<{ saleAt: number; amount: number; pressClose?: number }> = ({ saleAt, amount, pressClose }) => {
  const frame = useCurrentFrame();
  const before = cashDay.cashSalesBefore;
  const sales = Math.round(ease(frame, saleAt, saleAt + 18, before, before + amount, easeInOut) / 100) * 100;
  const counted = frame >= saleAt ? cashDay.cashSalesCountBefore + 1 : cashDay.cashSalesCountBefore;
  const flash = ease(frame, saleAt, saleAt + 4, 0, 1) * ease(frame, saleAt + 18, saleAt + 36, 1, 0);
  const pressed = usePress(pressClose);
  return (
    <AppSurface>
      <Header title="Ma caisse" back right={<span style={{ fontSize: 16.5, fontWeight: 600, color: app.actionText }}>Sessions</span>} />
      <div style={{ position: 'absolute', left: 24, top: 108 }}>
        <StatusDot color={app.success} label={`Ouverte depuis ${cashDay.openedAt}`} size={16} />
      </div>
      <div style={{ position: 'absolute', left: 24, top: 146, fontSize: 15.5, color: app.textSecondary }}>Solde théorique du tiroir</div>
      <div style={{ position: 'absolute', left: 24, top: 168, fontSize: 40, fontWeight: 600, letterSpacing: '-0.02em' }}>{fcfa(cashDay.float + sales)}</div>
      <Overline style={{ position: 'absolute', left: 24, top: 262 }}>CALCUL</Overline>
      <Row top={286} label="Fond de caisse" value={fcfa(cashDay.float)} />
      <Row top={342} label={`Ventes en espèces (${counted})`} value={`+ ${fcfa(sales)}`} bg={`rgba(226,240,228,${flash})`} />
      <Row top={398} label="Entrées" value={`+ ${fcfa(0)}`} />
      <Row top={454} label="Sorties" value={`− ${fcfa(0)}`} />
      <Row top={510} label="Remboursements" value={`− ${fcfa(0)}`} />
      <Overline style={{ position: 'absolute', left: 24, top: 600 }}>MOUVEMENTS DU JOUR</Overline>
      <div style={{ position: 'absolute', left: 24, right: 24, top: 628, fontSize: 15.5, color: app.textSecondary }}>
        Aucune entrée ni sortie d’espèces pour l’instant.
      </div>
      <div
        style={{
          position: 'absolute',
          left: 0,
          top: 742,
          width: SCREEN_W,
          height: SCREEN_H - 742,
          backgroundColor: app.surface,
          borderTop: `1px solid ${app.border}`,
          padding: '12px 24px',
        }}
      >
        <div style={{ display: 'flex', gap: 12 }}>
          <Button label="Entrée" variant="outlined" icon="arrowDown" style={{ flex: 1, height: 50 }} />
          <Button label="Sortie" variant="outlined" icon="arrowUp" style={{ flex: 1, height: 50 }} />
        </div>
        <Button label="Clôturer la caisse" style={{ marginTop: 10 }} pressed={pressed} />
      </div>
    </AppSurface>
  );
};

/* ------------------------------------------------------------------ */
/* Clôturer la caisse (étape 2 : récapitulatif)                        */
/* ------------------------------------------------------------------ */

export const CloseCashScreen: React.FC<{ at: number; gapAt: number; sales: number }> = ({ at, gapAt, sales }) => {
  const frame = useCurrentFrame();
  const expected = cashDay.float + sales;
  const rows: { label: string; value: string; strong?: boolean }[] = [
    { label: 'Fond de caisse', value: fcfa(cashDay.float) },
    { label: 'Ventes en espèces', value: fcfa(sales) },
    { label: 'Entrées, sorties, remboursements', value: fcfa(0) },
    { label: 'Solde théorique', value: fcfa(expected), strong: true },
    { label: 'Compté', value: fcfa(expected), strong: true },
  ];
  const gapP = ease(frame, gapAt, gapAt + 12, 0, 1);
  return (
    <AppSurface>
      <Header title="Clôturer la caisse" back right={<span style={{ fontSize: 14.5, color: app.textSecondary }}>Étape 2 sur 2</span>} />
      <div
        style={{
          position: 'absolute',
          left: 24,
          right: 24,
          top: 106,
          height: 58,
          borderRadius: 12,
          backgroundColor: app.surface,
          border: `1px solid ${app.border}`,
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          padding: '0 18px',
        }}
      >
        <span style={{ fontSize: 16.5 }}>Comptage · {fcfa(expected)}</span>
        <span style={{ fontSize: 16, fontWeight: 600, color: app.actionText }}>Modifier</span>
      </div>
      <Overline style={{ position: 'absolute', left: 24, top: 192 }}>RÉCAPITULATIF</Overline>
      {rows.map((r, i) => {
        const p = ease(frame, at + 4 + i * 4, at + 16 + i * 4, 0, 1);
        return (
          <div key={r.label} style={{ position: 'absolute', inset: 0, opacity: p, transform: `translateY(${(1 - p) * 14}px)` }}>
            <Row top={216 + i * 56} label={r.label} value={r.value} strong={r.strong ?? false} />
          </div>
        );
      })}
      <div
        style={{
          position: 'absolute',
          left: 24,
          right: 24,
          top: 512,
          borderRadius: 12,
          backgroundColor: app.successSubtle,
          padding: '16px 18px',
          opacity: gapP,
          transform: `scale(${0.94 + 0.06 * gapP})`,
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <span style={{ fontSize: 17, fontWeight: 600 }}>Écart</span>
          <span style={{ fontSize: 24, fontWeight: 600 }}>{fcfa(0)}</span>
        </div>
        <div style={{ marginTop: 6 }}>
          <StatusDot color={app.success} label="Caisse équilibrée" size={16} />
        </div>
      </div>
      <div
        style={{
          position: 'absolute',
          left: 0,
          top: 804,
          width: SCREEN_W,
          height: SCREEN_H - 804,
          backgroundColor: app.surface,
          borderTop: `1px solid ${app.border}`,
          padding: '14px 24px',
        }}
      >
        <Button label="Clôturer la caisse" />
      </div>
    </AppSurface>
  );
};

/* ------------------------------------------------------------------ */
/* Transitions entre écrans dans le téléphone                          */
/* ------------------------------------------------------------------ */

/** Écran suivant qui glisse par la droite (navigation « push »). */
export const Push: React.FC<{ at: number; from: React.ReactNode; to: React.ReactNode; dur?: number }> = ({ at, from, to, dur = 12 }) => {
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

/** Écran suivant qui monte depuis le bas (caméra plein écran). */
export const Rise: React.FC<{ at: number; from: React.ReactNode; to: React.ReactNode; dur?: number }> = ({ at, from, to, dur = 12 }) => {
  const frame = useCurrentFrame();
  const p = ease(frame, at, at + dur, 0, 1, easeInOut);
  if (p <= 0) return <>{from}</>;
  if (p >= 1) return <>{to}</>;
  return (
    <>
      {from}
      <div style={{ position: 'absolute', inset: 0, transform: `translateY(${(1 - p) * 100}%)` }}>{to}</div>
    </>
  );
};
