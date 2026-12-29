import 'dart:async';

import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/core/widgets/app_navigation.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/presentation/pages/close_cash_session_page.dart';
import 'package:mobile/features/sales/presentation/widgets/late_tap_guard.dart';

import 'cash_harness.dart';
import 'home_harness.dart' show NoAuth;

/// Tailles des quatre mises en page.
const _windows = {
  'téléphone': Size(390, 844),
  'petit téléphone': Size(320, 568),
  'téléphone en paysage': Size(844, 390),
  'tablette': Size(1180, 820),
  'tablette en portrait': Size(820, 1180),
};

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  void check(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) async {
        await withClock(Clock.fixed(cashNow), () => body(tester));
        expect(tester.takeException(), isNull);
      });

  Finder primary(String label) => find.widgetWithText(PrimaryButton, label);
  final close = primary('Clôturer la caisse');

  Future<void> waitGuard(WidgetTester tester) async {
    await tester.pump(LateTapGuard.delay);
    await tester.pumpAndSettle();
  }

  /// Compte [amount] au total et passe à l'écart.
  Future<void> countTotal(WidgetTester tester, String amount) async {
    await tester.enterText(find.byType(TextField), amount);
    await tester.pumpAndSettle();
    await tester.tap(primary('Continuer'));
    await waitGuard(tester);
  }

  group('comptage à l’aveugle', () {
    for (final MapEntry(key: name, value: size) in _windows.entries) {
      for (final byDenomination in [true, false]) {
        final mode = byDenomination ? 'billets et pièces' : 'total seulement';
        check('$name, $mode : le montant attendu reste caché', (t) async {
          await pumpCash(
            t,
            Routes.cashClose,
            size: size,
            byDenomination: byDenomination,
          );
          expect(find.text('Continuer'), findsOneWidget);
          // Toute la page, même hors de l'écran.
          for (final hidden in [
            'Vous devriez avoir',
            'Dans le tiroir',
            '64 000',
          ]) {
            expect(
              find.byWidgetPredicate(
                (w) =>
                    w is RichText &&
                    w.text
                        .toPlainText()
                        .replaceAll(RegExp(r'\s'), ' ')
                        .contains(hidden),
                skipOffstage: false,
              ),
              findsNothing,
              reason: hidden,
            );
          }
        });
      }
    }

    check('après le comptage, le montant attendu et l’écart', (t) async {
      await pumpCash(t, Routes.cashClose);
      await enterCount(t);
      await t.tap(primary('Continuer'));
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Vous devriez avoir : ${formatFcfa(_d(64000))}'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Il manque ${formatFcfa(_d(500))}'),
        findsOneWidget,
      );
    });
  });

  group('clôture', () {
    check('un écart exige une explication ; des espaces ne suffisent pas', (
      t,
    ) async {
      final cash = FakeCash();
      await pumpCash(t, Routes.cashClose, cash: cash, byDenomination: false);
      await countTotal(t, '63500');
      bool isEnabled() => t.widget<PrimaryButton>(close).onPressed != null;
      expect(isEnabled(), isFalse);
      await t.enterText(find.byType(TextField), '   ');
      await t.pump();
      expect(isEnabled(), isFalse);
      await t.enterText(find.byType(TextField), 'Monnaie rendue en trop');
      await t.pump();
      expect(isEnabled(), isTrue);

      await t.tap(close);
      await waitGuard(t);
      expect(
        find.textContaining('Il manque ${formatFcfa(_d(500))}.'),
        findsOneWidget,
      );
      await t.tap(close.last);
      await t.pumpAndSettle();
      expect(cash.closed, [(_d(63500), 'Monnaie rendue en trop')]);
    });

    check('deux appels à la suite : une seule clôture', (t) async {
      final gate = Completer<void>();
      final cash = FakeCash(gate: gate);
      await pumpCash(t, Routes.cashClose, cash: cash, byDenomination: false);
      await countTotal(t, '64000');
      pressTwice(t, close);
      await waitGuard(t);
      expect(find.byType(AppDialog), findsOneWidget);
      pressTwice(t, close.last);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(cash.closed, hasLength(1));

      // Pendant l'écriture : ni page vide, ni retour possible.
      expect(find.text('Aucune caisse ouverte'), findsNothing);
      expect(find.text('2 sur 2'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('2 sur 2'), findsOneWidget);

      gate.complete();
      await t.pumpAndSettle();
      expect(find.text('Caisse clôturée'), findsOneWidget);
      expect(cash.closed, hasLength(1));
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final delay in [0, 5, 30, 80, 120, 200, 300, 450]) {
        check('double appui à $delay ms, ${platform.name} : rien de sauté', (
          t,
        ) async {
          final cash = FakeCash();
          await pumpCash(
            t,
            Routes.cashClose,
            cash: cash,
            byDenomination: false,
            platform: platform,
          );
          await t.enterText(find.byType(TextField), '64000');
          await t.pumpAndSettle();

          Future<void> doubleTap(Finder target) async {
            final at = t.getCenter(target);
            await t.tapAt(at);
            await t.pump(Duration(milliseconds: delay));
            await t.tapAt(at);
            await t.pumpAndSettle();
          }

          // « Continuer » puis « Clôturer » sont au même endroit.
          await doubleTap(primary('Continuer'));
          expect(find.byType(AppDialog), findsNothing);
          expect(find.text('2 sur 2'), findsOneWidget);
          await waitGuard(t);
          await doubleTap(close);
          expect(find.byType(AppDialog), findsOneWidget);
          expect(cash.closed, isEmpty);
          await waitGuard(t);
          await doubleTap(close.last);
          expect(cash.closed, hasLength(1));
          // Le bilan reste affiché.
          expect(find.text('Caisse clôturée'), findsOneWidget);
          await waitGuard(t);
          await doubleTap(primary('Terminé'));
          expect(find.text('page ${Routes.home}'), findsOneWidget);
        });
      }
    }

    check('un appui dès l’apparition d’un bouton ne compte pas', (t) async {
      final cash = FakeCash();
      await pumpCash(t, Routes.cashClose, cash: cash, byDenomination: false);
      await countTotal(t, '64000');
      Future<void> tapEarly(Finder button) async {
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        await t.tapAt(t.getCenter(button));
        await t.pumpAndSettle();
      }

      await t.tap(close);
      await tapEarly(close.last);
      expect(find.byType(AppDialog), findsOneWidget);
      expect(cash.closed, isEmpty);
      await waitGuard(t);
      await t.tap(close.last);
      await tapEarly(primary('Terminé'));
      expect(find.text('Caisse clôturée'), findsOneWidget);
    });

    check('bilan : le retour du système mène à l’accueil', (t) async {
      await pumpCash(t, Routes.cashClose, byDenomination: false);
      await countTotal(t, '64000');
      await t.tap(close);
      await waitGuard(t);
      await t.tap(close.last);
      await waitGuard(t);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('page ${Routes.home}'), findsOneWidget);
    });

    for (final isCashier in [false, true]) {
      check('bilan ${isCashier ? 'du caissier : sans' : 'du gérant : avec'} '
          'le bénéfice', (t) async {
        await pumpCash(
          t,
          Routes.cashClose,
          byDenomination: false,
          isCashier: isCashier,
        );
        await countTotal(t, '64000');
        await t.tap(close);
        await waitGuard(t);
        await t.tap(close.last);
        await t.pumpAndSettle();
        expect(find.text('Chiffre d’affaires'), findsOneWidget);
        expect(
          find.text('Bénéfice estimé'),
          isCashier ? findsNothing : findsOneWidget,
        );
      });
    }

    check('la rotation garde le comptage et l’explication', (t) async {
      await pumpCash(t, Routes.cashClose);
      await enterCount(t);
      Future<void> resize(Size size) async {
        t.view.physicalSize = size;
        await t.pumpAndSettle();
      }

      Finder total() =>
          find.bySemanticsLabel('Total compté : ${formatFcfa(_d(63500))}');
      for (final size in _windows.values) {
        await resize(size);
        expect(total(), findsOneWidget, reason: '$size');
      }
      await resize(const Size(390, 844));
      await t.tap(primary('Continuer'));
      await waitGuard(t);
      await t.enterText(find.byType(TextField), 'Monnaie');
      await t.pump();
      for (final size in _windows.values) {
        await resize(size);
        expect(find.text('Monnaie'), findsOneWidget, reason: '$size');
      }
      // « Recompter » retrouve les quantités.
      await resize(const Size(390, 844));
      await t.scrollUntilVisible(
        find.text('Recompter le tiroir'),
        80,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Recompter le tiroir'));
      await t.pumpAndSettle();
      expect(total(), findsOneWidget);
    });

    check('tablette : quitter un comptage commencé se confirme', (t) async {
      await pumpCash(t, Routes.cashClose, size: _windows['tablette']!);
      await t.tap(find.byTooltip('Augmenter').first);
      await t.pump();
      final stock = find.descendant(
        of: find.byType(AppRail),
        matching: find.text('Stock'),
      );
      await t.tap(stock);
      await t.pumpAndSettle();
      expect(find.text('Abandonner ce comptage ?'), findsOneWidget);
      await t.tap(find.text('Continuer le comptage'));
      await t.pumpAndSettle();
      expect(find.text('1 sur 2'), findsOneWidget);
      await t.tap(stock);
      await t.pumpAndSettle();
      await t.tap(find.text('Abandonner'));
      await t.pumpAndSettle();
      expect(find.text('page ${Routes.inventory}'), findsOneWidget);
    });
  });

  group('passation : après la clôture', () {
    Future<_CountingAuth> closeThen(
      WidgetTester t,
      CloseFollowUp then,
      FakeCash cash,
    ) async {
      final auth = _CountingAuth();
      await pumpCash(
        t,
        '${Routes.cashClose}?then=${then.query}',
        cash: cash,
        byDenomination: false,
        auth: () => auth,
      );
      await countTotal(t, '64000');
      await t.tap(close);
      await waitGuard(t);
      pressTwice(t, close.last);
      await t.pumpAndSettle();
      expect(cash.closed, hasLength(1));
      // Le bilan est réservé à la clôture ordinaire.
      expect(find.text('Votre journée'), findsNothing);
      return auth;
    }

    check('« changer d’utilisateur » : choix du profil, une fois', (t) async {
      final auth = await closeThen(t, CloseFollowUp.switchOperator, FakeCash());
      expect(auth.switches, 1);
      expect(find.text('Ouvrir votre caisse'), findsNothing);
    });

    check('« ouvrir ma caisse » : ouverture proposée, rien d’ouvert', (
      t,
    ) async {
      final cash = FakeCash();
      final auth = await closeThen(t, CloseFollowUp.reopen, cash);
      expect(auth.switches, 0);
      expect(find.text('Ouvrir votre caisse'), findsOneWidget);
      expect(cash.opened, isEmpty);
    });
  });

  group('ouverture', () {
    check('deux appels à la suite : une seule ouverture', (t) async {
      final gate = Completer<void>();
      final cash = FakeCash(isOpen: false, gate: gate);
      await pumpCash(t, 'open', cash: cash, byDenomination: false);
      await t.enterText(find.byType(TextField), '30000');
      await waitGuard(t);
      pressTwice(t, find.byType(PrimaryButton));
      await t.pump();
      // Pas de retour pendant l'écriture.
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Fond de caisse'), findsOneWidget);
      gate.complete();
      await t.pumpAndSettle();
      expect(cash.opened, [_d(30000)]);
      expect(find.text('page ${Routes.home}'), findsOneWidget);
    });

    check('« Comme à la dernière clôture » remplit le fond', (t) async {
      final cash = FakeCash(isOpen: false);
      await pumpCash(t, 'open', cash: cash, byDenomination: false);
      await t.tap(find.textContaining('Comme à la dernière clôture'));
      await waitGuard(t);
      await t.tap(find.byType(PrimaryButton));
      await t.pumpAndSettle();
      expect(cash.opened, [_d(41200)]);
    });

    check('tablette : sans menu, qui perdrait l’action interrompue', (t) async {
      await pumpCash(
        t,
        'open',
        cash: FakeCash(isOpen: false),
        size: _windows['tablette']!,
      );
      expect(find.byType(AppRail), findsNothing);
    });
  });

  group('entrée et sortie', () {
    check('deux appels à la suite : un seul mouvement', (t) async {
      final gate = Completer<void>();
      final cash = FakeCash(gate: gate);
      await pumpCash(t, Routes.cashRegister, cash: cash);
      await t.tap(find.text('Sortie'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, '5000');
      await t.pumpAndSettle();
      await t.tap(find.text('Retrait'));
      await t.pumpAndSettle();
      pressTwice(t, find.byType(PrimaryButton).last);
      await t.pump();
      gate.complete();
      await t.pumpAndSettle();
      expect(cash.movements, hasLength(2));
      expect(find.text('Sortie d’argent'), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Vous devriez avoir dans le tiroir : ${formatFcfa(_d(59000))}',
        ),
        findsOneWidget,
      );
    });

    check('double appui sur « Sortie » : la feuille reste ouverte', (t) async {
      await pumpCash(t, Routes.cashRegister);
      final at = t.getCenter(find.text('Sortie'));
      await t.tapAt(at);
      await t.pump(const Duration(milliseconds: 80));
      await t.tapAt(at);
      await t.pumpAndSettle();
      expect(find.text('Sortie d’argent'), findsOneWidget);
    });

    check('formule Découverte : l’offre est expliquée', (t) async {
      await pumpCash(t, Routes.cashRegister, isFreePlan: true);
      await t.tap(find.text('Entrée'));
      await t.pumpAndSettle();
      expect(find.text('Entrée d’argent'), findsNothing);
      expect(find.textContaining('Cette fonction'), findsOneWidget);
    });
  });

  group('droits et formules', () {
    check('caissier : ni historique, ni entrée, ni sortie', (t) async {
      for (final size in [_windows['téléphone']!, _windows['tablette']!]) {
        await pumpCash(t, Routes.cashRegister, isCashier: true, size: size);
        expect(close, findsOneWidget);
        for (final hidden in [
          'Entrée',
          'Sortie',
          'Clôtures précédentes',
          'Voir tout',
        ]) {
          expect(find.text(hidden), findsNothing, reason: hidden);
        }
        expect(find.widgetWithText(TextButton, 'Historique'), findsNothing);
      }
    });

    check('Découverte : total seulement, et pas d’anciennes clôtures', (
      t,
    ) async {
      await pumpCash(
        t,
        Routes.cashRegister,
        isFreePlan: true,
        size: _windows['tablette']!,
      );
      expect(find.text('Clôtures précédentes'), findsNothing);
      await pumpCash(t, Routes.cashClose, isFreePlan: true);
      expect(find.text('Total compté'), findsOneWidget);
      expect(find.byTooltip('Augmenter'), findsNothing);
      expect(find.textContaining('formule Starter'), findsOneWidget);
    });

    check('Starter : billets et pièces à compter', (t) async {
      await pumpCash(t, Routes.cashClose);
      expect(find.byTooltip('Augmenter'), findsWidgets);
      expect(find.textContaining('formule Starter'), findsNothing);
    });
  });

  check('« Renvoyer la clôture », deux appels : un seul envoi', (t) async {
    final cash = FakeCash(
      isOpen: false,
      gate: Completer<void>(),
      history: [
        closedCash(
          0,
          rejectionCode: CashRegisterException.closingNoteRequired,
          syncStatus: CashSyncStatus.rejected,
        ),
      ],
    );
    await pumpCash(
      t,
      Routes.cashSessionDetail.replaceFirst(':id', 'closed0'),
      cash: cash,
    );
    await t.enterText(find.byType(TextField), 'Vente oubliée');
    await t.pump();
    pressTwice(t, primary('Renvoyer la clôture'));
    await t.pump();
    expect(cash.resubmitted, ['Vente oubliée']);
    cash.gate!.complete();
    await t.pumpAndSettle();
  });
}

Decimal _d(int value) => Decimal.fromInt(value);

/// Compte les « Changer d'utilisateur » demandés.
class _CountingAuth extends NoAuth {
  int switches = 0;

  @override
  Future<void> switchOperator() async => switches++;
}
