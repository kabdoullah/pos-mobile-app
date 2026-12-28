import 'dart:async';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:mobile/features/catalog/presentation/widgets/product_form.dart';
import 'package:mobile/features/catalog/providers/catalog_di_providers.dart';

class _MockCatalog extends Mock implements CatalogRepository {}

/// Photo choisie dans « Nouveau produit » : le produit d'abord, la photo
/// ensuite, et jamais l'un perdu à cause de l'autre.
void main() {
  late _MockCatalog catalog;
  late List<Product?> done;

  setUpAll(() => registerFallbackValue(File('x')));

  final product = Product(
    id: 'p1',
    name: 'Coca',
    sellingPrice: Decimal.fromInt(500),
    updatedAt: DateTime(2026),
  );

  Future<Product> create() => catalog.createProduct(
    name: any(named: 'name'),
    sellingPrice: any(named: 'sellingPrice'),
    purchasePrice: any(named: 'purchasePrice'),
    barcode: any(named: 'barcode'),
    currentStock: any(named: 'currentStock'),
    minStock: any(named: 'minStock'),
    categoryId: any(named: 'categoryId'),
  );

  setUp(() {
    done = [];
    catalog = _MockCatalog();
    when(catalog.watchCategories).thenAnswer((_) => Stream.value(const []));
    when(catalog.watchProducts).thenAnswer((_) => Stream.value(const []));
    when(create).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return product;
    });
    when(
      () => catalog.uploadProductImage(any(), any()),
    ).thenAnswer((_) => Future.delayed(const Duration(milliseconds: 300)));
  });

  Future<void> pumpForm(WidgetTester tester, {bool isOnline = true}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/image_picker'),
      (call) async => '/tmp/photo-absente.jpg',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(catalog),
          isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          // Comme dans l'app : le formulaire se ferme dès l'enregistrement,
          // alors que la photo part encore.
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => done.isNotEmpty
                  ? const SizedBox()
                  : ProductForm(
                      onDone: (product) => setState(() => done.add(product)),
                    ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Le formulaire lit l'état du réseau sans l'écouter.
    ProviderScope.containerOf(
      tester.element(find.byType(ProductForm)),
    ).listen(isOnlineProvider, (_, _) {});
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Nom du produit'),
      'Coca',
    );
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Prix de vente'),
      '1500',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> pickPhoto(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Ajouter une photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter une photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir dans la galerie'));
    await tester.pumpAndSettle();
    expect(find.text('Changer la photo'), findsOneWidget);
  }

  testWidgets('la photo part après l’enregistrement, avec l’id du produit', (
    tester,
  ) async {
    await pumpForm(tester);
    await pickPhoto(tester);
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductForm), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));

    verifyInOrder([create, () => catalog.uploadProductImage('p1', any())]);
    expect(done, [product]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('échec de la photo : le produit reste, un message le dit', (
    tester,
  ) async {
    when(() => catalog.uploadProductImage(any(), any())).thenAnswer(
      (_) => Future.delayed(
        const Duration(milliseconds: 300),
        () => throw Exception('serveur'),
      ),
    );
    await pumpForm(tester);
    await pickPhoto(tester);
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductForm), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(done, [product]);
    verify(create).called(1);
    expect(
      find.textContaining('« Coca » est enregistré, mais pas sa photo'),
      findsOneWidget,
    );
  });

  testWidgets('sans Internet : produit enregistré, photo non envoyée', (
    tester,
  ) async {
    await pumpForm(tester, isOnline: false);
    await pickPhoto(tester);
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    expect(done, [product]);
    verifyNever(() => catalog.uploadProductImage(any(), any()));
    expect(find.textContaining('mais pas sa photo'), findsOneWidget);
  });

  testWidgets('sans photo : rien n’est envoyé, aucun message', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    expect(done, [product]);
    verifyNever(() => catalog.uploadProductImage(any(), any()));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('deux appuis rapides ne créent qu’un produit', (tester) async {
    // Lecture des noms existants : c'est pendant cette attente que le second
    // appui arrive.
    when(catalog.watchProducts).thenAnswer(
      (_) => Stream.fromFuture(
        Future.delayed(const Duration(milliseconds: 80), () => const []),
      ),
    );
    await pumpForm(tester);
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    verify(create).called(1);
    expect(done, [product]);
  });

  testWidgets('prix affiché « 1 500 », enregistré 1500', (tester) async {
    await pumpForm(tester);
    expect(find.text('1\u00A0500'), findsOneWidget);
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    verify(
      () => catalog.createProduct(
        name: 'Coca',
        sellingPrice: '1500',
        purchasePrice: null,
        barcode: null,
        currentStock: null,
        minStock: null,
        categoryId: null,
      ),
    ).called(1);
  });

  testWidgets('prix avec une virgule : refusé, jamais recollé', (tester) async {
    await pumpForm(tester);
    await tester.enterText(
      find.widgetWithText(AppTextField, 'Prix de vente'),
      '1500,5',
    );
    await tester.tap(find.text('Enregistrer le produit'));
    await tester.pumpAndSettle();

    expect(
      find.text('Entrez un montant en chiffres, sans virgule.'),
      findsOneWidget,
    );
    verifyNever(create);
  });
}
