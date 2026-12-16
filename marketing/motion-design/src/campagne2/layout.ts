/**
 * Mises en page de la campagne 2 par format.
 *  - v : vertical 1080 × 1920 (Reels, TikTok, Shorts) — texte en haut, téléphone dessous.
 *        Zone sûre : textes dans x 90–940, y 250–1480.
 *  - s : carré 1080 × 1080 (fil Instagram / Facebook) — colonne de texte à gauche, téléphone à droite.
 *  - h : horizontal 1920 × 1080 (YouTube, Facebook) — même principe, marges plus larges.
 */
import { useVideoConfig } from 'remotion';

export type Kind = 'v' | 's' | 'h';

export const useKind = (): Kind => {
  const { width, height } = useVideoConfig();
  if (width > height) return 'h';
  if (width === height) return 's';
  return 'v';
};

type Box = { left: number; top: number; width: number };
type Pt = { x: number; y: number };
type Stage = { x: number; y: number; w: number };
type ScrapPos = { x: number; y: number; rot: number; w: number; depth: number };

export interface Layout {
  W: number;
  H: number;
  /** Colonne des titres des scènes 4 à 6. */
  text: Box;
  title: number;
  /** Téléphone des scènes 4 et 5 (le point de focale de la caméra tombe en x, y). */
  phone: Stage;
  hook: { y: number; size: number; lift: number; label: number; text: Box; lead: number; q: number };
  questions: { x: number; y: number; w: number; size: number }[];
  motif: number;
  scraps: ScrapPos[];
  magnet: { phone: Stage; text: Box; size: number; logo: number; brand: number; align: 'left' | 'center' };
  control: { chip: Pt; printer: Pt & { scale: number }; shiftX: number; note: Box & { size: number }; receiptZoom: boolean };
  offline: { signal: Pt; text: Box; size: number };
  access: { center: Pt; phoneW: number; cta: Box & { size: number; align: 'left' | 'center' } };
  cta: {
    claim: { top: number; size: number };
    start: { cx: number; top: number; w: number };
    end: { cx: number; top: number; w: number };
    block: Box & { align: 'left' | 'center'; logo: number; brand: number; tagline: number; cta: number; badges: number };
    /** Vertical : appel au téléchargement séparé, en bas. */
    bottom?: { top: number };
  };
}

export const LAYOUTS: Record<Kind, Layout> = {
  v: {
    W: 1080,
    H: 1920,
    text: { left: 90, top: 270, width: 900 },
    title: 100,
    phone: { x: 540, y: 1270, w: 600 },
    hook: { y: 860, size: 196, lift: 300, label: 34, text: { left: 90, top: 640, width: 870 }, lead: 62, q: 124 },
    questions: [
      { x: 90, y: 300, w: 860, size: 96 },
      { x: 90, y: 610, w: 860, size: 96 },
      { x: 90, y: 905, w: 860, size: 86 },
      { x: 90, y: 1230, w: 860, size: 86 },
    ],
    motif: 1,
    scraps: [
      { x: 760, y: 170, rot: 7, w: 230, depth: 0.85 },
      { x: 850, y: 480, rot: -9, w: 210, depth: 0.7 },
      { x: 830, y: 770, rot: -6, w: 220, depth: 0.9 },
      { x: 60, y: 1500, rot: 8, w: 200, depth: 0.75 },
      { x: 730, y: 1560, rot: -7, w: 240, depth: 0.95 },
      { x: 360, y: 1720, rot: 5, w: 210, depth: 0.8 },
    ],
    magnet: { phone: { x: 540, y: 1200, w: 560 }, text: { left: 90, top: 280, width: 900 }, size: 108, logo: 170, brand: 84, align: 'center' },
    control: {
      chip: { x: 620, y: 640 },
      printer: { x: 600, y: 1150, scale: 0.86 },
      shiftX: -170,
      note: { left: 90, top: 530, width: 830, size: 36 },
      receiptZoom: true,
    },
    offline: { signal: { x: 790, y: 280 }, text: { left: 90, top: 270, width: 690 }, size: 80 },
    access: { center: { x: 540, y: 990 }, phoneW: 308, cta: { left: 90, top: 1330, width: 900, size: 104, align: 'center' } },
    cta: {
      claim: { top: 520, size: 128 },
      start: { cx: 540, top: 1060, w: 560 },
      end: { cx: 540, top: 600, w: 260 },
      block: { left: 0, top: 255, width: 1080, align: 'center', logo: 150, brand: 112, tagline: 64, cta: 76, badges: 100 },
      bottom: { top: 1236 },
    },
  },
  s: {
    W: 1080,
    H: 1080,
    text: { left: 70, top: 120, width: 540 },
    title: 66,
    phone: { x: 810, y: 560, w: 400 },
    hook: { y: 400, size: 150, lift: 210, label: 28, text: { left: 70, top: 330, width: 940 }, lead: 46, q: 96 },
    questions: [
      { x: 70, y: 70, w: 900, size: 64 },
      { x: 70, y: 320, w: 900, size: 64 },
      { x: 70, y: 570, w: 900, size: 60 },
      { x: 70, y: 820, w: 900, size: 60 },
    ],
    motif: 0.72,
    scraps: [
      { x: 880, y: 40, rot: 7, w: 170, depth: 0.85 },
      { x: 900, y: 260, rot: -9, w: 150, depth: 0.7 },
      { x: 880, y: 480, rot: -6, w: 160, depth: 0.9 },
      { x: 900, y: 700, rot: 8, w: 150, depth: 0.75 },
      { x: 780, y: 900, rot: -7, w: 180, depth: 0.95 },
      { x: 560, y: 950, rot: 5, w: 150, depth: 0.8 },
    ],
    magnet: { phone: { x: 810, y: 560, w: 400 }, text: { left: 70, top: 300, width: 520 }, size: 80, logo: 120, brand: 72, align: 'left' },
    control: {
      chip: { x: 520, y: 260 },
      printer: { x: 110, y: 660, scale: 0.62 },
      shiftX: 0,
      note: { left: 70, top: 380, width: 500, size: 28 },
      receiptZoom: false,
    },
    offline: { signal: { x: 70, y: 600 }, text: { left: 70, top: 120, width: 540 }, size: 72 },
    access: { center: { x: 810, y: 540 }, phoneW: 290, cta: { left: 70, top: 640, width: 540, size: 80, align: 'left' } },
    cta: {
      claim: { top: 300, size: 104 },
      start: { cx: 540, top: 640, w: 440 },
      end: { cx: 810, top: 175, w: 330 },
      block: { left: 70, top: 190, width: 560, align: 'left', logo: 110, brand: 84, tagline: 44, cta: 60, badges: 74 },
    },
  },
  h: {
    W: 1920,
    H: 1080,
    text: { left: 160, top: 220, width: 900 },
    title: 96,
    phone: { x: 1440, y: 560, w: 440 },
    hook: { y: 380, size: 170, lift: 230, label: 30, text: { left: 160, top: 330, width: 1500 }, lead: 52, q: 112 },
    questions: [
      { x: 140, y: 150, w: 780, size: 80 },
      { x: 1000, y: 150, w: 780, size: 80 },
      { x: 140, y: 590, w: 780, size: 80 },
      { x: 1000, y: 590, w: 780, size: 80 },
    ],
    motif: 0.85,
    scraps: [
      { x: 40, y: 30, rot: 7, w: 200, depth: 0.85 },
      { x: 1700, y: 40, rot: -9, w: 190, depth: 0.7 },
      { x: 860, y: 440, rot: -6, w: 200, depth: 0.9 },
      { x: 40, y: 880, rot: 8, w: 190, depth: 0.75 },
      { x: 1690, y: 870, rot: -7, w: 210, depth: 0.95 },
      { x: 900, y: 930, rot: 5, w: 190, depth: 0.8 },
    ],
    magnet: { phone: { x: 1440, y: 560, w: 440 }, text: { left: 160, top: 380, width: 900 }, size: 104, logo: 150, brand: 100, align: 'left' },
    control: {
      chip: { x: 1140, y: 220 },
      printer: { x: 260, y: 700, scale: 0.7 },
      shiftX: 0,
      note: { left: 160, top: 470, width: 820, size: 34 },
      receiptZoom: false,
    },
    offline: { signal: { x: 160, y: 660 }, text: { left: 160, top: 220, width: 900 }, size: 92 },
    access: { center: { x: 1440, y: 540 }, phoneW: 330, cta: { left: 160, top: 620, width: 900, size: 100, align: 'left' } },
    cta: {
      claim: { top: 260, size: 128 },
      start: { cx: 960, top: 600, w: 520 },
      end: { cx: 1440, top: 150, w: 360 },
      block: { left: 160, top: 230, width: 900, align: 'left', logo: 140, brand: 104, tagline: 56, cta: 80, badges: 96 },
    },
  },
};

export const useLayout = (): Layout => LAYOUTS[useKind()];
