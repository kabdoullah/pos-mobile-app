/**
 * La boutique en papier découpé : un décor en plans superposés, vu en
 * perspective. `t` est le temps du monde (il s'arrête à la coupure), `cold`
 * la teinte figée (0 chaude → 1 indigo), `bars` la hauteur des quatre
 * colonnes du réseau. La caméra (`yaw`, `pitch`) reste libre quand `t` est figé.
 */
import React, { createContext, useContext } from 'react';
import { c3, fonts, worldColor } from './theme';

export const WW = 1400;
export const WH = 1200;
const GROUND = 1060;

type Paint = (color: string) => string;

const PERSPECTIVE = 2300;
const CamContext = createContext({ yaw: 0, pitch: 0 });

/** Projection du point (x, y) du plan `z`, vu par la caméra (équivaut à perspective + rotateX + rotateY en CSS). */
const project = (x: number, y: number, z: number, yaw: number, pitch: number): [number, number] => {
  const [a, b] = [(yaw * Math.PI) / 180, (pitch * Math.PI) / 180];
  const [dx, dy] = [x - WW / 2, y - GROUND];
  const vx = dx * Math.cos(a) + z * Math.sin(a);
  const vz = -dx * Math.sin(a) + z * Math.cos(a);
  const vy = dy * Math.cos(b) - vz * Math.sin(b);
  const depth = dy * Math.sin(b) + vz * Math.cos(b);
  const k = PERSPECTIVE / (PERSPECTIVE - depth);
  const [px, py] = [WW / 2, WH * 0.62];
  return [px + (WW / 2 + vx - px) * k, py + (GROUND + vy - py) * k];
};

/**
 * Plan de papier à la profondeur `z` ; l'ombre portée donne l'épaisseur. La perspective
 * est approchée autour de `at` par une transformation plane : de vrais calques 3D, trop
 * nombreux, n'étaient pas toujours peints à temps par Chrome et le film clignotait.
 */
const Plane: React.FC<{ z: number; children: React.ReactNode; shadow?: number; cold: number; style?: React.CSSProperties; at?: [number, number] }> = ({ z, children, shadow = 14, cold, style, at = [WW / 2, 760] }) => {
  const { yaw, pitch } = useContext(CamContext);
  const [x, y] = at;
  const o = project(x, y, z, yaw, pitch);
  const e = 100;
  const [xl, xr, yt, yb] = [project(x - e, y, z, yaw, pitch), project(x + e, y, z, yaw, pitch), project(x, y - e, z, yaw, pitch), project(x, y + e, z, yaw, pitch)];
  const m = [(xr[0] - xl[0]) / (2 * e), (xr[1] - xl[1]) / (2 * e), (yb[0] - yt[0]) / (2 * e), (yb[1] - yt[1]) / (2 * e)] as const;
  const tx = o[0] - m[0] * x - m[2] * y;
  const ty = o[1] - m[1] * x - m[3] * y;
  return (
    <svg
      viewBox={`0 0 ${WW} ${WH}`}
      width={WW}
      height={WH}
      style={{
        position: 'absolute',
        left: 0,
        top: 0,
        overflow: 'visible',
        zIndex: Math.round(z) + 1000,
        transformOrigin: '0 0',
        transform: `matrix(${[...m, tx, ty].join(',')})`,
        filter: shadow ? `drop-shadow(0 ${shadow}px ${shadow * 0.9}px ${cold > 0.5 ? 'rgba(18,26,58,0.34)' : 'rgba(84,34,10,0.32)'})` : undefined,
        ...style,
      }}
    >
      {children}
    </svg>
  );
};

/* ------------------------------------------------------------------ */
/* Produits (sans marque)                                              */
/* ------------------------------------------------------------------ */

type ItemId = 'riz' | 'eau' | 'huile' | 'lait' | 'savon' | 'sucre';

/** Produit centré en bas sur (0, 0), environ 90 unités de haut. */
export const Item: React.FC<{ id: ItemId; c: Paint }> = ({ id, c }) => {
  switch (id) {
    case 'riz':
      return (
        <g>
          <path d="M-36 0 Q-44 -46 -34 -86 L34 -86 Q44 -46 36 0 Z" fill={c('#FFF1D8')} />
          <path d="M-34 -86 L34 -86 L30 -100 L-30 -100 Z" fill={c('#EBCF9F')} />
          <path d="M-39 -62 Q0 -54 39 -62 L39 -26 Q0 -18 -39 -26 Z" fill={c(c3.terracotta)} />
          <text x={0} y={-33} textAnchor="middle" fontFamily={fonts.display} fontWeight={850} fontSize={25} fill={c('#FFF1D8')}>RIZ</text>
        </g>
      );
    case 'eau':
      return (
        <g>
          <path d="M-17 0 L-17 -62 Q-17 -74 -8 -80 L8 -80 Q17 -74 17 -62 L17 0 Q0 5 -17 0 Z" fill={c('#A9DAD6')} />
          <rect x={-8} y={-94} width={16} height={14} rx={3} fill={c(c3.teal)} />
          <rect x={-17} y={-52} width={34} height={24} fill={c(c3.teal)} />
          <rect x={-11} y={-72} width={5} height={64} rx={2.5} fill={c('#E4F6F3')} />
        </g>
      );
    case 'huile':
      return (
        <g>
          <path d="M-22 0 L-22 -58 Q-22 -72 -8 -78 L8 -78 Q22 -72 22 -58 L22 0 Q0 5 -22 0 Z" fill={c('#F0B429')} />
          <rect x={-8} y={-92} width={16} height={15} rx={3} fill={c(c3.terracotta)} />
          <rect x={-22} y={-48} width={44} height={28} fill={c('#FFF1D8')} />
          <circle cx={0} cy={-34} r={9} fill={c(c3.terracotta)} />
        </g>
      );
    case 'lait':
      return (
        <g>
          <rect x={-24} y={-62} width={48} height={62} rx={5} fill={c('#FFFFFF')} />
          <rect x={-26} y={-68} width={52} height={11} rx={4} fill={c('#D9C6A8')} />
          <path d="M-24 -40 Q0 -52 24 -40 L24 -14 Q0 -26 -24 -14 Z" fill={c(c3.teal)} />
        </g>
      );
    case 'savon':
      return (
        <g>
          <rect x={-32} y={-34} width={64} height={34} rx={8} fill={c('#D9704A')} />
          <rect x={-20} y={-26} width={40} height={18} rx={9} fill={c('#F3A583')} />
        </g>
      );
    case 'sucre':
      return (
        <g>
          <rect x={-28} y={-56} width={56} height={56} rx={4} fill={c('#FFF1D8')} />
          <rect x={-28} y={-40} width={56} height={22} fill={c(c3.gold)} />
          <rect x={-9} y={-37} width={16} height={16} rx={2} fill={c('#FFFFFF')} />
        </g>
      );
  }
};

/* ------------------------------------------------------------------ */
/* Décor                                                               */
/* ------------------------------------------------------------------ */

const COLS = [
  { x: 40, h: 470 },
  { x: 390, h: 850 },
  { x: 740, h: 1020 },
  { x: 1090, h: 1190 },
] as const;
const COL_W = 230;

/** Les quatre barres du réseau, à l'échelle d'un immeuble. */
const Columns: React.FC<{ bars: number[]; cold: number; c: Paint }> = ({ bars, cold, c }) => (
  <Plane z={-300} cold={cold} shadow={22}>
    <defs>
      <clipPath id="c3-ground">
        <rect x={-600} y={-1600} width={WW + 1200} height={1600 + GROUND} />
      </clipPath>
    </defs>
    <g clipPath="url(#c3-ground)">
      {COLS.map((col, i) => {
        const lv = bars[i] ?? 1;
        const top = GROUND - col.h * lv;
        return (
          <g key={i}>
            <rect x={col.x} y={top} width={COL_W} height={col.h + 60} rx={34} fill={c(c3.cream)} />
            <rect x={col.x + COL_W - 46} y={top} width={46} height={col.h + 60} rx={23} fill={c('#F6DDB4')} />
            <rect x={col.x + 26} y={top + 34} width={22} height={Math.max(0, col.h * lv - 80)} rx={11} fill={c('#FFFFFF')} opacity={0.75} />
          </g>
        );
      })}
    </g>
    {/* Fentes au sol : la place des colonnes reste visible quand elles sont rentrées. */}
    {COLS.map((col, i) => (
      <rect key={i} x={col.x - 8} y={GROUND - 9} width={COL_W + 16} height={18} rx={9} fill={c(c3.cacao)} opacity={0.55} />
    ))}
  </Plane>
);

/** Frise en losanges, d'inspiration pagne. */
const Frieze: React.FC<{ x: number; y: number; w: number; h: number; c: Paint; a: string; b: string; n: number }> = ({ x, y, w, h, c, a, b, n }) => {
  const s = w / n;
  return (
    <g>
      {Array.from({ length: n }, (_, i) => {
        const cx = x + s * (i + 0.5);
        const cy = y + h / 2;
        return (
          <g key={i}>
            <path d={`M${cx} ${y + 4} L${cx + s * 0.44} ${cy} L${cx} ${y + h - 4} L${cx - s * 0.44} ${cy} Z`} fill={c(i % 2 ? a : b)} />
            <circle cx={cx} cy={cy} r={Math.min(s, h) * 0.13} fill={c(c3.cream)} />
          </g>
        );
      })}
    </g>
  );
};

const SHOP = { l: 330, r: 1070, top: 400 } as const;

const Interior: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => {
  const row = (y: number, ids: ItemId[], x0: number, step: number): React.ReactNode =>
    ids.map((id, i) => (
      <g key={`${y}-${i}`} transform={`translate(${x0 + i * step} ${y}) scale(0.86)`}>
        <Item id={id} c={c} />
      </g>
    ));
  const spin = t * 13;
  return (
    <>
      <Plane z={-150} cold={cold} shadow={16}>
        <rect x={SHOP.l} y={SHOP.top} width={SHOP.r - SHOP.l} height={GROUND - SHOP.top} fill={c('#8E4A24')} />
        <rect x={SHOP.l + 26} y={SHOP.top + 40} width={SHOP.r - SHOP.l - 52} height={GROUND - SHOP.top - 40} fill={c('#6B3417')} />
      </Plane>
      <Plane z={-90} cold={cold} shadow={10}>
        {[690, 812].map((y) => (
          <rect key={y} x={SHOP.l + 40} y={y} width={SHOP.r - SHOP.l - 80} height={13} rx={3} fill={c('#C98550')} />
        ))}
        {row(690, ['huile', 'huile', 'lait', 'lait', 'sucre', 'eau', 'eau', 'huile', 'lait'], SHOP.l + 80, 72)}
        {row(812, ['savon', 'riz', 'riz', 'eau', 'eau', 'sucre', 'sucre', 'riz', 'savon'], SHOP.l + 80, 72)}
        {/* Ventilateur : ses pales s'arrêtent avec le monde. */}
        <g transform="translate(700 500)">
          <rect x={-3} y={-60} width={6} height={60} fill={c(c3.cacaoDeep)} />
          {[0, 120, 240].map((a) => (
            <ellipse key={a} cx={Math.cos(((a + spin) * Math.PI) / 180) * 58} cy={2} rx={Math.max(8, Math.abs(Math.cos(((a + spin) * Math.PI) / 180)) * 54)} ry={7} fill={c('#E9C79A')} />
          ))}
          <circle r={11} fill={c(c3.gold)} />
        </g>
      </Plane>
    </>
  );
};

const Awning: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => {
  const n = 10;
  const l = SHOP.l - 50;
  const w = SHOP.r - SHOP.l + 100;
  const s = w / n;
  return (
    <Plane z={70} cold={cold} shadow={20}>
      <g transform="translate(0 -96)">
      {/* Poteaux */}
      <rect x={SHOP.l - 14} y={560} width={24} height={GROUND - 464} rx={6} fill={c('#A85A2C')} />
      <rect x={SHOP.r - 10} y={560} width={24} height={GROUND - 464} rx={6} fill={c('#A85A2C')} />
      {Array.from({ length: n }, (_, i) => {
        const x = l + i * s;
        const wave = Math.sin(t / 9 + i * 0.9) * 5;
        const fill = c(i % 2 ? c3.cream : c3.terracotta);
        return (
          <g key={i}>
            <path d={`M${l + 40 + (i * (w - 80)) / n} 476 L${l + 40 + ((i + 1) * (w - 80)) / n} 476 L${x + s} 596 L${x} 596 Z`} fill={fill} />
            <path d={`M${x} 594 L${x + s} 594 L${x + s} ${612 + wave} A${s / 2} ${s / 2.4} 0 0 1 ${x} ${612 + wave} Z`} fill={fill} />
          </g>
        );
      })}
      {/* Enseigne */}
      <rect x={470} y={376} width={460} height={112} rx={18} fill={c(c3.teal)} />
      <rect x={482} y={388} width={436} height={88} rx={12} fill="none" stroke={c(c3.cream)} strokeWidth={3} />
      <text x={700} y={450} textAnchor="middle" fontFamily={fonts.display} fontWeight={820} fontSize={54} letterSpacing={-1} fill={c(c3.cream)}>
        Chez Awa
      </text>
      </g>
    </Plane>
  );
};

const Counter: React.FC<{ cold: number; c: Paint }> = ({ cold, c }) => (
  <Plane z={130} cold={cold} shadow={18}>
    <rect x={SHOP.l + 6} y={880} width={SHOP.r - SHOP.l - 12} height={GROUND - 880} rx={8} fill={c('#D9824A')} />
    <Frieze x={SHOP.l + 26} y={912} w={SHOP.r - SHOP.l - 52} h={106} c={c} a={c3.teal} b={c3.gold} n={9} />
    <rect x={SHOP.l - 22} y={858} width={SHOP.r - SHOP.l + 44} height={32} rx={10} fill={c('#7A3E1D')} />
    <g transform="translate(400 858) scale(1.05)"><Item id="riz" c={c} /></g>
    <g transform="translate(470 858)"><Item id="savon" c={c} /></g>
    <g transform="translate(1000 858)"><Item id="huile" c={c} /></g>
  </Plane>
);

/* ------------------------------------------------------------------ */
/* Personnages : silhouettes, sans visage détaillé                     */
/* ------------------------------------------------------------------ */

const Arm: React.FC<{ x1: number; y1: number; x2: number; y2: number; x3: number; y3: number; sleeve: string; skin: string; w?: number }> = ({ x1, y1, x2, y2, x3, y3, sleeve, skin, w = 34 }) => (
  <g strokeLinecap="round" strokeLinejoin="round" fill="none">
    <path d={`M${x1} ${y1} L${x2} ${y2} L${x3} ${y3}`} stroke={skin} strokeWidth={w * 0.8} />
    <path d={`M${x1} ${y1} L${x1 + (x2 - x1) * 0.8} ${y1 + (y2 - y1) * 0.8}`} stroke={sleeve} strokeWidth={w * 1.25} />
    <circle cx={x3} cy={y3} r={w * 0.5} fill={skin} stroke="none" />
  </g>
);

const Awa: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => {
  const bob = Math.abs(Math.sin((t / 20) * Math.PI)) * 7;
  const swing = Math.sin((t / 40) * Math.PI * 2);
  const skin = c('#6B3A20');
  return (
    <Plane z={40} cold={cold} shadow={12}>
      <g transform={`translate(700 ${18 - bob})`}>
        <Arm x1={-62} y1={752} x2={-132} y2={800} x3={-176 + swing * 16} y3={752 - swing * 22} sleeve={c(c3.gold)} skin={skin} />
        <path d="M-84 900 L-78 756 Q-70 716 -30 712 L30 712 Q70 716 78 756 L84 900 Z" fill={c(c3.gold)} />
        {[0, 1, 2].map((r) =>
          [0, 1, 2, 3].map((q) => <circle key={`${r}${q}`} cx={-54 + q * 36} cy={752 + r * 40} r={9} fill={c(r % 2 ? c3.teal : c3.terracotta)} />),
        )}
        <rect x={-17} y={682} width={34} height={42} rx={14} fill={skin} />
        <ellipse cx={0} cy={650} rx={43} ry={49} fill={skin} />
        {/* Foulard noué */}
        <path d="M-50 648 Q-58 582 0 578 Q58 582 50 648 Q26 616 0 616 Q-26 616 -50 648 Z" fill={c(c3.terracotta)} />
        <path d="M-6 590 Q-46 548 -30 536 Q-6 540 2 574 Q14 534 40 544 Q46 566 10 592 Z" fill={c('#DB6C3F')} />
        <circle cx={-46} cy={668} r={6} fill={c(c3.gold)} />
        <circle cx={46} cy={668} r={6} fill={c(c3.gold)} />
        <Arm x1={62} y1={752} x2={128} y2={806} x3={172 - swing * 14} y3={770 + swing * 24} sleeve={c(c3.gold)} skin={skin} />
      </g>
    </Plane>
  );
};

/** Client à gauche, de dos : casquette, cabas ; tend la main vers le comptoir. */
const ClientLeft: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => {
  const bob = Math.abs(Math.sin((t / 20) * Math.PI + 0.6)) * 9;
  const reach = Math.sin((t / 40) * Math.PI * 2 + 0.8);
  const skin = c('#4E2814');
  return (
    <Plane z={270} at={[262, 900]} cold={cold} shadow={26}>
      <g transform={`translate(262 ${-bob})`}>
        <path d="M-58 1140 L-52 950 L52 950 L58 1140 L10 1140 L0 1000 L-10 1140 Z" fill={c('#2F4C66')} />
        <path d="M-88 980 L-80 790 Q-70 744 -26 740 L30 740 Q74 744 82 790 L86 980 Z" fill={c(c3.teal)} />
        <rect x={-88} y={852} width={174} height={22} fill={c(c3.cream)} />
        <rect x={-88} y={890} width={174} height={10} fill={c(c3.gold)} />
        <rect x={-18} y={706} width={38} height={46} rx={15} fill={skin} />
        <ellipse cx={2} cy={672} rx={46} ry={51} fill={skin} />
        <path d="M-48 662 Q-48 612 4 612 Q56 612 52 658 L96 664 Q98 676 84 676 L-46 676 Z" fill={c('#2F4C66')} />
        <Arm x1={64} y1={792} x2={130} y2={830} x3={196 + reach * 14} y3={786 - reach * 18} sleeve={c(c3.teal)} skin={skin} w={38} />
        <Arm x1={-66} y1={792} x2={-96} y2={880} x3={-92} y3={962} sleeve={c(c3.teal)} skin={skin} w={38} />
        <path d="M-150 976 L-34 976 L-46 1110 L-138 1110 Z" fill={c(c3.gold)} />
        <path d="M-122 978 Q-92 930 -62 978" fill="none" stroke={c(c3.cacao)} strokeWidth={7} />
        <Frieze x={-138} y={1020} w={92} h={44} c={c} a={c3.terracotta} b={c3.cacao} n={3} />
      </g>
    </Plane>
  );
};

/** Cliente à droite : robe en pagne, chignon, billet à la main. */
const ClientRight: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => {
  const bob = Math.abs(Math.sin((t / 20) * Math.PI + 1.4)) * 9;
  const reach = Math.sin((t / 40) * Math.PI * 2 + 2.4);
  const skin = c('#7B4526');
  const hx = -190 - reach * 12;
  const hy = 776 + reach * 16;
  return (
    <Plane z={300} at={[1150, 900]} cold={cold} shadow={26}>
      <g transform={`translate(1150 ${-bob})`}>
        <path d="M-62 900 L-104 1140 L108 1140 L64 900 Z" fill={c(c3.terracotta)} />
        <path d="M-70 910 L-66 792 Q-58 748 -20 744 L26 744 Q66 748 70 792 L72 910 Z" fill={c(c3.terracotta)} />
        {[0, 1, 2, 3, 4].map((r) =>
          [0, 1, 2, 3].map((q) => (
            <path
              key={`${r}${q}`}
              transform={`translate(${(-48 + q * 32) * (1 + Math.max(0, r - 1) * 0.16)} ${800 + r * 66})`}
              d="M0 -15 L11 0 L0 15 L-11 0 Z"
              fill={c((r + q) % 2 ? c3.gold : c3.cream)}
            />
          )),
        )}
        <rect x={-66} y={894} width={134} height={18} fill={c(c3.teal)} />
        <rect x={-18} y={706} width={36} height={48} rx={14} fill={skin} />
        <ellipse cx={0} cy={674} rx={43} ry={49} fill={skin} />
        <path d="M-44 684 Q-54 616 0 614 Q54 616 46 700 Q36 650 -6 644 Q-34 646 -44 684 Z" fill={c('#24110A')} />
        <circle cx={26} cy={604} r={30} fill={c('#24110A')} />
        <circle cx={40} cy={694} r={8} fill={c(c3.gold)} />
        <Arm x1={-54} y1={796} x2={-128} y2={832} x3={hx} y3={hy} sleeve={c(c3.terracotta)} skin={skin} w={36} />
        <g transform={`translate(${hx - 16} ${hy - 26}) rotate(-14)`}>
          <rect x={-52} y={-28} width={104} height={52} rx={5} fill={c('#8FBF9A')} />
          <rect x={-45} y={-21} width={90} height={38} rx={3} fill="none" stroke={c('#3F7A55')} strokeWidth={3} />
          <circle cx={0} cy={-2} r={13} fill={c('#3F7A55')} />
        </g>
      </g>
    </Plane>
  );
};

/* ------------------------------------------------------------------ */
/* En l'air : pièces, produits et montants, au rythme de la musique     */
/* ------------------------------------------------------------------ */

/** Arc balistique : position à la phase `p` (0 → 1). */
const arc = (p: number, x0: number, y0: number, x1: number, y1: number, h: number): { x: number; y: number } => ({
  x: x0 + (x1 - x0) * p,
  y: y0 + (y1 - y0) * p - 4 * h * p * (1 - p),
});

interface Flying {
  id: ItemId | 'coin';
  start: number;
  len: number;
  from: [number, number];
  to: [number, number];
  h: number;
  z: number;
  scale: number;
  turns: number;
}

/** Instant du gel : le dernier choc des colonnes. Le cycle dure 120 images (6 temps). */
export const FREEZE = 144;
const CYCLE = 120;
/** Temps écoulé depuis le dernier départ (négatif avant le premier). */
const since = (t: number, start: number): number => (t < start ? -1 : (t - start) % CYCLE);

const FLIGHTS: Flying[] = [
  { id: 'riz', start: 4, len: 34, from: [560, 780], to: [250, 920], h: 210, z: 210, scale: 1.15, turns: -0.12 },
  { id: 'coin', start: 14, len: 30, from: [930, 760], to: [760, 850], h: 230, z: 190, scale: 1, turns: 2 },
  { id: 'eau', start: 24, len: 34, from: [840, 780], to: [1130, 900], h: 200, z: 230, scale: 1.2, turns: 0.3 },
  { id: 'lait', start: 44, len: 34, from: [560, 780], to: [250, 920], h: 240, z: 220, scale: 1.2, turns: 0.4 },
  { id: 'coin', start: 54, len: 30, from: [470, 780], to: [650, 850], h: 260, z: 200, scale: 1, turns: 2 },
  { id: 'huile', start: 64, len: 34, from: [840, 780], to: [1130, 900], h: 230, z: 240, scale: 1.2, turns: -0.3 },
  { id: 'riz', start: 124, len: 36, from: [560, 780], to: [240, 900], h: 330, z: 330, scale: 1.35, turns: -0.12 },
  { id: 'coin', start: 130, len: 32, from: [930, 760], to: [700, 850], h: 420, z: 260, scale: 1.25, turns: 2.2 },
  { id: 'coin', start: 126, len: 34, from: [900, 760], to: [640, 850], h: 300, z: 200, scale: 1, turns: 1.7 },
  { id: 'eau', start: 125, len: 36, from: [840, 780], to: [1190, 880], h: 360, z: 350, scale: 1.4, turns: 0.35 },
  { id: 'sucre', start: 132, len: 34, from: [860, 780], to: [1130, 900], h: 330, z: 240, scale: 1.2, turns: 0.5 },
  { id: 'savon', start: 128, len: 34, from: [540, 790], to: [270, 900], h: 190, z: 260, scale: 1.2, turns: 0.6 },
];

const Coin: React.FC<{ c: Paint; turn: number }> = ({ c, turn }) => {
  const w = Math.abs(Math.cos(turn * Math.PI * 2));
  return (
    <g>
      <ellipse rx={34 * Math.max(0.16, w)} ry={34} cx={4} fill={c('#A8701A')} />
      <ellipse rx={34 * Math.max(0.16, w)} ry={34} fill={c('#F2BE3E')} />
      <ellipse rx={23 * w} ry={23} fill="none" stroke={c('#C98A1E')} strokeWidth={4} />
      {w > 0.5 ? (
        <text textAnchor="middle" y={11} transform={`scale(${w} 1)`} fontFamily={fonts.display} fontWeight={850} fontSize={30} fill={c('#A8701A')}>F</text>
      ) : null}
    </g>
  );
};

const Air: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => (
  <>
    {FLIGHTS.map((f, i) => {
      const p = since(t, f.start) / f.len;
      if (p <= 0 || p >= 1) return null;
      const { x, y } = arc(p, f.from[0], f.from[1], f.to[0], f.to[1], f.h);
      return (
        <Plane key={i} z={f.z} at={[x, y]} cold={cold} shadow={22}>
          <g transform={`translate(${x} ${y}) scale(${f.scale})`}>
            {f.id === 'coin' ? <Coin c={c} turn={0.05 + p * f.turns} /> : <g transform={`rotate(${p * f.turns * 360}) translate(0 45)`}><Item id={f.id} c={c} /></g>}
          </g>
        </Plane>
      );
    })}
  </>
);

/** Étiquettes de prix qui sautent du comptoir à chaque vente. */
const PRICES = [
  { start: 20, x: 420, label: '4 500 F' },
  { start: 40, x: 950, label: '1 000 F' },
  { start: 60, x: 400, label: '2 500 F' },
  { start: 80, x: 960, label: '1 500 F' },
  { start: 122, x: 930, label: '3 500 F' },
] as const;

const Prices: React.FC<{ cold: number; c: Paint; t: number }> = ({ cold, c, t }) => (
  <>
    {PRICES.map((pr, i) => {
      const p = since(t, pr.start) / 34;
      if (p <= 0 || p >= 1) return null;
      const up = 1 - (1 - Math.min(1, p * 1.7)) ** 3;
      const out = Math.max(0, (p - 0.78) / 0.22);
      return (
        <Plane key={i} z={380} at={[pr.x, 830 - up * 190]} cold={cold} shadow={18} style={{ opacity: 1 - out }}>
          <g transform={`translate(${pr.x} ${830 - up * 190}) rotate(${i % 2 ? 5 : -5}) scale(${0.5 + up * 0.55})`}>
            <path d="M-128 -42 L104 -42 L140 0 L104 42 L-128 42 Q-138 42 -138 32 L-138 -32 Q-138 -42 -128 -42 Z" fill={c('#FFFFFF')} />
            <circle cx={112} cy={0} r={8} fill={c(c3.terracotta)} />
            <text x={-16} y={18} textAnchor="middle" fontFamily={fonts.display} fontWeight={820} fontSize={52} letterSpacing={-1.5} fill={c(c3.ink)}>{pr.label}</text>
          </g>
        </Plane>
      );
    })}
  </>
);

/* ------------------------------------------------------------------ */

export interface WorldProps {
  t: number;
  cold: number;
  bars?: number[];
  yaw?: number;
  pitch?: number;
  /** Largeur du décor à l'écran, centre horizontal et ligne de sol. */
  width: number;
  cx: number;
  ground: number;
  /** Décor seul, sans fond ni sol (scène du téléphone qui se déplie). */
  bare?: boolean;
  people?: boolean;
  columns?: boolean;
}

export const World: React.FC<WorldProps> = ({ t, cold, bars = [1, 1, 1, 1], yaw = 0, pitch = 0, width, cx, ground, bare = false, people = true, columns = true }) => {
  const c: Paint = (color) => worldColor(color, cold);
  const s = width / WW;
  return (
    <div style={{ position: 'absolute', inset: 0, overflow: bare ? 'visible' : 'hidden', background: bare ? undefined : `linear-gradient(180deg, ${c(c3.sky)} 0%, ${c(c3.sky)} 45%, ${c(c3.skyDeep)} 100%)` }}>
      {bare ? null : (
        <>
          <div style={{ position: 'absolute', left: cx - width * 0.62 - yaw * 3, top: ground - width * 1.12, width: width * 0.8, height: width * 0.8, borderRadius: '50%', background: c(c3.sun) }} />
          <div style={{ position: 'absolute', left: 0, right: 0, top: ground - width * 0.05, bottom: 0, background: `linear-gradient(180deg, ${c(c3.ground)}, ${c(c3.groundDark)})` }} />
        </>
      )}
      <div style={{ position: 'absolute', left: cx - (WW / 2) * s, top: ground - GROUND * s, width: WW, height: WH, transform: `scale(${s})`, transformOrigin: '0 0', isolation: 'isolate' }}>
        <CamContext.Provider value={{ yaw, pitch }}>
            {columns ? <Columns bars={bars} cold={cold} c={c} /> : null}
            <Interior cold={cold} c={c} t={t} />
            <Awa cold={cold} c={c} t={t} />
            <Awning cold={cold} c={c} t={t} />
            <Counter cold={cold} c={c} />
            {people ? <ClientLeft cold={cold} c={c} t={t} /> : null}
            {people ? <ClientRight cold={cold} c={c} t={t} /> : null}
            <Air cold={cold} c={c} t={t} />
            <Prices cold={cold} c={c} t={t} />
        </CamContext.Provider>
      </div>
    </div>
  );
};
