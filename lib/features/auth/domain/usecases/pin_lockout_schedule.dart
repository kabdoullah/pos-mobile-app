/// Barème des échecs de PIN (ADR-0020 du backend), reproduit localement pour
/// la vérification hors ligne. Même table que `_PIN_DELAYS` du serveur.
abstract final class PinLockoutSchedule {
  /// Nombre d'échecs qui bloque le PIN.
  static const maxFailures = 10;

  static const _delays = {
    5: Duration(seconds: 30),
    6: Duration(minutes: 1),
    7: Duration(minutes: 5),
    8: Duration(minutes: 15),
    9: Duration(hours: 1),
  };

  /// Attente imposée après le [failures]-ième échec consécutif.
  static Duration delayAfter(int failures) =>
      _delays[failures] ?? Duration.zero;

  /// True si le PIN est bloqué (propriétaire : mot de passe ; employé :
  /// « Demandez au propriétaire »).
  static bool isBlocked(int failures) => failures >= maxFailures;
}

/// Résultat de [PinLockoutState.remaining] : l'attente restante et l'état à
/// enregistrer (réarmé après un redémarrage du téléphone).
typedef PinLockoutCheck = ({Duration wait, PinLockoutState state});

/// Échecs consécutifs d'un membre et attente en cours, mesurée avec une
/// horloge monotone : changer l'heure du téléphone ne la raccourcit pas.
class PinLockoutState {
  /// Aucun échec.
  const PinLockoutState.initial()
    : failures = 0,
      lockFor = Duration.zero,
      lockStart = Duration.zero;

  const PinLockoutState._({
    required this.failures,
    required this.lockFor,
    required this.lockStart,
  });

  /// État relu du stockage.
  factory PinLockoutState.fromJson(Map<String, Object?> json) =>
      PinLockoutState._(
        failures: json['failures'] as int? ?? 0,
        lockFor: Duration(milliseconds: json['lock_for_ms'] as int? ?? 0),
        lockStart: Duration(milliseconds: json['lock_start_ms'] as int? ?? 0),
      );

  /// Échecs consécutifs.
  final int failures;

  /// Durée de l'attente imposée par le dernier échec.
  final Duration lockFor;

  /// Horloge monotone au début de l'attente.
  final Duration lockStart;

  /// True si le PIN est bloqué.
  bool get isBlocked => PinLockoutSchedule.isBlocked(failures);

  /// [count] échec(s) de plus, constatés à l'instant monotone [now].
  PinLockoutState failed({required Duration now, int count = 1}) {
    final total = failures + count;
    return PinLockoutState._(
      failures: total,
      lockFor: PinLockoutSchedule.delayAfter(total),
      lockStart: now,
    );
  }

  /// PIN correct : tout repart de zéro.
  PinLockoutState succeeded() => const PinLockoutState.initial();

  /// Attente restante à l'instant monotone [now]. Si l'horloge monotone est
  /// passée sous le début de l'attente, le téléphone a redémarré : l'attente
  /// est réarmée en entier à partir de maintenant.
  PinLockoutCheck remaining(Duration now) {
    if (lockFor == Duration.zero) return (wait: Duration.zero, state: this);
    if (now < lockStart) {
      final rearmed = PinLockoutState._(
        failures: failures,
        lockFor: lockFor,
        lockStart: now,
      );
      return (wait: lockFor, state: rearmed);
    }
    final left = lockFor - (now - lockStart);
    return (wait: left.isNegative ? Duration.zero : left, state: this);
  }

  /// Forme enregistrée.
  Map<String, Object?> toJson() => {
    'failures': failures,
    'lock_for_ms': lockFor.inMilliseconds,
    'lock_start_ms': lockStart.inMilliseconds,
  };
}
