import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/account_email.dart';
import '../../../auth/presentation/widgets/account_email_sheet.dart';
import '../../../auth/providers/account_email_provider.dart';

/// E-mail du compte et son état de vérification (sans adresse confirmée, le
/// mot de passe oublié ne peut pas être réinitialisé).
///
/// - Aucun e-mail : « Ajouter ».
/// - Non confirmé : « Renvoyer » le lien ; un appui sur la ligne corrige
///   l'adresse.
/// - Confirmé : affichage seul.
class AccountEmailRow extends ConsumerStatefulWidget {
  /// Crée la ligne « Adresse e-mail ».
  const AccountEmailRow({super.key});

  @override
  ConsumerState<AccountEmailRow> createState() => _AccountEmailRowState();
}

class _AccountEmailRowState extends ConsumerState<AccountEmailRow> {
  bool _isSending = false;

  Future<void> _resend(String email) async {
    if (_isSending) return;
    setState(() => _isSending = true);
    await resendEmailVerification(context, ref, email);
    if (mounted) setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) =>
      switch (ref.watch(accountEmailStatusProvider)) {
        AsyncData(value: AccountEmail(email: null)) => _row(
          status: 'Aucune adresse',
          tone: StatusTone.warning,
          action: 'Ajouter',
          onAction: () => showAccountEmailSheet(context),
        ),
        AsyncData(value: AccountEmail(:final email?, isVerified: true)) => _row(
          email: email,
          status: 'Confirmée',
          tone: StatusTone.success,
        ),
        AsyncData(value: AccountEmail(:final email?)) => _row(
          email: email,
          status: 'Non confirmée',
          tone: StatusTone.warning,
          action: 'Renvoyer',
          onAction: () => unawaited(_resend(email)),
          onTap: () => showAccountEmailSheet(context, currentEmail: email),
        ),
        AsyncError() => _row(
          status: 'Indisponible',
          tone: StatusTone.neutral,
          action: 'Réessayer',
          onAction: () => ref.invalidate(accountEmailStatusProvider),
        ),
        _ => _row(status: 'Chargement…', tone: StatusTone.neutral),
      };

  Widget _row({
    required String status,
    required StatusTone tone,
    String? email,
    String? action,
    VoidCallback? onAction,
    VoidCallback? onTap,
  }) => Semantics(
    // La ligne entière corrige l'adresse : le dire à qui ne la voit pas.
    onTapHint: onTap == null ? null : 'corriger l’adresse',
    child: IconRow(
      leading: const IconTile(AppIcons.envelope, size: 44),
      title: 'Adresse e-mail',
      subtitleSpan: TextSpan(
        children: [
          if (email != null) TextSpan(text: '$email\n'),
          TextSpan(
            text: status,
            style: tone == StatusTone.neutral
                ? null
                : AppTypography.strong.copyWith(
                    color: tone == StatusTone.warning
                        ? AppColors.of(context).warning
                        : AppColors.of(context).success,
                  ),
          ),
        ],
      ),
      isStacked: context.hasLargeText,
      minHeight: 84,
      trailing: _isSending
          ? const AppLoadingIndicator.small()
          : action == null
          ? null
          : TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: onAction,
              child: Text(action),
            ),
      onTap: onTap,
    ),
  );
}
