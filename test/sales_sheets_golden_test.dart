import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/features/sales/domain/entities/discount.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/widgets/discount_sheet.dart';
import 'package:mobile/features/sales/presentation/widgets/whatsapp_receipt_sheet.dart';

import 'golden_harness.dart';

const _phone = Size(390, 844);
const _small = Size(320, 568);
const _landscape = Size(844, 390);

final _tenPercent = Discount(
  type: DiscountType.percentage,
  value: Decimal.fromInt(10),
);

final _sale = Sale(
  id: 'v1',
  receiptNumber: 13,
  totalAmount: Decimal.fromInt(9000),
  vatAmount: Decimal.zero,
  paymentMethod: PaymentMethod.cash,
  createdAt: DateTime(2026, 12, 27, 11, 42),
  discountAmount: Decimal.zero,
);

void _openDiscount(BuildContext context) => showDiscountSheet(
  context,
  title: 'Remise sur le total',
  gross: Decimal.fromInt(9000),
  initial: _tenPercent,
);

void _openLineDiscount(BuildContext context) => showDiscountSheet(
  context,
  title: 'Remise · Huile végétale raffinée bidon 5 L',
  gross: Decimal.fromInt(1250000),
  initial: Discount(type: DiscountType.amount, value: Decimal.fromInt(2000)),
);

void _openWhatsApp(BuildContext context) =>
    showWhatsAppReceiptSheet(context, sale: _sale);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
    // Curseur toujours affiché : l'image ne dépend pas de l'instant.
    EditableText.debugDeterministicCursor = true;
  });
  tearDownAll(() => EditableText.debugDeterministicCursor = false);

  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext context) onOpen, {
    Size size = _phone,
    bool dark = false,
    double textScale = 1,
    double keyboard = 0,
    bool online = true,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: (dark ? AppTheme.dark() : AppTheme.light()).copyWith(
            platform: platform,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => onOpen(context),
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    // Le champ est actif sur les deux maquettes.
    await tester.showKeyboard(find.byType(TextField));
    await tester.pumpAndSettle();
  }

  Future<void> matches(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/sheet_$name.png'),
  );

  for (final (name, onOpen) in [
    ('discount', _openDiscount),
    ('whatsapp', _openWhatsApp),
  ]) {
    testWidgets('$name : maquette', (tester) async {
      await open(tester, onOpen);
      await matches(name);
    }, skip: skipGoldens);

    testWidgets('$name : sombre', (tester) async {
      await open(tester, onOpen, dark: true);
      await matches('${name}_dark');
    }, skip: skipGoldens);

    testWidgets('$name : iPhone', (tester) async {
      await open(tester, onOpen, platform: TargetPlatform.iOS);
      await matches('${name}_ios');
    }, skip: skipGoldens);

    testWidgets('$name : paysage, clavier ouvert', (tester) async {
      await open(tester, onOpen, size: _landscape, keyboard: 200);
      await matches('${name}_landscape_keyboard');
    }, skip: skipGoldens);
  }

  testWidgets('remise d’un article, petit écran, texte à 200 %', (
    tester,
  ) async {
    await open(tester, _openLineDiscount, size: _small, textScale: 2);
    await matches('discount_text_200');
  }, skip: skipGoldens);

  testWidgets('WhatsApp hors ligne', (tester) async {
    await open(tester, _openWhatsApp, online: false);
    await matches('whatsapp_offline');
  }, skip: skipGoldens);

  // Écran très haut : tout le contenu est affiché, sans défilement.
  for (final (name, onOpen) in [
    ('remise', _openDiscount),
    ('remise d’un article', _openLineDiscount),
    ('WhatsApp', _openWhatsApp),
  ]) {
    testWidgets('$name : aucun mot coupé, rien de tronqué à 200 % sur 320', (
      tester,
    ) async {
      await open(
        tester,
        onOpen,
        size: const Size(320, 2400),
        textScale: 2,
        online: false,
      );
      expect(tester.takeException(), isNull);
      final texts = tester.renderObjectList<RenderParagraph>(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(RichText),
        ),
      );
      for (final text in texts) {
        final content = text.text.toPlainText();
        expect(text.didExceedMaxLines, isFalse, reason: content);
        expect(
          text.getMinIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(text.constraints.maxWidth + 0.5),
          reason: content,
        );
      }
    });
  }
}
