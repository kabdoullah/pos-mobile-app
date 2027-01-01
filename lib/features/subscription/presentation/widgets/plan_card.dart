import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/subscription.dart';

/// Une formule : nom, prix, contenu et, au besoin, une touche. Celle de la
/// boutique est dorée et cerclée de cacao.
class PlanCard extends StatelessWidget {
  /// Crée la carte.
  const PlanCard({
    required this.offer,
    required this.subscription,
    required this.isCurrent,
    this.isHighlighted = false,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Formule présentée.
  final PlanOffer offer;

  /// Abonnement de la boutique, pour l'échéance.
  final MySubscription subscription;

  /// Formule en vigueur.
  final bool isCurrent;

  /// Porte la touche principale de l'écran.
  final bool isHighlighted;

  /// « Renouveler Business » ; `null` = pas de touche.
  final String? actionLabel;

  /// Action de la touche.
  final VoidCallback? onAction;

  /// « 4 000 FCFA / mois ».
  String get _price {
    if (offer.plan == PlanId.discovery) return 'Gratuit';
    final months = offer.durationMonths;
    return '${formatFcfa(offer.price)} / ${months == 1 ? 'mois' : '$months mois'}';
  }

  /// « Votre formule, payée jusqu’au 14 janvier 2027 ».
  String get _status {
    final until = subscription.paidUntil ?? subscription.expiresAt;
    return offer.plan == PlanId.discovery || until == null
        ? 'Votre formule'
        : 'Votre formule, payée jusqu’au '
              '${DateFormat('d MMMM yyyy', 'fr_FR').format(until.toLocal())}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final action = actionLabel;
    final borderWidth = isCurrent ? 2.0 : 1.5;
    return Container(
      // Le trait prend sa place dans la marge : 16 dans tous les cas.
      padding: EdgeInsets.fromLTRB(
        16 - borderWidth,
        14 - borderWidth,
        16 - borderWidth,
        18 - borderWidth,
      ),
      decoration: BoxDecoration(
        color: isCurrent ? colors.actionSubtle : colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent ? colors.selectedBorder : colors.keyBorder,
          width: borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Texte agrandi : le prix passe sous le nom, entier.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.s12,
                  children: [
                    Text(
                      offer.name,
                      style: AppTypography.stepTitle.copyWith(
                        fontSize: 21,
                        height: 1.1,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      _price,
                      style: AppTypography.price.copyWith(
                        color: colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ],
                ),
                if (isCurrent)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 6),
                    child: Text(
                      _status,
                      style: AppTypography.meta.copyWith(
                        color: colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (final line in offer.highlights) _IncludedLine(line),
          if (action != null) ...[
            const SizedBox(height: 10),
            // À part pour le lecteur d'écran : sinon la liste se mêle à son nom,
            // et sa zone couvre toute la carte.
            Semantics(
              container: true,
              child: isHighlighted
                  ? PrimaryButton(
                      label: action,
                      height: 54,
                      onPressed: onAction,
                    )
                  : SecondaryButton(
                      label: action,
                      height: 54,
                      onPressed: onAction,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Une ligne du contenu de la formule, cochée.
class _IncludedLine extends StatelessWidget {
  const _IncludedLine(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          ExcludeSemantics(child: Icon(AppIcons.check, size: 20, color: color)),
          Expanded(
            child: Text(
              label,
              style: AppTypography.metaRegular.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
