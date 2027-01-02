import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pin_failure.dart';
import '../../domain/usecases/pin_policy.dart';
import '../providers/auth_providers.dart';
import 'auth_layout.dart';
import 'code_entry_panel.dart';
import 'pin_entry_panel.dart' show changeProfileLabel;
import 'pin_numpad.dart';

/// Longueur du code d'activation donné par le propriétaire.
const activationCodeLength = 8;

/// Étapes : code, PIN, confirmation.
enum _Step { code, pin, confirm }

/// Écran d'activation d'un employé (en ligne) : le code à
/// 8 chiffres donné par le propriétaire, puis son PIN choisi deux fois. Le
/// code et le PIN ne sont gardés que le temps de la saisie, jamais
/// journalisés.
class ActivationPanel extends ConsumerStatefulWidget {
  /// Crée l'activation de [memberName].
  const ActivationPanel({required this.memberName, super.key});

  /// Prénom de l'employé à activer.
  final String memberName;

  @override
  ConsumerState<ActivationPanel> createState() => _ActivationPanelState();
}

class _ActivationPanelState extends ConsumerState<ActivationPanel> {
  _Step _step = _Step.code;
  String _input = '';
  String _code = '';
  String _firstPin = '';
  bool _saving = false;
  String? _error;
  int _rejections = 0;

  int get _length =>
      _step == _Step.code ? activationCodeLength : memberPinLength;

  void _onDigit(String digit) {
    if (_saving || _input.length >= _length) return;
    setState(() {
      _input += digit;
      _error = null;
    });
    if (_input.length == _length) unawaited(_onComplete());
  }

  void _onBackspace() {
    if (_saving || _input.isEmpty) return;
    setState(() => _input = _input.substring(0, _input.length - 1));
  }

  /// Retour à [step] avec un message d'erreur.
  void _restart(_Step step, String message) {
    unawaited(HapticFeedback.heavyImpact());
    setState(() {
      _step = step;
      _input = '';
      _firstPin = '';
      if (step == _Step.code) _code = '';
      _error = message;
      _rejections++;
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
          _restart(_Step.pin, 'Les deux codes sont différents. Recommencez.');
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
      if (mounted) _restart(_Step.code, 'Code refusé. $e');
    } on PinTooWeak catch (e) {
      if (mounted) _restart(_Step.pin, e.toString());
    } on Object catch (e) {
      if (mounted) {
        _restart(_Step.pin, 'Activation impossible. $e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Étape précédente ; depuis le code, retour au choix du profil.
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
          _error = null;
        });
      case _Step.confirm:
        setState(() {
          _step = _Step.pin;
          _input = '';
          _firstPin = '';
          _error = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = switch (_step) {
      _Step.code => (
        'Bienvenue, ${widget.memberName}',
        'Saisissez le code à 8 chiffres donné par le propriétaire. Vous '
            'choisirez ensuite votre code PIN.',
      ),
      _Step.pin => (
        'Choisissez votre code PIN',
        '6 chiffres pour ouvrir la caisse. Évitez votre date de naissance.',
      ),
      _Step.confirm => (
        'Confirmez votre code PIN',
        'Saisissez le même code une seconde fois.',
      ),
    };
    final hasError = !_saving && _error != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: CodeEntryView(
        headerOnTop: true,
        backLabel: _step == _Step.code
            ? changeProfileLabel
            : 'Étape précédente',
        onBack: _saving ? null : _goBack,
        header: AuthHeader(title: title, subtitle: subtitle),
        code: _step == _Step.code
            ? CodeCells(value: _input, length: _length, hasError: hasError)
            : PinDots(
                filledCount: _input.length,
                length: _length,
                tone: hasError ? PinTone.error : PinTone.normal,
                pulsing: _saving,
              ),
        message: _saving ? 'Activation…' : _error,
        messageTone: _saving ? PinTone.normal : PinTone.error,
        shakeTrigger: _rejections,
        onDigit: _onDigit,
        onBackspace: _onBackspace,
      ),
    );
  }
}
