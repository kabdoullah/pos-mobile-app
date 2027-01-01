import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/theme.dart';
import 'package:mobile/core/session/activity_log.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/database/app_database.dart' hide CashSession, Member;
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_handover_provider.dart';
import 'package:mobile/features/cash_register/presentation/widgets/handover_sheet.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/domain/repositories/members_repository.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mocktail/mocktail.dart';

import 'golden_harness.dart';

class _MockCash extends Mock implements CashRegisterRepository {}

class _MockMembers extends Mock implements MembersRepository {}

const _user = User(id: 'u1', phoneNumber: '+2250700000000');

const _owner = Member(
  id: 'm1',
  displayName: 'Awa',
  role: 'owner',
  credentialVersion: 1,
  pinSet: true,
);

const _cashier = Member(
  id: 'c1',
  displayName: 'Koffi',
  role: 'cashier',
  credentialVersion: 1,
  pinSet: true,
  permissions: {
    AppPermission.cashOpen,
    AppPermission.cashClose,
    AppPermission.salesCreate,
  },
);

/// Auth pilotée par le test : déverrouillage d'un membre, changement
/// d'utilisateur sans dépôt.
class _TestAuth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthProfileSelection();

  void unlock(Member member) =>
      state = AsyncData(AuthAuthenticated(_user, member: member));

  @override
  Future<void> switchOperator() async =>
      state = const AsyncData(AuthProfileSelection());
}

CashSession _session({String? openedBy}) => CashSession(
  id: 's1',
  deviceId: 'd1',
  status: CashSessionStatus.open,
  openingAmount: Decimal.parse('25000'),
  openedAt: DateTime.utc(2026, 12, 7, 8),
  syncStatus: CashSyncStatus.synced,
  serverRecalculated: false,
  openedByMemberId: openedBy,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  late AppDatabase db;
  late _MockCash cash;
  late _MockMembers members;
  CashSession? active;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    cash = _MockCash();
    members = _MockMembers();
    active = _session(openedBy: 'c1');
    when(cash.watchActiveSession).thenAnswer((_) => Stream.value(active));
    when(() => members.findLocal('c1')).thenAnswer(
      (_) async => const StoreMember(
        id: 'c1',
        displayName: 'Koffi',
        role: MemberRole.cashier,
        isActive: true,
        pinSet: true,
        credentialVersion: 1,
      ),
    );
  });
  tearDown(() => db.close());

  List<Override> overrides() => [
    authProvider.overrideWith(_TestAuth.new),
    cashRegisterRepositoryProvider.overrideWithValue(cash),
    membersRepositoryProvider.overrideWithValue(members),
    activityLogProvider.overrideWithValue(
      ActivityLog(SyncQueueRepository(db: db, deviceId: () async => 'dev-1')),
    ),
  ];

  Future<ProviderContainer> start() async {
    final container = ProviderContainer(overrides: overrides());
    addTearDown(container.dispose);
    container
      ..listen(cashHandoverProvider, (_, _) {})
      ..listen(authProvider, (_, _) {});
    await container.read(authProvider.future);
    return container;
  }

  void unlockNow(ProviderContainer c, Member member) =>
      (c.read(authProvider.notifier) as _TestAuth).unlock(member);

  Future<void> unlock(ProviderContainer c, Member member) async {
    unlockNow(c, member);
    await pumpEventQueue();
  }

  /// `cash_handover_skipped` en file : auteur (sortant) et détail.
  Future<List<Map<String, Object?>>> skipped() async => [
    for (final entry in await db.select(db.syncQueue).get())
      if (jsonDecode(entry.payload) case {
        'event_type': 'cash_handover_skipped',
        'author': {'member_id': final String from, 'auth_level': 'device'},
        'details': final Map<String, Object?> details,
      })
        {'from_member_id': from, ...details},
  ];

  group('CashHandover', () {
    test('caisse du membre qui déverrouille : rien à proposer', () async {
      final c = await start();
      await unlock(c, _cashier);
      expect(c.read(cashHandoverProvider), isNull);
    });

    test('caisse sans auteur connu : rien à proposer', () async {
      active = _session();
      final c = await start();
      await unlock(c, _owner);
      expect(c.read(cashHandoverProvider), isNull);
    });

    test('caisse d’un autre membre : passation proposée', () async {
      final c = await start();
      await unlock(c, _owner);
      final proposal = c.read(cashHandoverProvider);
      expect(proposal?.session.id, 's1');
      expect(proposal?.memberId, 'm1');
    });

    test('« Continuer sans passation » : journalisé, plus reproposé', () async {
      final c = await start();
      await unlock(c, _owner);
      await c.read(cashHandoverProvider.notifier).skip();

      expect(await skipped(), [
        {'from_member_id': 'c1', 'to_member_id': 'm1', 'cash_session_id': 's1'},
      ]);
      await c.read(authProvider.notifier).switchOperator();
      await unlock(c, _owner);
      expect(c.read(cashHandoverProvider), isNull);
    });

    test('clôture choisie : rien de journalisé', () async {
      final c = await start();
      await unlock(c, _owner);
      c.read(cashHandoverProvider.notifier).closing();
      expect(c.read(cashHandoverProvider), isNull);
      expect(await skipped(), isEmpty);
    });

    test('passation sautée par le sortant : le suivant n’est pas '
        'interrogé, le saut est au nom du sortant', () async {
      final c = await start();
      c
          .read(cashHandoverProvider.notifier)
          .planSkip('s1', outgoingMemberId: 'm2');
      await unlock(c, _owner);
      expect(c.read(cashHandoverProvider), isNull);
      expect(await skipped(), [
        {'from_member_id': 'm2', 'to_member_id': 'm1', 'cash_session_id': 's1'},
      ]);
    });

    test('le responsable de la caisse revient : rien de journalisé', () async {
      final c = await start();
      c
          .read(cashHandoverProvider.notifier)
          .planSkip('s1', outgoingMemberId: 'c1');
      await unlock(c, _cashier);
      expect(await skipped(), isEmpty);
    });
  });

  group('feuille de passation', () {
    /// Écran d'accueil sous [HandoverGate], avec un bouton « Changer ».
    Future<ProviderContainer> pumpHome(
      WidgetTester tester, {
      ThemeData? theme,
      Size? size,
    }) async {
      if (size != null) {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);
      container.listen(cashHandoverProvider, (_, _) {});
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme ?? AppTheme.light(),
            home: HandoverGate(
              child: Consumer(
                builder: (context, ref, _) => Scaffold(
                  body: TextButton(
                    onPressed: () => startOperatorSwitch(context, ref),
                    child: const Text('Changer'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('au déverrouillage : nom du responsable et trois choix', (
      tester,
    ) async {
      final c = await pumpHome(tester);
      unlockNow(c, _owner);
      await tester.pumpAndSettle();

      final title = find.textContaining('la caisse de Koffi est ouverte');
      expect(title, findsOneWidget);
      // Le montant du tiroir n'est pas dit : le comptage reste à l'aveugle.
      expect(find.textContaining('FCFA'), findsNothing);
      expect(find.text('Clôturer et ouvrir ma caisse'), findsOneWidget);
      expect(find.text('Continuer dans sa caisse'), findsOneWidget);
      expect(
        find.text(
          'Vos ventes s’ajoutent à la caisse de Koffi. Ce choix est noté '
          'dans l’activité.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ce n’est pas mon profil'), findsOneWidget);

      await tester.tap(find.text('Continuer dans sa caisse'));
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(await tester.runAsync(skipped), hasLength(1));
    });

    testWidgets('« Ce n’est pas mon profil » au déverrouillage : retour au '
        'choix du profil', (tester) async {
      final c = await pumpHome(tester);
      unlockNow(c, _owner);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ce n’est pas mon profil'));
      await tester.pumpAndSettle();
      expect(c.read(authProvider).value, isA<AuthProfileSelection>());
      expect(await tester.runAsync(skipped), isEmpty);
    });

    testWidgets('« Changer d’utilisateur » sans caisse : choix du profil '
        'aussitôt', (tester) async {
      active = null;
      final c = await pumpHome(tester);
      unlockNow(c, _cashier);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Changer'));
      await tester.pumpAndSettle();
      expect(find.text('Passer la main'), findsNothing);
      expect(c.read(authProvider).value, isA<AuthProfileSelection>());
    });

    testWidgets('« Changer d’utilisateur » caisse ouverte : passation '
        'proposée au sortant ; « Annuler » ne change rien', (tester) async {
      final c = await pumpHome(tester);
      unlockNow(c, _cashier);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Changer'));
      await tester.pumpAndSettle();
      expect(find.text('Passer la main'), findsOneWidget);
      // Caisse ouverte par Koffi, le caissier qui part : c'est la sienne.
      expect(
        find.textContaining('La caisse est ouverte à votre nom, depuis'),
        findsOneWidget,
      );
      expect(find.textContaining('FCFA'), findsNothing);
      expect(find.text('Clôturer et changer d’utilisateur'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(c.read(authProvider).value, isA<AuthAuthenticated>());

      await tester.tap(find.text('Changer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Changer sans clôturer'));
      await tester.pumpAndSettle();
      expect(c.read(authProvider).value, isA<AuthProfileSelection>());
    });

    group('images de référence', () {
      setUpAll(loadAppFonts);
      const phone = Size(390, 844);
      for (final (name, theme, size) in [
        ('handover', AppTheme.light(), phone),
        ('handover_dark', AppTheme.dark(), phone),
        ('handover_tablet', AppTheme.light(), const Size(1180, 820)),
      ]) {
        testWidgets('« Passer la main » : $name', (tester) async {
          final c = await pumpHome(tester, theme: theme, size: size);
          unlockNow(c, _cashier);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Changer'));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/cash_$name.png'),
          );
        }, skip: skipGoldens);
      }
      testWidgets('au déverrouillage', (tester) async {
        // Heure fixe : l'accueil dit « Bonsoir » à partir de 18 h. Une semaine
        // après l'ouverture, pour que la date soit écrite en entier.
        await withClock(Clock.fixed(DateTime(2026, 12, 14, 10)), () async {
          final c = await pumpHome(tester, size: phone);
          unlockNow(c, _owner);
          await tester.pumpAndSettle();
        });
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/cash_handover_unlock.png'),
        );
      }, skip: skipGoldens);
    });
  });
}
