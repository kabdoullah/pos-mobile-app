import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/index.dart';

/// Niveau d'un avertissement de caisse.
enum CashNoticeLevel {
  /// Information (recalcul, attente de synchro).
  info,

  /// Point à vérifier (opérations après clôture, retour refusé).
  warning,

  /// Refus du serveur.
  error,
}

/// Bandeau d'avertissement d'une session de caisse : un [NoticeBanner] aux
/// marges de l'écran, avec un contenu supplémentaire optionnel ([child] : champ
/// et bouton de correction).
class CashNoticeBanner extends StatelessWidget {
  /// Crée un bandeau.
  const CashNoticeBanner({
    required this.message,
    this.level = CashNoticeLevel.info,
    this.title,
    this.child,
    super.key,
  });

  /// Titre en gras, optionnel.
  final String? title;

  /// Texte de l'avertissement.
  final String message;

  /// Niveau : fixe l'icône et la couleur.
  final CashNoticeLevel level;

  /// Contenu affiché sous le message (action de correction).
  final Widget? child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    child: NoticeBanner(
      title: title,
      message: message,
      tone: switch (level) {
        CashNoticeLevel.info => StatusTone.neutral,
        CashNoticeLevel.warning => StatusTone.warning,
        CashNoticeLevel.error => StatusTone.error,
      },
      child: child,
    ),
  );
}
