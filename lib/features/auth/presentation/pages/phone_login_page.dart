import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';

import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';
import '../widgets/forgot_password_sheet.dart';

/// Écran de connexion par numéro de téléphone (authentification principale).
///
/// Sert aussi de point d'entrée pour la connexion sur un nouvel appareil et la
/// récupération de compte via la feuille « Mot de passe oublié ». La suite du
/// parcours (boutique, PIN) est décidée par [Auth] et le routeur.
class PhoneLoginPage extends ConsumerStatefulWidget {
  /// Crée une page de connexion par téléphone.
  const PhoneLoginPage({super.key});

  @override
  ConsumerState<PhoneLoginPage> createState() => _PhoneLoginPageState();
}

class _PhoneLoginPageState extends ConsumerState<PhoneLoginPage> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _phoneError;
  String? _passwordError;

  static final _logger = Logger();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(authProvider.notifier).clearError();
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    final phone = _phoneController.text.trim();
    setState(() {
      _phoneError = phone.isEmpty
          ? 'Saisissez votre numéro de téléphone.'
          : !isValidLocalPhoneCi(phone)
          ? '10 chiffres, commençant par 01, 05 ou 07.'
          : null;
      _passwordError = _passwordController.text.isEmpty
          ? 'Saisissez votre mot de passe.'
          : null;
    });
    return _phoneError == null && _passwordError == null;
  }

  /// Une erreur de connexion n'a plus lieu d'être dès que l'utilisateur
  /// corrige sa saisie.
  void _onEdited() {
    if (_phoneError != null || _passwordError != null) {
      setState(() {
        _phoneError = null;
        _passwordError = null;
      });
    }
    ref.read(authProvider.notifier).clearError();
  }

  Future<void> _login() async {
    if (ref.read(authProvider).isLoading || !_validateForm()) return;
    if (!await ensureOnline(context, ref, action: 'La connexion') || !mounted) {
      return;
    }
    FocusScope.of(context).unfocus();

    final e164 = toE164Ci(_phoneController.text.trim())!;
    _logger.i('[PhoneLogin] Login clicked: $e164');
    await ref.read(authProvider.notifier).login(e164, _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final authValue = ref.watch(authProvider);
    final isLoading = authValue.isLoading;
    final error = authValue.error;
    final status = authValue.value;
    final signedOut = !authValue.hasError && status is AuthUnauthenticated
        ? status
        : null;

    final online = ref.watch(isOnlineProvider).value ?? true;
    final banner = _banner(signedOut, error, online: online);

    return AutofillGroup(
      child: AuthScaffold(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Un message prend la place de l'icône : le formulaire reste à
            // l'écran.
            if (banner == null) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: AppLogo(size: 72, semanticLabel: 'Ma Caisse'),
              ),
              const SizedBox(height: 18),
            ],
            const AuthHeader(
              title: 'Connexion',
              subtitle: 'Avec le numéro de votre compte.',
            ),
            const SizedBox(height: 18),
            if (banner != null) ...[banner, const SizedBox(height: 18)],
            AppTextField(
              label: 'Téléphone',
              hint: '07 00 00 00 00',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              inputFormatters: const [SpacedPhoneFormatter()],
              errorText: _phoneError,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.telephoneNumber],
              onChanged: (_) => _onEdited(),
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Mot de passe',
              controller: _passwordController,
              obscureText: true,
              errorText: _passwordError,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onChanged: (_) => _onEdited(),
              onSubmitted: (_) => _login(),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: isLoading
                    ? null
                    : () => showForgotPasswordSheet(context),
                child: const Text('Mot de passe oublié ?'),
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Se connecter',
              loadingLabel: 'Connexion…',
              height: AppSpacing.buttonHeight,
              onPressed: _login,
              isLoading: isLoading,
            ),
            const SizedBox(height: 18),
            // Grande police : le lien passe à la ligne.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Pas encore de compte ?',
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => context.go(Routes.register),
                  child: const Text('Créer un compte'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Message en tête : fin de session, refus, puis absence de réseau.
  Widget? _banner(
    AuthUnauthenticated? signedOut,
    Object? error, {
    required bool online,
  }) {
    if (signedOut != null && signedOut.deviceRevoked) {
      return const AuthBanner(
        title: 'Appareil retiré de la boutique',
        message:
            'Le propriétaire doit se reconnecter pour l’utiliser à nouveau. '
            'Les ventes en attente partiront après la connexion.',
        tone: StatusTone.neutral,
      );
    }
    if (signedOut != null && signedOut.sessionExpired) {
      return const AuthBanner(
        title: 'Votre session a expiré',
        message: 'Reconnectez-vous ; votre code PIN est conservé.',
        tone: StatusTone.neutral,
      );
    }
    if (error != null) {
      return AuthBanner(
        title: 'Connexion impossible',
        message: error is InvalidCredentials
            ? 'Numéro ou mot de passe incorrect. Vérifiez-les, puis réessayez.'
            : error.toString(),
      );
    }
    if (!online) {
      return const AuthBanner(
        title: 'Pas de connexion internet',
        message:
            'Activez le Wi-Fi ou les données mobiles. La première connexion '
            'en a besoin ; ensuite vous vendrez sans réseau.',
        tone: StatusTone.neutral,
        icon: AppIcons.cloudSlash,
      );
    }
    return null;
  }
}
