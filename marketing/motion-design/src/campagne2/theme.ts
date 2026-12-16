/**
 * Campagne 2 « Le compte » : couleurs, polices et rythme.
 *
 * `ui` reprend les jetons de l'application 1.8.1 (`lib/app/theme/app_colors.dart`,
 * thème v3 « Cacao, Teal & Indigo ») pour que les écrans restent fidèles ;
 * `c2` est la palette de la campagne (nuit du désordre, clair de la solution).
 */

/** Jetons de l'app 1.8.1 (AppColors.light). */
export const ui = {
  canvas: '#F0EEE9',
  surface: '#FFFFFF',
  sunken: '#EAE7E1',
  border: '#E5E2DA',
  borderStrong: '#848880',
  text: '#252923',
  textSecondary: '#63675F',
  textDisabled: '#A3A79E',
  brand: '#B96F43',
  action: '#A8653D',
  actionText: '#945935',
  actionSubtle: '#F1E4DA',
  performance: '#398477',
  performanceText: '#327469',
  performanceSubtle: '#E0EFEB',
  performanceMuted: '#B4D3CD',
  compare: '#6879A5',
  compareMuted: '#BBC3D6',
  success: '#28793C',
  warning: '#8D641C',
  warningSubtle: '#F9F1E2',
  error: '#CA2B2B',
  scrim: 'rgba(37,41,35,0.42)',
} as const;

/** Palette de la campagne. */
export const c2 = {
  /** Nuit du désordre : proche du fond sombre de l'app. */
  night: '#121310',
  nightRaised: '#1B1D18',
  /** Texte clair sur la nuit (contraste 16:1). */
  chalk: '#F1F0EB',
  chalkSoft: 'rgba(241,240,235,0.62)',
  chalkFaint: 'rgba(241,240,235,0.16)',
  /** Or de l'icône : mots clés sur fond sombre. */
  gold: '#E3A979',
  /** Rouge des erreurs, éclairci pour la nuit (contraste 5,6:1). */
  red: '#EE6A5F',
  /** Papier des notes griffonnées. */
  scrap: '#EFE7D6',
  scrapInk: '#3B3128',
  /** Clair de la solution = fond de l'app. */
  light: ui.canvas,
  ink: ui.text,
  inkSoft: ui.textSecondary,
  /** Cacao d'icône (tuile du logo). */
  cacaoIcon: '#9A5527',
  cream: '#FBF3EA',
} as const;

export const fonts = {
  /** Police de l'app (statique 400/500/600), pour les écrans. */
  app: 'Inter',
  /** Inter variable (100–900), pour la typographie de campagne. */
  display: 'InterDisplay',
  hand: 'Caveat',
  mono: "Menlo, 'DejaVu Sans Mono', 'Courier New', monospace",
} as const;

/** 120 BPM à 30 i/s : un temps = 15 images. */
export const BEAT = 15;
export const FPS = 30;
