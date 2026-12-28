import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/utils/email_validator.dart';
import '../../../../core/widgets/index.dart';
import '../../providers/auth_di_providers.dart';
import '../providers/support_contact_provider.dart';
import 'support_contact_buttons.dart';

/// Ouvre la demande de lien de réinitialisation du mot de passe.
Future<void> showForgotPasswordSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => const ForgotPasswordSheet(),
  );
}

/// Saisie de l'email de récupération puis envoi du lien de réinitialisation.
///
/// Reste ouverte pendant l'envoi (le serveur peut mettre près d'une minute à
/// sortir de veille) et affiche les erreurs sur place, pour corriger l'adresse
/// sans tout ressaisir. Une fois la demande acceptée, affiche « Vérifiez vos
/// e-mails » (réponse neutre) avec le recours au support.
class ForgotPasswordSheet extends ConsumerStatefulWidget {
  /// Crée la feuille.
  const ForgotPasswordSheet({super.key});

  @override
  ConsumerState<ForgotPasswordSheet> createState() =>
      _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends ConsumerState<ForgotPasswordSheet> {
  final _emailController = TextEditingController();
  bool _submitted = false;
  bool _sending = false;
  bool _sent = false;

  /// Coordonnées du support dépliées sous « Contacter le support ».
  bool _showSupport = false;

  /// Refus du serveur portant sur l'adresse (affiché sous le champ).
  String? _serverEmailError;

  /// Autre échec (réseau, serveur), affiché sous le champ.
  String? _error;

  String get _email => _emailController.text.trim();

  String? get _emailError {
    if (_serverEmailError != null) return _serverEmailError;
    if (!_submitted || isValidEmail(_email)) return null;
    return _email.isEmpty
        ? 'Saisissez votre adresse email.'
        : 'Adresse email invalide.';
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _onEdited() => setState(() {
    _serverEmailError = null;
    _error = null;
  });

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _submitted = true);
    if (_emailError != null) return;
    if (!await ensureOnline(
          context,
          ref,
          action: 'L’envoi du lien de réinitialisation',
        ) ||
        !mounted) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sent = true;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        if (e is ApiException && e.field == 'email') {
          _serverEmailError = errorToFrench(e);
        } else {
          _error = errorToFrench(e);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final error = _error;
    final support = ref.watch(supportContactProvider).value;
    final hasSupport = support?.contact != null || support?.whatsApp != null;
    final contactButtons = SupportContactButtons(
      contact: support?.contact,
      whatsApp: support?.whatsApp,
    );
    final explanation = AppTypography.body.copyWith(
      color: colors.textSecondary,
    );

    return PopScope(
      // Pas de fermeture pendant l'envoi : le résultat serait perdu.
      canPop: !_sending,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHeader(
                title: _sent ? 'Vérifiez vos e-mails' : 'Mot de passe oublié',
                onClose: _sending ? null : () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_sent) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Si cette adresse est confirmée, un e-mail vous a été '
                    'envoyé. Le lien est valable 1 heure.',
                    style: explanation,
                  ),
                ),
                if (hasSupport) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Pas d’e-mail confirmé sur votre compte ?',
                    style: AppTypography.body.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  contactButtons,
                ],
              ] else ...[
                Text(
                  'Saisissez l’e-mail de votre compte. Vous recevrez un lien '
                  'pour choisir un nouveau mot de passe, valable 1 heure.',
                  style: explanation,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Adresse e-mail',
                  hint: 'votre@email.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  errorText: _emailError,
                  textInputAction: TextInputAction.send,
                  autofillHints: const [AutofillHints.email],
                  autofocus: true,
                  onChanged: (_) => _onEdited(),
                  onSubmitted: (_) => _send(),
                ),
                if (error != null) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: NoticeBanner(message: error, tone: StatusTone.error),
                  ),
                ],
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Envoyer le lien',
                  loadingLabel: 'Envoi…',
                  isLoading: _sending,
                  onPressed: _send,
                ),
                // Sans e-mail, l'envoi est impossible : le support reste
                // joignable dès cette étape.
                if (hasSupport) ...[
                  const SizedBox(height: AppSpacing.sm),
                  if (_showSupport)
                    contactButtons
                  else
                    TextButton(
                      onPressed: () => setState(() => _showSupport = true),
                      child: const Text('Pas d’e-mail ? Contacter le support'),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
