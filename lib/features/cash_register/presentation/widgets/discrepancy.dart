import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';

/// Écart de caisse en mots : « Caisse équilibrée », « Il y a en trop » ou
/// « Il manque ». Le montant suit, sans signe.
String discrepancyLabel(Decimal discrepancy) => switch (discrepancy.sign) {
  0 => 'Caisse équilibrée',
  > 0 => 'Il y a en trop',
  _ => 'Il manque',
};

/// Montant signé de l'écart, sans devise : « + 300 », « − 1 175 » ou « 0 ».
String signedDiscrepancy(Decimal discrepancy) => switch (discrepancy.sign) {
  0 => '0',
  > 0 => '+ ${formatAmount(discrepancy)}',
  _ => '− ${formatAmount(discrepancy.abs())}',
};

/// Ton de l'écart : un manque ou un surplus se vérifie, ce n'est pas une
/// erreur de l'app.
StatusTone discrepancyTone(Decimal discrepancy) =>
    discrepancy == Decimal.zero ? StatusTone.success : StatusTone.warning;

/// Résultat d'un comptage : ce qu'il devrait y avoir, ce qui a été compté et
/// l'écart. À n'afficher qu'une fois le comptage terminé.
class CountResult extends StatelessWidget {
  /// Crée le résultat.
  const CountResult({required this.expected, required this.counted, super.key});

  /// Montant attendu.
  final Decimal expected;

  /// Montant compté.
  final Decimal counted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - AppSpacing.s12) / 2;
          return Wrap(
            spacing: AppSpacing.s12,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (label, amount) in [
                ('Vous devriez avoir', expected),
                ('Vous avez compté', counted),
              ])
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: width,
                    maxWidth: MediaQuery.textScalerOf(context).scale(1) > 1.2
                        ? constraints.maxWidth
                        : width,
                  ),
                  child: _Amount(label: label, amount: amount),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 10),
      _DiscrepancyBanner(discrepancy: counted - expected),
    ],
  );
}

class _Amount extends StatelessWidget {
  const _Amount({required this.label, required this.amount});

  final String label;
  final Decimal amount;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      label: '$label : ${formatFcfa(amount)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.metaRegular.copyWith(
              color: colors.textSecondary,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              amountSpan(
                amount,
                AppTypography.figureBanner.copyWith(
                  fontSize: 27,
                  color: amount < Decimal.zero
                      ? colors.error
                      : colors.textPrimary,
                ),
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscrepancyBanner extends StatelessWidget {
  const _DiscrepancyBanner({required this.discrepancy});

  final Decimal discrepancy;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = discrepancyLabel(discrepancy);
    final isBalanced = discrepancy == Decimal.zero;
    final (background, foreground) = isBalanced
        ? (colors.successSubtle, colors.success)
        : (colors.warningSubtle, colors.warning);
    return Semantics(
      container: true,
      liveRegion: true,
      label: isBalanced ? label : '$label ${formatFcfa(discrepancy.abs())}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                Icon(
                  isBalanced ? AppIcons.check : AppIcons.warning,
                  size: 22,
                  color: foreground,
                ),
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.price.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                amountSpan(
                  discrepancy.abs(),
                  AppTypography.figureBanner.copyWith(
                    fontSize: 30,
                    color: foreground,
                  ),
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
