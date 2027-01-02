import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/pin_failure.dart';
import '../../../auth/domain/usecases/pin_policy.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/presentation/widgets/code_entry_panel.dart';
import '../../../auth/presentation/widgets/pin_numpad.dart';
import '../../../devices/presentation/widgets/step_up_sheet.dart';
import '../settings_flows.dart';

/// « Modifier le PIN » : le nouveau code, deux fois. Le mot de passe du compte
/// a été demandé avant d'arriver ici ; l'ancien code reste valable, et l'écran
/// se quitte, tant que le nouveau n'est pas enregistré.
class ChangePinPage extends ConsumerStatefulWidget {
  /// Crée la page.
  const ChangePinPage({super.key});

  @override
  ConsumerState<ChangePinPage> createState() => _ChangePinPageState();
}

class _ChangePinPageState extends ConsumerState<ChangePinPage> {
  String _pin = '';

  /// Code choisi ; `null` tant qu'on ne le confirme pas.
  String? _chosen;
  String? _error;

  /// Refus successifs : chaque nouvelle valeur secoue les points.
  int _rejections = 0;
  bool _isSaving = false;

  void _onDigit(String digit) {
    if (_isSaving || _pin.length >= memberPinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == memberPinLength) unawaited(_onComplete());
  }

  void _onBackspace() {
    if (_isSaving || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  /// Recommence depuis le premier code.
  void _restart([String? message]) => setState(() {
    _error = message;
    if (message != null) _rejections++;
    _pin = '';
    _chosen = null;
  });

  Future<void> _onComplete() async {
    final chosen = _chosen;
    if (chosen == null) {
      // Mêmes règles que le serveur, sans attendre sa réponse.
      final weakness = pinWeakness(_pin, clock.now());
      if (weakness != null) return _restart(PinTooWeak(weakness).toString());
      setState(() {
        _chosen = _pin;
        _pin = '';
      });
      return;
    }
    if (_pin != chosen) {
      return _restart('Les deux codes sont différents. Recommencez.');
    }
    setState(() => _isSaving = true);
    try {
      final isSaved = await _save(chosen);
      if (!mounted) return;
      if (!isSaved) {
        return _restart(
          'Votre mot de passe est nécessaire pour enregistrer le code.',
        );
      }
      showSettingsMessage(context, 'Code PIN modifié');
      popOnce<void>(context);
    } on PinTooWeak catch (e) {
      if (mounted) _restart(e.toString());
    } on Object catch (e) {
      if (mounted) {
        _restart('Code non modifié, l’ancien reste valable. $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Mot de passe confirmé il y a trop longtemps : redemandé une fois. Faux
  /// s'il n'est pas donné.
  Future<bool> _save(String pin) async {
    final auth = ref.read(authProvider.notifier);
    try {
      await auth.changePin(pin);
    } on StepUpRequiredException {
      if (!mounted || !await showStepUpSheet(context)) return false;
      await auth.changePin(pin);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isConfirming = _chosen != null;
    final hasError = !_isSaving && _error != null;
    return PopScope(
      canPop: !isConfirming && !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isSaving) _restart();
      },
      child: CodeEntryView(
        headerOnTop: true,
        backLabel: isConfirming ? 'Modifier le code' : 'Retour',
        onBack: _isSaving
            ? null
            : isConfirming
            ? _restart
            : () => popOnce<void>(context),
        header: AuthHeader(
          title: isConfirming
              ? 'Confirmez le nouveau code'
              : 'Nouveau code PIN',
          subtitle: isConfirming
              ? 'Saisissez le même code une seconde fois.'
              : '6 chiffres. L’ancien code reste valable jusqu’à '
                    'l’enregistrement du nouveau.',
        ),
        code: PinDots(
          filledCount: _pin.length,
          length: memberPinLength,
          tone: hasError ? PinTone.error : PinTone.normal,
        ),
        message: _isSaving ? 'Enregistrement du code…' : _error,
        messageTone: _isSaving ? PinTone.normal : PinTone.error,
        shakeTrigger: _rejections,
        onDigit: _onDigit,
        onBackspace: _onBackspace,
        footer: Text(
          'Le même code ouvre la caisse sur tous vos appareils.',
          textAlign: TextAlign.center,
          style: AppTypography.metaRegular.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ),
    );
  }
}
