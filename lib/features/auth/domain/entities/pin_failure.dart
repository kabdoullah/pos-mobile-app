import '../usecases/pin_policy.dart';

/// Échec de la saisie ou du choix d'un PIN.
///
/// Typé (et non un simple message) pour que l'écran PIN affiche les
/// tentatives restantes, un compte à rebours pendant l'attente, ou le motif
/// du refus d'un nouveau PIN.
sealed class PinFailure implements Exception {
  /// Constructeur.
  const PinFailure();
}

/// PIN erroné, le blocage n'est pas encore atteint.
class WrongPin extends PinFailure {
  /// Crée un échec « PIN erroné ».
  const WrongPin({this.remainingAttempts, this.retryAfter});

  /// Ancien PIN à 4 chiffres : tentatives restantes avant le blocage (au
  /// moins 1). Null pour un PIN de membre (barème sans compteur affiché).
  final int? remainingAttempts;

  /// Attente imposée à partir de cet échec (5e échec et suivants), ou null.
  final Duration? retryAfter;

  @override
  String toString() => 'PIN incorrect.';
}

/// PIN temporairement bloqué après trop d'échecs.
class PinLocked extends PinFailure {
  /// Crée un échec « PIN bloqué ».
  const PinLocked({required this.until});

  /// Fin du blocage.
  final DateTime until;

  @override
  String toString() => 'PIN temporairement bloqué.';
}

/// 10 échecs : le PIN doit être remplacé (propriétaire : mot de passe puis
/// nouveau PIN, « Code PIN oublié »).
class PinBlocked extends PinFailure {
  /// Crée un échec « PIN bloqué ».
  const PinBlocked();

  @override
  String toString() => 'Code bloqué après trop d’essais.';
}

/// Hors ligne sans vérificateur local à jour pour ce membre.
class PinNeedsNetwork extends PinFailure {
  /// Crée un échec « connexion requise ».
  const PinNeedsNetwork();

  @override
  String toString() => 'Connexion internet requise pour ce profil.';
}

/// Hors ligne depuis plus de 7 jours : un employé ne peut plus ouvrir de
/// session sans contact avec le serveur (TD-9). Jamais pour le propriétaire.
class OfflineTooLong extends PinFailure {
  /// Crée le refus.
  const OfflineTooLong();

  @override
  String toString() =>
      'Plus de 7 jours sans connexion : connectez ce téléphone à internet '
      'pour ouvrir ce profil.';
}

/// Code d'activation faux, expiré ou déjà utilisé ; effacé après 5 codes
/// faux (`ACTIVATION_INVALID`).
class ActivationInvalid extends PinFailure {
  /// Crée le refus.
  const ActivationInvalid();

  @override
  String toString() =>
      'Code faux, expiré ou déjà utilisé. Demandez un nouveau code au '
      'propriétaire.';
}

/// Nouveau PIN refusé car trop prévisible.
class PinTooWeak extends PinFailure {
  /// Crée un refus, avec le motif s'il est connu.
  const PinTooWeak(this.weakness);

  /// Motif (même valeur que `details.reason` du serveur), ou null.
  final PinWeakness? weakness;

  @override
  String toString() => switch (weakness) {
    PinWeakness.repeated => 'Un seul chiffre répété : choisissez-en un autre.',
    PinWeakness.sequence => 'Une suite (123456…) : choisissez-en un autre.',
    PinWeakness.pattern => 'Un motif répété : choisissez-en un autre.',
    PinWeakness.common => 'Ce code est trop courant : choisissez-en un autre.',
    PinWeakness.predictableDate =>
      'Une date récente ou symbolique : choisissez-en un autre.',
    null => 'Code trop simple : choisissez-en un autre.',
  };
}
