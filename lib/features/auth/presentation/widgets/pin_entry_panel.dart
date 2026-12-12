import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/usecases/pin_policy.dart';
import '../providers/auth_providers.dart';
import 'code_entry_panel.dart';
import 'forgot_pin_sheet.dart';
import 'pin_numpad.dart';

/// Saisie du PIN d'un profil, dans l'écran de connexion.
///
/// Optimisée pour aller vite à la caisse : la vérification part dès le
/// dernier chiffre. PIN du membre à 6 chiffres (barème : compte à rebours à
/// partir du 5e échec, blocage au 10e), ou ancien PIN local à 4 chiffres
/// tant que le propriétaire n'a pas choisi le nouveau (tentatives restantes,
/// puis `AppConfig.pinLockoutMinutes` min). Voir [Auth.verifyPin].
///
/// Clé par membre dans l'écran : changer de profil repart d'une saisie et
/// d'un blocage propres.
class PinEntryPanel extends ConsumerStatefulWidget {
  /// Crée la saisie du PIN.
  const PinEntryPanel({
    required this.legacy,
    required this.isEmployee,
    this.memberName,
    this.canSwitchProfile = false,
    this.wide = false,
    super.key,
  });

  /// Ancien PIN local à 4 chiffres.
  final bool legacy;

  /// PIN d'un employé : pas de mot de passe du compte pour le débloquer.
  final bool isEmployee;

  /// Prénom affiché dans l'accueil, s'il est connu.
  final String? memberName;

  /// Plusieurs profils : « Changer de profil » quand le code est bloqué.
  final bool canSwitchProfile;

  /// Tablette.
  final bool wide;

  @override
  ConsumerState<PinEntryPanel> createState() => _PinEntryPanelState();
}

class _PinEntryPanelState extends ConsumerState<PinEntryPanel> {
  String _pin = '';

  /// Fin du blocage en cours ; null si le PIN n'est pas bloqué.
  DateTime? _lockedUntil;
  Timer? _lockoutTicker;

  /// Refus successifs : chaque nouvelle valeur secoue les points.
  int _rejections = 0;

  /// Code accepté : points verts le temps que l'accueil s'ouvre.
  bool _verified = false;

  int get _length => widget.legacy ? 4 : memberPinLength;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreLockout());
  }

  /// Blocage toujours en cours (app relancée pendant le blocage) : le compte à
  /// rebours s'affiche sans attendre une nouvelle saisie. Sans gravité en cas
  /// d'échec : [Auth.verifyPin] revérifie le blocage à chaque saisie.
  Future<void> _restoreLockout() async {
    try {
      final until = await ref.read(authProvider.notifier).pinLockedUntil();
      if (mounted && until != null) _startLockout(until);
    } on Object {
      return;
    }
  }

  @override
  void dispose() {
    _lockoutTicker?.cancel();
    super.dispose();
  }

  void _startLockout(DateTime until) {
    _lockoutTicker?.cancel();
    setState(() => _lockedUntil = until);
    _lockoutTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (DateTime.now().isAfter(until)) {
        timer.cancel();
        setState(() => _lockedUntil = null);
      } else {
        setState(() {});
      }
    });
  }

  void _onDigit(String digit) {
    if (_pin.length >= _length) return;
    setState(() => _pin += digit);
    if (_pin.length == _length) {
      unawaited(ref.read(authProvider.notifier).verifyPin(_pin));
      // Succès : le routeur ouvre l'accueil. Échec : voir le listen de build().
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  static String _formatRemaining(Duration d) {
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$seconds';
  }

  /// Un employé n'a pas le mot de passe du compte : seul le propriétaire
  /// peut lui donner un nouveau code d'activation.
  static const _askOwnerForCode = 'Demandez un nouveau code au propriétaire.';

  /// Message sous les points (titre, détail, ton) : vérification, tentatives
  /// restantes, blocage.
  (String?, String?, PinTone) _message(AsyncValue<AuthStatus> authValue) {
    final lockedUntil = _lockedUntil;
    if (lockedUntil != null) {
      final remaining = _formatRemaining(
        lockedUntil.difference(DateTime.now()),
      );
      return (
        'Réessayez dans $remaining',
        widget.legacy
            ? 'Pour protéger la caisse, le PIN est bloqué '
                  '${AppConfig.pinLockoutMinutes} minutes. Votre panier est '
                  'conservé.'
            : 'Pour protéger la caisse, patientez avant de réessayer. Votre '
                  'panier est conservé.',
        PinTone.warning,
      );
    }
    if (_verified) return ('Code vérifié', null, PinTone.success);
    if (authValue.isLoading) return (null, 'Vérification…', PinTone.normal);
    return switch (authValue.error) {
      WrongPin(remainingAttempts: 1) => (
        'Dernière tentative',
        widget.legacy
            ? 'Avant un blocage de ${AppConfig.pinLockoutMinutes} minutes.'
            : 'Après une nouvelle erreur, le code sera bloqué un moment.',
        PinTone.warning,
      ),
      WrongPin(remainingAttempts: final int remainingAttempts) => (
        'PIN incorrect',
        'Il vous reste $remainingAttempts tentatives.',
        PinTone.error,
      ),
      WrongPin() => ('PIN incorrect', null, PinTone.error),
      PinBlocked() when widget.isEmployee => (
        'Code bloqué',
        _askOwnerForCode,
        PinTone.error,
      ),
      PinBlocked() => (
        'Code bloqué',
        'Touchez « Code PIN oublié ? » et confirmez avec votre mot de passe.',
        PinTone.error,
      ),
      PinNeedsNetwork() => (
        'Connexion internet requise pour ce profil',
        'Ce code n’a pas encore été vérifié sur ce téléphone.',
        PinTone.normal,
      ),
      OfflineTooLong() => (
        'Connexion internet requise pour ce profil',
        'Ce téléphone n’a pas été connecté depuis plus de '
            '${AppConfig.maxOfflineDays} jours.',
        PinTone.normal,
      ),
      // Blocage terminé : on peut réessayer.
      PinLocked() => (null, null, PinTone.normal),
      null => (null, null, PinTone.normal),
      final Object e => (
        'Déverrouillage impossible',
        e.toString(),
        PinTone.error,
      ),
    };
  }

  void _onForgotPin() {
    if (!widget.isEmployee) {
      unawaited(showForgotPinSheet(context));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(_askOwnerForCode),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final authValue = ref.watch(authProvider);

    ref.listen(authProvider, (_, next) {
      if (next.isLoading) return;
      if (!next.hasError && next.value is AuthAuthenticated) {
        unawaited(HapticFeedback.lightImpact());
        setState(() => _verified = true);
        return;
      }
      final error = next.error;
      if (error == null) return;
      unawaited(HapticFeedback.heavyImpact());
      setState(() {
        _pin = '';
        _rejections++;
      });
      switch (error) {
        case PinLocked(:final until):
          _startLockout(until);
        case WrongPin(:final Duration retryAfter):
          _startLockout(DateTime.now().add(retryAfter));
        default:
          break;
      }
    });

    final isLoading = authValue.isLoading;
    final isLocked = _lockedUntil != null;
    final error = isLoading ? null : authValue.error;
    final blocked = error is PinBlocked;
    final offlineRefused = error is PinNeedsNetwork || error is OfflineTooLong;
    final (title, detail, tone) = _message(authValue);
    final dotsTone = _verified
        ? PinTone.success
        : isLocked
        ? PinTone.warning
        : error != null
        ? tone
        : PinTone.normal;

    return CodeEntryPanel(
      title: unlockGreeting(DateTime.now(), widget.memberName),
      subtitle: 'Saisissez votre code PIN à $_length chiffres',
      length: _length,
      filledCount: _verified ? _length : _pin.length,
      tone: dotsTone,
      pulsing: isLoading,
      shakeTrigger: _rejections,
      messageTitle: title,
      messageDetail: detail,
      messageTone: tone,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      keypadEnabled: !isLoading && !isLocked && !offlineRefused && !_verified,
      wide: widget.wide,
      // Code bloqué : plus rien à taper sur ce profil. Un employé change de
      // profil ; le propriétaire se débloque avec son mot de passe.
      replacement: !blocked
          ? null
          : !widget.isEmployee
          ? SecondaryButton(label: 'Code PIN oublié ?', onPressed: _onForgotPin)
          : widget.canSwitchProfile
          ? SecondaryButton(
              label: 'Changer de profil',
              onPressed: ref.read(authProvider.notifier).chooseProfile,
            )
          : const SizedBox.shrink(),
      // Toujours accessible, même pendant un blocage temporaire : le mot de
      // passe du compte remplace le PIN.
      links: [
        if (!blocked)
          TextButton(
            onPressed: isLoading ? null : _onForgotPin,
            child: const Text('Code PIN oublié ?'),
          ),
      ],
    );
  }
}
