// `authRepositoryProvider` est auto-dispose et lu par `Auth` avec ref.read :
// il est libéré aussitôt. Ses dépendances appelées plus tard (limite hors
// ligne, événement pin_locked, PIN accepté) ne doivent pas passer par son `ref`, sinon
// UnmountedRefException et déverrouillage hors ligne impossible.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/network_providers.dart';
import 'package:mobile/core/network/session_refresher.dart';
import 'package:mobile/core/session/activity_log.dart';
import 'package:mobile/core/storage/pin_storage.dart';
import 'package:mobile/core/storage/secure_token_storage.dart';
import 'package:mobile/core/sync/offline_duration_guard.dart';
import 'package:mobile/core/time/monotonic_clock.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';
import 'package:mobile/features/members/domain/repositories/members_repository.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockGuard extends Mock implements OfflineDurationGuard {}

class _MockActivityLog extends Mock implements ActivityLog {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class _MockSecureTokenStorage extends Mock implements SecureTokenStorage {}

class _MockPinStorage extends Mock implements PinStorage {}

class _MockSessionRefresher extends Mock implements SessionRefresher {}

class _MockMonotonicClock extends Mock implements MonotonicClock {}

void main() {
  test('dépendances utilisables après la libération du provider', () async {
    final guard = _MockGuard();
    final log = _MockActivityLog();
    when(guard.isBeyondLimit).thenAnswer((_) async => true);
    when(() => log.pinLocked(any())).thenAnswer((_) async {});
    final members = _MockMembers();
    when(
      () => members.recordPinSet(
        any(),
        credentialVersion: any(named: 'credentialVersion'),
      ),
    ).thenAnswer((_) async {});
    final container = ProviderContainer(
      overrides: [
        authRemoteDataSourceProvider.overrideWithValue(
          _MockAuthRemoteDataSource(),
        ),
        secureTokenStorageProvider.overrideWithValue(_MockSecureTokenStorage()),
        pinStorageProvider.overrideWithValue(_MockPinStorage()),
        sessionRefresherProvider.overrideWithValue(_MockSessionRefresher()),
        monotonicClockProvider.overrideWithValue(_MockMonotonicClock()),
        offlineDurationGuardProvider.overrideWithValue(guard),
        activityLogProvider.overrideWithValue(log),
        membersRepositoryProvider.overrideWithValue(members),
      ],
    );
    addTearDown(container.dispose);

    final repo = container.read(authRepositoryProvider) as AuthRepositoryImpl;
    // Aucun écouteur : le provider est libéré au prochain cycle.
    await container.pump();

    expect(await repo.isOfflineTooLong(), isTrue);
    await repo.onPinLocked!('m1');
    verify(() => log.pinLocked('m1')).called(1);
    await repo.onPinAccepted!(
      const Member(
        id: 'm1',
        displayName: 'Koffi',
        role: 'cashier',
        credentialVersion: 2,
        pinSet: true,
      ),
    );
    verify(() => members.recordPinSet('m1', credentialVersion: 2)).called(1);
  });
}
