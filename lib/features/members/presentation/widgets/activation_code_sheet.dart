import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/store_member.dart';

/// Montre **une seule fois** le code d'activation de [name] : il n'est ni
/// gardé ni journalisé ; perdu, le propriétaire en demande un nouveau.
Future<void> showActivationCode(
  BuildContext context, {
  required String name,
  required ActivationCode code,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    // Petit écran : le bouton « C’est noté » reste atteignable.
    isScrollControlled: true,
    builder: (context) => _ActivationCodeSheet(name: name, code: code),
  );
}

class _ActivationCodeSheet extends StatelessWidget {
  const _ActivationCodeSheet({required this.name, required this.code});

  final String name;
  final ActivationCode code;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final value = code.code;
    final grouped = value.length == 8
        ? '${value.substring(0, 4)} ${value.substring(4)}'
        : value;
    final expires = DateFormat(
      "d MMM 'à' HH:mm",
      'fr_FR',
    ).format(code.expiresAt.toLocal());
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Code d’activation de $name',
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sur la caisse, $name choisit son profil puis saisit ce code. '
              'Il ne sera plus affiché : notez-le ou donnez-le maintenant.',
              style: AppTypography.body.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              label: 'Code ${value.split('').join(' ')}',
              child: ExcludeSemantics(
                child: Text(
                  grouped,
                  textAlign: TextAlign.center,
                  style: AppTypography.figureHero.copyWith(
                    color: cs.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Valable jusqu’au $expires, une seule fois.',
              textAlign: TextAlign.center,
              style: AppTypography.metaRegular.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Code copié'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copier le code'),
            ),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: 'C’est noté',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
