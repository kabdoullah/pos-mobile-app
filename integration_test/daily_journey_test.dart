import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/core/config.dart';
import 'package:mobile/core/network/network_providers.dart';
import 'package:mobile/core/network/dio_client.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/session/roster.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/database/app_database.dart' hide Member;
import 'package:mobile/database/database_provider.dart';
import 'package:mobile/features/auth/domain/entities/account_email.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/account_email_provider.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';

import '../test/network_fake_token_storage.dart';
import '../test/subscription_fixtures.dart';
import 'fake_server.dart';

class _Owner extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthAuthenticated(
    User(id: 'u1', phoneNumber: '+2250700000000'),
    member: Member(
      id: 'awa',
      displayName: 'Awa',
      role: 'owner',
      credentialVersion: 1,
      pinSet: true,
      permissions: {...AppPermission.values},
    ),
  );
}

class _Shop extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique d’essai', isSubjectToVat: false);
}

class _NoReminder extends EmailReminder {
  @override
  Future<AccountEmail?> build() async => null;
}

/// Parcours critique n° 2 (docs/ux/redesign/REGRESSION-TESTS.md § 5), du vrai
/// écran jusqu'à l'envoi : vrais écrans, vraie base, vraie synchronisation.
/// Seul le serveur est simulé.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('journée type : ouverture, 5 ventes dont une hors ligne, sortie, '
      'retour, clôture avec écart', (tester) async {
    AppConfig.setup(flavor: AppFlavor.dev, apiUrl: 'https://test.invalid');
    await initializeDateFormatting('fr_FR');
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() => unawaited(db.close()));
    for (final (id, name, price, stock) in const [
      ('riz', 'Riz parfumé', '4500', 20),
      ('huile', 'Huile 1 L', '1250', 15),
      ('savon', 'Savon', '500', 40),
    ]) {
      await db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              id: id,
              name: name,
              sellingPrice: price,
              currentStock: Value(stock),
              updatedAt: DateTime.now(),
            ),
          );
    }
    final server = FakeServer();
    final tokens = FakeTokenStorage(
      accessToken: 'appareil',
      deviceRefresh: 'secret',
      operatorToken: 'awa',
    )..deviceId = 'appareil-1';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tokenStorageProvider.overrideWithValue(tokens),
          rosterStoreProvider.overrideWith(
            (ref) => ref.watch(rosterStoreImplProvider),
          ),
          dioProvider.overrideWith(
            (ref) => buildDio(
              tokenStorage: tokens,
              refresher: ref.watch(sessionRefresherProvider),
              onSessionEnded: (_) {},
              onStoreSuspended: (_) {},
              isOnline: () => !server.offline,
              deviceContact: ref.watch(deviceContactInterceptorProvider),
            )..httpClientAdapter = server,
          ),
          isOnlineProvider.overrideWith((ref) => Stream.value(true)),
          authProvider.overrideWith(_Owner.new),
          storeConfigProvider.overrideWith(_Shop.new),
          emailReminderProvider.overrideWith(_NoReminder.new),
          allFeaturesOverride,
        ],
        child: const PosMobileApp(),
      ),
    );
    final app = _App(tester, db);

    // 1. Ouverture : 30 000 dans le tiroir.
    await app.tap('Ouvrir la caisse');
    await app.tap('Total seulement');
    await app.type(0, '30000');
    await app.tap('Ouvrir avec 30 000 FCFA');

    // 2. Espèces : 5 000 reçus pour 4 500.
    await app.goTo('/sales/new');
    await app.add('Riz parfumé');
    await app.tap('Encaisser');
    await app.type(0, '5000');
    await app.see('500 FCFA');
    await app.validate();

    // 3. Mobile money.
    await app.add('Huile 1 L');
    await app.tap('Encaisser');
    await app.tap('Mobile money');
    await app.tap('Wave');
    await app.validate();

    // 4. Les deux : 2 000 en espèces, 2 500 en mobile money.
    await app.add('Riz parfumé');
    await app.tap('Encaisser');
    await app.tap('Les deux');
    await app.type(0, '2000');
    await app.validate();

    // 5. Remise de 100 sur 1 000.
    await app.add('Savon');
    await app.add('Savon');
    await app.tap('Encaisser');
    await app.tap('Remise sur le total');
    await app.tap('Montant');
    await app.type(-1, '100');
    await app.tap('Appliquer');
    await app.see('900 FCFA');
    await app.validate();
    await app.untilSent();

    // 6. Réseau coupé : la vente est gardée, rien n'est envoyé.
    server.offline = true;
    await app.add('Savon');
    await app.tap('Encaisser');
    await app.validate();
    expect(server.of('sale'), hasLength(4));
    expect(await app.pending(), greaterThan(0));

    // 7. Sortie de 2 000, toujours hors ligne.
    await app.goTo('/home');
    await app.tap('Gérer');
    await app.tap('Sortie');
    await app.type(0, '2000');
    await app.tap('Dépense');
    await app.tap('Retirer 2 000 FCFA');
    expect(server.of('movement'), isEmpty);

    // 8. Le réseau revient : tout part, une seule fois.
    server.offline = false;
    await app.sync();
    await app.untilSent();
    expect(server.of('sale'), hasLength(5));
    expect(server.of('movement'), hasLength(1));

    // 9. Retour du riz de la première vente, remboursé en espèces.
    await app.goTo('/sales/history');
    await app.see('5 ventes, 11 650');
    await app.tap('Vente n° 1');
    await app.tap('Retourner des articles');
    await app.tap('Augmenter');
    await app.tap('Continuer');
    await app.tap('Changement d’avis');
    await app.tap('Rembourser 4 500 FCFA');
    await app.tap('J’ai remis 4 500 FCFA au client, en espèces');
    await app.tap('Enregistrer le retour');
    await app.see('Retour enregistré');
    await app.tap('Terminé');
    await app.untilSent();

    // 10. Clôture : 31 400 attendus, 31 000 comptés, explication obligatoire.
    await app.goTo('/cash/close');
    await app.tap('Total seulement');
    await app.type(0, '31000');
    await app.tap('Continuer');
    await app.see('31 400 FCFA');
    await app.type(0, 'Monnaie rendue en trop');
    await app.press('Clôturer la caisse');
    await app.see('Clôturer avec 31 000 FCFA ?');
    await app.press('Clôturer la caisse');
    await app.see('Caisse clôturée');
    // Espèces 4 500 + 2 000 + 900 + 500 − 4 500 rendus ; mobile 1 250 + 2 500.
    await app.see('3 400');
    await app.see('3 750');
    await app.untilSent();

    // Ce que le serveur a reçu : chaque opération une fois, dans l'ordre.
    expect(server.received.map((r) => r.kind), [
      'open',
      for (var i = 0; i < 5; i++) 'sale',
      'movement',
      'return',
      'close',
    ]);
    final session = server.of('open').single['id'];
    final sales = server.of('sale');
    expect(sales.map((s) => s['id']).toSet(), hasLength(5));
    expect(sales.map((s) => s['cash_session_id']).toSet(), {session});
    expect(sales.map((s) => _amount(s['total_amount'])), [
      4500,
      1250,
      4500,
      900,
      500,
    ]);
    expect(sales.map((s) => s['payment_method']), [
      'cash',
      'mobile_money_wave',
      'mixed',
      'cash',
      'cash',
    ]);
    expect(_amount(sales[2]['cash_amount']), 2000);
    expect(_amount(sales[2]['mobile_money_amount']), 2500);
    expect(_amount(sales[3]['discount_amount']), 100);
    expect(_amount(server.of('movement').single['amount']), 2000);
    final refund = server.of('return').single;
    expect(refund['sale_id'], sales.first['id']);
    expect(_amount(refund['refund_amount']), 4500);
    final closing = server.of('close').single;
    expect(_amount(closing['client_expected_amount']), 31400);
    expect(_amount(closing['counted_amount']), 31000);
    expect(closing['closing_note'], 'Monnaie rendue en trop');

    // Le stock local suit : le riz rapporté est remis en vente.
    final stock = {
      for (final p in await db.select(db.products).get()) p.id: p.currentStock,
    };
    expect(stock, {'riz': 19, 'huile': 14, 'savon': 37});
  }, timeout: const Timeout(Duration(minutes: 2)));
}

num _amount(Object? value) => num.parse('$value');

/// Gestes d'un commerçant, avec l'attente que l'écran suive.
class _App {
  _App(this.tester, this.db);

  final WidgetTester tester;
  final AppDatabase db;

  Element get _root => tester.element(find.byType(Navigator).first);

  /// Espaces insécables des montants ramenées à une espace simple.
  static String _plain(String s) =>
      s.replaceAll(RegExp(r'[\u00A0\u202F]'), ' ');

  Finder _text(String label) => find.byWidgetPredicate((w) {
    final t = w is Text ? (w.data ?? w.textSpan?.toPlainText()) : null;
    return t != null && _plain(t) == label;
  }, description: 'texte « $label »');

  Finder _find(String label) => find.byWidgetPredicate((w) {
    if (w is Semantics) return _plain(w.properties.label ?? '') == label;
    if (w is Tooltip) return w.message == label;
    final t = w is Text ? (w.data ?? w.textSpan?.toPlainText()) : null;
    return t != null && _plain(t) == label;
  }, description: '« $label »').hitTestable();

  Future<void> _settle() async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Finder> _wait(Finder finder) async {
    for (var i = 0; i < 80; i++) {
      if (finder.evaluate().isNotEmpty) return finder;
      // Première ouverture d'un écran : sa visite guidée est devant.
      final tour = _find('Passer').evaluate().isNotEmpty
          ? _find('Passer')
          : _find('J’ai compris');
      if (tour.evaluate().isNotEmpty) {
        await tester.tap(tour.first);
        await _settle();
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    await dump('absent : ${finder.describeMatch(Plurality.one)}');
    fail('Jamais affiché : ${finder.describeMatch(Plurality.one)}');
  }

  Future<void> see(String label) => _wait(_text(label));

  Future<void> tap(String label) async {
    await tester.tap((await _wait(_find(label))).last);
    await _settle();
  }

  /// Touche principale, quand le titre de la page porte le même texte.
  Future<void> press(String label) async {
    final button = find.widgetWithText(PrimaryButton, label).hitTestable();
    await tester.tap((await _wait(button)).last);
    await _settle();
  }

  Future<void> add(String product) async {
    final tile = find.byWidgetPredicate((w) {
      final t = w is Text ? (w.data ?? w.textSpan?.toPlainText()) : null;
      return t != null && _plain(t) == product;
    }).hitTestable();
    await tester.tap((await _wait(tile)).first);
    await _settle();
  }

  Future<void> type(int field, String value) async {
    final fields = find.byType(EditableText).hitTestable();
    await _wait(fields);
    await tester.enterText(field < 0 ? fields.last : fields.at(field), value);
    FocusManager.instance.primaryFocus?.unfocus();
    await _settle();
  }

  /// Double appui : une seule vente doit partir.
  Future<void> validate() async {
    final button = await _wait(_find('Valider la vente'));
    final at = tester.getCenter(button.last);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await see('Vente enregistrée');
    await _settle();
    await tap('Nouvelle vente');
  }

  Future<void> goTo(String location) async {
    GoRouter.of(_root).go(location);
    await _settle();
  }

  /// Opérations pas encore acceptées par le serveur.
  Future<int> pending() async => [
    for (final q in await db.select(db.syncQueue).get())
      if (q.status != 'synced') q,
  ].length;

  Future<void> sync() => ProviderScope.containerOf(
    _root,
  ).read(syncOrchestratorProvider.notifier).syncNow();

  Future<void> untilSent() async {
    for (var i = 0; i < 100; i++) {
      if (await pending() == 0) return;
      await tester.pump(const Duration(milliseconds: 100));
    }
    fail('File non vidée : ${await db.select(db.syncQueue).get()}');
  }

  Future<void> dump(String why) async {
    final seen = <String>{};
    for (final e in find.byType(Text).hitTestable().evaluate()) {
      final w = e.widget as Text;
      seen.add(_plain(w.data ?? w.textSpan?.toPlainText() ?? ''));
    }
    debugPrint('ÉCRAN $why : ${seen.join(' | ')}');
  }
}
