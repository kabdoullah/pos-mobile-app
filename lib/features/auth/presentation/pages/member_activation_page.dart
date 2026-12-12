import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/usecases/pin_policy.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';
import '../widgets/pin_numpad.dart';

/// Longueur du code d'activation donné par le propriétaire.
const activationCodeLength = 8;

/// Activation d'un employé (en ligne) : le code à 8 chiffres donné par le
/// propriétaire, puis son PIN choisi deux fois. Le code et le PIN ne sont
/// gardés que le temps de la saisie, jamais journalisés.
class MemberActivationPage extends ConsumerStatefulWidget {
  /// Crée l'écran.
  const MemberActivationPage({super.key});

  @override
  ConsumerState<MemberActivationPage> createState() =>
      _MemberActivationPageState();
}

/// Étapes : code, PIN, confirmation.
enum _Step { code, pin, confirm }

class _MemberActivationPageState extends ConsumerState<MemberActivationPage> {
  _Step _step = _Step.code;
  String _input = '';
  String _code = '';
  String _firstPin = '';
  bool _saving = false;
  String? _errorTitle;
  String? _errorDetail;

  int get _length =>
      _step == _Step.code ? activationCodeLength : memberPinLength;

  void _onDigit(String digit) {
    if (_input.length >= _length) return;
    setState(() {
      _input += digit;
      _errorTitle = null;
      _errorDetail = null;
    });
    if (_input.length == _length) unawaited(_onComplete());
  }

  void _onBackspace() {
    if (_input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  /// Retour à [step] avec un message d'erreur.
  void _restart(_Step step, String title, [String? detail]) {
    setState(() {
      _step = step;
      _input = '';
      _firstPin = '';
      if (step == _Step.code) _code = '';
      _errorTitle = title;
      _errorDetail = detail;
    });
  }

  Future<void> _onComplete() async {
    switch (_step) {
      case _Step.code:
        setState(() {
          _code = _input;
          _input = '';
          _step = _Step.pin;
        });
      case _Step.pin:
        final weakness = pinWeakness(_input, DateTime.now());
        if (weakness != null) {
          _restart(_Step.pin, PinTooWeak(weakness).toString());
          return;
        }
        setState(() {
          _firstPin = _input;
          _input = '';
          _step = _Step.confirm;
        });
      case _Step.confirm:
        if (_input != _firstPin) {
          _restart(
            _Step.pin,
            'Les deux codes sont différents.',
            'Recommencez.',
          );
          return;
        }
        await _activate();
    }
  }

  Future<void> _activate() async {
    setState(() => _saving = true);
    try {
      await ref.read(authProvider.notifier).activate(_code, _firstPin);
    } on ActivationInvalid catch (e) {
      if (mounted) _restart(_Step.code, 'Code refusé', e.toString());
    } on PinTooWeak catch (e) {
      if (mounted) _restart(_Step.pin, e.toString());
    } on Object catch (e) {
      if (mounted) {
        _restart(_Step.pin, 'Activation impossible', e.toString());
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _goBack() {
    if (_saving) return;
    switch (_step) {
      case _Step.code:
        ref.read(authProvider.notifier).chooseProfile();
      case _Step.pin:
        setState(() {
          _step = _Step.code;
          _input = '';
          _code = '';
          _errorTitle = null;
        });
      case _Step.confirm:
        setState(() {
          _step = _Step.pin;
          _input = '';
          _firstPin = '';
          _errorTitle = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = ref.watch(authProvider).value;
    final name = status is AuthActivationRequired
        ? status.member.displayName
        : '';
    final (title, subtitle, prompt) = switch (_step) {
      _Step.code => (
        'Bienvenue $name',
        'Saisissez le code à 8 chiffres donné par le propriétaire.',
        'Code d’activation',
      ),
      _Step.pin => (
        'Choisissez votre code PIN',
        '6 chiffres pour ouvrir la caisse. Évitez votre date de naissance.',
        'Choisissez 6 chiffres',
      ),
      _Step.confirm => (
        'Confirmez votre code PIN',
        'Saisissez le même code une seconde fois.',
        'Confirmez le code',
      ),
    };
    final (messageTitle, messageDetail) = _saving
        ? ('Activation…', null)
        : (_errorTitle, _errorDetail);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: AuthScaffold(
        scrollable: false,
        resizeToAvoidBottomInset: false,
        child: FillOrScroll(
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _saving ? null : _goBack,
                  tooltip: _step == _Step.code
                      ? 'Changer de profil'
                      : 'Étape précédente',
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
              const Spacer(),
              AuthHeader(title: title, subtitle: subtitle, centered: true),
              const SizedBox(height: AppSpacing.lg),
              Text(
                prompt,
                style: AppTypography.meta.copyWith(color: cs.onSurface),
              ),
              const SizedBox(height: AppSpacing.md),
              PinDots(
                filledCount: _input.length,
                length: _length,
                isError: !_saving && messageTitle != null,
              ),
              const SizedBox(height: AppSpacing.sm),
              PinMessage(
                title: messageTitle,
                detail: messageDetail,
                isError: !_saving,
              ),
              const Spacer(),
              PinNumpad(
                onDigit: _onDigit,
                onBackspace: _onBackspace,
                enabled: !_saving,
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}
