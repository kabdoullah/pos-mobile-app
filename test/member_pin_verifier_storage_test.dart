import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/data/datasources/member_pin_verifier_storage.dart';
import 'package:mobile/features/auth/domain/usecases/pin_lockout_schedule.dart';

import 'pin_storage_test.dart' show InMemorySecureStorage;

void main() {
  late InMemorySecureStorage secure;
  late MemberPinVerifierStorage storage;

  setUp(() {
    secure = InMemorySecureStorage();
    storage = MemberPinVerifierStorage(secureStorage: secure);
  });

  test('PIN correct, même version : reconnu', () async {
    await storage.save('m1', '482915', credentialVersion: 2);

    expect(
      await storage.check('m1', '482915', credentialVersion: 2),
      VerifierCheck.match,
    );
  });

  test('PIN faux : refusé', () async {
    await storage.save('m1', '482915', credentialVersion: 2);

    expect(
      await storage.check('m1', '731604', credentialVersion: 2),
      VerifierCheck.mismatch,
    );
  });

  test('version du PIN changée ailleurs : vérificateur inutilisable', () async {
    await storage.save('m1', '482915', credentialVersion: 2);

    expect(
      await storage.check('m1', '482915', credentialVersion: 3),
      VerifierCheck.unavailable,
    );
  });

  test('aucun vérificateur pour ce membre : inutilisable', () async {
    await storage.save('m1', '482915', credentialVersion: 1);

    expect(
      await storage.check('m2', '482915', credentialVersion: 1),
      VerifierCheck.unavailable,
    );
  });

  test('le PIN n’est jamais stocké en clair', () async {
    await storage.save('m1', '482915', credentialVersion: 1);

    final all = await secure.readAll();
    expect(all.values.any((v) => v.contains('482915')), isFalse);
  });

  test('barème mémorisé par membre', () async {
    const now = Duration(hours: 1);
    await storage.writeLockout(
      'm1',
      const PinLockoutState.initial().failed(now: now, count: 5),
    );

    expect((await storage.readLockout('m1')).failures, 5);
    expect((await storage.readLockout('m2')).failures, 0);
  });

  test('clearAll : vérificateurs, barèmes et membre en cache effacés, '
      'le reste gardé', () async {
    await secure.write(key: 'access_token', value: 'a');
    await storage.save('m1', '482915', credentialVersion: 1);
    await storage.save('m2', '731604', credentialVersion: 1);
    await storage.writeLockout(
      'm1',
      const PinLockoutState.initial().failed(now: Duration.zero),
    );
    await storage.writeDeviceMember('{"id":"m1"}');

    await storage.clearAll();

    expect(await secure.readAll(), {'access_token': 'a'});
  });

  test('membre de l’appareil en cache', () async {
    expect(await storage.readDeviceMember(), isNull);

    await storage.writeDeviceMember('{"id":"m1"}');

    expect(await storage.readDeviceMember(), '{"id":"m1"}');
  });
}
