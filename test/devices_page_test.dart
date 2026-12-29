import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/features/devices/domain/entities/device.dart';
import 'package:mobile/features/devices/domain/repositories/device_repository.dart';
import 'package:mobile/features/devices/presentation/pages/devices_page.dart';
import 'package:mobile/features/devices/providers/devices_di_providers.dart';

/// Appareils du serveur en mémoire ; mot de passe attendu : `secret123`.
class _FakeDeviceRepository implements DeviceRepository {
  _FakeDeviceRepository(this.devices);

  List<Device> devices;
  final List<({String id, String token})> revoked = [];
  int stepUps = 0;
  bool rejectNextToken = false;

  @override
  Future<List<Device>> listDevices() async => devices;

  @override
  Future<StepUpToken> stepUp(String password) async {
    if (password != 'secret123') {
      throw ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        detail: 'Invalid password.',
      );
    }
    stepUps++;
    return StepUpToken(
      value: 'step-$stepUps',
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );
  }

  @override
  Future<Device> revoke(String deviceId, {required String stepUpToken}) async {
    if (rejectNextToken) {
      rejectNextToken = false;
      throw StepUpRequiredException(detail: 'Step-up authentication required.');
    }
    revoked.add((id: deviceId, token: stepUpToken));
    final device = devices.firstWhere((d) => d.id == deviceId);
    final updated = Device(
      id: device.id,
      name: device.name,
      platform: device.platform,
      appBuild: device.appBuild,
      enrolledAt: device.enrolledAt,
      isCurrent: device.isCurrent,
      revokedAt: DateTime.utc(2026, 12, 6),
      revokeReason: DeviceRevokeReason.ownerRevoked,
    );
    devices = [
      for (final d in devices)
        if (d.id == deviceId) updated else d,
    ];
    return updated;
  }

  @override
  Future<void> unenrollThisDevice() async {}
}

Device _device(
  String id,
  String name, {
  bool isCurrent = false,
  DeviceRevokeReason? reason,
}) => Device(
  id: id,
  name: name,
  platform: 'android',
  appBuild: 16,
  enrolledAt: DateTime.utc(2026, 12, 1, 9),
  lastSeenAt: DateTime.utc(2026, 12, 5, 10, 15),
  isCurrent: isCurrent,
  revokedAt: reason == null ? null : DateTime.utc(2026, 12, 4),
  revokeReason: reason,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  late _FakeDeviceRepository repo;

  setUp(() {
    repo = _FakeDeviceRepository([
      _device('d1', 'Tecno Spark 10', isCurrent: true),
      _device('d2', 'Samsung SM-A125F'),
      _device('d3', 'iPhone 12', reason: DeviceRevokeReason.refreshReuse),
    ]);
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceRepositoryProvider.overrideWithValue(repo),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const DevicesPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// « Révoquer » sur la première ligne qui le propose, puis confirmation.
  Future<void> confirmRevoke(WidgetTester tester) async {
    await tester.tap(find.text('Révoquer').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Révoquer').last);
    await tester.pumpAndSettle();
  }

  Future<void> enterPassword(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextField), password);
    // Le bouton s'active à la frame suivante.
    await tester.pump();
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
  }

  testWidgets('actifs et retirés, « Révoquer » seulement pour un autre '
      'appareil actif', (tester) async {
    await pump(tester);

    expect(find.text('Tecno Spark 10'), findsOneWidget);
    expect(find.text('Cet appareil, Android, version 16'), findsOneWidget);
    expect(find.text('Samsung SM-A125F'), findsOneWidget);
    expect(
      find.textContaining('Android, version 16, vu le 5 déc. à'),
      findsOneWidget,
    );
    expect(find.text('Révoqué par sécurité, 4 déc.'), findsOneWidget);
    expect(find.text('Révoquer'), findsOneWidget);
    expect(find.text('Retirer'), findsOneWidget);
  });

  testWidgets('révocation : mot de passe demandé, puis appareil retiré', (
    tester,
  ) async {
    await pump(tester);

    await confirmRevoke(tester);
    expect(find.text('Confirmez avec votre mot de passe'), findsOneWidget);
    await enterPassword(tester, 'secret123');

    expect(repo.revoked, [(id: 'd2', token: 'step-1')]);
    expect(find.text('Révoqué par vous, 6 déc.'), findsOneWidget);
    expect(find.text('Révoquer'), findsNothing);
  });

  testWidgets('mot de passe faux : message sous le champ, rien révoqué', (
    tester,
  ) async {
    await pump(tester);

    await confirmRevoke(tester);
    await enterPassword(tester, 'mauvais');

    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(repo.revoked, isEmpty);
  });

  testWidgets('jeton en mémoire réutilisé, redemandé s’il est refusé', (
    tester,
  ) async {
    repo.devices = [...repo.devices, _device('d4', 'Itel A70')];
    await pump(tester);

    await confirmRevoke(tester);
    await enterPassword(tester, 'secret123');

    // Le jeton en mémoire est refusé : le mot de passe est redemandé.
    repo.rejectNextToken = true;
    await confirmRevoke(tester);
    expect(find.text('Confirmez avec votre mot de passe'), findsOneWidget);
    await enterPassword(tester, 'secret123');

    expect(repo.revoked.map((r) => r.token), ['step-1', 'step-2']);
    expect(find.text('Révoquer'), findsNothing);
  });
}
