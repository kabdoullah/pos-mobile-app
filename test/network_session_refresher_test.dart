import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/session_refresher.dart';

import 'network_fake_token_storage.dart';

void main() {
  late FakeTokenStorage tokens;
  late List<String> calls;

  SessionRefresher build({
    Future<DeviceSession> Function(String)? refreshDevice,
    Future<DeviceRefresh> Function(String, String?)? refreshWithOperator,
    Future<DeviceSession> Function(String)? enrollLegacy,
    Future<LegacySession> Function(String)? refreshLegacy,
    void Function()? onOperatorSessionEnded,
  }) => SessionRefresher(
    tokenStorage: tokens,
    onOperatorSessionEnded: onOperatorSessionEnded,
    refreshDevice:
        refreshWithOperator ??
        (secret, _) async => (
          device:
              await (refreshDevice ??
                  (secret) async {
                    calls.add('device:$secret');
                    return (
                      accessToken: 'a2',
                      deviceId: 'd1',
                      deviceRefresh: 's2',
                    );
                  })(secret),
          operatorToken: null,
          operatorSessionEndReason: null,
        ),
    refreshLegacy:
        refreshLegacy ??
        (token) async {
          calls.add('legacy:$token');
          return (accessToken: 'a2', refreshToken: 'r2');
        },
    enrollLegacy:
        enrollLegacy ??
        (token) async {
          calls.add('enroll:$token');
          return (accessToken: 'a3', deviceId: 'd1', deviceRefresh: 's1');
        },
  );

  setUp(() => calls = []);

  group('session d’opérateur', () {
    const device = (accessToken: 'a2', deviceId: 'd1', deviceRefresh: 's2');

    test('aucun opérateur : rien n’est présenté ni touché', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
      String? presented = 'unset';

      await build(
        refreshWithOperator: (secret, operator) async {
          presented = operator;
          return (
            device: device,
            operatorToken: null,
            operatorSessionEndReason: null,
          );
        },
      ).refresh();

      expect(presented, isNull);
      expect(tokens.writes, ['device']);
    });

    test('jeton d’opérateur présenté et renouvelé', () async {
      tokens = FakeTokenStorage(
        accessToken: 'a1',
        deviceRefresh: 's1',
        operatorToken: 'op1',
      );
      String? presented;

      await build(
        refreshWithOperator: (secret, operator) async {
          presented = operator;
          return (
            device: device,
            operatorToken: 'op2',
            operatorSessionEndReason: null,
          );
        },
      ).refresh();

      expect(presented, 'op1');
      expect(tokens.operatorToken, 'op2');
      expect(tokens.deviceRefresh, 's2');
      expect(tokens.writes, ['device', 'operator']);
    });

    test('fin de session : opérateur oublié, secret quand même enregistré, '
        'fin signalée', () async {
      tokens = FakeTokenStorage(
        accessToken: 'a1',
        deviceRefresh: 's1',
        operatorToken: 'op1',
      );
      var ended = 0;

      await build(
        refreshWithOperator: (_, _) async => (
          device: device,
          operatorToken: null,
          operatorSessionEndReason: 'credential_changed',
        ),
        onOperatorSessionEnded: () => ended++,
      ).refresh();

      expect(tokens.operatorToken, isNull);
      expect(tokens.deviceRefresh, 's2');
      expect(tokens.accessToken, 'a2');
      expect(tokens.writes, ['device', 'clear_operator']);
      expect(ended, 1);
    });

    test(
      'endOperatorSession : jeton oublié et fin signalée une fois',
      () async {
        tokens = FakeTokenStorage(accessToken: 'a1', operatorToken: 'op1');
        var ended = 0;
        final refresher = build(onOperatorSessionEnded: () => ended++);

        await refresher.endOperatorSession();
        await refresher.endOperatorSession();

        expect(tokens.operatorToken, isNull);
        expect(tokens.accessToken, 'a1');
        expect(ended, 1);
      },
    );
  });

  group('refresh', () {
    test('appareil enregistré : rotation du secret, enregistrée', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');

      await build().refresh();

      expect(calls, ['device:s1']);
      expect(tokens.deviceRefresh, 's2');
      expect(tokens.accessToken, 'a2');
      expect(tokens.writes, ['device']);
    });

    test('réponse perdue : réessai immédiat avec le même secret', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
      var attempts = 0;
      final refresher = build(
        refreshDevice: (secret) async {
          calls.add('device:$secret');
          if (attempts++ == 0) throw ConnectionException.timeout();
          return (accessToken: 'a2', deviceId: 'd1', deviceRefresh: 's2');
        },
      );

      await refresher.refresh();

      expect(calls, ['device:s1', 'device:s1']);
      expect(tokens.deviceRefresh, 's2');
    });

    test('deux réponses perdues : erreur transmise, secret gardé', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
      final refresher = build(
        refreshDevice: (_) async => throw ConnectionException(),
      );

      await expectLater(
        refresher.refresh(),
        throwsA(isA<ConnectionException>()),
      );
      expect(tokens.deviceRefresh, 's1');
      expect(tokens.writes, isEmpty);
    });

    test('appareil révoqué : levé, rien enregistré', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
      final refresher = build(
        refreshDevice: (_) async =>
            throw DeviceRevokedException(detail: 'Device is revoked.'),
      );

      await expectLater(
        refresher.refresh(),
        throwsA(isA<DeviceRevokedException>()),
      );
      expect(tokens.writes, isEmpty);
    });

    test('session historique : ancien refresh renouvelé', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');

      await build().refresh();

      expect(calls, ['legacy:r1']);
      expect(tokens.refreshToken, 'r2');
    });

    test('sans session : UnauthorizedException', () async {
      tokens = FakeTokenStorage();

      await expectLater(
        build().refresh(),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(calls, isEmpty);
    });

    test('appels concurrents : un seul renouvellement', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
      final gate = Completer<void>();
      final refresher = build(
        refreshDevice: (secret) async {
          calls.add('device:$secret');
          await gate.future;
          return (accessToken: 'a2', deviceId: 'd1', deviceRefresh: 's2');
        },
      );

      final both = Future.wait([refresher.refresh(), refresher.refresh()]);
      gate.complete();
      await both;

      expect(calls, ['device:s1']);
    });
  });

  group('upgradeLegacySession', () {
    test(
      'ancien refresh → appareil enregistré, ancien refresh oublié',
      () async {
        tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');

        await build().upgradeLegacySession();

        expect(calls, ['enroll:r1']);
        expect(tokens.deviceRefresh, 's1');
        expect(tokens.deviceId, 'd1');
        expect(tokens.refreshToken, isNull);
      },
    );

    test('déjà enregistré : aucun appel', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');

      await build().upgradeLegacySession();

      expect(calls, isEmpty);
    });

    test('compte non propriétaire (403) : ancien refresh gardé', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');
      final refresher = build(
        enrollLegacy: (_) async => throw ApiException(
          statusCode: 403,
          code: 'DEVICE_ENROLLMENT_FORBIDDEN',
          detail: 'Only the store owner can enroll a device.',
        ),
      );

      await refresher.upgradeLegacySession();

      expect(tokens.refreshToken, 'r1');
      expect(tokens.deviceRefresh, isNull);
    });

    test('ancien refresh refusé : UnauthorizedException', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');
      final refresher = build(
        enrollLegacy: (_) async => throw UnauthorizedException(
          code: 'LEGACY_REFRESH_EXPIRED',
          detail: 'Legacy refresh expired.',
        ),
      );

      await expectLater(
        refresher.upgradeLegacySession(),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test(
      'attend le renouvellement en cours : jamais deux opérations à la fois',
      () async {
        tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');
        final gate = Completer<void>();
        final refresher = build(
          refreshLegacy: (token) async {
            calls.add('legacy:$token');
            await gate.future;
            return (accessToken: 'a2', refreshToken: 'r2');
          },
        );

        final refreshing = refresher.refresh();
        final upgrading = refresher.upgradeLegacySession();
        await Future<void>.delayed(Duration.zero);
        expect(calls, ['legacy:r1']);

        gate.complete();
        await Future.wait([refreshing, upgrading]);

        // La transition part avec le refresh renouvelé, pas l'ancien.
        expect(calls, ['legacy:r1', 'enroll:r2']);
      },
    );

    test('un renouvellement pendant la transition attend son jeton', () async {
      tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');
      final gate = Completer<void>();
      final refresher = build(
        enrollLegacy: (token) async {
          calls.add('enroll:$token');
          await gate.future;
          return (accessToken: 'a3', deviceId: 'd1', deviceRefresh: 's1');
        },
      );

      final upgrading = refresher.upgradeLegacySession();
      await Future<void>.delayed(Duration.zero);
      final refreshing = refresher.refresh();
      gate.complete();
      await Future.wait([upgrading, refreshing]);

      expect(calls, ['enroll:r1']);
      expect(tokens.accessToken, 'a3');
    });
  });
}
