import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';

/// Demande confirmation avant de désactiver [name], en disant ce que la
/// désactivation fait vraiment, hors ligne compris. True si confirmé.
Future<bool> showDeactivateMemberDialog(
  BuildContext context,
  String name,
) async {
  final result = await showDialog<bool>(
    context: context,
    // Comme les autres confirmations : le second appui d'un double appui
    // refermerait le dialogue.
    barrierDismissible: false,
    builder: (_) => DeactivateMemberDialog(name: name),
  );
  return result ?? false;
}

/// Contenu du dialogue de désactivation de [name].
class DeactivateMemberDialog extends StatelessWidget {
  /// Crée le dialogue.
  const DeactivateMemberDialog({required this.name, super.key});

  /// Nom de l'employé.
  final String name;

  static const _points = [
    (
      icon: AppIcons.lockSimple,
      text: 'Son code PIN est refusé sur les téléphones connectés à internet.',
    ),
    (
      icon: AppIcons.cloudSlash,
      text:
          'Un téléphone resté hors ligne peut encore l’accepter jusqu’à sa '
          'prochaine connexion.',
    ),
    (
      icon: AppIcons.receipt,
      text: 'Ses ventes et opérations passées restent dans l’historique.',
    ),
    (icon: AppIcons.users, text: 'Vous pourrez le réactiver depuis sa fiche.'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppDialog(
      title: 'Désactiver $name ?',
      body: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            for (final point in _points)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      point.icon,
                      size: 20,
                      color: colors.selectedBorder,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      point.text,
                      style: AppTypography.body.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            Text(
              'Votre mot de passe sera demandé pour confirmer.',
              style: AppTypography.metaRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ],
      actions: [
        PrimaryButton(
          label: 'Désactiver',
          isDangerous: true,
          height: 54,
          onPressed: () => popOnce(context, true),
        ),
        AppDialogTextAction(
          label: 'Annuler',
          onPressed: () => popOnce(context, false),
        ),
      ],
    );
  }
}
