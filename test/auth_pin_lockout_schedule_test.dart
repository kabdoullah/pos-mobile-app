import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/domain/usecases/pin_lockout_schedule.dart';

void main() {
  group('barème (même table que le serveur)', () {
    test('aucune attente jusqu’à 4 échecs', () {
      for (var n = 0; n <= 4; n++) {
        expect(PinLockoutSchedule.delayAfter(n), Duration.zero);
        expect(PinLockoutSchedule.isBlocked(n), isFalse);
      }
    });

    test('30 s, 1 min, 5 min, 15 min, 1 h, puis bloqué au 10e', () {
      expect(PinLockoutSchedule.delayAfter(5), const Duration(seconds: 30));
      expect(PinLockoutSchedule.delayAfter(6), const Duration(minutes: 1));
      expect(PinLockoutSchedule.delayAfter(7), const Duration(minutes: 5));
      expect(PinLockoutSchedule.delayAfter(8), const Duration(minutes: 15));
      expect(PinLockoutSchedule.delayAfter(9), const Duration(hours: 1));
      expect(PinLockoutSchedule.isBlocked(9), isFalse);
      expect(PinLockoutSchedule.isBlocked(10), isTrue);
    });
  });

  group('attente restante (horloge monotone)', () {
    const start = Duration(hours: 3);

    PinLockoutState afterFailures(int n) =>
        const PinLockoutState.initial().failed(now: start, count: n);

    test('décomptée avec le temps monotone écoulé', () {
      final state = afterFailures(5);

      expect(
        state.remaining(start + const Duration(seconds: 10)).wait,
        const Duration(seconds: 20),
      );
      expect(
        state.remaining(start + const Duration(seconds: 31)).wait,
        Duration.zero,
      );
    });

    test('redémarrage du téléphone (monotone repart de zéro) : attente '
        'réarmée en entier', () {
      final state = afterFailures(6);

      final check = state.remaining(const Duration(seconds: 5));

      expect(check.wait, const Duration(minutes: 1));
      // L'attente repart du nouveau démarrage.
      expect(
        check.state.remaining(const Duration(seconds: 65)).wait,
        Duration.zero,
      );
    });

    test('un succès remet tout à zéro', () {
      final state = afterFailures(7).succeeded();

      expect(state.failures, 0);
      expect(state.remaining(start).wait, Duration.zero);
    });

    test('échecs un par un : le 5e déclenche 30 s', () {
      var state = const PinLockoutState.initial();
      for (var i = 0; i < 5; i++) {
        state = state.failed(now: start);
      }

      expect(state.failures, 5);
      expect(state.remaining(start).wait, const Duration(seconds: 30));
    });

    test('bloqué au 10e échec', () {
      expect(afterFailures(10).isBlocked, isTrue);
      expect(afterFailures(9).isBlocked, isFalse);
    });

    test('sérialisation aller-retour', () {
      final state = afterFailures(8);

      expect(
        PinLockoutState.fromJson(state.toJson()).remaining(start).wait,
        const Duration(minutes: 15),
      );
    });
  });
}
