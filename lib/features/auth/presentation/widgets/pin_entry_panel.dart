import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/usecases/pin_policy.dart';
import '../providers/auth_providers.dart';
import 'auth_layout.dart';
import 'code_entry_panel.dart';
import 'forgot_pin_sheet.dart';
import 'pin_numpad.dart';

/// Libellé de la flèche et de la touche qui ramènent aux profils.
const String changeProfileLabel = 'Changer de profil';

/// Écran de saisie du PIN d'un profil.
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
    super.key,
  });

  /// Ancien PIN local à 4 chiffres.
  final bool legacy;

  /// PIN d'un employé : pas de mot de passe du compte pour le débloquer.
  final bool isEmployee;

  /// Prénom affiché dans l'accueil, s'il est connu.
  final String? memberName;

  /// Plusieurs profils : retour vers la liste.
  final bool canSwitchProfile;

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
    // Saisie complète : la vérification est en cours, rien d'autre à taper.
    if (_verified || _pin.length >= _length) return;
    setState(() => _pin += digit);
    if (_pin.length == _length) {
      unawaited(ref.read(authProvider.notifier).verifyPin(_pin));
      // Succès : le routeur ouvre l'accueil. Échec : voir le listen de build().
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty || _pin.length >= _length) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  static String _formatRemaining(Duration d) {
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$seconds';
  }

  /// Un employé n'a pas le mot de passe du compte : seul le propriétaire
  /// peut lui donner un nouveau code d'activation.
  static const _askOwnerForCode = 'Demandez un nouveau code au propriétaire.';

  /// Bandeau à la place des points quand il n'y a rien à taper pour
  /// l'instant : attente imposée, code bloqué, internet requis.
  Widget? _notice(Object? error) {
    final lockedUntil = _lockedUntil;
    if (lockedUntil != null) {
      final remaining = lockedUntil.difference(DateTime.now());
      const message = 'Pour protéger la caisse. Votre panier est conservé.';
      final minutes = (remaining.inSeconds / 60).ceil();
      return Semantics(
        liveRegion: true,
        // Annoncé à la minute : le compte à rebours serait relu chaque
        // seconde.
        label:
            'Code bloqué, réessayez dans $minutes '
            'minute${minutes > 1 ? 's' : ''}. $message',
        excludeSemantics: true,
        child: NoticeBanner(
          title: 'Code bloqué, réessayez dans ${_formatRemaining(remaining)}',
          message: message,
          tone: StatusTone.error,
        ),
      );
    }
    return switch (error) {
      PinBlocked() => AuthBanner(
        title: 'Code bloqué',
        message: widget.isEmployee
            ? _askOwnerForCode
            : 'Touchez « Code PIN oublié ? » et confirmez avec votre mot de '
                  'passe.',
      ),
      PinNeedsNetwork() => const AuthBanner(
        title: 'Connexion internet requise pour ce profil',
        message: 'Ce code n’a pas encore été vérifié sur ce téléphone.',
        tone: StatusTone.neutral,
        icon: AppIcons.cloudSlash,
      ),
      OfflineTooLong() => const AuthBanner(
        title: 'Connexion internet requise pour ce profil',
        message:
            'Ce téléphone n’a pas été connecté depuis plus de '
            '${AppConfig.maxOfflineDays} jours.',
        tone: StatusTone.neutral,
        icon: AppIcons.cloudSlash,
      ),
      _ => null,
    };
  }

  /// Phrase sous les points, et sa couleur.
  (String?, PinTone) _message(bool isLoading, Object? error) {
    if (_verified) return ('Code vérifié', PinTone.success);
    if (isLoading) return ('Vérification…', PinTone.normal);
    return switch (error) {
      WrongPin(remainingAttempts: 1) => (
        'PIN incorrect. Dernière tentative avant un blocage de '
            '${AppConfig.pinLockoutMinutes} minutes.',
        PinTone.error,
      ),
      WrongPin(remainingAttempts: final int remainingAttempts) => (
        'PIN incorrect. Il vous reste $remainingAttempts tentatives.',
        PinTone.error,
      ),
      WrongPin() => ('PIN incorrect.', PinTone.error),
      // Blocage terminé : on peut réessayer.
      PinLocked() || null => (null, PinTone.normal),
      final Object e => ('Déverrouillage impossible. $e', PinTone.error),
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
    final error = isLoading ? null : authValue.error;
    final notice = _notice(error);
    final (message, tone) = _message(isLoading, error);
    // Nouvelle saisie après un refus : les points redeviennent neutres, la
    // phrase reste lisible.
    final dotsTone = !_verified && _pin.isNotEmpty ? PinTone.normal : tone;
    final chooseProfile = ref.read(authProvider.notifier).chooseProfile;

    return CodeEntryView(
      backLabel: widget.canSwitchProfile ? changeProfileLabel : null,
      onBack: isLoading || _verified ? null : chooseProfile,
      header: ProfileGreeting(name: widget.memberName),
      code: PinDots(
        filledCount: _verified ? _length : _pin.length,
        length: _length,
        tone: dotsTone,
        pulsing: isLoading,
      ),
      message: message,
      messageTone: tone,
      shakeTrigger: _rejections,
      notice: notice,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      keypadEnabled: notice == null,
      // Code bloqué : plus rien à taper sur ce profil. Un employé change de
      // profil ; le propriétaire se débloque avec son mot de passe.
      replacement: error is! PinBlocked
          ? null
          : !widget.isEmployee
          ? SecondaryButton(label: 'Code PIN oublié ?', onPressed: _onForgotPin)
          : widget.canSwitchProfile
          ? SecondaryButton(label: changeProfileLabel, onPressed: chooseProfile)
          : const SizedBox.shrink(),
      // Toujours accessible, même pendant un blocage temporaire : le mot de
      // passe du compte remplace le PIN.
      footer: error is PinBlocked
          ? null
          : TextButton(
              onPressed: isLoading ? null : _onForgotPin,
              child: const Text('Code PIN oublié ?'),
            ),
    );
  }
}
