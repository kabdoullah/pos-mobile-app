/**
 * Données de démonstration : suite de la journée de la « Boutique Chez Awa »
 * de la campagne 2. Après les 6 ventes de la matinée, il reste 8 sacs de riz
 * et 46 bouteilles d'eau ; la vente filmée les fait passer à 7 et 44.
 */
import { morningSales, products, saleTotal, stockAfter, type Sale } from '../campagne2/data';

/** Vente filmée hors ligne : 4 500 + 2 × 500 = 5 500 FCFA, en espèces. */
export const offlineSale: Sale = {
  time: '12:04',
  lines: [{ id: 'eau', qty: 2 }, { id: 'riz', qty: 1 }],
  payment: 'cash',
};
export const TOTAL = saleTotal(offlineSale);
export const RECEIVED = 10000;
export const CHANGE = RECEIVED - TOTAL;

const stocks = (sales: Sale[]): Record<string, number> => Object.fromEntries(products.map((p) => [p.id, stockAfter(p.id, sales)]));
export const stockBefore = stocks(morningSales);
export const stockSold = stocks([...morningSales, offlineSale]);

/** Ventes en file au retour du réseau (une vente = une « modification »). */
export const pendingSales = [
  { time: '11:58', amount: 1500 },
  { time: '12:01', amount: 2500 },
  { time: '12:04', amount: TOTAL },
];
