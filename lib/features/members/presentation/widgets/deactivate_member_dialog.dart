import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';

/// Durée d'apparition du dialogue (fondu et échelle 0.96 → 1).
const _enterDuration = Duration(milliseconds: 180);

/// Demande confirmation avant de désactiver [name], en disant ce que la
/// désactivation fait vraiment, hors ligne compris. True si confirmé.
///
/// Aucun bouton n'a le focus à l'ouverture : la touche Entrée d'un clavier
/// ne désactive pas par mégarde.
Future<bool> showDeactivateMemberDialog(
  BuildContext context,
  String name,
) async {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Fermer',
    barrierColor: Colors.black54,
    transitionDuration: reduceMotion ? Duration.zero : _enterDuration,
    pageBuilder: (context, _, _) => DeactivateMemberDialog(name: name),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}

/// Contenu du dialogue de désactivation de [name].
class DeactivateMemberDialog extends StatelessWidget {
  /// Crée le dialogue.
  const DeactivateMemberDialog({required this.name, super.key});

  /// Nom de l'employé.
  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppDialog(
      title: 'Désactiver $name ?',
      body: [
        _Point(
          icon: Icons.close,
          color: colors.error,
          text:
              'Son code PIN est refusé sur les téléphones connectés à '
              'internet.',
        ),
        _Point(
          icon: Icons.warning_amber_rounded,
          color: colors.warning,
          text:
              'Un téléphone resté hors ligne peut encore l’accepter '
              'jusqu’à sa prochaine connexion.',
        ),
        _Point(
          icon: Icons.check,
          color: colors.success,
          text:
              'Ses ventes et opérations passées restent dans '
              'l’historique.',
        ),
        _Point(
          icon: Icons.check,
          color: colors.success,
          text: 'Vous pourrez le réactiver depuis sa fiche.',
        ),
        Text(
          'Votre mot de passe sera demandé pour confirmer.',
          style: AppTypography.metaRegular.copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
      actions: [
        PrimaryButton(
          label: 'Désactiver',
          isDangerous: true,
          onPressed: () => Navigator.pop(context, true),
        ),
        AppDialogTextAction(
          label: 'Annuler',
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ExcludeSemantics(child: Icon(icon, size: 20, color: color)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
