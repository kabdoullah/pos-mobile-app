import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/utils/email_validator.dart';
import '../../../../core/widgets/index.dart';
import '../../providers/account_email_provider.dart';

/// Ouvre la feuille d'ajout (compte sans email) ou de correction (email pas
/// encore confirmé) de l'adresse e-mail du compte.
Future<void> showAccountEmailSheet(
  BuildContext context, {
  String? currentEmail,
}) {
  return showAppSheet<void>(
    context: context,
    // Le second appui d'un double appui refermerait la feuille.
    isDismissible: false,
    builder: (_) => AccountEmailSheet(currentEmail: currentEmail),
  );
}

/// Renvoie le lien de vérification à [email] et affiche le résultat en
/// snackbar (envoyé, trop de demandes, hors ligne…).
Future<void> resendEmailVerification(
  BuildContext context,
  WidgetRef ref,
  String email,
) async {
  if (!await ensureOnline(
    context,
    ref,
    action: 'L’envoi du lien de confirmation',
  )) {
    return;
  }
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    await ref.read(accountEmailStatusProvider.notifier).resendVerification();
    message = 'Lien envoyé à $email. Ouvrez-le pour confirmer votre adresse.';
  } catch (e) {
    message = errorToFrench(e);
  }
  _showResult(messenger, message);
}

/// Toast neutre (thème), succès comme erreur : l'aplat de couleur est
/// réservé au message bloquant.
void _showResult(ScaffoldMessengerState messenger, String message) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
      ),
    );
}

/// Saisie de l'email du compte, confirmée par le mot de passe. Envoie ensuite
/// le lien de vérification à la nouvelle adresse.
class AccountEmailSheet extends ConsumerStatefulWidget {
  /// Crée la feuille ; [currentEmail] pré-remplit la correction.
  const AccountEmailSheet({this.currentEmail, super.key});

  /// Email actuel non confirmé, ou null pour un ajout.
  final String? currentEmail;

  @override
  ConsumerState<AccountEmailSheet> createState() => _AccountEmailSheetState();
}

class _AccountEmailSheetState extends ConsumerState<AccountEmailSheet> {
  late final _emailController = TextEditingController(
    text: widget.currentEmail ?? '',
  );
  final _passwordController = TextEditingController();
  bool _saving = false;
  bool _submitted = false;
  String? _error;

  String get _email => _emailController.text.trim();

  String? get _emailError {
    if (!_submitted || isValidEmail(_email)) return null;
    return _email.isEmpty
        ? 'Saisissez votre adresse e-mail.'
        : 'Adresse e-mail invalide.';
  }

  String? get _passwordError => _submitted && _passwordController.text.isEmpty
      ? 'Saisissez votre mot de passe.'
      : null;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (_emailError != null || _passwordError != null) return;
    if (!await ensureOnline(
          context,
          ref,
          action: 'Le changement d’adresse e-mail',
        ) ||
        !mounted) {
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final email = _email;
    try {
      await ref
          .read(accountEmailStatusProvider.notifier)
          .updateEmail(email: email, password: _passwordController.text);
      if (!mounted) return;
      popOnce<void>(context);
      _showResult(
        messenger,
        'Lien envoyé à ${email.toLowerCase()}. Ouvrez-le pour confirmer '
        'votre adresse.',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorToFrench(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final isCorrection = widget.currentEmail != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              AppSheetHeader(
                title: isCorrection
                    ? 'Corriger mon e-mail'
                    : 'Ajouter un e-mail',
                onClose: _saving ? null : () => popOnce<void>(context),
              ),
              Text(
                'En cas d’oubli, le lien pour choisir un nouveau mot de '
                'passe est envoyé à cette adresse, une fois confirmée.',
                style: AppTypography.body.copyWith(
                  color: AppColors.of(context).textSecondary,
                ),
              ),
              if (error != null)
                NoticeBanner(tone: StatusTone.error, message: error),
              AppTextField(
                label: 'E-mail',
                hint: 'votre@email.com',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
              AppTextField(
                label: 'Mot de passe actuel',
                controller: _passwordController,
                obscureText: true,
                errorText: _passwordError,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _save(),
              ),
              PrimaryButton(
                label: 'Enregistrer et envoyer le lien',
                loadingLabel: 'Envoi…',
                height: 58,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
