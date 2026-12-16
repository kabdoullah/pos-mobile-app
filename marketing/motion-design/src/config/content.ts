/**
 * Tous les textes de la vidéo et les données de démonstration.
 * Pour corriger un texte, ne modifier que ce fichier.
 * Les libellés « app » reprennent mot pour mot ceux de l'application (1.7.0).
 */

/**
 * Textes à l'écran, scène par scène. `*mot*` = mot mis en valeur (or ou cacao).
 * ` ` (espace insécable) avant « ? » et « : », comme le veut la typographie
 * française : le signe ne passe jamais seul à la ligne.
 */
export const copy = {
  hook: {
    lead: 'Vous gérez encore votre boutique',
    punch: 'dans un *cahier ?*',
  },
  reveal: {
    discover: 'Découvrez',
    name: 'Ma Caisse',
    tagline: ['Votre commerce.', 'Tout simplement.'],
  },
  sale: {
    title: 'Vendez en quelques *secondes*',
    beats: ['Simple.', 'Rapide.', 'Efficace.'],
  },
  stock: {
    title: 'Gardez le contrôle de votre *stock*',
    subtitle: 'Anticipez les ruptures',
  },
  cash: {
    title: 'Sachez exactement ce que vous *encaissez*',
    steps: ['Ouverture', 'Ventes', 'Clôture', 'Écart'],
  },
  receipt: {
    title: 'Des reçus professionnels en un *instant*',
    print: 'Imprimante Bluetooth',
    whatsapp: 'Envoyé par WhatsApp',
  },
  offline: {
    title: 'Pas d’Internet ? *Aucun problème.*',
    subtitle: 'Continuez à vendre, même hors ligne.',
    synced: 'Tout se synchronise au retour du réseau',
  },
  cta: {
    tagline: 'Simplifiez la gestion de votre commerce',
    free: 'Gratuit',
    download: 'Téléchargez Ma Caisse dès maintenant',
    signature: 'Ma Caisse — Votre commerce sous contrôle.',
  },
} as const;

/** Liens officiels (vérifiés dans le dépôt : AppConfig.playStoreAppId, docs/release-ios.md). */
export const storeLinks = {
  googlePlay: 'https://play.google.com/store/apps/details?id=ci.pos.macaisse',
  appStore: 'https://apps.apple.com/app/id6834899990',
} as const;

/** Boutique fictive de démonstration. */
export const demoStore = {
  name: 'Boutique Chez Awa',
  city: 'Abidjan',
  seller: 'Awa',
  date: '12/12/2026 09:41',
  receiptNumber: 128,
  time: '09:41',
} as const;

export interface DemoProduct {
  id: string;
  name: string;
  price: number;
  /** Prix d'achat (écran Stock), facultatif comme dans l'app. */
  cost?: number;
  /** Stock suivi ; `undefined` = « Non suivi ». */
  stock?: number;
  /** Seuil « Stock bas » (minStock). */
  minStock?: number;
}

/**
 * Catalogue de démonstration, sans marque réelle. Stocks affichés dans la
 * scène Stock : eau et huile déjà décomptés de la vente ; le sucre passe de
 * 5 à 4 à l'écran et franchit son seuil (Stock bas si stock ≤ minStock,
 * comme `Product.stockLevel`).
 */
export const products: DemoProduct[] = [
  { id: 'eau', name: 'Eau minérale 1,5 L', price: 500, cost: 350, stock: 46, minStock: 12 },
  { id: 'huile', name: 'Huile végétale 1 L', price: 1500, cost: 1150, stock: 17, minStock: 5 },
  { id: 'pain', name: 'Pain', price: 200 },
  { id: 'riz', name: 'Riz parfumé 5 kg', price: 4500, cost: 3800, stock: 3, minStock: 3 },
  { id: 'savon', name: 'Savon de ménage', price: 300, cost: 200, stock: 30, minStock: 10 },
  { id: 'sucre', name: 'Sucre en morceaux', price: 1000, cost: 800, stock: 5, minStock: 4 },
];

export const productById = (id: string): DemoProduct => {
  const p = products.find((x) => x.id === id);
  if (!p) throw new Error(`Produit inconnu : ${id}`);
  return p;
};

/** La vente qui traverse toute la vidéo. */
export const heroSale = {
  lines: [
    { id: 'huile', qty: 1 },
    { id: 'sucre', qty: 1 },
    { id: 'eau', qty: 2 },
  ],
  received: 5000,
} as const;

export const heroSaleTotal = heroSale.lines.reduce((s, l) => s + productById(l.id).price * l.qty, 0);

/** Caisse du jour (avant la vente de la vidéo). */
export const cashDay = {
  openedAt: '08:00',
  float: 10000,
  cashSalesBefore: 48500,
  cashSalesCountBefore: 11,
} as const;


/** Espace insécable (U+00A0) : l'U+202F de l'app n'a pas de glyphe dans Inter 4.0 sous Chrome. */
const NNBSP = '\u00A0';

/** « 3 500 » (séparateur fr_FR). */
export const formatNumber = (n: number): string =>
  Math.round(n)
    .toString()
    .replace(/\B(?=(\d{3})+(?!\d))/g, NNBSP);

/** « 3 500 FCFA », comme `formatFcfa` dans l'app. */
export const fcfa = (n: number): string => `${formatNumber(n)} FCFA`;
