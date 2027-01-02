import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../domain/entities/store_member.dart';

/// Montre **une seule fois** le code d'activation de [name] : il n'est ni
/// gardé ni journalisé ; perdu, le propriétaire en demande un nouveau.
Future<void> showActivationCode(
  BuildContext context, {
  required String name,
  required ActivationCode code,
}) {
  return showAppSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => _ActivationCodeSheet(name: name, code: code),
  );
}

class _ActivationCodeSheet extends StatefulWidget {
  const _ActivationCodeSheet({required this.name, required this.code});

  final String name;
  final ActivationCode code;

  @override
  State<_ActivationCodeSheet> createState() => _ActivationCodeSheetState();
}

class _ActivationCodeSheetState extends State<_ActivationCodeSheet> {
  bool _isCopied = false;

  void _copy() {
    unawaited(Clipboard.setData(ClipboardData(text: widget.code.code)));
    setState(() => _isCopied = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final value = widget.code.code;
    final grouped = value.length == 8
        ? '${value.substring(0, 4)} ${value.substring(4)}'
        : value;
    final expires = DateFormat(
      "d MMM 'à' HH:mm",
      'fr_FR',
    ).format(widget.code.expiresAt.toLocal());
    void close() => popOnce<void>(context);
    // Le bouton est à la place de « Ajouter » : sans la garde, un double appui
    // fermerait le code avant qu'on l'ait lu. Pour la même raison, le retour
    // du téléphone ne ferme pas la feuille.
    return PopScope(
      canPop: false,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LateTapGuard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                AppSheetHeader(
                  title: 'Code d’activation de ${widget.name}',
                  onClose: close,
                ),
                Semantics(
                  label: 'Code ${value.split('').join(' ')}',
                  excludeSemantics: true,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.s20),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.actionSubtle,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        grouped,
                        style: AppTypography.figureHero.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  'Sur la caisse, ${widget.name} choisit son profil puis '
                  'saisit ce code. Il ne sera plus affiché : notez-le ou '
                  'donnez-le maintenant.',
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  'Valable jusqu’au $expires, une seule fois.',
                  style: AppTypography.weight(
                    AppTypography.meta,
                    700,
                  ).copyWith(color: colors.textPrimary),
                ),
                SecondaryButton(
                  label: _isCopied ? 'Code copié' : 'Copier le code',
                  icon: _isCopied ? AppIcons.check : AppIcons.copy,
                  height: 54,
                  onPressed: _copy,
                ),
                PrimaryButton(
                  label: 'C’est noté',
                  height: 58,
                  onPressed: close,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
