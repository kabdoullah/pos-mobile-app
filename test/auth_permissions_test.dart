import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/features/auth/data/models/auth_models.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/presentation/widgets/require_permission.dart';

import 'permission_fixtures.dart';

Member _member(String role, Set<AppPermission> permissions) => Member(
  id: 'm1',
  displayName: 'Koffi',
  role: role,
  credentialVersion: 1,
  pinSet: true,
  permissions: permissions,
);

const _cashier = {
  AppPermission.catalogView,
  AppPermission.salesCreate,
  AppPermission.salesViewOwn,
  AppPermission.cashOpen,
  AppPermission.cashClose,
  AppPermission.storeView,
};

void main() {
  group('AppPermission.fromKeys', () {
    test('clés du serveur converties, clé inconnue ignorée', () {
      expect(
        AppPermission.fromKeys(['catalog.view', 'sales.create', 'futur.x']),
        {AppPermission.catalogView, AppPermission.salesCreate},
      );
    });

    test('profil en cache sans permissions (8.2) : liste vide', () {
      final dto = MemberDto.fromJson({
        'id': 'm1',
        'display_name': 'Awa',
        'role': 'owner',
        'credential_version': 1,
        'pin_set': true,
      });
      expect(dto.permissions, isEmpty);
    });
  });

  group('Member.operatorPermissions', () {
    test('propriétaire : tout, même sans liste', () {
      final owner = _member('owner', const {});
      for (final p in AppPermission.values) {
        expect(owner.operatorPermissions.can(p), isTrue, reason: p.key);
      }
    });

    test('caissier : seulement sa liste', () {
      final cashier = _member('cashier', _cashier);
      expect(
        cashier.operatorPermissions.can(AppPermission.salesCreate),
        isTrue,
      );
      expect(
        cashier.operatorPermissions.can(AppPermission.catalogEdit),
        isFalse,
      );
      expect(
        cashier.operatorPermissions.can(AppPermission.salesViewAll),
        isFalse,
      );
    });

    test('aucune session : rien', () {
      expect(OperatorPermissions.none.can(AppPermission.catalogView), isFalse);
    });
  });

  group('permissionRedirect', () {
    final cashier = OperatorPermissions.only(_cashier);

    test('propriétaire : aucune page refusée', () {
      for (final route in [
        Routes.productNew,
        Routes.productEdit,
        Routes.saleDetail,
        Routes.cashHistory,
        Routes.devices,
        Routes.subscription,
        Routes.team,
        Routes.teamMember,
      ]) {
        expect(permissionRedirect(route, OperatorPermissions.all), isNull);
      }
    });

    test('caissier : pages sans permission → accueil', () {
      for (final route in [
        Routes.productNew,
        Routes.productEdit,
        Routes.categories,
        Routes.productImport,
        Routes.saleReturn,
        Routes.cashHistory,
        Routes.cashSessionDetail,
        Routes.subscription,
        Routes.subscriptionPayment,
        Routes.devices,
        Routes.operationsToReview,
        Routes.activity,
        Routes.team,
        Routes.teamMember,
        // Le serveur exige `stock.adjust` pour les lire.
        Routes.stockMovements,
        Routes.productStockHistory,
      ]) {
        expect(permissionRedirect(route, cashier), Routes.home, reason: route);
      }
    });

    test('caissier : pages permises et pages non protégées', () {
      for (final route in [
        Routes.home,
        Routes.newSale,
        Routes.saleCheckout,
        Routes.saleScanner,
        // Ses propres ventes du jour (TD-6).
        Routes.saleDetail,
        Routes.salesHistory,
        Routes.productDetail,
        Routes.cashClose,
        Routes.cashRegister,
        Routes.settings,
        Routes.bluetoothSetup,
      ]) {
        expect(permissionRedirect(route, cashier), isNull, reason: route);
      }
    });
  });

  group('RequirePermission', () {
    Future<void> pump(WidgetTester tester, Set<AppPermission> granted) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: [onlyPermissionsOverride(granted)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const RequirePermission(
                permission: AppPermission.salesViewAll,
                fallback: NoAccessView(),
                child: Text('Historique'),
              ),
            ),
          ),
        );

    testWidgets('permission accordée : contenu affiché', (tester) async {
      await pump(tester, const {AppPermission.salesViewAll});
      expect(find.text('Historique'), findsOneWidget);
      expect(find.text('Accès réservé'), findsNothing);
    });

    testWidgets('sans la permission : « Accès réservé »', (tester) async {
      await pump(tester, const {AppPermission.salesCreate});
      expect(find.text('Historique'), findsNothing);
      expect(find.text('Accès réservé'), findsOneWidget);
    });
  });
}
