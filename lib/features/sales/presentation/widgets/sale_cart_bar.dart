import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';

/// Hauteur d'« Encaisser » dans la barre.
const double _buttonHeight = 58;

/// Barre fixe du panier, en bas de l'écran Vendre et du scanner : nombre
/// d'articles, total et « Encaisser ». Toucher le total ouvre aussi l'écran
/// Encaisser, où le panier se modifie. Panier vide : une phrase d'amorce.
/// Caisse fermée : le bouton devient « Ouvrir la caisse » (panier gardé).
class SaleCartBar extends StatelessWidget {
  /// Crée la barre.
  const SaleCartBar({
    required this.units,
    required this.total,
    required this.isRegisterClosed,
    required this.onCheckout,
    required this.onOpenRegister,
    super.key,
  });

  /// Nombre d'unités au panier.
  final int units;

  /// Total du panier.
  final Decimal total;

  /// Aucune session de caisse ouverte.
  final bool isRegisterClosed;

  /// Ouvre l'écran Encaisser.
  final VoidCallback onCheckout;

  /// Ouvre la caisse (fond de caisse).
  final VoidCallback onOpenRegister;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final button = PrimaryButton(
      height: _buttonHeight,
      isProminent: true,
      label: isRegisterClosed ? 'Ouvrir la caisse' : 'Encaisser',
      onPressed: isRegisterClosed ? onOpenRegister : onCheckout,
    );
    final Widget content;
    if (units == 0) {
      content = isRegisterClosed
          ? button
          : ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _buttonHeight),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Touchez un produit ou scannez-le pour commencer.',
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            );
    } else {
      content = LayoutBuilder(
        builder: (context, constraints) {
          final summary = _Summary(
            units: units,
            total: total,
            onTap: onCheckout,
          );
          final width = constraints.maxWidth;
          // Grand texte : « Encaisser » reste entier, sous le total.
          if (width / MediaQuery.textScalerOf(context).scale(1) < 270) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [summary, button],
            );
          }
          return Row(
            spacing: 10,
            children: [
              Expanded(child: summary),
              SizedBox(width: (width / 2).clamp(140, 178), child: button),
            ],
          );
        },
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      // Le fond descend sous la barre d'iOS, pas le contenu.
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          child: TourTarget(stop: TourStop.cartBar, child: content),
        ),
      ),
    );
  }
}

/// « 4 articles », le total, et un chevron : le panier est derrière.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.units,
    required this.total,
    required this.onTap,
  });

  final int units;
  final Decimal total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: 'Voir le panier, ${articlesLabel(units)}, ${formatFcfa(total)}',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Flexible(
                child: CartTotal(units: units, total: total),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(AppIcons.caretUp, size: 18, color: colors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// « 4 articles » au-dessus du total. Le total rétrécit, il n'est jamais coupé.
class CartTotal extends StatelessWidget {
  /// Crée le résumé du panier.
  const CartTotal({required this.units, required this.total, super.key});

  /// Nombre d'unités.
  final int units;

  /// Total du panier.
  final Decimal total;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          articlesLabel(units),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.meta.copyWith(
            height: 1.2,
            color: colors.textSecondary,
            fontFeatures: AppTypography.tabularFigures,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            amountSpan(
              total,
              AppTypography.figureLarge.copyWith(color: colors.textPrimary),
            ),
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ],
    );
  }
}

/// « 1 article », « 4 articles ».
String articlesLabel(int units) => units == 1 ? '1 article' : '$units articles';
