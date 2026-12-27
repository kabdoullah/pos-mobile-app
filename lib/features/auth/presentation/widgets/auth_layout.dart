import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/responsive/responsive.dart';

/// Squelette commun des écrans d'authentification : barre d'état adaptée au
/// thème, zone sûre, largeur de lecture limitée sur tablette.
class AuthScaffold extends StatelessWidget {
  /// Crée le squelette d'un écran d'authentification.
  const AuthScaffold({
    required this.child,
    this.scrollable = true,
    this.resizeToAvoidBottomInset = true,
    this.header,
    super.key,
  }) : assert(
         header == null || scrollable,
         'Le bandeau ne se pose que sur un écran qui défile.',
       );

  /// Contenu de l'écran.
  final Widget child;

  /// true : formulaire qui défile (clavier ouvert, petit écran). false :
  /// [child] gère lui-même sa hauteur (ex. `FillOrScroll` des écrans PIN).
  final bool scrollable;

  /// Voir [Scaffold.resizeToAvoidBottomInset] — false sur les écrans PIN, qui
  /// n'ouvrent jamais le clavier système.
  final bool resizeToAvoidBottomInset;

  /// Bandeau pleine largeur en haut de l'écran, sous la barre d'état
  /// (ex. [AuthBrandBand]) ; il défile avec le formulaire.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final header = this.header;
    final isDark = theme.brightness == Brightness.dark;
    final gutter = responsiveValue(
      context,
      small: AppSpacing.md,
      medium: AppSpacing.lg,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Barre d'état transparente (pas d'AppBar sur ces écrans) : sans couleur
      // explicite, Android affiche un fond gris. Seules les icônes suivent le
      // thème ; la barre de navigation garde le style du système.
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: header != null
            ? SafeArea(
                top: false,
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    children: [
                      header,
                      _ReadingWidth(
                        child: Padding(
                          padding: EdgeInsets.all(gutter),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : SafeArea(
                child: _ReadingWidth(
                  child: scrollable
                      ? SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.all(gutter),
                          child: child,
                        )
                      : Padding(
                          padding: EdgeInsets.symmetric(horizontal: gutter),
                          child: child,
                        ),
                ),
              ),
      ),
    );
  }
}

/// Largeur de lecture limitée et centrée (tablette, paysage).
class _ReadingWidth extends StatelessWidget {
  const _ReadingWidth({required this.child});

  /// Largeur maximale du contenu.
  static const double maxWidth = 480;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// Marque de l'app en tête des écrans d'entrée (connexion, nouveau mot de
/// passe) : icône de l'app (la même que sur le Play Store) et nom « Ma
/// Caisse », sobre.
class AuthBrandBand extends StatelessWidget {
  /// Crée la marque.
  const AuthBrandBand({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final gutter = responsiveValue(
      context,
      small: AppSpacing.md,
      medium: AppSpacing.lg,
    );
    return _ReadingWidth(
      child: Padding(
        padding: EdgeInsets.fromLTRB(gutter, top + AppSpacing.xl, gutter, 0),
        child: Semantics(
          header: true,
          label: 'Ma Caisse',
          excludeSemantics: true,
          child: Row(
            children: [
              // L'icône a son propre fond : la même en clair et en sombre.
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 28,
                  height: 28,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Text(
                'Ma Caisse',
                style: AppTypography.bodyStrong.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête d'un écran d'authentification : titre et phrase qui explique
/// pourquoi on demande ces informations.
class AuthHeader extends StatelessWidget {
  /// Crée un en-tête.
  const AuthHeader({
    required this.title,
    required this.subtitle,
    this.centered = false,
    super.key,
  });

  /// Titre de l'écran.
  final String title;

  /// Explication courte sous le titre.
  final String subtitle;

  /// Centre le texte (écrans sans formulaire long : connexion, PIN).
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final align = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: align,
            style: AppTypography.figureLarge.copyWith(
              color: cs.onSurface,
              fontFeatures: const [],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          textAlign: align,
          style: AppTypography.body.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Ton d'un [AuthBanner].
enum AuthBannerTone {
  /// Échec d'une action (connexion impossible, erreur réseau…).
  error,

  /// Information à connaître avant d'agir (session expirée…).
  warning,
}

/// Bandeau de message en tête de formulaire, annoncé par les lecteurs d'écran.
///
/// Réservé aux erreurs qui ne concernent pas un champ précis : les erreurs de
/// champ s'affichent sous le champ concerné.
class AuthBanner extends StatelessWidget {
  /// Crée un bandeau.
  const AuthBanner({
    required this.title,
    required this.message,
    this.tone = AuthBannerTone.error,
    super.key,
  });

  /// Titre court (« Connexion impossible »).
  final String title;

  /// Détail et action à mener.
  final String message;

  /// Ton du bandeau.
  final AuthBannerTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Erreur : seul aplat de couleur (message bloquant). Avertissement : note
    // à plat bordée, icône dans la couleur d'alerte.
    final (background, foreground, icon) = switch (tone) {
      AuthBannerTone.error => (
        colors.errorSubtle,
        colors.onErrorSubtle,
        Icons.error_outline_rounded,
      ),
      AuthBannerTone.warning => (
        colors.surface,
        colors.textPrimary,
        Icons.schedule_rounded,
      ),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
          border: tone == AuthBannerTone.warning
              ? Border.all(color: colors.border)
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                icon,
                color: tone == AuthBannerTone.warning
                    ? colors.warning
                    : foreground,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.meta.copyWith(color: foreground),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    style: AppTypography.metaRegular.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ligne de validation inline : ✓ quand la règle est respectée, sinon puce
/// neutre. Icône et texte portent l'information, pas seulement la couleur.
class ValidationHint extends StatelessWidget {
  /// Crée une ligne de validation.
  const ValidationHint({required this.label, required this.isMet, super.key});

  /// Règle ou confirmation affichée.
  final String label;

  /// true si la règle est respectée.
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final success = AppColors.of(context).success;
    final color = isMet ? success : cs.onSurfaceVariant;
    return Semantics(
      label: '$label : ${isMet ? 'respecté' : 'non respecté'}',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: AppTypography.caption.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
