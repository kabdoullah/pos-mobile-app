import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/refresh_interceptor.dart';
import 'package:mobile/core/session/roster.dart';
import 'package:mobile/core/sync/device_sequence.dart';
import 'package:mobile/database/app_database.dart';
import 'package:mobile/features/auth/data/datasources/member_pin_verifier_storage.dart';
import 'package:mobile/features/auth/data/repositories/roster_store_impl.dart';

import 'network_fake_token_storage.dart';

Map<String, Object?> _member(
  String id, {
  String role = 'cashier',
  bool active = true,
  int credentialVersion = 1,
}) => {
  'id': id,
  'display_name': 'Membre $id',
  'role': role,
  'is_active': active,
  'disabled_reason': active ? null : 'manual',
  'credential_version': credentialVersion,
  'pin_set': true,
};

/// Profil en cache du membre de l'appareil (`MemberDto`, avec permissions).
Map<String, Object?> _cached(
  String id, {
  String role = 'cashier',
  int credentialVersion = 1,
}) => {
  ..._member(id, role: role, credentialVersion: credentialVersion),
  'permissions': ['sales.create'],
};

void main() {
  late AppDatabase db;
  late FakeTokenStorage tokens;
  late List<SessionEndReason> ended;
  late RosterStoreImpl store;
  const storage = FlutterSecureStorage();

  Future<void> deviceMember(Map<String, Object?> json) => storage.write(
    key: 'device_member',
    value: jsonEncode(
      {...json}
        ..remove('is_active')
        ..remove('disabled_reason'),
    ),
  );

  Future<void> apply(int version, List<Map<String, Object?>> members) =>
      store.apply(
        RosterDelta.fromJson({'roster_version': version, 'members': members})!,
      );

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'pin:m1': 'verifier-1',
      'pin:m2': 'verifier-2',
    });
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tokens = FakeTokenStorage(operatorToken: 'op')..deviceId = 'dev-1';
    ended = [];
    store = RosterStoreImpl(
      db: db,
      tokenStorage: tokens,
      verifiers: MemberPinVerifierStorage(),
      onSessionEnded: ended.add,
    );
  });
  tearDown(() => db.close());

  test('miroir rempli, version enregistrée après', () async {
    await apply(4, [_member('m1'), _member('m2', role: 'manager')]);

    final rows = await db.select(db.members).get();
    expect(rows.map((m) => m.id), unorderedEquals(['m1', 'm2']));
    expect(await DeviceSequence(db).rosterVersion('dev-1'), 4);
    expect(ended, isEmpty);
  });

  test('membre de l’appareil désactivé : vérificateur effacé, session '
      'terminée', () async {
    await deviceMember(_cached('m1'));
    await apply(1, [_member('m1')]);

    await apply(2, [_member('m1', active: false)]);

    expect(await storage.read(key: 'pin:m1'), isNull);
    expect(await storage.read(key: 'pin:m2'), 'verifier-2');
    expect(tokens.operatorToken, isNull);
    expect(ended, [SessionEndReason.operatorEnded]);
  });

  test('PIN changé sur un autre appareil : vérificateur effacé', () async {
    await apply(1, [_member('m2')]);

    await apply(2, [_member('m2', credentialVersion: 2)]);

    expect(await storage.read(key: 'pin:m2'), isNull);
    expect(ended, isEmpty);
  });

  test('rôle du membre de l’appareil changé : permissions relues', () async {
    await deviceMember(_cached('m1'));

    await apply(3, [_member('m1', role: 'manager')]);

    expect(ended, [SessionEndReason.permissionsChanged]);
    expect(tokens.operatorToken, 'op');
    final cached =
        jsonDecode((await storage.read(key: 'device_member'))!) as Map;
    expect(cached['role'], 'manager');
  });

  test('delta sans changement de rôle (le roster ne porte pas les '
      'permissions) : permissions en cache gardées, rien signalé', () async {
    await deviceMember(_cached('m1'));

    await apply(4, [_member('m1')]);

    expect(ended, isEmpty);
    final cached =
        jsonDecode((await storage.read(key: 'device_member'))!) as Map;
    expect(cached['permissions'], ['sales.create']);
  });

  test('PIN changé sur cet appareil (profil déjà à jour) : vérificateur '
      'gardé, session continue', () async {
    await apply(1, [_member('m1')]);
    await deviceMember(_cached('m1', credentialVersion: 2));

    await apply(2, [_member('m1', credentialVersion: 2)]);

    expect(await storage.read(key: 'pin:m1'), 'verifier-1');
    expect(ended, isEmpty);
  });

  test('rôle d’un autre membre changé : vérificateur effacé (permissions '
      'hors ligne périmées)', () async {
    await apply(1, [_member('m2')]);

    await apply(2, [_member('m2', role: 'manager')]);

    expect(await storage.read(key: 'pin:m2'), isNull);
    expect(ended, isEmpty);
  });

  test('delta sans version : ignoré', () {
    expect(RosterDelta.fromJson({'members': <Object>[]}), isNull);
    expect(RosterDelta.fromJson(null), isNull);
  });
}
