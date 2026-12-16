/**
 * Thème de la vidéo. Les couleurs de l'app viennent de `lib/app/theme/app_colors.dart`
 * (thème v3 clair) ; celles de la marque, de l'icône officielle.
 * Pour changer une couleur de la vidéo, ne modifier que ce fichier.
 */
export const brand = {
  /** Fond des scènes sombres (accroche visuelle, CTA). Contraste crème : 11,7:1. */
  cacaoDeep: '#5E3420',
  /** Cacao plus clair pour les cercles de profondeur sur fond sombre. */
  cacaoGlow: '#6B3C25',
  /** Fond de l'icône officielle. */
  cacaoIcon: '#9A5527',
  /** « Or » de Ma Caisse : le drapeau de l'icône. Réservé aux mots clés. */
  gold: '#E3A979',
  /** Crème de l'icône : texte sur cacao. */
  cream: '#FBF3EA',
  /** Fond clair des scènes produit. */
  paper: '#FBF5EC',
  /** Encre des titres sur fond clair. */
  ink: '#2A1D15',
} as const;

/** Jetons de l'app (AppColors.light), relevés sur les captures de la 1.7.0. */
export const app = {
  canvas: '#F4F3EF',
  surface: '#FFFFFF',
  surfaceSunken: '#EEECE7',
  border: '#E5E2DA',
  borderStrong: '#8F938B',
  textPrimary: '#252923',
  textSecondary: '#63675F',
  textDisabled: '#A3A79E',
  brand: '#B96F43',
  action: '#9A5527',
  actionText: '#945935',
  actionSubtle: '#F1E4DA',
  success: '#28793C',
  successSubtle: '#E2F0E4',
  warning: '#8D641C',
  warningSubtle: '#F9F1E2',
  error: '#CA2B2B',
  neutral: '#6B6F68',
  camera: '#0B0C0A',
  onCamera: '#EDEEE9',
} as const;

export const fonts = {
  sans: 'Inter',
  hand: 'Caveat',
  mono: "Menlo, 'DejaVu Sans Mono', 'Courier New', monospace",
} as const;

/** Ressorts réutilisés : doux (texte), pop (logo, badges), ui (écrans). */
export const springs = {
  smooth: { damping: 200, stiffness: 120, mass: 1 },
  soft: { damping: 26, stiffness: 140, mass: 1 },
  pop: { damping: 13, stiffness: 170, mass: 0.8 },
  ui: { damping: 24, stiffness: 210, mass: 0.9 },
} as const;
