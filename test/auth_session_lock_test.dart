import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/config.dart';
import 'package:mobile/core/time/monotonic_clock.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/providers/session_lock_provider.dart';

const _user = User(id: 'u1', phoneNumber: '+2250700000001');

/// Auth déjà déverrouillé ; [lock] est celui de la vraie implémentation.
class _UnlockedAuth extends Auth {
  _UnlockedAuth(this._initial);

  final AuthStatus _initial;

  @override
  Future<AuthStatus> build() async => _initial;

  void unlock() => state = const AsyncData(AuthAuthenticated(_user));

  /// Fins de session d'opérateur demandées par le verrou.
  int operatorEnds = 0;

  @override
  Future<void> endOperatorSession() async {
    operatorEnds++;
    lock();
  }
}

/// Horloge monotone pilotée par le test.
class _FakeMonotonic implements MonotonicClock {
  Duration now = const Duration(hours: 2);

  @override
  Future<Duration> elapsed() async => now;
}

late _FakeMonotonic _monotonic;

const _timeout = Duration(minutes: AppConfig.sessionLockMinutes);
const _second = Duration(seconds: 1);

/// Lance une session dans [async] (horloge et timers simulés) et retourne le
/// conteneur, l'auth résolue et le verrou armé.
ProviderContainer _start(
  FakeAsync async, {
  AuthStatus initial = const AuthAuthenticated(_user),
}) {
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => _UnlockedAuth(initial)),
      monotonicClockProvider.overrideWithValue(_monotonic),
    ],
  );
  addTearDown(container.dispose);
  container.listen(authProvider, (_, _) {});
  container.listen(sessionLockProvider, (_, _) {});
  async.flushMicrotasks();
  return container;
}

AuthStatus? _status(ProviderContainer c) => c.read(authProvider).value;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => _monotonic = _FakeMonotonic());

  void runFake(void Function(FakeAsync async) body) => fakeAsync(
    (async) => withClock(async.getClock(DateTime(2026)), () {
      body(async);
    }),
  );

  test('verrouille après le délai sans activité', () {
    runFake((async) {
      final app = _start(async);
      async.elapse(_timeout - _second);
      expect(_status(app), isA<AuthAuthenticated>());
      async.elapse(_second);
      expect(_status(app), isA<AuthPinRequired>());
    });
  });

  test('une activité repousse le verrouillage', () {
    runFake((async) {
      final app = _start(async);
      async.elapse(_timeout - _second);
      app.read(sessionLockProvider.notifier).recordActivity();

      async.elapse(_timeout - _second);
      expect(_status(app), isA<AuthAuthenticated>());
      async.elapse(_second);
      expect(_status(app), isA<AuthPinRequired>());
    });
  });

  test('retour d\'arrière-plan après le délai → verrouillé', () {
    runFake((async) {
      final app = _start(async);
      // Timers suspendus en arrière-plan : seule l'horloge avance.
      async.elapse(const Duration(minutes: 1));
      app.read(sessionLockProvider.notifier)
        ..recordActivity()
        ..didChangeAppLifecycleState(AppLifecycleState.paused);
      withClock(Clock.fixed(clock.now().add(_timeout)), () {
        app
            .read(sessionLockProvider.notifier)
            .didChangeAppLifecycleState(AppLifecycleState.resumed);
      });
      expect(_status(app), isA<AuthPinRequired>());
    });
  });

  test('retour d\'arrière-plan avant le délai → reste ouvert', () {
    runFake((async) {
      final app = _start(async);
      withClock(Clock.fixed(clock.now().add(_timeout - _second)), () {
        app
            .read(sessionLockProvider.notifier)
            .didChangeAppLifecycleState(AppLifecycleState.resumed);
      });
      expect(_status(app), isA<AuthAuthenticated>());
    });
  });

  test('aucun verrouillage hors session authentifiée, réarmé au '
      'déverrouillage', () {
    runFake((async) {
      final app = _start(async, initial: const AuthPinRequired());
      app.read(sessionLockProvider.notifier).recordActivity();
      async.elapse(_timeout * 2);
      expect(_status(app), isA<AuthPinRequired>());

      (app.read(authProvider.notifier) as _UnlockedAuth).unlock();
      async.elapse(_timeout);
      expect(_status(app), isA<AuthPinRequired>());
    });
  });

  group('session d’opérateur de 12 h', () {
    const limit = SessionLock.operatorSessionLimit;

    test('utilisée sans pause pendant 12 h → PIN redemandé', () {
      runFake((async) {
        final app = _start(async);
        final lock = app.read(sessionLockProvider.notifier);
        // Une activité par minute : jamais verrouillée par l'inactivité.
        for (
          var t = Duration.zero;
          t < limit;
          t += const Duration(minutes: 1)
        ) {
          lock.recordActivity();
          _monotonic.now += const Duration(minutes: 1);
          async.elapse(const Duration(minutes: 1));
        }
        async.flushMicrotasks();

        expect(_status(app), isA<AuthPinRequired>());
        expect(
          (app.read(authProvider.notifier) as _UnlockedAuth).operatorEnds,
          1,
        );
      });
    });

    test('retour au premier plan après 12 h de veille (heure du téléphone '
        'inchangée) → fin de session', () {
      runFake((async) {
        final app = _start(async);
        // Veille : l'horloge monotone avance, pas l'horloge murale.
        _monotonic.now += limit;
        app
            .read(sessionLockProvider.notifier)
            .didChangeAppLifecycleState(AppLifecycleState.resumed);
        async.flushMicrotasks();

        expect(
          (app.read(authProvider.notifier) as _UnlockedAuth).operatorEnds,
          1,
        );
        expect(_status(app), isA<AuthPinRequired>());
      });
    });

    test('avant 12 h : session gardée', () {
      runFake((async) {
        final app = _start(async);
        _monotonic.now += limit - const Duration(minutes: 1);
        app
            .read(sessionLockProvider.notifier)
            .didChangeAppLifecycleState(AppLifecycleState.resumed);
        async.flushMicrotasks();

        expect(
          (app.read(authProvider.notifier) as _UnlockedAuth).operatorEnds,
          0,
        );
      });
    });
  });
}
