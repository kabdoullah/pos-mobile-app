/**
 * Écrans de Ma Caisse 1.8.1 redessinés en React, d'après les captures du
 * simulateur (iPhone 17, 402 × 874 points) prises le 16/12/2026 avec la même
 * boutique de démonstration. Mesures, libellés et couleurs relevés sur ces
 * captures et dans `lib/app/theme/` ; les chiffres viennent de `data.ts`.
 *
 * Écart volontaire : l'app affiche le nom de l'opérateur choisi pour une vente
 * en mobile money ; la vidéo écrit « Mobile money » pour ne citer aucune marque.
 *
 * Les valeurs animées (compteurs) se passent en `ReactNode`.
 */
import React from 'react';
import { Icon } from '../components/primitives';
import { SH, SW } from './phone';
import { ui } from './theme';
import { Dot } from './kit';
import { fcfa, formatNumber, product, products, type DaySummary, type Sale, saleTotal } from './data';

const TAB: React.CSSProperties = { fontFeatureSettings: '"tnum" 1' };

/* ------------------------------------------------------------------ */
/* Éléments communs                                                    */
/* ------------------------------------------------------------------ */

/** Barre d'état générique (heure, réseau, batterie). */
export const StatusBar: React.FC<{ time?: string; bars?: number[]; wifi?: number }> = ({ time = '11:41', bars = [1, 1, 1, 1], wifi = 1 }) => (
  <div style={{ position: 'absolute', left: 0, top: 0, width: SW, height: 50, display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '6px 30px 0 34px', fontSize: 16, fontWeight: 600, color: ui.text, zIndex: 150 }}>
    <span style={TAB}>{time}</span>
    <span style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
      <svg width={19} height={12} viewBox="0 0 19 12">
        {[0, 1, 2, 3].map((i) => (
          <rect key={i} x={i * 5} y={9 - i * 3} width={3.4} height={3 + i * 3} rx={1} fill={ui.text} opacity={0.22 + 0.78 * (bars[i] ?? 1)} />
        ))}
      </svg>
      <svg width={17} height={12} viewBox="0 0 24 17" style={{ opacity: 0.22 + 0.78 * wifi }}>
        <path d="M12 15.5l2.6-2.9a3.6 3.6 0 0 0-5.2 0z" fill={ui.text} />
        <path d="M5.6 9.3a9 9 0 0 1 12.8 0l-1.9 2.1a6.3 6.3 0 0 0-9 0z" fill={ui.text} />
        <path d="M1.2 4.6a15.2 15.2 0 0 1 21.6 0L20.9 6.7a12.4 12.4 0 0 0-17.8 0z" fill={ui.text} />
      </svg>
      <svg width={27} height={13} viewBox="0 0 27 13">
        <rect x={0.6} y={0.6} width={23} height={11.8} rx={3.6} fill="none" stroke={ui.text} strokeOpacity={0.4} strokeWidth={1.2} />
        <rect x={2.4} y={2.4} width={16} height={8.2} rx={2.2} fill={ui.text} />
        <rect x={24.6} y={4.3} width={1.8} height={4.4} rx={0.9} fill={ui.text} opacity={0.4} />
      </svg>
    </span>
  </div>
);

type Tab = 'home' | 'sell' | 'stock' | 'history' | 'settings';

const NAV_ICON = { home: 'home', sell: 'register', stock: 'stock', history: 'receipt', settings: 'settings' } as const;

/** Barre de navigation du bas (`main_shell.dart`). */
export const NavBar: React.FC<{ active: Tab }> = ({ active }) => {
  const tabs: [Tab, string][] = [
    ['home', 'Accueil'],
    ['sell', 'Vendre'],
    ['stock', 'Stock'],
    ['history', 'Historique'],
    ['settings', 'Paramètres'],
  ];
  return (
    <div style={{ position: 'absolute', left: 0, top: 776, width: SW, height: SH - 776, background: ui.surface, borderTop: `1px solid ${ui.border}`, display: 'flex', zIndex: 60 }}>
      {tabs.map(([t, label]) => {
        const on = t === active;
        const color = on ? ui.action : ui.text;
        return (
          <div key={t} style={{ flex: 1, position: 'relative', display: 'flex', flexDirection: 'column', alignItems: 'center', paddingTop: 10, gap: 3 }}>
            {on ? <div style={{ position: 'absolute', top: -1, width: 36, height: 3, borderRadius: 2, background: ui.action }} /> : null}
            <Icon name={NAV_ICON[t]} size={25} color={color} stroke={1.7} />
            <span style={{ fontSize: 13.5, fontWeight: on ? 600 : 500, color }}>{label}</span>
          </div>
        );
      })}
    </div>
  );
};

const Thumb: React.FC = () => (
  <div style={{ width: 40, height: 40, borderRadius: 8, background: ui.sunken, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
    <Icon name="cube" size={19} color={ui.textSecondary} stroke={1.6} />
  </div>
);

const GridIcon: React.FC = () => (
  <svg width={22} height={22} viewBox="0 0 24 24" fill="none" stroke={ui.text} strokeWidth={1.8}>
    <rect x={3.5} y={3.5} width={7} height={7} rx={1} />
    <rect x={13.5} y={3.5} width={7} height={7} rx={1} />
    <rect x={3.5} y={13.5} width={7} height={7} rx={1} />
    <rect x={13.5} y={13.5} width={7} height={7} rx={1} />
  </svg>
);

const ScreenTitle: React.FC<{ children: React.ReactNode; right?: React.ReactNode }> = ({ children, right }) => (
  <div style={{ position: 'absolute', left: 16, right: 16, top: 72, height: 40, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
    <span style={{ fontSize: 22, fontWeight: 600, letterSpacing: -0.2 }}>{children}</span>
    {right}
  </div>
);

const Search: React.FC<{ placeholder: string; top: number; scanner?: boolean }> = ({ placeholder, top, scanner = true }) => (
  <div style={{ position: 'absolute', left: 16, right: 16, top, height: 48, borderRadius: 8, background: ui.sunken, display: 'flex', alignItems: 'center', padding: '0 14px', gap: 14 }}>
    <Icon name="search" size={22} color={ui.textSecondary} stroke={1.8} />
    <span style={{ flex: 1, fontSize: 16, color: ui.textSecondary }}>{placeholder}</span>
    {scanner ? (
      <span style={{ display: 'flex', alignItems: 'center', gap: 8, color: ui.actionText, fontWeight: 600, fontSize: 16 }}>
        <Icon name="scan" size={20} color={ui.actionText} stroke={1.7} />
        Scanner
      </span>
    ) : null}
  </div>
);

/** Pastille d'état de synchro (`OfflineStatusIndicator`) : rien quand tout est envoyé. */
export type NetChip = null | 'offline' | 'syncing';
const NetIndicator: React.FC<{ state: NetChip }> = ({ state }) => {
  if (!state) return null;
  return state === 'offline' ? <Dot color={ui.warning} label="Hors ligne" size={14} /> : <Dot color={ui.textSecondary} label="Synchro…" size={14} />;
};

const Button: React.FC<{ label: React.ReactNode; top: number; left?: number; right?: number; height?: number; kind?: 'primary' | 'secondary'; pressed?: number }> = ({
  label,
  top,
  left = 16,
  right = 16,
  height = 56,
  kind = 'primary',
  pressed = 0,
}) => (
  <div
    style={{
      position: 'absolute',
      left,
      right,
      top,
      height,
      borderRadius: 8,
      background: kind === 'primary' ? (pressed > 0 ? '#945935' : ui.action) : ui.surface,
      border: kind === 'secondary' ? `1px solid ${ui.borderStrong}` : 'none',
      color: kind === 'primary' ? '#FFFFFF' : ui.text,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      fontSize: 16,
      fontWeight: 600,
      transform: `scale(${1 - pressed * 0.03})`,
      ...TAB,
    }}
  >
    {label}
  </div>
);

/* ------------------------------------------------------------------ */
/* Accueil (`home_page.dart`, `today_summary.dart`)                    */
/* ------------------------------------------------------------------ */

/** Ventes par heure (7 h – 20 h). */
const hourly = (sales: Sale[]): { hour: number; value: number }[] =>
  Array.from({ length: 14 }, (_, i) => {
    const hour = 7 + i;
    const value = sales.filter((s) => Number(s.time.slice(0, 2)) === hour).reduce((t, s) => t + saleTotal(s), 0);
    return { hour, value };
  });

/** Position de la bande « Bénéfice estimé » dans l'écran. */
export const HOME_PROFIT = { x: 201, y: 368 } as const;
export const HOME_REVENUE = { x: 120, y: 204 } as const;

export const HomeScreen: React.FC<{
  summary: DaySummary;
  sales: Sale[];
  revenue?: React.ReactNode;
  profit?: React.ReactNode;
  count?: React.ReactNode;
  average?: React.ReactNode;
  /** Part des espèces affichée (0–1), pour animer la barre. */
  cashShare?: number;
  scrollY?: number;
  net?: NetChip;
  glowProfit?: number;
  storeName?: string;
  time?: string;
}> = ({ summary: s, sales, revenue, profit, count, average, cashShare, scrollY = 0, net = null, glowProfit = 0, storeName = 'Boutique Chez Awa', time }) => {
  const h = hourly(sales);
  const max = Math.max(...h.map((x) => x.value), 1);
  const peak = h.reduce((a, b) => (b.value > a.value ? b : a));
  const share = cashShare ?? s.cash / Math.max(1, s.revenue);
  const drawer = 10000 + s.cash;
  return (
    <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
      <StatusBar time={time} />
      <div style={{ position: 'absolute', left: 0, top: -scrollY, width: SW }}>
        <div style={{ position: 'absolute', left: 16, top: 64 }}>
          <div style={{ fontSize: 22, fontWeight: 600, letterSpacing: -0.2, lineHeight: '30px', whiteSpace: 'nowrap' }}>{storeName}</div>
          <div style={{ fontSize: 14, color: ui.textSecondary, marginTop: 1 }}>Mercredi 16 décembre</div>
        </div>
        <div style={{ position: 'absolute', right: 16, top: 70, display: 'flex', alignItems: 'center', gap: 10 }}>
          <NetIndicator state={net} />
          <div style={{ height: 40, borderRadius: 20, background: ui.surface, border: `1px solid ${ui.border}`, display: 'flex', alignItems: 'center', gap: 8, padding: '0 12px 0 5px' }}>
            <span style={{ width: 30, height: 30, borderRadius: 15, background: ui.sunken, fontSize: 13, fontWeight: 600, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>AW</span>
            <span style={{ fontSize: 15, fontWeight: 500 }}>Awa</span>
            <svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke={ui.text} strokeWidth={2}>
              <path d="M6 9l6 6 6-6" />
            </svg>
          </div>
        </div>
        <div style={{ position: 'absolute', left: 16, top: 132, fontSize: 16, fontWeight: 600, color: ui.textSecondary }}>Aujourd’hui</div>
        <div style={{ position: 'absolute', left: 16, top: 164, fontSize: 14, fontWeight: 500, color: ui.textSecondary }}>Chiffre d’affaires</div>
        <div style={{ position: 'absolute', left: 16, top: 184, fontSize: 32, fontWeight: 600, letterSpacing: -0.5, color: ui.brand, lineHeight: '40px', ...TAB }}>{revenue ?? fcfa(s.revenue)}</div>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 232, height: 58, display: 'flex', alignItems: 'flex-end', gap: 4 }}>
          {h.map((x) => (
            <div
              key={x.hour}
              style={{
                flex: 1,
                height: x.value ? Math.max(6, (x.value / max) * 56) : 2,
                borderRadius: x.value ? '4px 4px 0 0' : 1,
                background: x.hour === peak.hour && x.value ? ui.performance : ui.performanceMuted,
                opacity: x.value ? 1 : 0.7,
              }}
            />
          ))}
        </div>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 294, height: 20, fontSize: 13, color: ui.textSecondary }}>
          <span style={{ position: 'absolute', left: 0 }}>7 h</span>
          <span style={{ position: 'absolute', left: `${((peak.hour - 7 + 0.5) / 14) * 100}%`, transform: 'translateX(-50%)', color: ui.performanceText, fontWeight: 600, whiteSpace: 'nowrap' }}>Pic {peak.hour} h</span>
          <span style={{ position: 'absolute', right: 0 }}>20 h</span>
        </div>
        <div style={{ position: 'absolute', left: 0, top: 328, width: SW, height: 80, background: ui.performanceSubtle, boxShadow: glowProfit ? `inset 0 0 0 ${2.5 * glowProfit}px ${ui.performance}` : undefined }}>
          <div style={{ position: 'absolute', left: 16, top: 14, fontSize: 16, fontWeight: 500, color: ui.performanceText }}>Bénéfice estimé</div>
          <div style={{ position: 'absolute', left: 16, top: 38, fontSize: 24, fontWeight: 600, color: ui.performanceText, letterSpacing: -0.25, ...TAB }}>{profit ?? fcfa(s.profit)}</div>
          <div style={{ position: 'absolute', right: 16, top: 14, fontSize: 16, fontWeight: 500, color: ui.performanceText }}>Marge</div>
          <div style={{ position: 'absolute', right: 16, top: 38, fontSize: 24, fontWeight: 600, color: ui.performanceText, ...TAB }}>
            {s.rate}
            {' '}%
          </div>
        </div>
        <div style={{ position: 'absolute', left: 0, top: 409, width: SW, height: 68, display: 'flex', borderBottom: `1px solid ${ui.border}` }}>
          <div style={{ flex: 1, padding: '10px 16px', borderRight: `1px solid ${ui.border}` }}>
            <div style={{ fontSize: 14, fontWeight: 500, color: ui.textSecondary }}>Ventes</div>
            <div style={{ fontSize: 18, fontWeight: 600, ...TAB }}>{count ?? s.count}</div>
          </div>
          <div style={{ flex: 1, padding: '10px 16px' }}>
            <div style={{ fontSize: 14, fontWeight: 500, color: ui.textSecondary }}>Panier moyen</div>
            <div style={{ fontSize: 18, fontWeight: 600, ...TAB }}>{average ?? fcfa(s.average)}</div>
          </div>
        </div>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 492 }}>
          <div style={{ fontSize: 14, fontWeight: 500, color: ui.textSecondary }}>Paiements</div>
          <div style={{ marginTop: 12, height: 9, borderRadius: 5, background: ui.compareMuted, overflow: 'hidden' }}>
            <div style={{ width: `${share * 100}%`, height: '100%', background: ui.compare }} />
          </div>
          <div style={{ marginTop: 10, display: 'flex', flexDirection: 'column', gap: 4, fontSize: 14, color: ui.textSecondary, ...TAB }}>
            <span style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
              <span style={{ width: 8, height: 8, borderRadius: 2, background: ui.compare }} />
              Espèces · {fcfa(s.cash)}
            </span>
            <span style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
              <span style={{ width: 8, height: 8, borderRadius: 2, background: ui.compareMuted }} />
              Mobile money · {fcfa(s.mobile)}
            </span>
          </div>
        </div>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 598, height: 134, borderRadius: 12, background: ui.surface, border: `1px solid ${ui.border}`, padding: '14px 16px' }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <Dot color={ui.success} label="Caisse ouverte" size={15} />
            <span style={{ fontSize: 18, fontWeight: 600, ...TAB }}>{fcfa(drawer)}</span>
          </div>
          <div style={{ marginTop: 6, fontSize: 14, color: ui.textSecondary, lineHeight: 1.45, ...TAB }}>
            Espèces dans le tiroir, depuis 7:55. Mobile money hors tiroir : {fcfa(s.mobile)}
          </div>
          <div style={{ position: 'absolute', right: 16, bottom: 14, display: 'flex', gap: 18, fontSize: 16, fontWeight: 600, color: ui.actionText }}>
            <span>Entrée / sortie</span>
            <span>Clôturer</span>
          </div>
        </div>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 760, display: 'flex', justifyContent: 'space-between', fontSize: 16, fontWeight: 600 }}>
          <span style={{ color: ui.textSecondary }}>Alertes de stock</span>
          <span style={{ color: ui.actionText }}>Voir tout</span>
        </div>
      </div>
      <NavBar active="home" />
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Vendre (`new_sale_page.dart`)                                       */
/* ------------------------------------------------------------------ */

export const SELL_ROW_Y = (i: number): number => 174 + i * 64;
export const sellPlus = (id: string): { x: number; y: number } => ({ x: 361, y: SELL_ROW_Y(products.findIndex((p) => p.id === id)) + 32 });
export const SELL_CHECKOUT = { x: 262, y: 736 } as const;

export const SellScreen: React.FC<{ qty?: Record<string, number>; net?: NetChip; time?: string; bars?: number[]; wifi?: number; pressCheckout?: number }> = ({
  qty = {},
  net = null,
  time,
  bars,
  wifi,
  pressCheckout = 0,
}) => {
  const lines = Object.entries(qty).filter(([, q]) => q > 0);
  const items = lines.reduce((t, [, q]) => t + q, 0);
  const total = lines.reduce((t, [id, q]) => t + product(id).price * q, 0);
  return (
    <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
      <StatusBar time={time} bars={bars} wifi={wifi} />
      <ScreenTitle
        right={
          <span style={{ display: 'flex', alignItems: 'center', gap: 22 }}>
            <NetIndicator state={net} />
            <GridIcon />
            <Icon name="printer" size={23} color={ui.text} stroke={1.7} />
          </span>
        }
      >
        Vendre
      </ScreenTitle>
      <Search placeholder="Nom ou code-barres" top={118} />
      {products.map((p, i) => {
        const q = qty[p.id] ?? 0;
        return (
          <div key={p.id} style={{ position: 'absolute', left: 0, top: SELL_ROW_Y(i), width: SW, height: 64, background: ui.surface, borderBottom: `1px solid ${ui.border}`, display: 'flex', alignItems: 'center', gap: 12, padding: '0 16px' }}>
            {q > 0 ? <div style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: 4, background: ui.action }} /> : null}
            <Thumb />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 16 }}>{p.name}</div>
              <div style={{ fontSize: 14, color: ui.textSecondary, ...TAB }}>{fcfa(p.price)}</div>
            </div>
            {q > 0 ? (
              <div style={{ width: 120, height: 44, borderRadius: 8, border: `1px solid ${ui.borderStrong}`, display: 'flex', alignItems: 'center', justifyContent: 'space-around' }}>
                <Icon name="trash" size={18} color={ui.text} stroke={1.7} />
                <span style={{ fontSize: 16, fontWeight: 600, ...TAB }}>{q}</span>
                <Icon name="plus" size={20} color={ui.text} stroke={1.8} />
              </div>
            ) : (
              <div style={{ width: 48, height: 48, borderRadius: 8, border: `1px solid ${ui.border}`, background: ui.surface, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                <Icon name="plus" size={22} color={ui.text} stroke={1.8} />
              </div>
            )}
          </div>
        );
      })}
      <div style={{ position: 'absolute', left: 0, top: 696, width: SW, height: 80, background: ui.surface, borderTop: `1px solid ${ui.border}` }}>
        {items > 0 ? (
          <>
            <div style={{ position: 'absolute', left: 22, top: 26, display: 'flex', alignItems: 'center', gap: 10, fontSize: 16, fontWeight: 600 }}>
              <Icon name="chevronUp" size={18} color={ui.text} stroke={2} />
              {items} article{items > 1 ? 's' : ''}
            </div>
            <Button label={`Encaisser · ${fcfa(total)}`} top={12} left={139} right={16} height={56} pressed={pressCheckout} />
          </>
        ) : (
          <div style={{ position: 'absolute', left: 16, right: 16, top: 16, fontSize: 16, color: ui.textSecondary, lineHeight: 1.5 }}>Touchez un produit ou scannez-le pour commencer.</div>
        )}
      </div>
      <NavBar active="sell" />
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Encaisser                                                           */
/* ------------------------------------------------------------------ */

export const CHECKOUT_VALIDATE = { x: 201, y: 800 } as const;

export const CheckoutScreen: React.FC<{ sale: Sale; pressValidate?: number; time?: string; bars?: number[]; wifi?: number }> = ({ sale, pressValidate = 0, time, bars, wifi }) => {
  const total = saleTotal(sale);
  const count = sale.lines.reduce((t, l) => t + l.qty, 0);
  return (
    <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
      <StatusBar time={time} bars={bars} wifi={wifi} />
      <div style={{ position: 'absolute', left: 16, right: 16, top: 72, height: 40, display: 'flex', alignItems: 'center', gap: 28 }}>
        <Icon name="back" size={24} color={ui.text} stroke={1.9} />
        <span style={{ fontSize: 22, fontWeight: 600, flex: 1 }}>Encaisser</span>
        <span style={{ fontSize: 16, fontWeight: 600, color: ui.textSecondary }}>Vider</span>
      </div>
      <div style={{ position: 'absolute', left: 16, right: 16, top: 144, display: 'flex', justifyContent: 'space-between', fontSize: 16, fontWeight: 600, color: ui.textSecondary }}>
        <span>Articles · {count}</span>
        <span style={{ fontSize: 14, fontWeight: 500 }}>Touchez pour modi…</span>
      </div>
      {sale.lines.map((l, i) => {
        const p = product(l.id);
        return (
          <div key={l.id} style={{ position: 'absolute', left: 0, top: 178 + i * 67, width: SW, height: 67, background: ui.surface, borderBottom: `1px solid ${ui.border}`, display: 'flex', alignItems: 'center', gap: 12, padding: '0 16px' }}>
            <Thumb />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 16 }}>{p.name}</div>
              <div style={{ fontSize: 14, color: ui.textSecondary, ...TAB }}>
                {l.qty} × {fcfa(p.price)}
              </div>
            </div>
            <span style={{ fontSize: 16, ...TAB, alignSelf: 'flex-start', marginTop: 14 }}>{fcfa(p.price * l.qty)}</span>
          </div>
        );
      })}
      <div style={{ position: 'absolute', left: 16, right: 16, top: 178 + sale.lines.length * 67 + 16 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: ui.actionText, fontSize: 16, fontWeight: 600, paddingBottom: 14, borderBottom: `1px solid ${ui.border}` }}>
          <Icon name="tag" size={20} color={ui.actionText} stroke={1.7} />
          Remise sur le total
        </div>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: 12 }}>
          <span style={{ fontSize: 16, fontWeight: 500 }}>Total</span>
          <span style={{ fontSize: 24, fontWeight: 600, ...TAB }}>{fcfa(total)}</span>
        </div>
        <div style={{ marginTop: 34, fontSize: 14, fontWeight: 500, color: ui.textSecondary }}>Paiement</div>
        <div style={{ marginTop: 12, height: 48, borderRadius: 8, background: ui.sunken, display: 'flex', padding: 4, fontSize: 16 }}>
          {['Espèces', 'Mobile money', 'Les deux'].map((m, i) => (
            <span key={m} style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', borderRadius: 6, background: i === 0 ? ui.surface : 'transparent', color: i === 0 ? ui.text : ui.textSecondary, fontWeight: i === 0 ? 600 : 500 }}>
              {m}
            </span>
          ))}
        </div>
        <div style={{ marginTop: 20, fontSize: 14, fontWeight: 500 }}>Montant reçu</div>
        <div style={{ marginTop: 6, height: 50, borderRadius: 8, border: `1px solid ${ui.borderStrong}`, background: ui.surface, display: 'flex', alignItems: 'center', padding: '0 16px', fontSize: 16, color: ui.textSecondary, ...TAB }}>
          {formatNumber(total)}
        </div>
        <div style={{ marginTop: 26, display: 'flex', gap: 8 }}>
          <span style={{ flex: 1, height: 44, borderRadius: 8, border: `2px solid ${ui.action}`, background: ui.surface, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16, fontWeight: 600 }}>Exact</span>
          <span style={{ flex: 1, height: 44, borderRadius: 8, border: `1px solid ${ui.border}`, background: ui.surface, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16, fontWeight: 500, ...TAB }}>5 000</span>
        </div>
      </div>
      <div style={{ position: 'absolute', left: 0, top: 712, width: SW, height: SH - 712, background: ui.surface, borderTop: `1px solid ${ui.border}` }}>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 10, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <span style={{ fontSize: 16, color: ui.textSecondary }}>À rendre au client</span>
          <span style={{ fontSize: 32, fontWeight: 600, ...TAB }}>0 FCFA</span>
        </div>
        <Button label="Valider la vente" top={60} pressed={pressValidate} />
      </div>
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Vente enregistrée (imprimante mémorisée)                            */
/* ------------------------------------------------------------------ */

export const SHEET_PRINT = { x: 201, y: 650 } as const;

export const SaleDoneSheet: React.FC<{
  sale: Sale;
  receiptNo?: number;
  pending?: boolean;
  /** 0 → 1 : passage de « en attente » au numéro de reçu. */
  synced?: number;
  printed?: boolean;
  pressPrint?: number;
  rise?: number;
}> = ({ sale, receiptNo = 7, pending = false, synced = 0, printed = false, pressPrint = 0, rise = 1 }) => {
  const top = 500;
  return (
    <>
      <div style={{ position: 'absolute', inset: 0, background: ui.scrim, opacity: rise, zIndex: 70 }} />
      <div style={{ position: 'absolute', left: 0, top: top + (1 - rise) * (SH - top), width: SW, height: SH - top + 40, background: ui.surface, borderRadius: '16px 16px 0 0', zIndex: 80, padding: '26px 16px' }}>
        <div style={{ fontSize: 20, fontWeight: 600, letterSpacing: -0.1 }}>Vente enregistrée</div>
        <div style={{ position: 'relative', height: 24, marginTop: 8 }}>
          {pending ? (
            <div style={{ position: 'absolute', opacity: 1 - synced, transform: `translateY(${-synced * 12}px)` }}>
              <Dot color={ui.warning} label="En attente de synchro · n° de reçu au retour du réseau" size={13.5} />
            </div>
          ) : null}
          <div style={{ position: 'absolute', fontSize: 14, color: ui.textSecondary, opacity: pending ? synced : 1, transform: `translateY(${pending ? (1 - synced) * 12 : 0}px)`, ...TAB }}>
            Reçu n° {receiptNo} · Espèces · {fcfa(saleTotal(sale))}
          </div>
        </div>
        <Button label={printed ? 'Imprimer de nouveau' : 'Imprimer le reçu'} top={122} pressed={pressPrint} />
        {printed ? (
          <div style={{ position: 'absolute', left: 16, top: 184 }}>
            <Dot color={ui.success} label="Reçu imprimé" size={14} />
          </div>
        ) : null}
        <Button label="WhatsApp" kind="secondary" top={214} right={SW / 2 + 4} height={48} />
        <Button label="Reçu PDF" kind="secondary" top={214} left={SW / 2 + 4} height={48} />
        <Button label="Nouvelle vente" kind="secondary" top={270} height={48} />
      </div>
    </>
  );
};

/* ------------------------------------------------------------------ */
/* Stock                                                               */
/* ------------------------------------------------------------------ */

export const STOCK_ROW_Y = (i: number): number => 254 + i * 64;

export const StockScreen: React.FC<{
  stocks: Record<string, number>;
  sugar?: React.ReactNode;
  sugarLow?: number;
  lowCount?: React.ReactNode;
  highlight?: number;
}> = ({ stocks, sugar, sugarLow = 1, lowCount = 1, highlight = 0 }) => {
  const value = products.reduce((t, p) => t + p.price * (stocks[p.id] ?? p.stock), 0);
  return (
    <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
      <StatusBar />
      <ScreenTitle right={<Icon name="more" size={24} color={ui.text} />}>Stock</ScreenTitle>
      <div style={{ position: 'absolute', left: 16, right: 16, top: 122, display: 'flex', justifyContent: 'space-between', fontSize: 14, color: ui.textSecondary, ...TAB }}>
        <span>{products.length} produits · valeur du stock</span>
        <span style={{ fontSize: 16, fontWeight: 500, color: ui.text }}>{fcfa(value)}</span>
      </div>
      <Search placeholder="Nom ou code-barres" top={154} />
      <div style={{ position: 'absolute', left: 0, top: 214, width: SW, height: 40, borderBottom: `1px solid ${ui.border}`, display: 'flex', gap: 22, padding: '0 20px', fontSize: 16, fontWeight: 500, color: ui.textSecondary }}>
        <span style={{ color: ui.text, fontWeight: 600, borderBottom: `3px solid ${ui.action}`, height: 37 }}>Tous</span>
        <span style={TAB}>Stock bas {lowCount}</span>
        <span>Ruptures 0</span>
      </div>
      {products.map((p, i) => {
        const isSugar = p.id === 'sucre';
        const q = stocks[p.id] ?? p.stock;
        const low = isSugar ? sugarLow : q <= p.minStock ? 1 : 0;
        return (
          <div
            key={p.id}
            style={{
              position: 'absolute',
              left: 0,
              top: STOCK_ROW_Y(i),
              width: SW,
              height: 64,
              background: isSugar && highlight ? `rgba(249,241,226,${highlight})` : ui.surface,
              borderBottom: `1px solid ${ui.border}`,
              display: 'flex',
              alignItems: 'center',
              gap: 12,
              padding: '0 16px',
            }}
          >
            {isSugar && highlight ? <div style={{ position: 'absolute', left: 0, top: 0, bottom: 0, width: 4, background: ui.warning, opacity: highlight }} /> : null}
            <Thumb />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 16 }}>{p.name}</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: 14, color: ui.textSecondary, ...TAB }}>
                {fcfa(p.price)}
                <span style={{ position: 'relative', display: 'inline-flex' }}>
                  <span style={{ opacity: 1 - low }}>
                    <Dot color={ui.success} label="Disponible" size={14} />
                  </span>
                  <span style={{ position: 'absolute', left: 0, opacity: low }}>
                    <Dot color={ui.warning} label="Stock bas" size={14} />
                  </span>
                </span>
              </div>
            </div>
            <span style={{ fontSize: 18, fontWeight: 600, ...TAB, minWidth: 26, textAlign: 'right' }}>{isSugar && sugar !== undefined ? sugar : q}</span>
            <span style={{ fontSize: 16, fontWeight: 600, color: ui.actionText, marginLeft: 6 }}>Ajuster</span>
          </div>
        );
      })}
      <div style={{ position: 'absolute', right: 16, top: 704, height: 56, borderRadius: 12, background: ui.action, color: '#fff', display: 'flex', alignItems: 'center', gap: 10, padding: '0 22px', fontSize: 16, fontWeight: 600 }}>
        <Icon name="plus" size={22} color="#fff" stroke={2} />
        Nouveau produit
      </div>
      <NavBar active="stock" />
    </div>
  );
};

/* ------------------------------------------------------------------ */
/* Historique                                                          */
/* ------------------------------------------------------------------ */

export const HIST_ROW_Y = (i: number): number => 262 + i * 60;

export const HistoryScreen: React.FC<{
  sales: Sale[];
  /** Visibilité de chaque ligne (index dans `sales`, 0 = la plus récente). */
  visible?: number[];
  count?: React.ReactNode;
  total?: React.ReactNode;
  flash?: number[];
  time?: string;
}> = ({ sales, visible, count, total, flash, time = '11:21' }) => (
  <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
    <StatusBar time={time} />
    <ScreenTitle>Historique</ScreenTitle>
    <Search placeholder="Produit, montant ou n° de reçu" top={118} scanner={false} />
    <div style={{ position: 'absolute', left: 0, top: 176, width: SW, height: 42, borderBottom: `1px solid ${ui.border}`, display: 'flex', gap: 26, padding: '0 20px', fontSize: 16, fontWeight: 500, color: ui.textSecondary, whiteSpace: 'nowrap' }}>
      <span style={{ color: ui.text, fontWeight: 600, borderBottom: `3px solid ${ui.action}`, height: 39 }}>Aujourd’hui</span>
      <span>Hier</span>
      <span>7 jours</span>
      <span>Ce mois-ci</span>
      <span>Dates</span>
    </div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 230, display: 'flex', justifyContent: 'space-between', alignItems: 'center', ...TAB }}>
      <span style={{ fontSize: 14, color: ui.textSecondary }}>{count}</span>
      <span style={{ fontSize: 16, fontWeight: 600 }}>{total}</span>
    </div>
    {sales.map((s, i) => {
      const v = visible ? (visible[i] ?? 0) : 1;
      const n = sales.length - i;
      const names = s.lines.map((l) => `${product(l.id).name}${l.qty > 1 ? ` ×${l.qty}` : ''}`).join(', ');
      return (
        <div
          key={s.time}
          style={{
            position: 'absolute',
            left: 0,
            top: HIST_ROW_Y(i),
            width: SW,
            height: 60,
            background: ui.surface,
            borderBottom: `1px solid ${ui.border}`,
            padding: '8px 16px',
            opacity: v,
            boxShadow: flash && flash[i] ? `inset 0 0 0 999px rgba(57,132,119,${0.14 * flash[i]})` : undefined,
          }}
        >
          <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 16, fontWeight: 500, ...TAB }}>
            <span>
              Vente n° {n} · {s.time}
            </span>
            <span>{fcfa(saleTotal(s))}</span>
          </div>
          <div style={{ fontSize: 14, color: ui.textSecondary, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
            {names} · {s.payment === 'cash' ? 'Espèces' : 'Mobile money'}
          </div>
        </div>
      );
    })}
    <NavBar active="history" />
  </div>
);
