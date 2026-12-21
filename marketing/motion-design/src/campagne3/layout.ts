/**
 * Mises en page de la campagne 3. Vertical : textes dans x 90–940, y 250–1480
 * (zone laissée libre par TikTok, Reels et Shorts).
 */
import { useVideoConfig } from 'remotion';

export interface Layout3 {
  title: { left: number; top: number; width: number; height: number };
  size: number;
  world: { w: number; cx: number; ground: number };
  phone: { x: number; y: number; w: number };
  phone4: { x: number; y: number; w: number; shift: number };
  card: { x: number; y: number; scale: number };
  printer: { x: number; y: number; scale: number };
  sync: { ground: number; ticket: number; sun: { x: number; y: number; d: number }; phone: { x: number; y: number; w: number }; cols: { x: number; w: number; h: number }[] };
  pocket: { cx: number; cy: number; w: number; shop: number; lift: number; tags: { x: number; y: number; rot: number; scale: number }[] };
  cta: {
    ground: number; sun: number; align: 'left' | 'center'; phone: { cx: number; w: number }; cols: { x: number; w: number; h: number }[];
    claim: { left: number; top: number; width: number }; block: { left: number; top: number; width: number };
    s1: number; s2: number; s3: number; logo: number; badge: number; gap: number;
  };
}

const V: Layout3 = {
  title: { left: 90, top: 262, width: 870, height: 300 },
  size: 112,
  world: { w: 1150, cx: 540, ground: 1600 },
  phone: { x: 540, y: 1130, w: 470 },
  phone4: { x: 540, y: 1290, w: 620, shift: -150 },
  card: { x: 540, y: 1050, scale: 1.02 },
  printer: { x: 760, y: 1310, scale: 1.08 },
  sync: {
    ground: 1640, ticket: 236, sun: { x: -180, y: 420, d: 900 }, phone: { x: 540, y: 1450, w: 430 },
    cols: [{ x: 50, w: 215, h: 600 }, { x: 305, w: 215, h: 750 }, { x: 560, w: 215, h: 890 }, { x: 815, w: 215, h: 1020 }],
  },
  pocket: {
    cx: 540, cy: 1330, w: 500, shop: 1040, lift: 40,
    tags: [{ x: 235, y: 760, rot: -7, scale: 1 }, { x: 800, y: 700, rot: 6, scale: 1 }, { x: 190, y: 1500, rot: 5, scale: 1 }, { x: 850, y: 1470, rot: -6, scale: 1 }],
  },
  cta: {
    ground: 1130, sun: 760, align: 'center', phone: { cx: 540, w: 290 },
    cols: [{ x: 60, w: 200, h: 260 }, { x: 300, w: 200, h: 380 }, { x: 580, w: 200, h: 500 }, { x: 820, w: 200, h: 620 }],
    claim: { left: 60, top: 262, width: 960 }, block: { left: 60, top: 1178, width: 960 },
    s1: 84, s2: 92, s3: 60, logo: 108, badge: 88, gap: 18,
  },
};

const S: Layout3 = {
  title: { left: 64, top: 58, width: 960, height: 200 },
  size: 86,
  world: { w: 880, cx: 540, ground: 990 },
  phone: { x: 540, y: 660, w: 362 },
  phone4: { x: 540, y: 672, w: 372, shift: -130 },
  card: { x: 540, y: 520, scale: 0.8 },
  printer: { x: 735, y: 750, scale: 0.82 },
  sync: {
    ground: 965, ticket: 172, sun: { x: -150, y: 200, d: 700 }, phone: { x: 540, y: 880, w: 290 },
    cols: [{ x: 60, w: 190, h: 330 }, { x: 315, w: 190, h: 430 }, { x: 570, w: 190, h: 540 }, { x: 825, w: 190, h: 650 }],
  },
  pocket: {
    cx: 540, cy: 760, w: 300, shop: 700, lift: 20,
    tags: [{ x: 180, y: 430, rot: -7, scale: 0.7 }, { x: 890, y: 420, rot: 6, scale: 0.7 }, { x: 170, y: 880, rot: 5, scale: 0.7 }, { x: 905, y: 860, rot: -6, scale: 0.7 }],
  },
  cta: {
    ground: 640, sun: 470, align: 'center', phone: { cx: 540, w: 205 },
    cols: [{ x: 90, w: 130, h: 140 }, { x: 260, w: 130, h: 220 }, { x: 690, w: 130, h: 300 }, { x: 860, w: 130, h: 380 }],
    claim: { left: 40, top: 46, width: 1000 }, block: { left: 40, top: 680, width: 1000 },
    s1: 62, s2: 72, s3: 56, logo: 100, badge: 86, gap: 20,
  },
};

const H: Layout3 = {
  title: { left: 110, top: 330, width: 860, height: 300 },
  size: 106,
  world: { w: 1130, cx: 1340, ground: 985 },
  phone: { x: 1340, y: 545, w: 420 },
  phone4: { x: 1340, y: 545, w: 450, shift: -170 },
  card: { x: 1340, y: 420, scale: 0.88 },
  printer: { x: 1610, y: 690, scale: 0.98 },
  sync: {
    ground: 965, ticket: 200, sun: { x: 860, y: 60, d: 900 }, phone: { x: 1395, y: 850, w: 330 },
    cols: [{ x: 930, w: 200, h: 390 }, { x: 1170, w: 200, h: 510 }, { x: 1410, w: 200, h: 640 }, { x: 1650, w: 200, h: 780 }],
  },
  pocket: {
    cx: 1370, cy: 730, w: 380, shop: 860, lift: 30,
    tags: [{ x: 1080, y: 270, rot: -7, scale: 0.9 }, { x: 1660, y: 220, rot: 6, scale: 0.9 }, { x: 1030, y: 880, rot: 5, scale: 0.9 }, { x: 1700, y: 850, rot: -6, scale: 0.9 }],
  },
  cta: {
    ground: 660, sun: 640, align: 'left', phone: { cx: 1440, w: 290 },
    cols: [{ x: 1010, w: 130, h: 200 }, { x: 1170, w: 130, h: 320 }, { x: 1610, w: 130, h: 440 }, { x: 1770, w: 130, h: 560 }],
    claim: { left: 110, top: 200, width: 1000 }, block: { left: 110, top: 706, width: 1000 },
    s1: 96, s2: 106, s3: 60, logo: 110, badge: 92, gap: 20,
  },
};

export const useLayout3 = (): Layout3 => {
  const { width, height } = useVideoConfig();
  return width > height ? H : width === height ? S : V;
};
