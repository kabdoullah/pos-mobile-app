import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/key_decoration.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';

/// Cadre commun des écrans d'entrée (connexion, inscription, profils, PIN) :
/// retour éventuel en haut, contenu qui défile à largeur de lecture limitée,
/// action éventuelle fixée en bas.
class AuthScaffold extends StatelessWidget {
  /// Crée le cadre.
  const AuthScaffold({
    required this.child,
    this.backLabel,
    this.onBack,
    this.footer,
    this.resizeToAvoidBottomInset = true,
    this.maxWidth = 480,
    this.centered = false,
    this.fillHeight = false,
    super.key,
  });

  /// Contenu de l'écran.
  final Widget child;

  /// Destination du retour, lue par les lecteurs d'écran (« Retour à la
  /// connexion ») ; null = pas de flèche.
  final String? backLabel;

  /// Retour ; null = flèche inactive (enregistrement en cours).
  final VoidCallback? onBack;

  /// Action principale, toujours visible sous le contenu.
  final Widget? footer;

  /// Voir [Scaffold.resizeToAvoidBottomInset] — false sur les écrans du PIN,
  /// qui n'ouvrent jamais le clavier du système.
  final bool resizeToAvoidBottomInset;

  /// Largeur maximale du contenu (tablette, paysage).
  final double maxWidth;

  /// Centre le contenu dans la hauteur s'il y a la place.
  final bool centered;

  /// Le contenu reçoit au moins toute la hauteur libre et y place lui-même
  /// ses blocs (clavier d'un code en bas de l'écran). Passe avant [centered].
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    final gutter = responsiveValue(
      context,
      small: AppSpacing.md,
      medium: AppSpacing.md,
    );
    final backLabel = this.backLabel;
    final footer = this.footer;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Pas d'AppBar sur ces écrans : sans couleur explicite, Android affiche
      // un fond gris sous la barre d'état.
      value: AppTheme.systemBars(Theme.of(context).brightness),
      child: Scaffold(
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: SafeArea(
          child: Column(
            children: [
              if (backLabel != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: IconButton(
                      tooltip: backLabel,
                      onPressed: onBack,
                      icon: const Icon(AppIcons.arrowLeft),
                    ),
                  ),
                ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: fillHeight
                          ? Padding(
                              // Marges calculées : un Align ne transmettrait
                              // pas la hauteur minimale.
                              padding: _contentPadding(
                                math.max(
                                  gutter,
                                  (constraints.maxWidth - maxWidth) / 2,
                                ),
                              ),
                              child: child,
                            )
                          : Align(
                              alignment: centered
                                  ? Alignment.center
                                  : Alignment.topCenter,
                              child: Padding(
                                padding: _contentPadding(gutter),
                                child: _ReadingWidth(
                                  maxWidth: maxWidth,
                                  child: child,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (footer != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.of(context).border),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: gutter,
                      vertical: 10,
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: _ReadingWidth(maxWidth: maxWidth, child: footer),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  EdgeInsets _contentPadding(double horizontal) => EdgeInsets.fromLTRB(
    horizontal,
    backLabel == null ? AppSpacing.md : 0,
    horizontal,
    AppSpacing.md,
  );
}

/// Largeur de lecture limitée (tablette, paysage).
class _ReadingWidth extends StatelessWidget {
  const _ReadingWidth({required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: SizedBox(width: double.infinity, child: child),
  );
}

/// En-tête d'un écran d'entrée : titre et phrase qui explique pourquoi on
/// demande ces informations.
class AuthHeader extends StatelessWidget {
  /// Crée un en-tête.
  const AuthHeader({required this.title, required this.subtitle, super.key});

  /// Titre de l'écran.
  final String title;

  /// Explication courte sous le titre.
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.entryTitle.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: AppTypography.body.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// État qui occupe tout l'écran (boutique suspendue, mise à jour requise) :
/// icône, titre, explication, puis les actions.
class AuthStateView extends StatelessWidget {
  /// Crée l'état.
  const AuthStateView({
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    super.key,
  });

  /// Icône, dans une grande touche inactive.
  final IconData icon;

  /// Titre.
  final String title;

  /// Ce qui se passe, et ce que deviennent les données.
  final String message;

  /// Actions, de haut en bas.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ExcludeSemantics(
            child: Container(
              width: 84,
              height: 88,
              padding: const EdgeInsets.only(bottom: 4),
              decoration: KeyDecoration(
                face: colors.surfaceSunken,
                edgeColor: colors.keyEdge,
                borderColor: colors.keyBorder,
              ),
              child: Icon(icon, size: 34, color: colors.selectedBorder),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTypography.stepTitle.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          style: AppTypography.body.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final (index, action) in actions.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.sm),
          action,
        ],
      ],
    );
  }
}

/// Bandeau de message en tête de formulaire, annoncé par les lecteurs d'écran.
///
/// Réservé aux messages qui ne concernent pas un champ précis : les erreurs
/// de champ s'affichent sous le champ concerné.
class AuthBanner extends StatelessWidget {
  /// Crée un bandeau.
  const AuthBanner({
    required this.title,
    required this.message,
    this.tone = StatusTone.error,
    this.icon,
    super.key,
  });

  /// Titre court (« Connexion impossible »).
  final String title;

  /// Détail et action à mener.
  final String message;

  /// Échec ([StatusTone.error]) ou information ([StatusTone.neutral]).
  final StatusTone tone;

  /// Icône ; par défaut, celle du ton.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: NoticeBanner(title: title, message: message, tone: tone, icon: icon),
  );
}

/// Ligne sous un champ : la règle à respecter, puis sa confirmation.
class FieldHint extends StatelessWidget {
  /// Crée la ligne.
  const FieldHint(this.text, {super.key});

  /// Règle ou confirmation.
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.metaRegular.copyWith(
      color: AppColors.of(context).textSecondary,
    ),
  );
}
