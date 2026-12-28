import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/widgets/account_email_sheet.dart';
import '../../../auth/providers/account_email_provider.dart';

/// Rappel bien visible sur l'accueil : sans email confirmé, le mot de passe
/// oublié ne peut pas être réinitialisé. « Plus tard » le masque 7 jours.
/// Rien n'est affiché hors ligne ni une fois l'email confirmé.
class AccountEmailBanner extends ConsumerStatefulWidget {
  /// Crée le rappel.
  const AccountEmailBanner({super.key});

  @override
  ConsumerState<AccountEmailBanner> createState() => _AccountEmailBannerState();
}

class _AccountEmailBannerState extends ConsumerState<AccountEmailBanner> {
  late final AppLifecycleListener _lifecycle;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    // Retour depuis l'app mail après avoir ouvert le lien : relire l'état
    // pour retirer le rappel sans attendre le prochain lancement.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (ref.read(emailReminderProvider).value != null) {
          ref.invalidate(accountEmailStatusProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(emailReminderProvider).value;
    if (account == null) return const SizedBox.shrink();

    final colors = AppColors.of(context);
    final email = account.email;
    final style = AppTypography.weight(
      AppTypography.body,
      600,
    ).copyWith(color: colors.textPrimary);

    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceSunken,
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      AppIcons.envelope,
                      size: 24,
                      color: colors.selectedBorder,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      email == null
                          ? 'Ajoutez un e-mail pour récupérer votre compte en '
                                'cas d’oubli du mot de passe.'
                          : 'Confirmez votre e-mail : ouvrez le lien envoyé à '
                                '$email.',
                      style: style,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: email == null ? 'Ajouter' : 'Renvoyer',
                      isLoading: _sending,
                      onPressed: email == null
                          ? () => showAccountEmailSheet(context)
                          : () => _resend(email),
                    ),
                  ),
                  Expanded(
                    child: SecondaryButton(
                      label: 'Plus tard',
                      onPressed: () =>
                          ref.read(emailReminderProvider.notifier).snooze(),
                    ),
                  ),
                ],
              ),
              if (email != null)
                TextButton(
                  onPressed: () =>
                      showAccountEmailSheet(context, currentEmail: email),
                  child: const Text('Corriger l’adresse'),
                )
              else
                const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resend(String email) async {
    setState(() => _sending = true);
    await resendEmailVerification(context, ref, email);
    if (mounted) setState(() => _sending = false);
  }
}
