import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../app/theme/key_decoration.dart';
import 'goods_pictogram.dart';
import 'primary_button.dart';
import 'stroke_icon.dart';

/// État vide d'une liste ou d'une page : une icône posée sur une touche au
/// repos, un titre, une phrase et l'action pour commencer. Aligné à gauche,
/// centré en hauteur.
class EmptyState extends StatelessWidget {
  /// Crée un état vide.
  const EmptyState({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
    this.moreActions = const [],
    this.icon,
    this.graphic,
    this.goods = const [],
    super.key,
  }) : assert(
         icon == null || graphic == null,
         'Fournir une icône, un pictogramme dessiné ou des marchandises.',
       );

  /// Icône à afficher.
  final IconData? icon;

  /// Pictogramme dessiné à la place de [icon] (ex. [PackageIcon]).
  final Widget? graphic;

  /// Marchandises dessinées à la place de [icon], une touche chacune.
  final List<Goods> goods;

  /// Texte du titre.
  final String title;

  /// Texte du message descriptif.
  final String message;

  /// Libellé du bouton d'action optionnel.
  final String? actionLabel;

  /// Callback au tap sur le bouton d'action.
  final VoidCallback? onAction;

  /// Icône du bouton d'action.
  final IconData? actionIcon;

  /// Autres boutons, sous l'action principale ou seuls.
  final List<Widget> moreActions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (goods.isEmpty)
                    RestingKey(
                      child:
                          graphic ??
                          Icon(icon, size: 35, color: colors.selectedBorder),
                    ),
                  for (final item in goods)
                    RestingKey(child: GoodsPictogram(item)),
                ],
              ),
              const SizedBox(height: 22),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.stepTitle.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                style: AppTypography.body.copyWith(
                  fontSize: 17,
                  color: colors.textSecondary,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.s20),
                PrimaryButton(
                  label: actionLabel!,
                  icon: actionIcon,
                  height: 60,
                  isProminent: true,
                  onPressed: onAction,
                ),
              ],
              for (final (index, action) in moreActions.indexed) ...[
                SizedBox(
                  height: index == 0 && actionLabel == null
                      ? AppSpacing.s20
                      : AppSpacing.sm,
                ),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Touche au repos de 84 × 88 qui porte un dessin : purement décorative.
class RestingKey extends StatelessWidget {
  /// Pose [child] sur une touche.
  const RestingKey({required this.child, super.key});

  /// Icône ou dessin.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 84,
        height: 88,
        padding: const EdgeInsets.only(bottom: 4),
        alignment: Alignment.center,
        decoration: KeyDecoration(
          face: colors.surfaceSunken,
          edgeColor: colors.keyEdge,
          borderColor: colors.keyBorder,
        ),
        child: child,
      ),
    );
  }
}
