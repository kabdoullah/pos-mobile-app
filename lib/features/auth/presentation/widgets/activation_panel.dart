import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/pin_failure.dart';
import '../../domain/usecases/pin_policy.dart';
import '../providers/auth_providers.dart';
import 'code_entry_panel.dart';
import 'pin_numpad.dart';

/// Longueur du code d'activation donné par le propriétaire.
const activationCodeLength = 8;

/// Étapes : code, PIN, confirmation.
enum _Step { code, pin, confirm }

/// Activation d'un employé (en ligne), dans l'écran de connexion : le code à
/// 8 chiffres donné par le propriétaire, puis son PIN choisi deux fois. Le
/// code et le PIN ne sont gardés que le temps de la saisie, jamais
/// journalisés.
class ActivationPanel extends ConsumerStatefulWidget {
  /// Crée l'activation de [memberName].
  const ActivationPanel({
    required this.memberName,
    this.wide = false,
    super.key,
  });

  /// Prénom de l'employé à activer.
  final String memberName;

  /// Tablette.
  final bool wide;

  @override
  ConsumerState<ActivationPanel> createState() => _ActivationPanelState();
}

class _ActivationPanelState extends ConsumerState<ActivationPanel> {
  _Step _step = _Step.code;
  String _input = '';
  String _code = '';
  String _firstPin = '';
  bool _saving = false;
  String? _errorTitle;
  String? _errorDetail;
  int _rejections = 0;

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
    unawaited(HapticFeedback.heavyImpact());
    setState(() {
      _step = step;
      _input = '';
      _firstPin = '';
      if (step == _Step.code) _code = '';
      _errorTitle = title;
      _errorDetail = detail;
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
    final (title, subtitle) = switch (_step) {
      _Step.code => (
        'Bienvenue, ${widget.memberName}',
        'Saisissez le code à 8 chiffres donné par le propriétaire',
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
    final (messageTitle, messageDetail) = _saving
        ? (null, 'Activation…')
        : (_errorTitle, _errorDetail);
    final hasError = !_saving && messageTitle != null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack();
      },
      child: CodeEntryPanel(
        title: title,
        subtitle: subtitle,
        length: _length,
        filledCount: _input.length,
        tone: hasError ? PinTone.error : PinTone.normal,
        pulsing: _saving,
        shakeTrigger: _rejections,
        messageTitle: messageTitle,
        messageDetail: messageDetail,
        messageTone: _saving ? PinTone.normal : PinTone.error,
        onDigit: _onDigit,
        onBackspace: _onBackspace,
        keypadEnabled: !_saving,
        wide: widget.wide,
        // Le profil se change en touchant un autre avatar ; les étapes du PIN
        // gardent un retour.
        links: [
          if (_step != _Step.code)
            TextButton(
              onPressed: _saving ? null : _goBack,
              child: const Text('Étape précédente'),
            ),
        ],
      ),
    );
  }
}
