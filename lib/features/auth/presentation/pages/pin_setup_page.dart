import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/index.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../devices/presentation/widgets/step_up_sheet.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/usecases/pin_policy.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';
import '../widgets/pin_numpad.dart';
import '../widgets/registration_exit.dart';
import '../widgets/registration_stepper.dart';

/// Écran de choix du code PIN à 6 chiffres — saisie puis confirmation, pavé
/// numérique personnalisé.
///
/// Étape 0 : l'utilisateur saisit un nouveau PIN (les PIN prévisibles sont
/// refusés avant l'envoi, mêmes règles que le serveur). Étape 1 : il le
/// confirme ; s'ils correspondent, [Auth.setupPin] l'enregistre sur le
/// serveur (mot de passe redemandé si le step-up a expiré) et le routeur
/// ouvre l'accueil.
///
/// Trois cas : inscription (indicateur d'étapes, retour vers la boutique),
/// connexion ou « Code PIN oublié », et migration de l'ancien PIN à 4
/// chiffres (`AuthAuthenticated.pinMigrationDue`, « Plus tard » possible).
class PinSetupPage extends ConsumerStatefulWidget {
  /// Crée une page de création du PIN.
  const PinSetupPage({super.key});

  @override
  ConsumerState<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends ConsumerState<PinSetupPage> {
  String _pin = '';
  String _firstPin = '';

  /// 0 = création, 1 = confirmation.
  int _step = 0;
  String? _errorTitle;
  String? _errorDetail;

  /// Enregistrement en cours sur le serveur.
  bool _saving = false;

  /// Parcours d'inscription. Mémorisé : l'indicateur d'étapes et le retour
  /// ne doivent pas disparaître pendant l'enregistrement.
  bool _inRegistration = false;

  static final _logger = Logger();

  void _setError(String? title, [String? detail]) {
    _errorTitle = title;
    _errorDetail = detail;
  }

  void _onDigit(String digit) {
    if (_pin.length >= memberPinLength) return;
    setState(() {
      _pin += digit;
      _setError(null);
    });
    if (_pin.length == memberPinLength) unawaited(_onPinComplete());
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  /// Recommence depuis la saisie (l'erreur peut venir du premier PIN).
  void _restart(String title, [String? detail]) {
    setState(() {
      _setError(title, detail);
      _pin = '';
      _firstPin = '';
      _step = 0;
    });
  }

  Future<void> _onPinComplete() async {
    if (_step == 0) {
      final weakness = pinWeakness(_pin, DateTime.now());
      if (weakness != null) {
        _restart(PinTooWeak(weakness).toString());
        return;
      }
      setState(() {
        _firstPin = _pin;
        _step = 1;
        _pin = '';
      });
      return;
    }

    if (_pin != _firstPin) {
      _restart('Les deux codes sont différents.', 'Recommencez.');
      return;
    }

    _logger.i('PIN confirmed, saving');
    setState(() => _saving = true);
    try {
      await _save(_firstPin);
      // Succès : le routeur ouvre l'accueil (ou la saisie du PIN déjà choisi
      // sur un autre appareil).
    } on PinTooWeak catch (e) {
      if (mounted) _restart(e.toString());
    } on Object catch (e) {
      if (mounted) {
        _restart('Le code n’a pas pu être enregistré.', e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// [Auth.setupPin] avec le step-up en mémoire ; s'il manque ou a expiré,
  /// le mot de passe est demandé, puis l'enregistrement repris une fois.
  Future<void> _save(String pin) async {
    final auth = ref.read(authProvider.notifier);
    if (ref.read(stepUpSessionProvider.notifier).validToken == null) {
      await _askPassword();
    }
    try {
      await auth.setupPin(pin);
    } on StepUpRequiredException {
      await _askPassword();
      await auth.setupPin(pin);
    }
  }

  Future<void> _askPassword() async {
    if (!mounted || !await showStepUpSheet(context)) {
      throw 'Votre mot de passe est nécessaire pour enregistrer le code.';
    }
  }

  /// Retour : de la confirmation à la saisie, puis de la saisie à l'étape
  /// boutique (inscription uniquement). Sans étape précédente (inscription
  /// reprise après une fermeture de l'app), demande avant de quitter.
  void _goBack() {
    if (_step == 1) {
      setState(() {
        _step = 0;
        _pin = '';
        _firstPin = '';
        _setError(null);
      });
    } else if (_inRegistration) {
      ref.read(authProvider.notifier).returnToStoreSetup();
    } else {
      unawaited(confirmRegistrationExit(context));
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(authProvider).value;
    if (status case AuthPinSetupRequired(canReturnToStoreSetup: true)) {
      _inRegistration = true;
    }
    final isMigration = status is AuthAuthenticated && status.pinMigrationDue;
    final cs = Theme.of(context).colorScheme;
    final canGoBack = _step == 1 || _inRegistration;
    final isFirstPin = status is AuthPinSetupRequired && status.isFirstPin;

    final (title, detail) = _saving
        ? ('Enregistrement du code…', null)
        : (_errorTitle, _errorDetail);

    return PopScope(
      canPop: !canGoBack && !isFirstPin,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _goBack();
      },
      child: AuthScaffold(
        scrollable: false,
        resizeToAvoidBottomInset: false,
        child: FillOrScroll(
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                height: AppSpacing.iconButtonSize,
                child: Row(
                  children: [
                    if (canGoBack)
                      IconButton(
                        onPressed: _saving ? null : _goBack,
                        tooltip: _step == 1
                            ? 'Modifier le PIN'
                            : 'Retour à la boutique',
                        icon: const Icon(Icons.arrow_back),
                      ),
                  ],
                ),
              ),
              if (_inRegistration) ...[
                const RegistrationStepper(currentStep: 3),
                const SizedBox(height: AppSpacing.md),
              ],
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: AuthHeader(
                  key: ValueKey(_step),
                  title: _step == 1
                      ? 'Confirmez votre code PIN'
                      : isMigration
                      ? 'Nouveau code à 6 chiffres'
                      : 'Créez un code PIN',
                  subtitle: _step == 1
                      ? 'Saisissez le même code une seconde fois.'
                      : isMigration
                      ? 'Votre code passe à 6 chiffres pour mieux protéger '
                            'la caisse. L’ancien reste valable en attendant.'
                      : '6 chiffres pour déverrouiller la caisse. Évitez '
                            'votre date de naissance.',
                  centered: true,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _step == 0 ? 'Choisissez 6 chiffres' : 'Confirmez le code',
                style: AppTypography.meta.copyWith(color: cs.onSurface),
              ),
              const SizedBox(height: AppSpacing.md),
              PinDots(
                filledCount: _pin.length,
                length: memberPinLength,
                tone: !_saving && title != null
                    ? PinTone.error
                    : PinTone.normal,
              ),
              const SizedBox(height: AppSpacing.sm),
              PinMessage(
                title: title,
                detail: detail,
                tone: _saving ? PinTone.normal : PinTone.error,
              ),
              const Spacer(),
              PinNumpad(
                onDigit: _onDigit,
                onBackspace: _onBackspace,
                enabled: !_saving,
              ),
              const SizedBox(height: AppSpacing.sm),
              if (isMigration)
                TextButton(
                  onPressed: _saving
                      ? null
                      : ref.read(authProvider.notifier).postponePinMigration,
                  child: const Text('Plus tard'),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.lock_outline,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'Le même code ouvre la caisse sur tous vos '
                        'appareils.',
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
