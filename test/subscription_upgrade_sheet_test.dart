import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/subscription/domain/entities/subscription.dart';
import 'package:mobile/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:mobile/features/subscription/presentation/widgets/upgrade_sheet.dart';

import 'permission_fixtures.dart';

void main() {
  testWidgets('aucune formule en vente ne l’inclut : texte neutre, pas de '
      'nom de formule inventé', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allPermissionsOverride,
          // Formule qui l'inclut retirée de la vente : catalogue sans elle.
          subscriptionCatalogProvider.overrideWith(
            (ref) async => const SubscriptionCatalog(
              plans: [],
              payment: PaymentInstructions(available: false),
              freeHistoryDays: 30,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: UpgradeSheet(feature: PlanFeature.employees),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('n’est pas incluse dans votre formule'),
      findsOneWidget,
    );
    expect(find.textContaining('Starter'), findsNothing);
  });
}
