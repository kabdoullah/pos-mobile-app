import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/network_providers.dart';
import 'package:mobile/core/network/token_storage.dart';
import 'package:mobile/core/sync/pull_service.dart';
import 'package:mobile/core/sync/push_service.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/core/sync/sync_remote_datasource.dart';
import 'package:mobile/database/app_database.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/database/database_provider.dart';
import 'package:mobile/core/sync/cash_session_restore.dart';
import 'package:mobile/core/sync/sync_providers.dart';

class MockPushService extends Mock implements PushService {}

class _MockSyncRemote extends Mock implements SyncRemoteDataSource {}

class MockPullService extends Mock implements PullService {}

class MockTokenStorage extends Mock implements TokenStorage {}

class MockCashRestorer extends Mock implements CashSessionRestorer {}

/// syncNow() ne s'exécute que pour une session authentifiée.
class _AuthenticatedAuth extends Auth {
  @override
  Future<AuthStatus> build() async =>
      const AuthAuthenticated(User(id: 'u1', phoneNumber: '+2250700000000'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SyncOrchestrator', () {
    late MockPushService mockPushService;
    late MockPullService mockPullService;
    late MockCashRestorer mockRestorer;

    setUp(() {
      mockPushService = MockPushService();
      mockPullService = MockPullService();
      mockRestorer = MockCashRestorer();
      when(() => mockRestorer.restore()).thenAnswer((_) async {});

      when(
        () => mockPushService.pushPendingOperations(),
      ).thenAnswer((_) async => {});
      when(
        () => mockPushService.pushPendingCategoryChanges(),
      ).thenAnswer((_) async => {});
      when(
        () => mockPushService.pushPendingProductChanges(),
      ).thenAnswer((_) async => {});
      when(
        () => mockPullService.pullChanges(
          forceFullPull: any(named: 'forceFullPull'),
        ),
      ).thenAnswer((_) async {});
    });

    /// Container authentifié ; pas de store id dans le token, donc la garde
    /// de changement de boutique ne fait rien.
    Future<ProviderContainer> makeContainer({PushService? push}) async {
      final tokenStorage = MockTokenStorage();
      when(tokenStorage.getStoreId).thenAnswer((_) async => null);
      final db = AppDatabase.forTesting(NativeDatabase.memory());

      final container = ProviderContainer(
        overrides: [
          pushServiceProvider.overrideWithValue(push ?? mockPushService),
          pullServiceProvider.overrideWithValue(mockPullService),
          cashSessionRestorerProvider.overrideWithValue(mockRestorer),
          isOnlineProvider.overrideWith(
            (_) => Stream.value(true).asBroadcastStream(),
          ),
          authProvider.overrideWith(_AuthenticatedAuth.new),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      await container.read(authProvider.future);
      return container;
    }

    test('syncNow when called twice concurrently ignores second call', () async {
      when(() => mockPushService.pushPendingOperations()).thenAnswer(
        (_) => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      final container = await makeContainer();
      final orchestrator = container.read(syncOrchestratorProvider.notifier);

      // Appelle syncNow deux fois sans attendre
      final first = orchestrator.syncNow();
      unawaited(orchestrator.syncNow());

      // Attend la fin de la première synchro (pas de délai fixe : sous
      // charge, elle peut dépasser 200 ms et le container serait libéré
      // avant sa fin).
      await first;

      // Vérifie que pushPendingOperations n'a été appelé qu'une fois (le second
      // appel a été ignoré)
      verify(() => mockPushService.pushPendingOperations()).called(1);
    });

    test('syncNow calls push before pull (operations in creation order, '
        'categories, products, then pull)', () async {
      final callOrder = <String>[];

      when(
        () => mockPushService.pushPendingOperations(),
      ).thenAnswer((_) async => callOrder.add('pushOperations'));
      when(() => mockPushService.pushPendingCategoryChanges()).thenAnswer((
        _,
      ) async {
        callOrder.add('pushCategories');
      });
      when(() => mockPushService.pushPendingProductChanges()).thenAnswer((
        _,
      ) async {
        callOrder.add('pushProducts');
      });
      when(
        () => mockPullService.pullChanges(
          forceFullPull: any(named: 'forceFullPull'),
        ),
      ).thenAnswer((_) async {
        callOrder.add('pull');
      });

      final container = await makeContainer();
      await container.read(syncOrchestratorProvider.notifier).syncNow();

      // Opérations (ventes, retours, caisse) dans l'ordre de création ;
      // catégories avant produits : le serveur refuse un produit dont la
      // catégorie lui est inconnue.
      expect(
        callOrder,
        equals(['pushOperations', 'pushCategories', 'pushProducts', 'pull']),
      );
    });

    // Le test de synchro déclenchée par la connectivité est omis à cause du
    // timing complexe de ref.listen dans build(). Les tests manuels confirment
    // que l'anti-rebond fonctionne comme prévu (voir adr/0005-sync-hybrid.md).

    test(
      'syncNow updates state to SyncStatusSyncing then SyncStatusIdle',
      () async {
        // Surcharge les mocks avec un délai pour être sûr de voir l'état de
        // synchro
        when(() => mockPushService.pushPendingOperations()).thenAnswer(
          (_) => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        final container = await makeContainer();
        final orchestrator = container.read(syncOrchestratorProvider.notifier);

        // Inactif au départ
        expect(container.read(syncOrchestratorProvider), isA<SyncStatusIdle>());

        // Appelle syncNow (sans attendre tout de suite)
        final syncFuture = orchestrator.syncNow();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        // Doit être en cours de synchro
        expect(
          container.read(syncOrchestratorProvider),
          isA<SyncStatusSyncing>(),
        );

        // Attend la fin
        await syncFuture;

        // Doit être de nouveau inactif avec lastSyncAt renseigné
        final finalState = container.read(syncOrchestratorProvider);
        expect(finalState, isA<SyncStatusIdle>());
        expect((finalState as SyncStatusIdle).lastSyncAt, isNotNull);
      },
    );

    test('lancement et pull complet : sessions de caisse restaurées ; un '
        'échec ne fait pas échouer la synchro et est réessayé', () async {
      final container = await makeContainer();
      final orchestrator = container.read(syncOrchestratorProvider.notifier);

      // Première synchro du lancement : restauration une fois, puis plus
      // pour une synchro ordinaire.
      await orchestrator.syncNow();
      verify(() => mockRestorer.restore()).called(1);
      await orchestrator.syncNow();
      verifyNever(() => mockRestorer.restore());

      when(() => mockRestorer.restore()).thenThrow(Exception('offline'));
      await orchestrator.syncNow(forceFullPull: true);
      verify(() => mockRestorer.restore()).called(1);
      expect(container.read(syncOrchestratorProvider), isA<SyncStatusIdle>());

      // Synchro suivante (pas un pull complet) : nouvel essai, réussi.
      when(() => mockRestorer.restore()).thenAnswer((_) async {});
      await orchestrator.syncNow();
      verify(() => mockRestorer.restore()).called(1);

      // Puis plus rien à restaurer.
      await orchestrator.syncNow();
      verifyNever(() => mockRestorer.restore());
    });

    test('syncNow on error sets SyncStatusError', () async {
      final errorMockPushService = MockPushService();
      when(
        errorMockPushService.pushPendingOperations,
      ).thenThrow(Exception('Network error'));
      when(
        errorMockPushService.pushPendingCategoryChanges,
      ).thenAnswer((_) async => {});
      when(
        errorMockPushService.pushPendingProductChanges,
      ).thenAnswer((_) async => {});

      final container = await makeContainer(push: errorMockPushService);
      await container.read(syncOrchestratorProvider.notifier).syncNow();

      expect(container.read(syncOrchestratorProvider), isA<SyncStatusError>());
    });

    test(
      'un échec après un succès garde la dernière synchro réussie',
      () async {
        final container = await makeContainer();
        final orchestrator = container.read(syncOrchestratorProvider.notifier);

        await orchestrator.syncNow();
        final success = container.read(syncOrchestratorProvider);
        expect(success, isA<SyncStatusIdle>());
        final lastSyncAt = (success as SyncStatusIdle).lastSyncAt;
        expect(lastSyncAt, isNotNull);

        when(
          mockPushService.pushPendingOperations,
        ).thenThrow(Exception('réseau'));
        await orchestrator.syncNow();

        final error = container.read(syncOrchestratorProvider);
        expect(error, isA<SyncStatusError>());
        expect((error as SyncStatusError).lastSyncAt, lastSyncAt);
        expect(error.failedAt, isNotNull);
      },
    );

    test(
      'syncNow purges synced entries older than 7 days after success',
      () async {
        final container = await makeContainer();
        final db = container.read(databaseProvider);
        final old = DateTime.now().subtract(const Duration(days: 8));
        final recent = DateTime.now().subtract(const Duration(days: 1));
        Future<void> insert(String id, String status, DateTime createdAt) => db
            .into(db.syncQueue)
            .insert(
              SyncQueueCompanion.insert(
                entityType: 'sale',
                entityId: id,
                payload: '{}',
                status: Value(status),
                createdAt: createdAt,
              ),
            );
        await insert('old-synced', 'synced', old);
        await insert('recent-synced', 'synced', recent);
        await insert('old-pending', 'pending', old);

        await container.read(syncOrchestratorProvider.notifier).syncNow();

        final remaining = await db.select(db.syncQueue).get();
        expect(
          remaining.map((e) => e.entityId),
          unorderedEquals(['recent-synced', 'old-pending']),
        );
      },
    );

    test('serveur introuvable : la synchro échoue et dit pourquoi, la date de '
        'dernière synchro ne bouge pas (N-1)', () async {
      final container = await makeContainer();
      final orchestrator = container.read(syncOrchestratorProvider.notifier);
      await orchestrator.syncNow();
      final lastSyncAt =
          (container.read(syncOrchestratorProvider) as SyncStatusIdle)
              .lastSyncAt;

      // Vrai service de récupération : c'est lui qui avalait l'erreur.
      final remote = _MockSyncRemote();
      when(
        () => remote.getChanges(
          since: any(named: 'since'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/sync/changes'),
          type: DioExceptionType.connectionError,
          error: const SocketException('Failed host lookup: x'),
        ),
      );
      final db = container.read(databaseProvider);
      final pull = PullService(
        remoteDataSource: remote,
        db: db,
        queueRepository: SyncQueueRepository(db: db),
      );
      when(
        () => mockPullService.pullChanges(
          forceFullPull: any(named: 'forceFullPull'),
        ),
      ).thenAnswer((_) => pull.pullChanges());

      await orchestrator.syncNow();

      final status = container.read(syncOrchestratorProvider);
      expect(status, isA<SyncStatusError>());
      expect(
        (status as SyncStatusError).message,
        contains('introuvable sur ce réseau'),
      );
      expect(status.lastSyncAt, lastSyncAt);
    });

    group('demande pendant une synchro (N-2)', () {
      late Completer<void> pulling;
      late int pushes;

      setUp(() {
        pulling = Completer<void>();
        pushes = 0;
        when(
          () => mockPushService.pushPendingOperations(),
        ).thenAnswer((_) async => pushes++);
      });

      /// Bloque la première récupération jusqu'à [pulling].
      void holdPull() => when(
        () => mockPullService.pullChanges(
          forceFullPull: any(named: 'forceFullPull'),
        ),
      ).thenAnswer((_) => pulling.future);

      test('file déjà lue : un seul nouvel envoi suit', () async {
        holdPull();
        final container = await makeContainer();
        final orchestrator = container.read(syncOrchestratorProvider.notifier);
        final first = orchestrator.syncNow();
        await untilCalled(
          () => mockPullService.pullChanges(
            forceFullPull: any(named: 'forceFullPull'),
          ),
        );

        // Trois ventes pendant la récupération.
        await orchestrator.syncNow();
        await orchestrator.syncNow();
        await orchestrator.syncNow();
        expect(pushes, 1, reason: 'jamais deux envois en même temps');

        pulling.complete();
        await first;
        expect(pushes, 2);
        expect(container.read(syncOrchestratorProvider), isA<SyncStatusIdle>());
      });

      test('récupération complète demandée : elle a bien lieu', () async {
        holdPull();
        final container = await makeContainer();
        final orchestrator = container.read(syncOrchestratorProvider.notifier);
        final first = orchestrator.syncNow();
        await untilCalled(
          () => mockPullService.pullChanges(
            forceFullPull: any(named: 'forceFullPull'),
          ),
        );

        await orchestrator.syncNow(forceFullPull: true);
        pulling.complete();
        await first;

        verify(
          () => mockPullService.pullChanges(forceFullPull: true),
        ).called(1);
      });

      test('synchro en échec : pas de relance immédiate', () async {
        holdPull();
        final container = await makeContainer();
        final orchestrator = container.read(syncOrchestratorProvider.notifier);
        final first = orchestrator.syncNow();
        await untilCalled(
          () => mockPullService.pullChanges(
            forceFullPull: any(named: 'forceFullPull'),
          ),
        );

        await orchestrator.syncNow();
        pulling.completeError(ConnectionException());
        await first;

        expect(pushes, 1);
        expect(
          container.read(syncOrchestratorProvider),
          isA<SyncStatusError>(),
        );
      });
    });

    test('syncNow is skipped while not authenticated', () async {
      final container = await makeContainer();
      container.read(authProvider.notifier).state = const AsyncData(
        AuthPinRequired(),
      );

      await container.read(syncOrchestratorProvider.notifier).syncNow();

      verifyNever(() => mockPushService.pushPendingOperations());
    });
  });
}
