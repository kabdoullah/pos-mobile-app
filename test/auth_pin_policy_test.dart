import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/domain/usecases/pin_policy.dart';

/// Mêmes cas que `test_pin_refuse` du backend (`tests/test_member_pin.py`) :
/// la copie de l'app doit refuser exactement les mêmes PIN.
void main() {
  final today = DateTime(2026, 12, 4);

  const refused = {
    '000000': PinWeakness.repeated,
    '777777': PinWeakness.repeated,
    '012345': PinWeakness.sequence,
    '456789': PinWeakness.sequence,
    '987654': PinWeakness.sequence,
    '121212': PinWeakness.pattern,
    '123123': PinWeakness.pattern,
    '112233': PinWeakness.pattern,
    '123321': PinWeakness.pattern,
    '159753': PinWeakness.common,
    '147258': PinWeakness.common,
    '041226': PinWeakness.predictableDate, // JJMMAA, aujourd'hui
    '261204': PinWeakness.predictableDate, // AAMMJJ
    '120426': PinWeakness.predictableDate, // MMJJAA
    '150325': PinWeakness.predictableDate, // année précédente
    '010190': PinWeakness.predictableDate, // 1er janvier, toute année
    '311299': PinWeakness.predictableDate, // 31 décembre
  };

  for (final MapEntry(key: pin, value: reason) in refused.entries) {
    test('$pin refusé : ${reason.name}', () {
      expect(pinWeakness(pin, today), reason);
    });
  }

  for (final pin in ['482915', '731604', '150390', '230787', '904173']) {
    test('$pin accepté (une date de naissance d’une autre année aussi)', () {
      expect(pinWeakness(pin, today), isNull);
    });
  }

  test('part refusée raisonnable (environ 0,6 %)', () {
    var count = 0;
    for (var n = 0; n < 1000000; n++) {
      if (pinWeakness(n.toString().padLeft(6, '0'), today) != null) count++;
    }
    expect(count, lessThan(10000));
  });

  test('motif renvoyé par le serveur (details.reason) reconnu', () {
    expect(
      PinWeakness.fromReason('predictable_date'),
      PinWeakness.predictableDate,
    );
    expect(PinWeakness.fromReason('inconnu'), isNull);
  });
}
