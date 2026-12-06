/// Robustesse des PIN de membre (ADR-0020 du backend, règles R1 à R6).
///
/// Copie exacte de `app/modules/members/pin_policy.py` : l'app refuse un PIN
/// avant l'envoi, avec le même motif que le serveur (`details.reason` de
/// `422 PIN_TOO_WEAK`). Le serveur fait autorité (son horloge décide de
/// « l'année en cours »). Une date de naissance d'une autre année reste
/// acceptée.
library;

/// Longueur d'un PIN de membre.
const memberPinLength = 6;

/// Motif de refus d'un PIN.
enum PinWeakness {
  /// Un seul chiffre répété (`000000`).
  repeated('repeated'),

  /// Suite croissante ou décroissante de pas 1 (`012345`, `987654`).
  sequence('sequence'),

  /// `ABABAB`, `ABCABC`, `AABBCC` ou `ABCCBA`.
  pattern('pattern'),

  /// PIN très fréquent (liste figée).
  common('common'),

  /// Date de l'année en cours ou précédente, 1er janvier ou 31 décembre.
  predictableDate('predictable_date');

  const PinWeakness(this.reason);

  /// Valeur de `details.reason` côté serveur.
  final String reason;

  /// Motif correspondant à `details.reason`, ou null s'il est inconnu.
  static PinWeakness? fromReason(String? reason) {
    for (final value in values) {
      if (value.reason == reason) return value;
    }
    return null;
  }
}

/// R4 : PIN très fréquents non couverts par R1 à R3 (claviers, croix, suites
/// usuelles). Même liste que `_COMMON` du serveur.
const _common = {
  '159753', '147258', '789456', '357159', '753951', '951753', '258369', //
  '963852', '741852', '852963', '147852', '369258', '123654', '456789',
  '789123', '456123', '321654', '654987', '102030', '112358', '142536',
  '147369', '159357', '246810', '135790', '246802', '000007', '100000',
  '200000', '111000', '999000', '123000', '000123', '520131', '131420',
};

/// Motif de refus de [pin] (6 chiffres), ou null s'il est accepté. [today] :
/// date du jour, pour les dates prévisibles.
PinWeakness? pinWeakness(String pin, DateTime today) {
  if (pin.split('').toSet().length == 1) return PinWeakness.repeated;
  if (_isSequence(pin)) return PinWeakness.sequence;
  if (_isPattern(pin)) return PinWeakness.pattern;
  if (_common.contains(pin)) return PinWeakness.common;
  if (_isSymbolicDay(pin) || _predictableDates(today).contains(pin)) {
    return PinWeakness.predictableDate;
  }
  return null;
}

bool _isSequence(String pin) {
  final steps = {
    for (var i = 1; i < pin.length; i++)
      pin.codeUnitAt(i) - pin.codeUnitAt(i - 1),
  };
  return steps.length == 1 && (steps.first == 1 || steps.first == -1);
}

bool _isPattern(String pin) =>
    pin == pin.substring(0, 2) * 3 || // ABABAB
    pin == pin.substring(0, 3) * 2 || // ABCABC
    (pin[0] == pin[1] && pin[2] == pin[3] && pin[4] == pin[5]) || // AABBCC
    pin == pin.split('').reversed.join(); // ABCCBA

/// R6 : 1er janvier et 31 décembre, quelle que soit l'année.
bool _isSymbolicDay(String pin) =>
    ['0101', '3112'].contains(pin.substring(0, 4)) ||
    ['0101', '1231'].contains(pin.substring(2));

int? _datesYear;
Set<String> _datesCache = const {};

/// R5 : dates de l'année en cours et de la précédente (JJMMAA, AAMMJJ,
/// MMJJAA). Calculées une fois par année.
Set<String> _predictableDates(DateTime today) {
  if (_datesYear == today.year) return _datesCache;
  final found = <String>{};
  // Midi UTC : aucun changement d'heure ne saute ni ne double un jour.
  var day = DateTime.utc(today.year - 1, 1, 1, 12);
  final end = DateTime.utc(today.year, 12, 31, 12);
  String two(int n) => (n % 100).toString().padLeft(2, '0');
  while (!day.isAfter(end)) {
    final dd = two(day.day);
    final mm = two(day.month);
    final yy = two(day.year);
    found
      ..add(dd + mm + yy)
      ..add(yy + mm + dd)
      ..add(mm + dd + yy);
    day = day.add(const Duration(days: 1));
  }
  _datesYear = today.year;
  return _datesCache = found;
}
