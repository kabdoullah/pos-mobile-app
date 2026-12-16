/**
 * Ticket 58 mm de la vente n° 7, au format de `ReceiptFormatter`
 * (`lib/features/printing/data/receipt_formatter.dart`, 32 colonnes),
 * et imprimante thermique générique qui le fait sortir.
 */
import React from 'react';
import { useCurrentFrame } from 'remotion';
import { Icon } from '../components/primitives';
import { ease } from '../lib/motion';
import { demoStore, formatNumber, product, saleTotal, type Sale } from './data';
import { fonts } from './theme';

const padLine = (left: string, right: string, width = 32): string => `${left}${' '.repeat(Math.max(1, width - left.length - right.length))}${right}`;
const plain = (v: number): string => formatNumber(v).replace(/ /g, ' ');

type ReceiptLine = { text: string; bold?: boolean; center?: boolean };

export const receiptFor = (sale: Sale, receiptNo: number, date: string): ReceiptLine[] => {
  const count = sale.lines.reduce((t, l) => t + l.qty, 0);
  return [
    { text: demoStore.name, bold: true, center: true },
    { text: 'Abidjan, Cocody', center: true },
    { text: '' },
    { text: `Date : ${date}` },
    { text: `Reçu N° ${String(receiptNo).padStart(6, '0')}` },
    { text: `Vendeur : ${demoStore.seller}` },
    { text: '-'.repeat(32) },
    { text: `${count} article${count > 1 ? 's' : ''}` },
    ...sale.lines.flatMap((l) => {
      const p = product(l.id);
      return [{ text: p.name }, { text: padLine(`  ${l.qty} x ${plain(p.price)}`, plain(p.price * l.qty)) }];
    }),
    { text: '='.repeat(32) },
    { text: padLine('TOTAL', plain(saleTotal(sale))), bold: true },
    { text: '-'.repeat(32) },
    { text: `Mode : ${sale.payment === 'cash' ? 'Espèces' : 'Mobile money'}` },
    { text: '-'.repeat(32) },
    { text: 'Merci de votre visite !', center: true },
  ];
};

const FONT = 15.5;
const LINE = Math.round(FONT * 1.42);
const W = 340;

const TEAR = `polygon(0 0, 100% 0, 100% calc(100% - 8px), ${Array.from({ length: 18 }, (_, i) => `${100 - (i + 0.5) * (100 / 18)}% ${i % 2 === 0 ? '100%' : 'calc(100% - 8px)'}`).join(', ')}, 0 calc(100% - 8px))`;

/** Imprimante générique ; le ticket sort par le haut entre `printStart` et `printEnd`. */
export const Printer: React.FC<{ lines: ReceiptLine[]; printStart: number; printEnd: number }> = ({ lines, printStart, printEnd }) => {
  const frame = useCurrentFrame();
  const H = lines.length * LINE + 64;
  const visible = ease(frame, printStart, printEnd, 0, H, (t) => t);
  const printing = frame > printStart && frame < printEnd;
  const led = printing && Math.floor(frame / 3) % 2 === 0;
  return (
    <div style={{ position: 'relative', width: 380, height: 220 }}>
      <div style={{ position: 'absolute', left: (380 - W) / 2, bottom: 196, width: W, height: H, overflow: 'hidden' }}>
        <div
          style={{
            position: 'absolute',
            left: 0,
            top: H - visible,
            width: W,
            height: H,
            background: '#FFFEFB',
            padding: '26px 24px 0',
            fontFamily: fonts.mono,
            fontSize: FONT,
            lineHeight: `${LINE}px`,
            color: '#1E1E1C',
            whiteSpace: 'pre',
            clipPath: frame >= printEnd ? TEAR : undefined,
            boxShadow: '0 20px 40px -24px rgba(0,0,0,0.4)',
          }}
        >
          {lines.map((l, i) => (
            <div key={i} style={{ fontWeight: l.bold ? 700 : 400, textAlign: l.center ? 'center' : 'left' }}>
              {l.text || ' '}
            </div>
          ))}
        </div>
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
        }}
      >
        <div style={{ position: 'absolute', left: 14, right: 14, top: 16, height: 16, borderRadius: 8, background: '#141513' }} />
        <div style={{ position: 'absolute', left: 30, bottom: 34, display: 'flex', alignItems: 'center', gap: 12, color: '#B9BBB3', fontFamily: fonts.app, fontSize: 19 }}>
          <span style={{ width: 12, height: 12, borderRadius: 6, background: led ? '#4BD07A' : '#2F6B42', boxShadow: led ? '0 0 10px #4BD07A' : undefined }} />
          <Icon name="bluetooth" size={22} color="#B9BBB3" />
          58 mm
        </div>
        <div style={{ position: 'absolute', right: 30, bottom: 30, width: 46, height: 46, borderRadius: 23, background: '#1C1D1B' }} />
      </div>
    </div>
  );
};
