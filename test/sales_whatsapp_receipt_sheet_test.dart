import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/providers/seller_profile_provider.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/widgets/whatsapp_receipt_sheet.dart';

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique Awa', isSubjectToVat: false);
}

class _Seller extends SellerProfile {
  @override
  Future<String?> build() async => null;
}

final _sale = Sale(
  id: 'v1',
  receiptNumber: 0,
  totalAmount: Decimal.fromInt(1500),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 11, 24, 9, 5),
  discountAmount: Decimal.zero,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  /// Affiche la feuille ; renvoie les liens ouverts par le lanceur simulé.
  Future<List<Uri>> pumpSheet(
    WidgetTester tester, {
    bool launchSucceeds = true,
    bool online = true,
    Size size = const Size(390, 844),
    double textScale = 1,
    Future<void>? delay,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final opened = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeConfigProvider.overrideWith(_Store.new),
          sellerProfileProvider.overrideWith(_Seller.new),
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppSheet<void>(
                  context: context,
                  builder: (_) => WhatsAppReceiptSheet(
                    sale: _sale,
                    launcher: (uri) async {
                      opened.add(uri);
                      await delay;
                      return launchSucceeds;
                    },
                  ),
                ),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    return opened;
  }

  Future<void> send(WidgetTester tester) async {
    await tester.tap(find.text('Ouvrir WhatsApp'));
    await tester.pumpAndSettle();
  }

  testWidgets('numéro saisi : WhatsApp ouvert sur ce numéro, reçu provisoire', (
    tester,
  ) async {
    final opened = await pumpSheet(tester);
    await tester.enterText(find.byType(AppTextField), '0700000000');
    await send(tester);

    // L'application d'abord : pas de choix « Ouvrir avec » sur Android.
    expect(opened, hasLength(1));
    expect(opened.single.scheme, 'whatsapp');
    expect(opened.single.queryParameters['phone'], '2250700000000');
    final text = opened.single.queryParameters['text']!;
    expect(text, startsWith('*Boutique Awa*'));
    expect(text, contains('Reçu provisoire'));
  });

  testWidgets('numéro vide : WhatsApp propose de choisir le contact', (
    tester,
  ) async {
    final opened = await pumpSheet(tester);
    await send(tester);

    expect(opened.single.scheme, 'whatsapp');
    expect(opened.single.queryParameters.containsKey('phone'), isFalse);
    expect(opened.single.queryParameters['text'], contains('Boutique Awa'));
  });

  testWidgets('numéro invalide : erreur, WhatsApp pas ouvert', (tester) async {
    final opened = await pumpSheet(tester);
    // Ligne fixe : pas de WhatsApp.
    await tester.enterText(find.byType(AppTextField), '2720000000');
    await send(tester);

    expect(opened, isEmpty);
    expect(
      find.text('Numéro mobile invalide (ex. 07 00 00 00 00).'),
      findsOneWidget,
    );
  });

  testWidgets('WhatsApp absent : message, la feuille reste ouverte', (
    tester,
  ) async {
    final opened = await pumpSheet(tester, launchSucceeds: false);
    await send(tester);

    // Application puis wa.me en secours, tous deux en échec.
    expect(opened.map((u) => u.scheme), ['whatsapp', 'https']);
    expect(
      find.text('Impossible d’ouvrir WhatsApp sur ce téléphone.'),
      findsOneWidget,
    );
    expect(find.text('Ouvrir WhatsApp'), findsOneWidget);
  });

  testWidgets('hors ligne : conseille de choisir le contact dans WhatsApp', (
    tester,
  ) async {
    await pumpSheet(tester, online: false);
    expect(find.textContaining('Sans connexion'), findsOneWidget);
  });

  testWidgets('en ligne : pas de message de connexion', (tester) async {
    await pumpSheet(tester);
    expect(find.textContaining('Sans connexion'), findsNothing);
  });

  testWidgets('WhatsApp ouvert : la feuille se ferme', (tester) async {
    await pumpSheet(tester);
    await send(tester);
    expect(find.byType(WhatsAppReceiptSheet), findsNothing);
  });

  testWidgets('« Fermer » : rien n’est envoyé', (tester) async {
    final opened = await pumpSheet(tester);
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.byType(WhatsAppReceiptSheet), findsNothing);
    expect(opened, isEmpty);
  });

  testWidgets('ouverture en cours : un second appui n’envoie rien', (
    tester,
  ) async {
    final pending = Completer<void>();
    final opened = await pumpSheet(tester, delay: pending.future);
    await tester.tap(find.text('Ouvrir WhatsApp'));
    await tester.pump();
    await tester.tap(find.text('Ouverture…'));
    await tester.pump();
    expect(opened, hasLength(1));
    pending.complete();
    await tester.pumpAndSettle();
    expect(opened, hasLength(1));
  });

  testWidgets('hors ligne : la consigne se lit en entier', (tester) async {
    await pumpSheet(tester, online: false, size: const Size(320, 568));
    final message = tester.renderObject<RenderParagraph>(
      find.textContaining('partira au retour du réseau'),
    );
    expect(message.didExceedMaxLines, isFalse);
  });

  for (final (name, size, textScale, keyboard) in [
    ('téléphone, clavier ouvert', const Size(390, 844), 1.0, 336.0),
    ('petit écran, 200 %, clavier', const Size(320, 568), 2.0, 260.0),
    ('paysage, clavier ouvert', const Size(844, 390), 1.0, 210.0),
    ('paysage, 200 %, clavier', const Size(844, 390), 2.0, 210.0),
  ]) {
    testWidgets('utilisable hors ligne : $name', (tester) async {
      final opened = await pumpSheet(
        tester,
        online: false,
        size: size,
        textScale: textScale,
      );
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();

      final visible = size.height - keyboard;
      await tester.ensureVisible(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(visible),
      );
      await tester.enterText(find.byType(TextField), '0700000000');
      await tester.pumpAndSettle();
      final button = find.widgetWithText(PrimaryButton, 'Ouvrir WhatsApp');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(visible));
      expect(tester.takeException(), isNull);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(opened.single.queryParameters['phone'], '2250700000000');
    });
  }
}
