import 'package:flutter/material.dart';

/// Palette de la refonte « Les touches » : une instance claire, une sombre.
///
/// Le cacao sert à agir ([action]) et à montrer ce qui est choisi
/// ([selectedBorder], sur le fond or pâle [actionSubtle]). Les statuts
/// ([success], [warning], [error]) ne servent qu'à un état, toujours avec un
/// mot ou une icône. Le reste est neutre.
///
/// Règles d'usage : une seule touche cacao pleine par écran, pas de dégradé ni
/// d'ombre floue. [action] est un **fond** : en sombre il est trop foncé pour
/// un texte ou un trait. Pour un lien prendre [actionText], pour un contour ou
/// une icône [selectedBorder].
///
/// Le [ColorScheme] du thème est construit à partir de ces jetons (voir
/// `app_theme.dart`) : les widgets Material les reçoivent sans rien faire. Les
/// jetons sans emplacement dans [ColorScheme] se lisent avec [AppColors.of].
///
/// Les contrastes sont vérifiés par `test/core_dark_mode_contrast_test.dart` :
/// 4,5:1 pour les textes, 3:1 pour les contours de champ et de choix.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Crée un jeu de jetons de couleur.
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.surfaceSunken,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.brand,
    required this.action,
    required this.onAction,
    required this.actionPressed,
    required this.actionText,
    required this.actionSubtle,
    required this.onActionSubtle,
    required this.performance,
    required this.performanceText,
    required this.performanceSubtle,
    required this.performanceMuted,
    required this.compare,
    required this.compareMuted,
    required this.compareText,
    required this.success,
    required this.successSubtle,
    required this.warning,
    required this.warningSubtle,
    required this.error,
    required this.errorSubtle,
    required this.onErrorSubtle,
    required this.keyBorder,
    required this.keyEdge,
    required this.actionEdge,
    required this.selectedBorder,
    required this.chartActive,
    required this.chartMuted,
    required this.elevationShadow,
  });

  /// Fond d'écran.
  final Color canvas;

  /// Touches, champs, listes, feuilles.
  final Color surface;

  /// Zone de repos : vignettes, piste d'un choix, commande inactive.
  final Color surfaceSunken;

  /// Filets et séparateurs.
  final Color border;

  /// Contour de champ (3:1).
  final Color borderStrong;

  /// Texte et montants.
  final Color textPrimary;

  /// Libellés, métadonnées, texte d'une commande inactive.
  final Color textSecondary;

  /// Grands montants mis en avant. Provisoire : l'Accueil le remplace en P5.
  final Color brand;

  /// Fond de l'action principale. Jamais un texte ni un trait.
  final Color action;

  /// Texte et icônes sur [action].
  final Color onAction;

  /// [action] pressé.
  final Color actionPressed;

  /// Liens et boutons texte.
  final Color actionText;

  /// Fond d'un élément choisi.
  final Color actionSubtle;

  /// Texte sur [actionSubtle].
  final Color onActionSubtle;

  /// Graphiques d'activité. Provisoire, supprimé en P5 et P10.
  final Color performance;

  /// Texte de performance. Provisoire, supprimé en P5 et P10.
  final Color performanceText;

  /// Bande du bénéfice. Provisoire, supprimée en P5 et P10.
  final Color performanceSubtle;

  /// Barres secondaires. Provisoire, supprimé en P5 et P10.
  final Color performanceMuted;

  /// Série principale d'une répartition. Provisoire, supprimé en P5 et P10.
  final Color compare;

  /// Série secondaire d'une répartition. Provisoire, supprimé en P5 et P10.
  final Color compareMuted;

  /// Texte de comparaison. Provisoire, supprimé en P5 et P10.
  final Color compareText;

  /// Statut positif (texte, point de statut).
  final Color success;

  /// Fond d'un message positif ; le texte y prend [success].
  final Color successSubtle;

  /// Statut d'alerte (texte, point de statut).
  final Color warning;

  /// Fond d'un message d'alerte ; le texte y prend [warning].
  final Color warningSubtle;

  /// Statut d'erreur (texte, point de statut).
  final Color error;

  /// Fond du message bloquant.
  final Color errorSubtle;

  /// Texte du message bloquant.
  final Color onErrorSubtle;

  /// Contour d'une touche au repos. Sous 3:1 : une touche a toujours un
  /// libellé ou une icône.
  final Color keyBorder;

  /// Bord inférieur d'une touche : son relief.
  final Color keyEdge;

  /// Bord inférieur de la touche d'action.
  final Color actionEdge;

  /// Contour d'un élément choisi, trait et icône de l'onglet courant.
  final Color selectedBorder;

  /// Barre en cours d'un graphique.
  final Color chartActive;

  /// Autres barres d'un graphique.
  final Color chartMuted;

  /// Ombre des éléments flottants (feuille, menu, toast). Transparente en
  /// sombre : l'élévation s'y lit par un filet [border].
  final Color elevationShadow;

  /// Mode clair (par défaut).
  static const light = AppColors(
    canvas: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF5F3F2),
    border: Color(0xFFEAE6E3),
    borderStrong: Color(0xFF8C827B),
    textPrimary: Color(0xFF1C1107),
    textSecondary: Color(0xFF5C534D),
    brand: Color(0xFF9A5527),
    action: Color(0xFF9A5527),
    onAction: Color(0xFFFFFFFF),
    actionPressed: Color(0xFF8A4A20),
    actionText: Color(0xFF8A4A20),
    actionSubtle: Color(0xFFFEF3C7),
    onActionSubtle: Color(0xFF1C1107),
    performance: Color(0xFF9A5527),
    performanceText: Color(0xFF8A4A20),
    performanceSubtle: Color(0xFFF5F3F2),
    performanceMuted: Color(0xFFF1D6C1),
    compare: Color(0xFF5C534D),
    compareMuted: Color(0xFFDAD3CE),
    compareText: Color(0xFF5C534D),
    success: Color(0xFF166534),
    successSubtle: Color(0xFFE9F5ED),
    warning: Color(0xFF8A4B00),
    warningSubtle: Color(0xFFFFF2DE),
    error: Color(0xFFB3261E),
    errorSubtle: Color(0xFFFDEDEB),
    onErrorSubtle: Color(0xFFB3261E),
    keyBorder: Color(0xFFDAD3CE),
    keyEdge: Color(0xFFC9BFB8),
    actionEdge: Color(0xFF6E3A17),
    selectedBorder: Color(0xFF9A5527),
    chartActive: Color(0xFF9A5527),
    chartMuted: Color(0xFFF1D6C1),
    elevationShadow: Color(0xFF1C1107),
  );

  /// Mode sombre.
  static const dark = AppColors(
    canvas: Color(0xFF14100C),
    surface: Color(0xFF261E17),
    surfaceSunken: Color(0xFF211A14),
    border: Color(0xFF362C23),
    borderStrong: Color(0xFF9C8F84),
    textPrimary: Color(0xFFF5F0E8),
    textSecondary: Color(0xFFCFC3B8),
    brand: Color(0xFFE3A979),
    action: Color(0xFFA65D2C),
    onAction: Color(0xFFFFFFFF),
    actionPressed: Color(0xFF8A4A20),
    actionText: Color(0xFFE3A979),
    actionSubtle: Color(0xFF48371A),
    onActionSubtle: Color(0xFFF5F0E8),
    performance: Color(0xFFE3A979),
    performanceText: Color(0xFFE3A979),
    performanceSubtle: Color(0xFF211A14),
    performanceMuted: Color(0xFF4A3A2C),
    compare: Color(0xFFCFC3B8),
    compareMuted: Color(0xFF4A3A2C),
    compareText: Color(0xFFCFC3B8),
    success: Color(0xFF8AD6A0),
    successSubtle: Color(0xFF14301F),
    warning: Color(0xFFF6C77F),
    warningSubtle: Color(0xFF37280C),
    error: Color(0xFFFFB4AB),
    errorSubtle: Color(0xFF3B1916),
    onErrorSubtle: Color(0xFFFFB4AB),
    keyBorder: Color(0xFF43372C),
    keyEdge: Color(0xFF0B0806),
    actionEdge: Color(0xFF64360F),
    selectedBorder: Color(0xFFE3A979),
    chartActive: Color(0xFFE3A979),
    chartMuted: Color(0xFF4A3A2C),
    elevationShadow: Color(0x00000000),
  );

  /// Fond du splash natif clair (`flutter_native_splash.yaml` : `color`).
  /// L'écran de démarrage Flutter le reprend pour éviter un flash.
  static const Color splashLight = Color(0xFFFFFBF5);

  /// Fond du splash natif sombre (`flutter_native_splash.yaml` :
  /// `color_dark`).
  static const Color splashDark = Color(0xFF1C1107);

  /// Voile posé sur l'image caméra du scanner, quel que soit le mode.
  static const Color cameraScrim = Color(0x99141613);

  /// Fond de la zone caméra (avant l'image, caméra en pause), quel que soit
  /// le mode.
  static const Color cameraBackground = Color(0xFF0B0C0A);

  /// Texte posé sur la zone caméra, quel que soit le mode.
  static const Color onCamera = Color(0xFFEDEEE9);

  /// Jetons du thème courant.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSunken,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? brand,
    Color? action,
    Color? onAction,
    Color? actionPressed,
    Color? actionText,
    Color? actionSubtle,
    Color? onActionSubtle,
    Color? performance,
    Color? performanceText,
    Color? performanceSubtle,
    Color? performanceMuted,
    Color? compare,
    Color? compareMuted,
    Color? compareText,
    Color? success,
    Color? successSubtle,
    Color? warning,
    Color? warningSubtle,
    Color? error,
    Color? errorSubtle,
    Color? onErrorSubtle,
    Color? keyBorder,
    Color? keyEdge,
    Color? actionEdge,
    Color? selectedBorder,
    Color? chartActive,
    Color? chartMuted,
    Color? elevationShadow,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      brand: brand ?? this.brand,
      action: action ?? this.action,
      onAction: onAction ?? this.onAction,
      actionPressed: actionPressed ?? this.actionPressed,
      actionText: actionText ?? this.actionText,
      actionSubtle: actionSubtle ?? this.actionSubtle,
      onActionSubtle: onActionSubtle ?? this.onActionSubtle,
      performance: performance ?? this.performance,
      performanceText: performanceText ?? this.performanceText,
      performanceSubtle: performanceSubtle ?? this.performanceSubtle,
      performanceMuted: performanceMuted ?? this.performanceMuted,
      compare: compare ?? this.compare,
      compareMuted: compareMuted ?? this.compareMuted,
      compareText: compareText ?? this.compareText,
      success: success ?? this.success,
      successSubtle: successSubtle ?? this.successSubtle,
      warning: warning ?? this.warning,
      warningSubtle: warningSubtle ?? this.warningSubtle,
      error: error ?? this.error,
      errorSubtle: errorSubtle ?? this.errorSubtle,
      onErrorSubtle: onErrorSubtle ?? this.onErrorSubtle,
      keyBorder: keyBorder ?? this.keyBorder,
      keyEdge: keyEdge ?? this.keyEdge,
      actionEdge: actionEdge ?? this.actionEdge,
      selectedBorder: selectedBorder ?? this.selectedBorder,
      chartActive: chartActive ?? this.chartActive,
      chartMuted: chartMuted ?? this.chartMuted,
      elevationShadow: elevationShadow ?? this.elevationShadow,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      brand: l(brand, other.brand),
      action: l(action, other.action),
      onAction: l(onAction, other.onAction),
      actionPressed: l(actionPressed, other.actionPressed),
      actionText: l(actionText, other.actionText),
      actionSubtle: l(actionSubtle, other.actionSubtle),
      onActionSubtle: l(onActionSubtle, other.onActionSubtle),
      performance: l(performance, other.performance),
      performanceText: l(performanceText, other.performanceText),
      performanceSubtle: l(performanceSubtle, other.performanceSubtle),
      performanceMuted: l(performanceMuted, other.performanceMuted),
      compare: l(compare, other.compare),
      compareMuted: l(compareMuted, other.compareMuted),
      compareText: l(compareText, other.compareText),
      success: l(success, other.success),
      successSubtle: l(successSubtle, other.successSubtle),
      warning: l(warning, other.warning),
      warningSubtle: l(warningSubtle, other.warningSubtle),
      error: l(error, other.error),
      errorSubtle: l(errorSubtle, other.errorSubtle),
      onErrorSubtle: l(onErrorSubtle, other.onErrorSubtle),
      keyBorder: l(keyBorder, other.keyBorder),
      keyEdge: l(keyEdge, other.keyEdge),
      actionEdge: l(actionEdge, other.actionEdge),
      selectedBorder: l(selectedBorder, other.selectedBorder),
      chartActive: l(chartActive, other.chartActive),
      chartMuted: l(chartMuted, other.chartMuted),
      elevationShadow: l(elevationShadow, other.elevationShadow),
    );
  }
}
