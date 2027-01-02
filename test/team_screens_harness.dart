import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/features/activity/domain/entities/activity_item.dart';
import 'package:mobile/features/activity/domain/entities/review_operation.dart';
import 'package:mobile/features/activity/domain/repositories/activity_repository.dart';
import 'package:mobile/features/activity/presentation/pages/activity_page.dart';
import 'package:mobile/features/activity/presentation/pages/operations_to_review_page.dart';
import 'package:mobile/features/activity/providers/activity_di_providers.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/widgets/require_permission.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/devices/domain/entities/device.dart';
import 'package:mobile/features/devices/domain/repositories/device_repository.dart';
import 'package:mobile/features/devices/presentation/pages/devices_page.dart';
import 'package:mobile/features/devices/providers/devices_di_providers.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/domain/repositories/members_repository.dart';
import 'package:mobile/features/members/presentation/pages/member_detail_page.dart';
import 'package:mobile/features/members/presentation/pages/team_page.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';
import 'package:mobile/features/settings/presentation/pages/rejected_operations_page.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';

import 'cash_harness.dart' show FakeCash;
import 'permission_fixtures.dart';
import 'subscription_fixtures.dart';
import 'team_fixtures.dart' show teamMember, todayStats;

/// Heure des maquettes « Équipe ».
final teamNow = DateTime(2026, 12, 27, 11, 50);

/// Équipe des maquettes.
List<StoreMember> mockTeam() => [
  teamMember('awa', 'Awa', role: MemberRole.owner),
  teamMember('koffi', 'Koffi'),
  teamMember('mariam', 'Mariam', role: MemberRole.manager, pinSet: false),
];

/// Membres du serveur en mémoire. [gate] retient les écritures.
class FakeMembers implements MembersRepository {
  /// Crée le dépôt.
  FakeMembers([List<StoreMember>? members]) : members = members ?? mockTeam();

  /// Membres.
  List<StoreMember> members;

  /// Écritures reçues, dans l'ordre.
  final writes = <String>[];

  /// Retient les écritures jusqu'à la fin de ce futur.
  Future<void>? gate;

  /// Erreur de la prochaine écriture.
  Object? error;

  Future<void> _write(String name) async {
    writes.add(name);
    await gate;
    if (error case final e?) {
      error = null;
      throw e;
    }
  }

  ActivationCode _code(String id) => ActivationCode(
    memberId: id,
    code: '4827193${writes.length + 5}',
    expiresAt: DateTime(2026, 12, 28, 11, 50),
  );

  @override
  Future<(StoreMember, ActivationCode)> createMember({
    required String displayName,
    required MemberRole role,
    required String stepUpToken,
  }) async {
    await _write('create $displayName ${role.key}');
    final member = teamMember(
      'new${writes.length}',
      displayName,
      role: role,
      pinSet: false,
    );
    members = [...members, member];
    return (member, _code(member.id));
  }

  @override
  Future<ActivationCode> resetPin(
    String memberId, {
    required String stepUpToken,
  }) async {
    await _write('reset $memberId');
    return _code(memberId);
  }

  @override
  Future<StoreMember> updateMember(
    String memberId, {
    required String stepUpToken,
    String? displayName,
    MemberRole? role,
    bool? isActive,
  }) async {
    await _write('update $memberId $displayName ${role?.key} $isActive');
    final old = members.firstWhere((m) => m.id == memberId);
    final updated = teamMember(
      memberId,
      displayName ?? old.displayName,
      role: role ?? old.role,
      isActive: isActive ?? old.isActive,
      pinSet: old.pinSet,
      reason: isActive == false ? MemberDisabledReason.manual : null,
    );
    members = [for (final m in members) m.id == memberId ? updated : m];
    return updated;
  }

  @override
  Future<List<StoreMember>> listMembers() async => members;

  @override
  Future<void> recordPinSet(
    String id, {
    required int credentialVersion,
  }) async {}

  @override
  Future<List<StoreMember>> localMembers() async => members;

  @override
  Future<StoreMember?> findLocal(String id) async =>
      members.where((m) => m.id == id).firstOrNull;

  @override
  Stream<List<StoreMember>> watchActiveMembers() =>
      Stream.value([...members.where((m) => m.isActive)]);
}

/// Appareils du serveur en mémoire ; mot de passe attendu : `secret123`.
class FakeDevices implements DeviceRepository {
  /// Crée le dépôt.
  FakeDevices({this.error});

  /// Erreur de lecture.
  Object? error;

  /// Retient les révocations et le retrait.
  Future<void>? gate;

  /// Mots de passe vérifiés.
  int stepUps = 0;

  /// Écritures reçues.
  final writes = <String>[];

  /// Appareils des maquettes.
  List<Device> devices = [
    Device(
      id: 'd1',
      name: 'Samsung Galaxy A15',
      platform: 'android',
      appBuild: 17,
      enrolledAt: DateTime(2026, 11),
      lastSeenAt: DateTime(2026, 12, 27, 11, 50),
      isCurrent: true,
    ),
    Device(
      id: 'd2',
      name: 'Tecno Spark 20',
      platform: 'android',
      appBuild: 17,
      enrolledAt: DateTime(2026, 11),
      lastSeenAt: DateTime(2026, 12, 27, 11, 41),
      isCurrent: false,
    ),
    Device(
      id: 'd3',
      name: 'Itel A60',
      platform: 'android',
      appBuild: 15,
      enrolledAt: DateTime(2026, 10),
      isCurrent: false,
      revokedAt: DateTime(2026, 11, 12),
      revokeReason: DeviceRevokeReason.unenrolled,
    ),
  ];

  @override
  Future<List<Device>> listDevices() async {
    if (error case final e?) throw e;
    return devices;
  }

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
    // L'heure du test est fixe : le jeton reste valable.
    return StepUpToken(value: 'jeton', expiresAt: DateTime(2100));
  }

  @override
  Future<Device> revoke(String deviceId, {required String stepUpToken}) async {
    writes.add('revoke $deviceId');
    await gate;
    final old = devices.firstWhere((d) => d.id == deviceId);
    final updated = Device(
      id: old.id,
      name: old.name,
      platform: old.platform,
      appBuild: old.appBuild,
      enrolledAt: old.enrolledAt,
      isCurrent: old.isCurrent,
      revokedAt: teamNow,
      revokeReason: DeviceRevokeReason.ownerRevoked,
    );
    devices = [for (final d in devices) d.id == deviceId ? updated : d];
    return updated;
  }

  @override
  Future<void> unenrollThisDevice() async {
    writes.add('unenroll');
    await gate;
  }
}

/// Journal des maquettes, du plus récent au plus ancien.
List<ActivityItem> mockActivity() {
  ActivityItem item(
    ActivityKind kind,
    int hour,
    int minute, {
    String member = 'awa',
    int? amount,
    String? eventType,
    bool toReview = false,
    Map<String, Object?> details = const {},
  }) => ActivityItem(
    kind: kind,
    id: '${kind.key}-$hour$minute',
    memberId: member,
    at: DateTime(2026, 12, 27, hour, minute),
    amount: amount == null ? null : Decimal.fromInt(amount),
    eventType: eventType,
    toReview: toReview,
    details: details,
  );
  return [
    item(
      ActivityKind.sale,
      11,
      42,
      amount: 9000,
      details: {'receipt_number': 13},
    ),
    item(
      ActivityKind.sale,
      11,
      41,
      member: 'koffi',
      amount: 1700,
      details: {'receipt_number': 12},
    ),
    item(
      ActivityKind.saleReturn,
      10,
      15,
      amount: 300,
      details: {'return_number': 1},
    ),
    item(
      ActivityKind.cashMovement,
      9,
      20,
      amount: 2000,
      details: {'type': 'cash_out'},
    ),
    item(ActivityKind.cashOpen, 8, 2, amount: 30000),
  ];
}

/// Opérations à vérifier des maquettes.
List<ReviewOperation> mockReview() => [
  for (final (kind, amount, hour, minute) in [
    (ReviewOperationKind.sale, 1200, 17, 20),
    (ReviewOperationKind.cashClose, 41200, 19, 12),
  ])
    ReviewOperation(
      kind: kind,
      id: kind.key,
      memberId: 'koffi',
      createdAt: DateTime(2026, 12, 26, hour, minute),
      receivedAt: DateTime(2026, 12, 27, 8, 4),
      amount: Decimal.fromInt(amount),
    ),
];

/// Activité du serveur en mémoire.
class FakeActivity implements ActivityRepository {
  /// Crée le dépôt.
  FakeActivity({List<ActivityItem>? items, List<ReviewOperation>? review})
    : items = items ?? mockActivity(),
      review = review ?? const [];

  /// Lignes du journal.
  List<ActivityItem> items;

  /// Opérations à vérifier.
  List<ReviewOperation> review;

  /// Demandes reçues.
  final queries = <ActivityQuery>[];

  @override
  Future<ActivityFeedPage> activity(
    ActivityQuery query, {
    String? cursor,
    int limit = 50,
  }) async {
    queries.add(query);
    return ActivityFeedPage(
      items: [
        for (final item in items)
          if (query.memberId == null || item.memberId == query.memberId)
            if (query.kinds.isEmpty || query.kinds.contains(item.kind)) item,
      ].take(limit).toList(),
    );
  }

  @override
  Future<ReviewPage> operationsToReview({
    String? cursor,
    int limit = 50,
  }) async => ReviewPage(items: review);
}

/// Caisse vue par la déconnexion.
class TeamCash extends FakeCash {
  /// Crée la caisse, fermée par défaut.
  TeamCash({super.isOpen = false, this.hasPending = false});

  /// Des opérations de caisse attendent l'envoi.
  final bool hasPending;

  @override
  Future<bool> hasCloseAwaitingNote() async => false;

  @override
  Future<bool> hasPendingCashOperations() async => hasPending;
}

class _Sales extends Mock implements SalesRepository {}

/// File d'envoi avec [pending] entrées en attente.
class FakeQueue extends Mock implements SyncQueueRepository {
  /// Crée la file.
  FakeQueue(this.pending);

  /// Entrées à envoyer.
  int pending;

  @override
  Future<int> pendingCount() async => pending;

  @override
  Stream<int> watchPendingCount() => Stream.value(pending);
}

/// Session sans utilisateur, qui compte les retraits de cet appareil.
class RemovalAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthUnauthenticated();

  @override
  Future<void> removeThisDevice() =>
      ref.read(deviceRepositoryProvider).unenrollThisDevice();
}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique Chez Awa', isSubjectToVat: false);
}

/// Affiche les pages de la P10 à partir de [location], par-dessus une page
/// « Paramètres » en texte. À appeler dans `withClock(Clock.fixed(teamNow), …)`.
Future<GoRouter> pumpTeam(
  WidgetTester tester,
  String location, {
  FakeMembers? members,
  FakeDevices? devices,
  FakeActivity? activity,
  FakeQueue? queue,
  TeamCash? cash,
  List<RejectedOperation> rejected = const [],
  Size size = const Size(390, 844),
  ThemeData? theme,
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1,
  bool isOnline = true,
  bool isFreePlan = false,
  Override? permissions,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final sales = _Sales();
  when(
    () => sales.watchTodayStats(performedBy: any(named: 'performedBy')),
  ).thenAnswer(
    (inv) => Stream.value(switch (inv.namedArguments[#performedBy]) {
      'awa' => todayStats(8, 28300),
      'koffi' => todayStats(5, 18200),
      _ => todayStats(0, 0),
    }),
  );
  final router = GoRouter(
    initialLocation: Routes.settings,
    routes: [
      for (final path in [
        Routes.home,
        Routes.newSale,
        Routes.inventory,
        Routes.salesHistory,
        Routes.settings,
        Routes.cashClose,
        Routes.cashRegister,
        Routes.syncStatus,
        Routes.subscription,
      ])
        GoRoute(
          path: path,
          builder: (_, _) => Scaffold(body: Center(child: Text('page $path'))),
        ),
      GoRoute(path: Routes.team, builder: (_, _) => const TeamPage()),
      GoRoute(
        path: Routes.teamMember,
        builder: (_, state) =>
            MemberDetailPage(memberId: state.uri.queryParameters['id']!),
      ),
      GoRoute(path: Routes.devices, builder: (_, _) => const DevicesPage()),
      GoRoute(
        path: Routes.activity,
        builder: (_, state) =>
            ActivityPage(memberId: state.uri.queryParameters['member']),
      ),
      GoRoute(
        path: Routes.operationsToReview,
        builder: (_, _) => const OperationsToReviewPage(),
      ),
      GoRoute(
        path: Routes.rejectedOperations,
        builder: (_, _) => const RejectedOperationsPage(),
      ),
      GoRoute(path: '/no-access', builder: (_, _) => const NoAccessView()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        if (!isFreePlan) allFeaturesOverride,
        permissions ?? allPermissionsOverride,
        authProvider.overrideWith(RemovalAuth.new),
        storeConfigProvider.overrideWith(_Store.new),
        isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
        todayProvider.overrideWithValue(teamNow),
        membersRepositoryProvider.overrideWithValue(members ?? FakeMembers()),
        deviceRepositoryProvider.overrideWithValue(devices ?? FakeDevices()),
        activityRepositoryProvider.overrideWithValue(
          activity ?? FakeActivity(),
        ),
        salesRepositoryProvider.overrideWithValue(sales),
        cashRegisterRepositoryProvider.overrideWithValue(cash ?? TeamCash()),
        syncQueueRepositoryProvider.overrideWithValue(queue ?? FakeQueue(0)),
        rejectedOperationsProvider.overrideWith(
          (ref) => Stream.value(rejected),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: (theme ?? AppTheme.light()).copyWith(platform: platform),
        // Comme dans l'app, où l'accueil suit la connexion en permanence.
        builder: (context, child) => Consumer(
          builder: (context, ref, _) {
            ref.watch(isOnlineProvider);
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            );
          },
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (location != Routes.settings) unawaited(router.push(location));
  await tester.pumpAndSettle();
  return router;
}

/// Appuie sur [label] puis laisse la feuille suivante s'ouvrir. Le bouton
/// tourne derrière elle : `pumpAndSettle` n'en finirait pas.
Future<void> tapAndOpen(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Saisit le mot de passe du compte et confirme.
Future<void> enterPassword(
  WidgetTester tester, [
  String password = 'secret123',
]) async {
  await tester.enterText(find.byType(TextField).last, password);
  await tester.pump();
  await tester.tap(find.text('Confirmer'));
  await tester.pumpAndSettle();
}
