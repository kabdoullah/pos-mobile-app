import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../providers/cart_provider.dart';
import 'sale_cart_bar.dart' show articlesLabel;

/// Articles de l'étape Encaisser en une ligne : « 4 articles », leurs noms et
/// « Modifier ». Dépliée, elle porte la liste modifiable et « Terminé ».
class CheckoutArticlesRow extends StatelessWidget {
  /// Crée la ligne.
  const CheckoutArticlesRow({
    required this.cart,
    required this.isEditing,
    required this.isCompact,
    required this.onToggle,
    super.key,
  });

  /// Panier à encaisser.
  final CartState cart;

  /// La liste des articles est dépliée dessous.
  final bool isEditing;

  /// Téléphone en paysage : ligne plus basse.
  final bool isCompact;

  /// Déplie ou replie la liste.
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final names = cart.items.map((item) => item.productName).join(', ');
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        Text(
          articlesLabel(cart.unitCount),
          style: AppTypography.bodyStrong.copyWith(
            color: colors.textPrimary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
        Text(
          isEditing ? 'Quantité, remise ou retrait' : names,
          maxLines: isEditing ? null : 1,
          overflow: isEditing ? null : TextOverflow.ellipsis,
          semanticsLabel: isEditing ? null : names,
          style: AppTypography.metaRegular.copyWith(
            height: 1.3,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
    final toggle = TextButton(
      onPressed: onToggle,
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      child: Text(
        isEditing ? 'Terminé' : 'Modifier',
        semanticsLabel: isEditing
            ? 'Terminer la modification des articles'
            : 'Modifier les articles',
      ),
    );
    // Grand texte : « Modifier » passe dessous, les mots restent entiers.
    final isStacked = context.hasLargeText;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: isCompact ? 56 : AppSpacing.rowHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: AppSpacing.s12,
                children: [
                  SizedBox.square(
                    dimension: isCompact ? 40 : 44,
                    child: const IconTile(AppIcons.receipt),
                  ),
                  Expanded(child: MergeSemantics(child: label)),
                  if (!isStacked) toggle,
                ],
              ),
              if (isStacked) toggle,
            ],
          ),
        ),
      ),
    );
  }
}

/// « Total », le nombre d'articles, et le montant à encaisser en grand.
class CheckoutTotal extends StatelessWidget {
  /// Crée le total.
  const CheckoutTotal({required this.cart, super.key});

  /// Panier à encaisser.
  final CartState cart;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      // Montant long ou grand texte : il passe sous le libellé, entier.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: AppSpacing.s12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total',
                style: AppTypography.bodyStrong.copyWith(
                  height: 1.1,
                  color: colors.textPrimary,
                ),
              ),
              Text(
                articlesLabel(cart.unitCount),
                style: AppTypography.metaRegular.copyWith(
                  height: 1.2,
                  color: colors.textSecondary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ],
          ),
          AmountDisplay(amount: cart.total, size: AmountSize.hero),
        ],
      ),
    );
  }
}

/// « Remise sur le total » : un lien pour l'ajouter ; une fois posée, le
/// sous-total et le montant retiré, modifiable.
class CheckoutDiscount extends StatelessWidget {
  /// Crée la remise.
  const CheckoutDiscount({required this.cart, required this.onEdit, super.key});

  /// Panier à encaisser.
  final CartState cart;

  /// Ouvre la remise sur le total.
  final VoidCallback onEdit;

  static const _label = 'Remise sur le total';

  @override
  Widget build(BuildContext context) {
    if (cart.discount == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: onEdit,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          icon: const Icon(AppIcons.tag, size: 20),
          label: const Text(_label),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DefinitionRow(label: 'Sous-total', value: _fcfa(cart.subtotal)),
        _applied(context),
      ],
    );
  }

  Widget _applied(BuildContext context) {
    final colors = AppColors.of(context);
    final amount = '−${_fcfa(cart.discountAmount)}';
    return Semantics(
      button: true,
      label: 'Modifier la remise sur le total, $amount',
      onTap: onEdit,
      excludeSemantics: true,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.sm,
                children: [
                  Icon(AppIcons.tag, size: 20, color: colors.actionText),
                  Flexible(
                    child: Text(
                      _label,
                      style: AppTypography.label.copyWith(
                        color: colors.actionText,
                      ),
                    ),
                  ),
                  Icon(
                    AppIcons.pencilSimple,
                    size: 18,
                    color: colors.actionText,
                  ),
                ],
              ),
              Text(
                amount,
                style: AppTypography.weight(AppTypography.label, 800).copyWith(
                  color: colors.textPrimary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fcfa(Decimal amount) =>
      keepCurrencyWithAmount(formatFcfa(amount));
}
