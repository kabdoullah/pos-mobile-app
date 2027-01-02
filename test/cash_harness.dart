import 'dart:async';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/storage/cash_count_mode_storage.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/activity/presentation/providers/activity_providers.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_count.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_movement.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session_detail.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_summary.dart';
import 'package:mobile/features/cash_register/domain/entities/denomination.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/presentation/pages/cash_register_page.dart';
import 'package:mobile/features/cash_register/presentation/pages/cash_session_detail_page.dart';
import 'package:mobile/features/cash_register/presentation/pages/cash_session_history_page.dart';
import 'package:mobile/features/cash_register/presentation/pages/close_cash_session_page.dart';
import 'package:mobile/features/cash_register/presentation/pages/open_cash_session_page.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/sales/domain/entities/margin_summary.dart';

import 'home_harness.dart' show NoAuth;
import 'permission_fixtures.dart';
import 'subscription_fixtures.dart';

/// Heure des maquettes « Caisse ».
final cashNow = DateTime(2026, 12, 27, 19, 12);

Decimal _d(int value) => Decimal.fromInt(value);

/// Caisse ouverte des maquettes : 64 000 FCFA attendus.
final openCash = CashSession(
  id: 'open',
  deviceId: 'device-1',
  status: CashSessionStatus.open,
  openingAmount: _d(30000),
  openedAt: DateTime(2026, 12, 27, 8, 2),
  syncStatus: CashSyncStatus.synced,
  serverRecalculated: false,
  openedByMemberId: 'awa',
);

/// Session clôturée [daysAgo] jours avant.
CashSession closedCash(
  int daysAgo, {
  int counted = 41200,
  int gap = 0,
  String? note,
  String? rejectionCode,
  CashSyncStatus syncStatus = CashSyncStatus.synced,
}) => CashSession(
  id: 'closed$daysAgo',
  deviceId: 'device-1',
  status: CashSessionStatus.closed,
  openingAmount: _d(30000),
  openedAt: DateTime(2026, 12, 27 - daysAgo, 8, 5),
  closedAt: DateTime(2026, 12, 27 - daysAgo, 19, 12),
  syncStatus: syncStatus,
  serverRecalculated: false,
  clientExpectedAmount: _d(counted - gap),
  countedAmount: _d(counted),
  discrepancyAmount: _d(gap),
  closingNote: note,
  rejectionCode: rejectionCode,
  openedByMemberId: 'awa',
);

/// Clôtures des maquettes, la plus récente d'abord.
final cashHistory = [
  closedCash(1),
  closedCash(2, counted: 38500, gap: -500, note: 'Monnaie rendue en trop'),
  closedCash(3, counted: 52300, gap: 200, note: 'Pourboire laissé'),
];

/// Compte de la clôture des maquettes : 63 500 FCFA.
final cashCount = CashCount.empty()
    .withQuantity(const Denomination(DenominationType.bill, 10000), 2)
    .withQuantity(const Denomination(DenominationType.bill, 5000), 5)
    .withQuantity(const Denomination(DenominationType.bill, 2000), 6)
    .withQuantity(const Denomination(DenominationType.bill, 1000), 4)
    .withQuantity(const Denomination(DenominationType.coin, 500), 3)
    .withQuantity(const Denomination(DenominationType.coin, 100), 10);

/// Caisse en mémoire : l'écriture dans drift est couverte par
/// `cash_register_repository_test.dart`.
class FakeCash extends Fake implements CashRegisterRepository {
  /// Crée la caisse.
  FakeCash({this.isOpen = true, List<CashSession>? history, this.gate})
    : history = history ?? cashHistory;

  /// Une caisse est ouverte.
  bool isOpen;

  /// Sessions clôturées.
  List<CashSession> history;

  /// Retarde les écritures tant qu'il n'est pas complété.
  final Completer<void>? gate;

  /// Écritures reçues.
  final opened = <Decimal>[];

  /// Montants comptés à la clôture, avec le commentaire.
  final closed = <(Decimal, String?)>[];

  /// Commentaires renvoyés.
  final resubmitted = <String>[];

  /// Mouvements enregistrés, le plus récent d'abord.
  final movements = <CashMovement>[
    CashMovement(
      id: 'm1',
      sessionId: 'open',
      type: CashMovementType.cashOut,
      reason: CashMovementReason.expense,
      amount: _d(2000),
      createdAt: DateTime(2026, 12, 27, 9, 20),
      syncStatus: CashSyncStatus.synced,
      note: 'sac de charbon',
    ),
  ];

  final _changes = StreamController<void>.broadcast(sync: true);

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  CashSession? get _active => isOpen ? openCash : null;

  CashSummary _summary() {
    Decimal sum(CashMovementType type) => movements
        .where((m) => m.type == type)
        .fold(Decimal.zero, (total, m) => total + m.amount);
    final cashIn = sum(CashMovementType.cashIn);
    final cashOut = sum(CashMovementType.cashOut);
    return CashSummary(
      openingAmount: _d(30000),
      cashSales: _d(36000),
      cashSalesCount: 10,
      mobileMoneySales: _d(10500),
      cashIn: cashIn,
      cashOut: cashOut,
      cashRefunds: Decimal.zero,
      rejectedCashRefunds: Decimal.zero,
      expectedAmount: _d(66000) + cashIn - cashOut,
    );
  }

  @override
  Stream<CashSession?> watchActiveSession() => _watch(() => _active);

  @override
  Future<CashSession?> getActiveSession() async => _active;

  @override
  Stream<CashSummary> watchSummary(String sessionId) => _watch(_summary);

  @override
  Stream<List<CashMovement>> watchMovements(String sessionId) =>
      _watch(() => [...movements]);

  @override
  Stream<List<CashSession>> watchLocalHistory() =>
      _watch(() => [if (isOpen) openCash, ...history]);

  @override
  Stream<CashCount?> watchCount(
    String sessionId,
    CashCountOperation operation,
  ) => Stream.value(operation == CashCountOperation.closing ? cashCount : null);

  @override
  Future<CashCount?> lastClosingCount() async => cashCount;

  @override
  Future<CashSession> openSession({
    required Decimal openingAmount,
    CashCount? openingCount,
    String? note,
  }) async {
    opened.add(openingAmount);
    await gate?.future;
    isOpen = true;
    _changes.add(null);
    return openCash;
  }

  @override
  Future<CashMovement> recordMovement({
    required String sessionId,
    required CashMovementType type,
    required CashMovementReason reason,
    required Decimal amount,
    String? note,
  }) async {
    final movement = CashMovement(
      id: 'm${movements.length + 1}',
      sessionId: sessionId,
      type: type,
      reason: reason,
      amount: amount,
      createdAt: cashNow,
      syncStatus: CashSyncStatus.pending,
      note: note,
    );
    movements.insert(0, movement);
    await gate?.future;
    _changes.add(null);
    return movement;
  }

  @override
  Future<CashSession> closeSession({
    required String sessionId,
    required Decimal countedAmount,
    CashCount? closingCount,
    String? note,
  }) async {
    closed.add((countedAmount, note));
    final expected = _summary().expectedAmount;
    // Comme en vrai : la caisse active disparaît avant la réponse.
    isOpen = false;
    _changes.add(null);
    await gate?.future;
    return openCash.copyWith(
      status: CashSessionStatus.closed,
      closedAt: clock.now(),
      clientExpectedAmount: expected,
      countedAmount: countedAmount,
      discrepancyAmount: countedAmount - expected,
      closingNote: note,
      syncStatus: CashSyncStatus.pending,
    );
  }

  @override
  Future<void> resubmitCloseWithNote(String sessionId, String note) async {
    resubmitted.add(note);
    await gate?.future;
  }

  @override
  Future<CashSessionPage> fetchRemoteHistory({String? cursor}) async =>
      CashSessionPage(
        items: [if (isOpen) openCash, ...history],
        nextCursor: 'suite',
        hasMore: true,
      );

  @override
  Future<CashSessionDetail> fetchRemoteDetail(String id) =>
      Future.error(Exception('hors ligne'));
}

class _CountMode extends Fake implements CashCountModeStorage {
  _CountMode({required this.byDenomination});

  bool byDenomination;

  @override
  Future<bool> readByDenomination() async => byDenomination;

  @override
  Future<void> writeByDenomination(bool value) async => byDenomination = value;
}

class _NoSync extends SyncOrchestrator {
  @override
  SyncStatus build() => const SyncStatusIdle();

  @override
  Future<void> syncNow({bool forceFullPull = false}) async {}
}

/// Permissions du caissier des maquettes.
const cashierPermissions = {
  AppPermission.salesCreate,
  AppPermission.salesViewOwn,
  AppPermission.cashOpen,
  AppPermission.cashClose,
};

/// Affiche les pages de caisse à partir de [location]. L'accueil est un texte.
/// À appeler dans `withClock(Clock.fixed(cashNow), …)`.
Future<GoRouter> pumpCash(
  WidgetTester tester,
  String location, {
  FakeCash? cash,
  Size size = const Size(390, 844),
  ThemeData? theme,
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1,
  bool byDenomination = true,
  bool isCashier = false,
  bool isFreePlan = false,
  bool isOnline = true,
  Auth Function()? auth,
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: Routes.home,
    routes: [
      for (final path in [
        Routes.home,
        Routes.newSale,
        Routes.inventory,
        Routes.salesHistory,
        Routes.settings,
      ])
        GoRoute(
          path: path,
          builder: (_, _) => Scaffold(body: Center(child: Text('page $path'))),
        ),
      GoRoute(
        path: Routes.cashRegister,
        builder: (_, _) => const CashRegisterPage(backLabel: 'Accueil'),
      ),
      GoRoute(
        path: Routes.cashClose,
        builder: (_, state) => CloseCashSessionPage(
          then: CloseFollowUp.fromQuery(state.uri.queryParameters['then']),
        ),
      ),
      GoRoute(
        path: Routes.cashHistory,
        builder: (_, _) => const CashSessionHistoryPage(),
      ),
      GoRoute(
        path: Routes.cashSessionDetail,
        builder: (_, state) =>
            CashSessionDetailPage(sessionId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...extra,
        if (!isFreePlan) allFeaturesOverride,
        if (isCashier)
          onlyPermissionsOverride(cashierPermissions)
        else
          allPermissionsOverride,
        authProvider.overrideWith(auth ?? NoAuth.new),
        isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
        syncOrchestratorProvider.overrideWith(_NoSync.new),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
        cashRegisterRepositoryProvider.overrideWithValue(cash ?? FakeCash()),
        cashCountModeStorageProvider.overrideWithValue(
          _CountMode(byDenomination: byDenomination),
        ),
        memberDisplayNameProvider.overrideWith((ref, id) async => 'Awa'),
        dailySummaryProvider.overrideWith(
          (ref) => Stream.value((
            saleCount: isCashier ? 4 : 13,
            totalAmount: _d(isCashier ? 12000 : 46500),
            cashTotal: _d(isCashier ? 9000 : 36000),
            mobileMoneyTotal: _d(isCashier ? 3000 : 10500),
            refundTotal: Decimal.zero,
          )),
        ),
        todayMarginSummaryProvider.overrideWith(
          (ref) => Stream.value(
            MarginSummary(
              revenue: _d(46500),
              coveredRevenue: _d(46500),
              cost: _d(36360),
              hasUnknownCost: false,
            ),
          ),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: (theme ?? AppTheme.light()).copyWith(platform: platform),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (location == 'open') {
    unawaited(
      showOpenCashSession(tester.element(find.text('page ${Routes.home}'))),
    );
  } else if (location != Routes.home) {
    unawaited(router.push(location));
  }
  await tester.pumpAndSettle();
  return router;
}

/// Compte 63 500 FCFA, coupure par coupure, sur la page de clôture.
Future<void> enterCount(WidgetTester tester, {int bills10000 = 2}) async {
  for (final (label, quantity) in [
    ('Nombre de billets de 10 000', bills10000),
    ('Nombre de billets de 5 000', 5),
    ('Nombre de billets de 2 000', 6),
    ('Nombre de billets de 1 000', 4),
    ('Nombre de pièces de 500', 3),
    ('Nombre de pièces de 100', 10),
  ]) {
    final field = find.descendant(
      of: find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.label?.replaceAll(RegExp(r'\s'), ' ') == label,
      ),
      matching: find.byType(TextField),
    );
    await tester.scrollUntilVisible(
      field,
      60,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.enterText(field, '$quantity');
    await tester.pump();
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Appuie deux fois sur le [button] principal avant toute reconstruction.
void pressTwice(WidgetTester tester, Finder button) {
  final onPressed = tester.widget<PrimaryButton>(button).onPressed!;
  onPressed();
  onPressed();
}
