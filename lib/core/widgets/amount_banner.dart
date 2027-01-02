import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'amount_display.dart';
import 'status_indicator.dart';

/// Montant à retenir, mis en avant dans un bandeau : « À rendre au client ».
///
/// Le libellé porte le sens, la couleur ne fait que l'appuyer.
class AmountBanner extends StatelessWidget {
  /// Crée un bandeau de montant.
  const AmountBanner({
    required this.label,
    required this.amount,
    this.tone = StatusTone.success,
    super.key,
  });

  /// Ce que représente le montant.
  final String label;

  /// Montant en FCFA.
  final Decimal amount;

  /// Ton : fixe le fond et la couleur du texte.
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground) = switch (tone) {
      StatusTone.success => (colors.successSubtle, colors.success),
      StatusTone.warning => (colors.warningSubtle, colors.warning),
      StatusTone.error => (colors.errorSubtle, colors.onErrorSubtle),
      StatusTone.neutral => (colors.surfaceSunken, colors.textPrimary),
    };
    return MergeSemantics(
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        // Sur une ligne, sinon le montant passe dessous : il ne rétrécit que
        // s'il dépasse la largeur du bandeau.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          children: [
            Text(
              label,
              style: AppTypography.bodyStrong.copyWith(color: foreground),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                amountSpan(
                  amount,
                  AppTypography.figureBanner.copyWith(color: foreground),
                ),
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
