import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme/app_colors.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_count.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_movement.dart';
import 'package:mobile/features/cash_register/domain/entities/denomination.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session_detail.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_summary.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/presentation/pages/cash_register_page.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_register_providers.dart';
import 'package:mobile/features/cash_register/presentation/pages/cash_session_detail_page.dart';
import 'package:mobile/features/cash_register/presentation/pages/cash_session_history_page.dart';
import 'package:mobile/features/cash_register/presentation/pages/close_cash_session_page.dart';
import 'package:mobile/features/cash_register/presentation/widgets/cash_movement_tile.dart';
import 'package:mobile/features/cash_register/presentation/widgets/discrepancy.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/home/presentation/pages/home_page.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/sales/domain/entities/margin_summary.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mobile/core/storage/cash_count_mode_storage.dart';

import 'subscription_fixtures.dart';
import 'permission_fixtures.dart';

/// Mode de comptage en mémoire (le stockage sécurisé n'existe pas en test).
class _MemoryCountMode extends Fake implements CashCountModeStorage {
  _MemoryCountMode({required this.byDenomination});

  bool byDenomination;

  @override
  Future<bool> readByDenomination() async => byDenomination;

  @override
  Future<void> writeByDenomination(bool value) async => byDenomination = value;
}

class _MockCashRegister extends Mock implements CashRegisterRepository {}

class _NoAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthUnauthenticated();
}

/// Synchro figée (pas de timers ni d'appels réseau).
class _IdleSync extends SyncOrchestrator {
  @override
  SyncStatus build() => const SyncStatusIdle();

  @override
  Future<void> syncNow({bool forceFullPull = false}) async {}
}

Decimal d(String value) => Decimal.parse(value);

CashSession openSession() => CashSession(
  id: 's1',
  deviceId: 'device-1',
  status: CashSessionStatus.open,
  openingAmount: d('10000'),
  openedAt: DateTime.utc(2026, 11, 10, 8),
  syncStatus: CashSyncStatus.synced,
  serverRecalculated: false,
);

CashSession closedSession({
  CashSyncStatus syncStatus = CashSyncStatus.synced,
  bool serverRecalculated = false,
  String? rejectionCode,
}) => openSession().copyWith(
  status: CashSessionStatus.closed,
  syncStatus: syncStatus,
  serverRecalculated: serverRecalculated,
  expectedAmount: d('50000'),
  clientExpectedAmount: d('48000'),
  countedAmount: d('49000'),
  discrepancyAmount: d('-1000'),
  closingNote: 'Monnaie rendue en trop',
  closedAt: DateTime.utc(2026, 11, 10, 19),
  rejectionCode: rejectionCode,
);

CashSummary summary({
  String expected = '47500',
  String rejectedCashRefunds = '0',
}) => CashSummary(
  openingAmount: d('10000'),
  cashSales: d('40000'),
  cashSalesCount: 6,
  mobileMoneySales: d('15000'),
  cashIn: d('5000'),
  cashOut: d('6000'),
  cashRefunds: d('1500'),
  rejectedCashRefunds: d(rejectedCashRefunds),
  expectedAmount: d(expected),
);

CashMovement movement(
  int i, {
  CashSyncStatus syncStatus = CashSyncStatus.synced,
}) => CashMovement(
  id: 'm$i',
  sessionId: 's1',
  type: i.isEven ? CashMovementType.cashIn : CashMovementType.cashOut,
  reason: i.isEven ? CashMovementReason.topUp : CashMovementReason.expense,
  amount: d('${1000 + i}'),
  createdAt: DateTime.utc(2026, 11, 10, 9, i),
  syncStatus: syncStatus,
  rejectionCode: syncStatus == CashSyncStatus.rejected
      ? 'INSUFFICIENT_CASH'
      : null,
);

/// Ratio de contraste WCAG entre deux couleurs opaques.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  late _MockCashRegister repo;

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    registerFallbackValue(Decimal.zero);
    registerFallbackValue(CashCount.empty());
    registerFallbackValue(CashCountOperation.opening);
  });

  setUp(() {
    repo = _MockCashRegister();
    when(() => repo.watchLocalHistory()).thenAnswer((_) => Stream.value([]));
    // Sessions sans billetterie, sauf mention contraire.
    when(
      () => repo.watchCount(any(), any()),
    ).thenAnswer((_) => Stream.value(null));
    when(() => repo.lastClosingCount()).thenAnswer((_) async => null);
  });

  List<Override> overrides({bool online = true, bool byDenomination = false}) =>
      [
        allFeaturesOverride,
        allPermissionsOverride,
        cashRegisterRepositoryProvider.overrideWithValue(repo),
        cashCountModeStorageProvider.overrideWithValue(
          _MemoryCountMode(byDenomination: byDenomination),
        ),
        authProvider.overrideWith(_NoAuth.new),
        syncOrchestratorProvider.overrideWith(_IdleSync.new),
        isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(0)),
      ];

  /// Monte [initial] dans un routeur où les pages de caisse sont réelles.
  Future<GoRouter> pumpCash(
    WidgetTester tester,
    String initial, {
    bool online = true,
    bool byDenomination = false,
    ThemeData? theme,
    Size size = const Size(400, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(path: Routes.home, builder: (_, _) => const Text('accueil')),
        GoRoute(
          path: Routes.cashRegister,
          builder: (_, _) => const CashRegisterPage(),
        ),
        GoRoute(
          path: Routes.cashClose,
          builder: (_, _) => const CloseCashSessionPage(),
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
        overrides: [
          ...overrides(online: online, byDenomination: byDenomination),
          dailySummaryProvider.overrideWith(
            (ref) => Stream.value((
              saleCount: 6,
              totalAmount: d('55000'),
              cashTotal: d('40000'),
              mobileMoneyTotal: d('15000'),
              refundTotal: Decimal.zero,
            )),
          ),
          todayMarginSummaryProvider.overrideWith(
            (ref) => Stream.value(MarginSummary.empty),
          ),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  void stubActive(CashSession? session, CashSummary? s) {
    when(
      () => repo.watchActiveSession(),
    ).thenAnswer((_) => Stream.value(session));
    when(() => repo.getActiveSession()).thenAnswer((_) async => session);
    if (session != null && s != null) {
      when(
        () => repo.watchSummary(session.id),
      ).thenAnswer((_) => Stream.value(s));
    }
  }

  testWidgets('closed state shows open button', (tester) async {
    stubActive(null, null);
    when(() => repo.watchLocalHistory()).thenAnswer(
      (_) => Stream.value([
        closedSession(
          syncStatus: CashSyncStatus.rejected,
          rejectionCode: CashRegisterException.closingNoteRequired,
        ),
      ]),
    );
    await pumpCash(tester, Routes.cashRegister);

    expect(find.text('La caisse est fermée'), findsOneWidget);
    // La clôture refusée reste visible depuis la caisse fermée.
    expect(
      find.textContaining(
        'Dernière clôture refusée par le serveur',
        findRichText: true,
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'));
    await tester.pumpAndSettle();
    // Écran d'ouverture : libellé du champ et de la barre de total.
    expect(find.text('Fond de caisse'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('active page shows expected balance and recent movements', (
    tester,
  ) async {
    stubActive(openSession(), summary());
    when(() => repo.watchMovements('s1')).thenAnswer(
      (_) => Stream.value([
        movement(1, syncStatus: CashSyncStatus.rejected),
        for (var i = 2; i <= 12; i++) movement(i),
      ]),
    );
    await pumpCash(tester, Routes.cashRegister);

    expect(
      find.bySemanticsLabel(
        'Vous devriez avoir dans le tiroir : ${formatFcfa(d('47500'))}',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Ouverte depuis'), findsOneWidget);
    for (final label in [
      'Fond de caisse',
      'Ventes en espèces (6)',
      'Entrées',
      'Sorties',
      'Remboursements',
    ]) {
      expect(
        find.bySemanticsLabel(RegExp('^${RegExp.escape(label)} :')),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.text('Entrée'), findsOneWidget);
    expect(find.text('Sortie'), findsOneWidget);
    expect(find.text('Clôturer la caisse'), findsOneWidget);
    // Les 10 derniers mouvements seulement.
    expect(find.byType(CashMovementTile), findsNWidgets(10));
    expect(
      find.textContaining('Refusé par le serveur'),
      findsOneWidget,
      reason: 'un mouvement refusé est marqué',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sortie au-delà du tiroir : expliquée et bloquée à la saisie', (
    tester,
  ) async {
    stubActive(openSession(), summary());
    when(
      () => repo.watchMovements('s1'),
    ).thenAnswer((_) => Stream.value(const []));
    await pumpCash(tester, Routes.cashRegister);

    await tester.tap(find.widgetWithText(SecondaryButton, 'Sortie'));
    await tester.pumpAndSettle();
    expect(find.text('Sortie d’argent'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '60000');
    await tester.pump();
    expect(
      find.text(
        'Le tiroir contient ${formatFcfa(d('47500'))}. Une sortie ne peut '
        'pas dépasser ce montant.',
      ),
      findsOneWidget,
    );
    final button = tester.widget<PrimaryButton>(
      find.widgetWithText(
        PrimaryButton,
        keepCurrencyWithAmount('Retirer ${formatFcfa(d('60000'))}'),
      ),
    );
    expect(button.onPressed, isNull);

    // Une entrée n'est pas limitée par le solde.
    await tester.tap(find.text('Entrée').last);
    await tester.pump();
    expect(find.textContaining('Le tiroir contient'), findsNothing);
    expect(
      find.widgetWithText(
        PrimaryButton,
        keepCurrencyWithAmount('Ajouter ${formatFcfa(d('60000'))}'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('close page shows surplus/deficit/balanced and requires note '
      'on gap', (tester) async {
    stubActive(openSession(), summary(expected: '10000'));
    final closed = closedSession(syncStatus: CashSyncStatus.pending);
    when(
      () => repo.closeSession(
        sessionId: any(named: 'sessionId'),
        countedAmount: any(named: 'countedAmount'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => closed);
    when(
      () => repo.watchLocalHistory(),
    ).thenAnswer((_) => Stream.value([closed]));
    when(
      () => repo.watchSummary('s1'),
    ).thenAnswer((_) => Stream.value(summary(expected: '10000')));
    when(
      () => repo.watchMovements('s1'),
    ).thenAnswer((_) => Stream.value(const []));
    when(() => repo.fetchRemoteDetail('s1')).thenThrow(Exception('offline'));
    final router = await pumpCash(tester, Routes.cashClose);

    // Étape 1 « à l'aveugle » : le montant attendu n'est pas montré.
    Future<void> countThenContinue(String amount) async {
      await tester.enterText(find.byType(TextField).first, amount);
      await tester.pump();
      expect(find.text('Vous devriez avoir'), findsNothing);
      await tester.tap(find.widgetWithText(PrimaryButton, 'Continuer'));
      await tester.pumpAndSettle();
    }

    await countThenContinue('10000');
    expect(find.text('Caisse équilibrée'), findsOneWidget);
    expect(find.text('Commentaire (facultatif)'), findsOneWidget);

    await tester.tap(find.text('Recompter le tiroir'));
    await tester.pumpAndSettle();
    await countThenContinue('12000');
    expect(
      find.bySemanticsLabel('Il y a en trop ${formatFcfa(d('2000'))}'),
      findsOneWidget,
    );
    expect(find.text('Expliquez l’écart (obligatoire)'), findsOneWidget);

    await tester.tap(find.text('Recompter le tiroir'));
    await tester.pumpAndSettle();
    await countThenContinue('9000');
    expect(
      find.bySemanticsLabel('Il manque ${formatFcfa(d('1000'))}'),
      findsOneWidget,
    );

    // Écart sans explication : bouton inactif, aucune confirmation.
    await tester.tap(find.widgetWithText(PrimaryButton, 'Clôturer la caisse'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<PrimaryButton>(
            find.widgetWithText(PrimaryButton, 'Clôturer la caisse'),
          )
          .onPressed,
      isNull,
    );
    expect(find.byType(AppDialog), findsNothing);

    await tester.enterText(find.byType(TextField).last, 'Pièce perdue');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Clôturer la caisse'));
    await tester.pumpAndSettle();
    // La confirmation redit le montant compté et l'écart.
    final dialog = find.byType(AppDialog);
    expect(
      find.descendant(
        of: dialog,
        matching: find.text(
          keepCurrencyWithAmount('Clôturer avec ${formatFcfa(d('9000'))} ?'),
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: dialog,
        matching: find.textContaining('Il manque ${formatFcfa(d('1000'))}.'),
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Clôturer la caisse')),
    );
    await tester.pumpAndSettle();

    verify(
      () => repo.closeSession(
        sessionId: 's1',
        countedAmount: d('9000'),
        note: 'Pièce perdue',
      ),
    ).called(1);
    // Bilan de la journée, puis l'accueil.
    expect(find.text('Caisse clôturée'), findsOneWidget);
    expect(find.text('Votre journée'), findsOneWidget);
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, Routes.home);
    expect(tester.takeException(), isNull);
  });

  testWidgets('close page accepts negative expected balance', (tester) async {
    stubActive(openSession(), summary(expected: '-2000'));
    when(
      () => repo.closeSession(
        sessionId: any(named: 'sessionId'),
        countedAmount: any(named: 'countedAmount'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => closedSession());
    await pumpCash(tester, Routes.cashClose);

    await tester.enterText(find.byType(TextField).first, '0');
    await tester.tap(find.widgetWithText(PrimaryButton, 'Continuer'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Vous devriez avoir : ${formatFcfa(d('-2000'))}'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Il y a en trop ${formatFcfa(d('2000'))}'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).last, 'Solde négatif');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Clôturer la caisse'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text('Clôturer la caisse'),
      ),
    );
    await tester.pumpAndSettle();

    verify(
      () => repo.closeSession(
        sessionId: 's1',
        countedAmount: Decimal.zero,
        note: 'Solde négatif',
      ),
    ).called(1);
  });

  testWidgets('clôture par billets et pièces : comptage à l\'aveugle, puis '
      'écart et comptage envoyé', (tester) async {
    stubActive(openSession(), summary(expected: '10000'));
    final closed = closedSession(syncStatus: CashSyncStatus.pending);
    when(
      () => repo.closeSession(
        sessionId: any(named: 'sessionId'),
        countedAmount: any(named: 'countedAmount'),
        closingCount: any(named: 'closingCount'),
        note: any(named: 'note'),
      ),
    ).thenAnswer((_) async => closed);
    when(
      () => repo.watchLocalHistory(),
    ).thenAnswer((_) => Stream.value([closed]));
    when(() => repo.watchMovements('s1')).thenAnswer((_) => Stream.value([]));
    when(
      () => repo.watchCount(any(), any()),
    ).thenAnswer((_) => Stream.value(null));
    when(() => repo.fetchRemoteDetail('s1')).thenThrow(Exception('offline'));
    await pumpCash(tester, Routes.cashClose, byDenomination: true);

    // Étape 1 : coupures listées, solde attendu caché.
    expect(find.text('1 sur 2'), findsOneWidget);
    expect(find.text('Vous devriez avoir'), findsNothing);
    expect(find.text('Billets'), findsOneWidget);
    expect(find.text('Pièces'), findsOneWidget);

    // Un billet de 10 000 (première ligne) au bouton +.
    await tester.tap(find.byTooltip('Augmenter').first);
    await tester.pump();
    expect(
      find.bySemanticsLabel('Total compté : ${formatFcfa(d('10000'))}'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(PrimaryButton, 'Continuer'));
    await tester.pumpAndSettle();
    expect(find.text('2 sur 2'), findsOneWidget);
    expect(find.text('Caisse équilibrée'), findsOneWidget);

    await tester.tap(find.widgetWithText(PrimaryButton, 'Clôturer la caisse'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text('Clôturer la caisse'),
      ),
    );
    await tester.pumpAndSettle();

    verify(
      () => repo.closeSession(
        sessionId: 's1',
        countedAmount: d('10000'),
        closingCount: CashCount.empty().withQuantity(
          const Denomination(DenominationType.bill, 10000),
          1,
        ),
      ),
    ).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clôture : « Modifier » revient au comptage', (tester) async {
    stubActive(openSession(), summary(expected: '10000'));
    await pumpCash(tester, Routes.cashClose, byDenomination: true);

    await tester.enterText(find.byType(TextField).first, '2');
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Continuer'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Il y a en trop ${formatFcfa(d('10000'))}'),
      findsOneWidget,
    );

    await tester.tap(find.text('Recompter le tiroir'));
    await tester.pumpAndSettle();
    expect(find.text('1 sur 2'), findsOneWidget);
    // Le comptage saisi est conservé.
    expect(
      find.bySemanticsLabel('Total compté : ${formatFcfa(d('20000'))}'),
      findsOneWidget,
    );
  });

  group('détail', () {
    CashSessionDetail serverDetail() => CashSessionDetail(
      session: closedSession(serverRecalculated: true),
      summary: CashServerSummary(
        openingAmount: d('10000'),
        cashSales: d('42000'),
        cashSalesCount: 7,
        mobileMoneySales: d('0'),
        cashIn: d('5000'),
        cashOut: d('6000'),
        cashRefunds: d('1000'),
        expectedAmount: d('50000'),
        lateImpact: d('1500'),
        serverRecalculated: true,
      ),
      movements: [movement(2)],
    );

    void stubLocal(CashSession session, {String rejected = '0'}) {
      when(
        () => repo.watchLocalHistory(),
      ).thenAnswer((_) => Stream.value([session]));
      when(
        () => repo.watchSummary('s1'),
      ).thenAnswer((_) => Stream.value(summary(rejectedCashRefunds: rejected)));
      when(
        () => repo.watchMovements('s1'),
      ).thenAnswer((_) => Stream.value([movement(4)]));
    }

    testWidgets('detail shows opening and closing counts', (tester) async {
      stubLocal(closedSession());
      when(() => repo.fetchRemoteDetail('s1')).thenThrow(Exception('offline'));
      const bill10000 = Denomination(DenominationType.bill, 10000);
      const coin500 = Denomination(DenominationType.coin, 500);
      when(() => repo.watchCount('s1', CashCountOperation.opening)).thenAnswer(
        (_) => Stream.value(CashCount.empty().withQuantity(bill10000, 1)),
      );
      when(() => repo.watchCount('s1', CashCountOperation.closing)).thenAnswer(
        (_) => Stream.value(
          CashCount.empty()
              .withQuantity(bill10000, 4)
              .withQuantity(coin500, 18),
        ),
      );
      await pumpCash(tester, '/cash/sessions/s1', online: false);

      // Replié : les totaux seulement.
      expect(find.text('Comptage de clôture'), findsOneWidget);
      expect(find.textContaining('×'), findsNothing);

      Future<void> expand(String label, List<String> lines) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        for (final line in lines) {
          expect(find.bySemanticsLabel(line), findsOneWidget, reason: line);
        }
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.textContaining('×'), findsNothing);
      }

      final ten = formatAmount(d('10000'));
      await expand('Billets', ['Billet $ten × 4 : ${formatFcfa(d('40000'))}']);
      await expand('Pièces', ['Pièce 500 × 18 : ${formatFcfa(d('9000'))}']);
      // Comptage d'ouverture, derrière le fond de caisse.
      await expand('Fond de caisse', [
        'Billet $ten × 1 : ${formatFcfa(d('10000'))}',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail shows server-recalculated and late-impact banners', (
      tester,
    ) async {
      stubLocal(closedSession(serverRecalculated: true), rejected: '2500');
      when(
        () => repo.fetchRemoteDetail('s1'),
      ).thenAnswer((_) async => serverDetail());
      await pumpCash(tester, '/cash/sessions/s1');

      expect(
        find.text(
          'Montant recalculé par le serveur : ${formatFcfa(d('50000'))} '
          '(affiché : ${formatFcfa(d('48000'))})',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Opérations arrivées après clôture : +${formatFcfa(d('1500'))}',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          '${formatFcfa(d('2500'))} rendus, non comptés dans le tiroir.',
        ),
        findsOneWidget,
      );
      expect(find.text('Retour refusé'), findsOneWidget);
      // Chiffres du serveur, solde figé à la clôture.
      expect(
        find.bySemanticsLabel(RegExp('^Ventes en espèces \\(7\\) :')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Vous devriez avoir : ${formatFcfa(d('50000'))}'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Il manque ${formatFcfa(d('1000'))}'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail offline shows local figures without error', (
      tester,
    ) async {
      stubLocal(closedSession());
      await pumpCash(tester, '/cash/sessions/s1', online: false);

      verifyNever(() => repo.fetchRemoteDetail(any()));
      expect(
        find.bySemanticsLabel(RegExp('^Ventes en espèces \\(6\\) :')),
        findsOneWidget,
      );
      expect(find.textContaining('Opérations arrivées'), findsNothing);
      expect(find.text('Session indisponible'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail resubmits a close rejected for a missing note', (
      tester,
    ) async {
      stubLocal(
        closedSession(
          syncStatus: CashSyncStatus.rejected,
          rejectionCode: CashRegisterException.closingNoteRequired,
        ),
      );
      when(
        () => repo.resubmitCloseWithNote(any(), any()),
      ).thenAnswer((_) async {});
      when(
        () => repo.fetchRemoteDetail('s1'),
      ).thenAnswer((_) async => serverDetail());
      await pumpCash(tester, '/cash/sessions/s1');

      expect(
        find.textContaining(
          'Expliquez l’écart pour terminer la clôture',
          findRichText: true,
        ),
        findsOneWidget,
      );
      // Clôture non acceptée : le serveur n'est même pas interrogé.
      verifyNever(() => repo.fetchRemoteDetail(any()));
      expect(find.textContaining('Opérations arrivées'), findsNothing);

      await tester.tap(find.text('Renvoyer la clôture'));
      await tester.pump();
      expect(find.text('Expliquez l’écart avant de renvoyer.'), findsOneWidget);
      verifyNever(() => repo.resubmitCloseWithNote(any(), any()));

      await tester.enterText(
        find.widgetWithText(AppTextField, 'Commentaire (obligatoire)'),
        'Vente oubliée',
      );
      await tester.tap(find.text('Renvoyer la clôture'));
      await tester.pumpAndSettle();
      verify(() => repo.resubmitCloseWithNote('s1', 'Vente oubliée')).called(1);
    });

    testWidgets('detail shows other rejection codes read-only', (tester) async {
      stubLocal(
        closedSession(
          syncStatus: CashSyncStatus.rejected,
          rejectionCode: 'CASH_SESSION_CLOSED',
        ),
      );
      await pumpCash(tester, '/cash/sessions/s1', online: false);

      expect(find.text('Cette caisse est déjà clôturée.'), findsOneWidget);
      expect(find.text('Refusé par le serveur'), findsOneWidget);
      expect(find.text('Refusée'), findsOneWidget);
      expect(find.text('Renvoyer la clôture'), findsNothing);
    });
  });

  testWidgets('history offline lists local sessions with a banner', (
    tester,
  ) async {
    when(
      () => repo.watchLocalHistory(),
    ).thenAnswer((_) => Stream.value([closedSession()]));
    await pumpCash(tester, Routes.cashHistory, online: false);

    expect(
      find.textContaining('Sessions de ce téléphone uniquement'),
      findsOneWidget,
    );
    expect(find.text('Hors ligne'), findsOneWidget);
    expect(find.text('Écart − ${formatAmount(d('1000'))}'), findsOneWidget);
    verifyNever(() => repo.fetchRemoteHistory(cursor: any(named: 'cursor')));
  });

  test('history ignores a page that arrives after a refresh', () async {
    final pending = Completer<CashSessionPage>();
    var firstPageCalls = 0;
    when(() => repo.fetchRemoteHistory()).thenAnswer((_) async {
      firstPageCalls++;
      return CashSessionPage(
        items: [closedSession().copyWith(id: 'p$firstPageCalls')],
        nextCursor: 'c2',
        hasMore: true,
      );
    });
    when(
      () => repo.fetchRemoteHistory(cursor: 'c2'),
    ).thenAnswer((_) => pending.future);
    final container = ProviderContainer(
      overrides: [cashRegisterRepositoryProvider.overrideWithValue(repo)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    final sub = container.listen(cashSessionHistoryProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(cashSessionHistoryProvider.future);

    final notifier = container.read(cashSessionHistoryProvider.notifier);
    final loading = notifier.loadMore();
    await notifier.refresh();
    pending.complete(
      CashSessionPage(
        items: [openSession().copyWith(id: 'old')],
        hasMore: false,
      ),
    );
    await loading;

    // La page de l'ancienne liste n'est pas collée à la liste rechargée.
    expect(container.read(cashSessionHistoryProvider).value!.map((s) => s.id), [
      'p2',
    ]);
    expect(notifier.hasMore, isTrue);
  });

  testWidgets('history online pages through server sessions', (tester) async {
    when(() => repo.fetchRemoteHistory()).thenAnswer(
      (_) async => CashSessionPage(
        items: [closedSession()],
        nextCursor: 'c2',
        hasMore: true,
      ),
    );
    when(() => repo.fetchRemoteHistory(cursor: 'c2')).thenAnswer(
      (_) async => CashSessionPage(
        items: [openSession().copyWith(id: 's2')],
        hasMore: false,
      ),
    );
    await pumpCash(tester, Routes.cashHistory);

    expect(find.textContaining('Hors ligne'), findsNothing);
    await tester.tap(find.text('Voir les sessions plus anciennes'));
    await tester.pumpAndSettle();
    expect(find.text('En cours'), findsOneWidget);
    expect(find.text('Voir les sessions plus anciennes'), findsNothing);
  });

  /// [today] : jour d'ouverture de `openSession()` par défaut (caisse du
  /// jour) ; un jour plus tard, la caisse est restée ouverte depuis la veille.
  Future<void> pumpHome(WidgetTester tester, {DateTime? today}) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(path: Routes.home, builder: (_, _) => const HomePage()),
        GoRoute(
          path: Routes.cashRegister,
          builder: (_, _) => const Text('page caisse'),
        ),
        GoRoute(
          path: Routes.cashClose,
          builder: (_, _) => const Text('page clôture'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrides(),
          todayProvider.overrideWithValue(today ?? DateTime(2026, 11, 10)),
          dailySummaryProvider.overrideWith(
            (ref) => Stream.value((
              saleCount: 0,
              totalAmount: Decimal.zero,
              cashTotal: Decimal.zero,
              mobileMoneyTotal: Decimal.zero,
              refundTotal: Decimal.zero,
            )),
          ),
          homeLowStockProvider.overrideWith((ref) => Stream.value(const [])),
          todayHourlySalesProvider.overrideWith(
            (ref) => Stream.value(salesByHour(const <Sale>[])),
          ),
          yesterdayAtSameTimeProvider.overrideWith(
            (ref) => Stream.value((
              amount: Decimal.zero,
              count: 0,
              at: DateTime(2026),
            )),
          ),
          recentSalesProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        retry: (_, _) => null,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home cash box shows an unavailable balance on summary error', (
    tester,
  ) async {
    stubActive(openSession(), null);
    when(
      () => repo.watchSummary('s1'),
    ).thenAnswer((_) => Stream.error(StateError('drift')));
    await pumpHome(tester);

    expect(find.textContaining('Caisse ouverte'), findsOneWidget);
    expect(find.text('Solde indisponible'), findsOneWidget);
    expect(find.byType(SkeletonBox), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home cash box shows the drawer and opens /cash', (tester) async {
    stubActive(openSession(), summary());
    await pumpHome(tester);

    expect(
      find.text('${formatFcfa(d('47500'))} dans le tiroir'),
      findsOneWidget,
    );
    await tester.tap(find.text('Gérer'));
    await tester.pumpAndSettle();
    expect(find.text('page caisse'), findsOneWidget);
  });

  testWidgets('home cash box left open since yesterday puts closing first', (
    tester,
  ) async {
    stubActive(openSession(), summary());
    await pumpHome(tester, today: DateTime(2026, 11, 11));

    expect(find.text('Caisse non clôturée'), findsOneWidget);
    expect(find.textContaining('depuis hier'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Clôturer'));
    await tester.pumpAndSettle();
    expect(find.text('page clôture'), findsOneWidget);
  });

  group('dark mode renders without hard-coded colors', () {
    for (final (name, theme) in [
      ('clair', AppTheme.light()),
      ('sombre', AppTheme.dark()),
    ]) {
      testWidgets('écart et solde négatif lisibles (≥ 4.5:1), thème $name', (
        tester,
      ) async {
        stubActive(openSession(), summary(expected: '-2000'));
        await pumpCash(tester, Routes.cashClose, theme: theme);
        await tester.enterText(find.byType(TextField).first, '0');
        await tester.tap(find.widgetWithText(PrimaryButton, 'Continuer'));
        await tester.pumpAndSettle();

        final colors = theme.extension<AppColors>()!;
        Color colorOf(String label) {
          final texts = tester.widgetList<RichText>(
            find.descendant(
              of: find.bySemanticsLabel(label),
              matching: find.byType(RichText),
            ),
          );
          final spans = <Color>{};
          texts.last.text.visitChildren((span) {
            if (span.style?.color case final color?) spans.add(color);
            return true;
          });
          return spans.single;
        }

        // Montant attendu négatif affiché tel quel, en couleur d'erreur.
        expect(
          colorOf('Vous devriez avoir : ${formatFcfa(d('-2000'))}'),
          colors.error,
        );
        // Surplus : à vérifier, pas une erreur.
        expect(
          colorOf('Il y a en trop ${formatFcfa(d('2000'))}'),
          colors.warning,
        );
        expect(
          contrast(colors.warning, colors.warningSubtle),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(colors.success, colors.successSubtle),
          greaterThanOrEqualTo(4.5),
        );
        // Les trois états lisibles sur la surface comme sur le fond d'écran.
        for (final fg in [colors.success, colors.warning, colors.error]) {
          for (final bg in [colors.surface, colors.canvas]) {
            expect(contrast(fg, bg), greaterThanOrEqualTo(4.5));
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    test('aucune couleur codée en dur dans les écrans de caisse', () {
      final files = Directory('lib/features/cash_register/presentation')
          .listSync(recursive: true)
          .whereType<File>()
          .where(
            (f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'),
          );
      expect(files, isNotEmpty);
      for (final file in files) {
        final source = file.readAsStringSync();
        expect(
          source.contains('Color(0x'),
          isFalse,
          reason: '${file.path} : couleur codée en dur',
        );
        final namedColors =
            RegExp(
                r'\bColors\.(\w+)',
              ).allMatches(source).map((m) => m.group(1)).toSet()
              ..remove('transparent');
        expect(namedColors, isEmpty, reason: file.path);
      }
    });
  });

  test('l’écart en mots et en chiffres', () {
    for (final (gap, label, signed) in [
      ('0', 'Caisse équilibrée', '0'),
      ('500', 'Il y a en trop', '+ 500'),
      ('-500', 'Il manque', '− 500'),
    ]) {
      expect(discrepancyLabel(d(gap)), label);
      expect(signedDiscrepancy(d(gap)), signed);
    }
  });
}
