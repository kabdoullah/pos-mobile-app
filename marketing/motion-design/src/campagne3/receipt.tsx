/** Ticket 58 mm provisoire (vente hors ligne), même contenu que `ReceiptFormatter`, et imprimante Bluetooth générique. */
import React from 'react';
import { formatNumber, product } from '../campagne2/data';
import { TOTAL, offlineSale } from './data';
import { c3, fonts } from './theme';

const pad = (l: string, r: string): string => `${l}${' '.repeat(Math.max(1, 32 - l.length - r.length))}${r}`;
const n = (v: number): string => formatNumber(v).replace(/\s/g, ' ');

const LINES: { text: string; bold?: boolean; center?: boolean }[] = [
  { text: 'Boutique Chez Awa', bold: true, center: true },
  { text: 'Abidjan, Cocody', center: true },
  { text: '' },
  { text: 'Date : 21/12/2026 12:04' },
  { text: 'Reçu : PROVISOIRE', bold: true },
  { text: '-'.repeat(32) },
  { text: '2 articles' },
  ...offlineSale.lines.flatMap((l) => {
    const p = product(l.id);
    return [{ text: p.name }, { text: pad(`  ${l.qty} x ${n(p.price)}`, n(p.price * l.qty)) }];
  }),
  { text: '='.repeat(32) },
  { text: pad('TOTAL', n(TOTAL)), bold: true },
  { text: '-'.repeat(32) },
  { text: 'Mode : Espèces' },
  { text: 'Merci de votre visite !', center: true },
];
const LH = 25;
export const RECEIPT_H = LINES.length * LH + 44;

/** `out` : part du ticket sortie (0 → 1). Origine : milieu de la fente. */
export const PrinterC3: React.FC<{ out: number; scale: number; x: number; y: number }> = ({ out, scale, x, y }) => (
  <div style={{ position: 'absolute', left: x, top: y, width: 0, height: 0, transform: `scale(${scale})` }}>
    <div style={{ position: 'absolute', left: -175, top: -RECEIPT_H * out, width: 350, height: RECEIPT_H * out + 8, overflow: 'hidden', filter: 'drop-shadow(0 14px 20px rgba(60,24,6,0.35))' }}>
      <div style={{ width: 350, height: RECEIPT_H, background: '#FFFEFA', padding: '20px 16px', boxSizing: 'border-box', fontFamily: fonts.mono, fontSize: 16.2, lineHeight: `${LH}px`, color: '#22201C', whiteSpace: 'pre' }}>
        {LINES.map((l, i) => (
          <div key={i} style={{ height: LH, fontWeight: l.bold ? 700 : 400, textAlign: l.center ? 'center' : 'left' }}>{l.text}</div>
        ))}
      </div>
    </div>
    <div style={{ position: 'absolute', left: -215, top: 0, width: 430, height: 176, borderRadius: '24px 24px 34px 34px', background: 'linear-gradient(180deg, #3A3B38, #1D1E1C)', boxShadow: '0 40px 60px -18px rgba(60,24,6,0.55)' }}>
      <div style={{ position: 'absolute', left: 30, right: 30, top: 8, height: 12, borderRadius: 6, background: '#0C0D0B' }} />
      <div style={{ position: 'absolute', left: 32, bottom: 34, width: 12, height: 12, borderRadius: 6, background: '#6BB6FF' }} />
      <div style={{ position: 'absolute', left: 56, bottom: 26, fontFamily: fonts.app, fontSize: 21, fontWeight: 500, color: '#D9D6CF' }}>Imprimante Bluetooth</div>
      <div style={{ position: 'absolute', right: 30, bottom: 24, width: 40, height: 40, borderRadius: 20, background: c3.terracotta }} />
    </div>
  </div>
);
