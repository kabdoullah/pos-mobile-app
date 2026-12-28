import 'package:flutter/material.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// Contenu d'un retour léger de la caisse.
class SaleToastData {
  /// Crée un retour. [actionLabel] et [onAction] vont ensemble.
  const SaleToastData({
    required this.message,
    this.actionLabel,
    this.onAction,
    this.showDismiss = true,
  });

  /// Texte affiché.
  final String message;

  /// Libellé de l'action optionnelle.
  final String? actionLabel;

  /// Action optionnelle.
  final VoidCallback? onAction;

  /// Affiche le bouton « Annuler » qui masque la pastille à côté de l'action ;
  /// `false` quand l'action est elle-même une annulation.
  final bool showDismiss;
}

/// Refus d'une quantité supérieure au stock, avec ce qui reste.
String stockExceededMessage(int? stock) => switch (stock) {
  null => 'Stock insuffisant',
  <= 0 => 'Stock insuffisant, il n’en reste plus',
  _ => 'Stock insuffisant, il en reste $stock',
};

/// Message de la caisse, au-dessus de la barre du panier, sans la bloquer.
class SaleToast extends StatelessWidget {
  /// Crée la pastille ; [data] `null` la masque.
  const SaleToast({required this.data, required this.onDismiss, super.key});

  /// Retour affiché.
  final SaleToastData? data;

  /// Masque la pastille.
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppAnimations.warn),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, -0.2),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: data == null
          ? const SizedBox.shrink()
          : _ToastBody(key: ObjectKey(data), data: data, onDismiss: onDismiss),
    );
  }
}

class _ToastBody extends StatelessWidget {
  const _ToastBody({required this.data, required this.onDismiss, super.key});

  final SaleToastData data;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final foreground = cs.onInverseSurface;
    final onAction = data.onAction;

    // Sans action, la pastille laisse passer les appuis : elle ne masque pas
    // le bouton + du produit qu'on vient d'ajouter (ajouts en rafale).
    return IgnorePointer(
      ignoring: onAction == null,
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: cs.inverseSurface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusControl),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              onAction == null ? AppSpacing.md : AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    data.message,
                    style: AppTypography.weight(
                      AppTypography.bodyStrong,
                      600,
                    ).copyWith(color: foreground),
                  ),
                ),
                if (onAction != null) ...[
                  if (data.showDismiss)
                    TextButton(
                      onPressed: onDismiss,
                      style: TextButton.styleFrom(foregroundColor: foreground),
                      child: const Text('Annuler'),
                    ),
                  TextButton(
                    onPressed: () {
                      onDismiss();
                      onAction();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: cs.inversePrimary,
                    ),
                    child: Text(data.actionLabel ?? 'OK'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
