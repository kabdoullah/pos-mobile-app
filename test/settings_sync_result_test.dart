import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/settings/presentation/pages/settings_page.dart';

import 'team_screens_harness.dart' show TeamCash;

class _Authenticated extends Auth {
  @override
  Future<AuthStatus> build() async =>
      const AuthAuthenticated(User(id: 'u1', phoneNumber: '+2250700000000'));
}

class _MockQueue extends Mock implements SyncQueueRepository {}

/// Synchro qui se termine toujours par [result].
class _Sync extends SyncOrchestrator {
  _Sync(this.result);

  final SyncStatus result;

  @override
  SyncStatus build() => const SyncStatusIdle();

  @override
  Future<void> syncNow({bool forceFullPull = false}) async => state = result;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Future<void> tapSync(
    WidgetTester tester, {
    required SyncStatus result,
    required int pending,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FlutterSecureStorage.setMockInitialValues({});
    final queue = _MockQueue();
    when(queue.pendingCount).thenAnswer((_) async => pending);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_Authenticated.new),
          syncOrchestratorProvider.overrideWith(() => _Sync(result)),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          syncQueueRepositoryProvider.overrideWithValue(queue),
          cashRegisterRepositoryProvider.overrideWithValue(
            TeamCash(hasPending: true),
          ),
          // Compteur affiché en retard sur la file, comme sur le téléphone
          // juste après une synchro : les ventes en cours d'envoi viennent
          // d'être remises en attente.
          pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    // Déconnexion refusée tant que la caisse n'est pas envoyée : c'est elle
    // qui propose l'envoi.
    await tester.scrollUntilVisible(find.text('Se déconnecter'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Synchroniser maintenant'));
    await tester.pumpAndSettle();
  }

  testWidgets('échec : la cause est dite, et les ventes sont en sécurité', (
    tester,
  ) async {
    await tapSync(
      tester,
      result: const SyncStatusError(
        message: ConnectionException.serverNotFoundMessage,
      ),
      pending: 2,
    );
    expect(
      find.text(
        'Serveur Ma Caisse introuvable sur ce réseau. Essayez un autre Wi-Fi '
        'ou les données mobiles. Vos ventes restent enregistrées sur ce '
        'téléphone.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('file non vide : jamais « Tout est synchronisé »', (
    tester,
  ) async {
    await tapSync(tester, result: const SyncStatusIdle(), pending: 1);
    expect(find.text('Tout est synchronisé'), findsNothing);
    expect(
      find.text(
        'Tout n’est pas encore envoyé. Vos ventes restent enregistrées sur '
        'ce téléphone.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('file vide : « Tout est synchronisé »', (tester) async {
    await tapSync(tester, result: const SyncStatusIdle(), pending: 0);
    expect(find.text('Tout est synchronisé'), findsOneWidget);
  });
}
