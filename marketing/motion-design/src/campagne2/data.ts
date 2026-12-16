/**
 * Campagne 2 « Le compte » : données de démonstration.
 *
 * Une seule journée de la « Boutique Chez Awa » traverse tout le film :
 * les montants du désordre (scène 2) sont les ventes de la matinée, ils se
 * rangent dans l'accueil (scène 3), puis la vente de la scène 4 s'y ajoute.
 *
 * Les totaux suivent la logique de l'application (1.8.1) :
 * - chiffre d'affaires = somme des ventes ;
 * - bénéfice estimé = Σ (montant des lignes − coût d'achat des lignes)
 *   (`MarginSummary.fromSales`) ; ce n'est pas un bénéfice net : ni loyer,
 *   ni charges, ni dépenses ;
 * - marge = bénéfice estimé ÷ chiffre d'affaires couvert par un prix d'achat ;
 * - panier moyen = chiffre d'affaires ÷ nombre de ventes ;
 * - « Stock bas » quand stock ≤ seuil (`Product.stockLevel`).
 * Tous les produits ont un prix d'achat : pas d'« Estimation partielle ».
 */

export interface Product {
  id: string;
  name: string;
  price: number;
  /** Prix d'achat unitaire. */
  cost: number;
  /** Stock au début de la journée. */
  stock: number;
  minStock: number;
}

/** Catalogue sans marque réelle, ordre alphabétique (comme l'app). */
export const products: Product[] = [
  { id: 'eau', name: 'Eau minérale 1,5 L', price: 500, cost: 350, stock: 52, minStock: 12 },
  { id: 'huile', name: 'Huile végétale 1 L', price: 1500, cost: 1150, stock: 19, minStock: 5 },
  { id: 'lait', name: 'Lait en poudre 400 g', price: 2500, cost: 2050, stock: 11, minStock: 4 },
  { id: 'riz', name: 'Riz parfumé 5 kg', price: 4500, cost: 3800, stock: 10, minStock: 3 },
  { id: 'savon', name: 'Savon de ménage', price: 300, cost: 200, stock: 35, minStock: 10 },
  { id: 'spaghetti', name: 'Spaghetti 500 g', price: 400, cost: 300, stock: 27, minStock: 8 },
  { id: 'sucre', name: 'Sucre en morceaux', price: 1000, cost: 800, stock: 6, minStock: 4 },
];

export const product = (id: string): Product => {
  const p = products.find((x) => x.id === id);
  if (!p) throw new Error(`Produit inconnu : ${id}`);
  return p;
};

export type Payment = 'cash' | 'mobile';

export interface Sale {
  time: string;
  lines: { id: string; qty: number }[];
  payment: Payment;
}

/** Ventes de la matinée, avant celle du film. */
export const morningSales: Sale[] = [
  { time: '08:12', lines: [{ id: 'riz', qty: 1 }, { id: 'huile', qty: 1 }], payment: 'cash' },
  { time: '08:47', lines: [{ id: 'eau', qty: 4 }, { id: 'savon', qty: 2 }], payment: 'cash' },
  { time: '09:30', lines: [{ id: 'lait', qty: 1 }, { id: 'sucre', qty: 1 }], payment: 'mobile' },
  { time: '10:05', lines: [{ id: 'spaghetti', qty: 3 }, { id: 'huile', qty: 1 }], payment: 'cash' },
  { time: '10:52', lines: [{ id: 'riz', qty: 1 }, { id: 'lait', qty: 1 }], payment: 'mobile' },
  { time: '11:20', lines: [{ id: 'savon', qty: 3 }, { id: 'eau', qty: 2 }], payment: 'cash' },
];

/** La vente filmée (scène 4) : le sucre passe de 5 à 4 et atteint son seuil. */
export const heroSale: Sale = {
  time: '11:41',
  lines: [{ id: 'huile', qty: 1 }, { id: 'sucre', qty: 1 }],
  payment: 'cash',
};

/** Vente hors ligne (scène 5). */
export const offlineSale: Sale = {
  time: '11:58',
  lines: [{ id: 'eau', qty: 2 }],
  payment: 'cash',
};

export const saleTotal = (s: Sale): number => s.lines.reduce((t, l) => t + product(l.id).price * l.qty, 0);
export const saleCost = (s: Sale): number => s.lines.reduce((t, l) => t + product(l.id).cost * l.qty, 0);

export interface DaySummary {
  revenue: number;
  count: number;
  average: number;
  profit: number;
  /** Marge en %, arrondie à l'unité comme l'accueil. */
  rate: number;
  cash: number;
  mobile: number;
  /** Part des espèces en %, comme la barre « Paiements ». */
  cashShare: number;
}

export const summarize = (sales: Sale[]): DaySummary => {
  const revenue = sales.reduce((t, s) => t + saleTotal(s), 0);
  const cost = sales.reduce((t, s) => t + saleCost(s), 0);
  const cash = sales.filter((s) => s.payment === 'cash').reduce((t, s) => t + saleTotal(s), 0);
  const profit = revenue - cost;
  return {
    revenue,
    count: sales.length,
    average: sales.length ? revenue / sales.length : 0,
    profit,
    rate: revenue ? Math.round((profit / revenue) * 100) : 0,
    cash,
    mobile: revenue - cash,
    cashShare: revenue ? Math.round((cash / revenue) * 100) : 0,
  };
};

/** Accueil avant la vente filmée (fin de la scène 3). */
export const beforeHero = summarize(morningSales);
/** Accueil après la vente filmée (scène 4). */
export const afterHero = summarize([...morningSales, heroSale]);

/** Stock d'un produit après une liste de ventes. */
export const stockAfter = (id: string, sales: Sale[]): number =>
  product(id).stock - sales.reduce((t, s) => t + s.lines.filter((l) => l.id === id).reduce((q, l) => q + l.qty, 0), 0);

export const demoStore = {
  name: 'Boutique Chez Awa',
  seller: 'Awa',
} as const;

const NBSP = ' ';

/** « 23 700 » (séparateur fr_FR). */
export const formatNumber = (n: number): string =>
  Math.round(n)
    .toString()
    .replace(/\B(?=(\d{3})+(?!\d))/g, NBSP);

/** « 23 700 FCFA », comme `formatFcfa` dans l'app. */
export const fcfa = (n: number): string => `${formatNumber(n)}${NBSP}FCFA`;
/** « 23 700 F », forme courte des titres de campagne. */
export const francs = (n: number): string => `${formatNumber(n)}${NBSP}F`;
