import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/features/activity/domain/entities/activity_item.dart';
import 'package:mobile/features/activity/domain/repositories/activity_repository.dart';
import 'package:mobile/features/activity/presentation/providers/activity_providers.dart';
import 'package:mobile/features/activity/providers/activity_di_providers.dart';
import 'package:mobile/features/devices/domain/entities/device.dart';
import 'package:mobile/features/devices/presentation/providers/devices_providers.dart';
import 'package:mobile/features/home/presentation/providers/home_providers.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/domain/repositories/members_repository.dart';
import 'package:mobile/features/members/presentation/providers/members_providers.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mobile/features/sales/domain/repositories/sales_repository.dart';
import 'package:mobile/features/sales/providers/sales_di_providers.dart';
import 'package:mocktail/mocktail.dart';

import 'permission_fixtures.dart';
import 'subscription_fixtures.dart';

/// Dépôt de ventes simulé (ventes du jour par membre).
class MockSalesRepository extends Mock implements SalesRepository {}

/// Journal d'activité simulé (dernière vente d'un employé).
class MockActivityRepository extends Mock implements ActivityRepository {}

/// Dépôt de membres simulé (écritures de la fiche).
class MockMembersRepository extends Mock implements MembersRepository {}

/// Jeton d'authentification renforcée toujours valable : la fiche ne
/// demande pas le mot de passe.
class ValidStepUp extends StepUpSession {
  @override
  StepUpToken? build() => StepUpToken(
    value: 'jeton',
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
}

/// Membre de test.
StoreMember teamMember(
  String id,
  String name, {
  MemberRole role = MemberRole.cashier,
  bool isActive = true,
  bool pinSet = true,
  MemberDisabledReason? reason,
}) => StoreMember(
  id: id,
  displayName: name,
  role: role,
  isActive: isActive,
  disabledReason: reason,
  pinSet: pinSet,
  credentialVersion: 1,
);

/// Ventes du jour : [count] ventes pour [total] FCFA.
DailyStats todayStats(int count, int total) => (
  saleCount: count,
  totalAmount: Decimal.fromInt(total),
  cashTotal: Decimal.fromInt(total),
  mobileMoneyTotal: Decimal.zero,
  refundTotal: Decimal.zero,
);

/// Fausses dépendances de « Équipe » et de la fiche. [members] est relu à
/// chaque rechargement : un test peut le modifier après une écriture.
class TeamHarness {
  /// Crée le banc de test.
  TeamHarness({
    required this.members,
    this.stats = const {},
    this.online = true,
    this.lastSale,
    this.reviewCount,
    this.permissions,
  }) {
    registerFallbackValue(
      ActivityQuery(from: DateTime(2026), to: DateTime(2026)),
    );
    when(
      () => sales.watchTodayStats(performedBy: any(named: 'performedBy')),
    ).thenAnswer((inv) {
      final id = inv.namedArguments[#performedBy] as String?;
      return Stream.value(stats[id] ?? todayStats(0, 0));
    });
    when(
      () => activity.activity(
        any(),
        cursor: any(named: 'cursor'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => ActivityFeedPage(items: [?lastSale]));
  }

  /// Membres renvoyés par le serveur.
  List<StoreMember> members;

  /// Ventes du jour par id de membre.
  final Map<String, DailyStats> stats;

  /// Connexion.
  final bool online;

  /// Dernière vente renvoyée par l'activité.
  final ActivityItem? lastSale;

  /// Opérations à vérifier (null : inconnu).
  final ({int count, bool more})? reviewCount;

  /// Permissions de l'opérateur (null : toutes).
  final Override? permissions;

  /// Ventes.
  final sales = MockSalesRepository();

  /// Activité.
  final activity = MockActivityRepository();

  /// Membres (écritures).
  final membersRepo = MockMembersRepository();

  /// Surcharges des providers.
  List<Override> get overrides => [
    allFeaturesOverride,
    permissions ?? allPermissionsOverride,
    storeMembersProvider.overrideWith((ref) async => members),
    salesRepositoryProvider.overrideWithValue(sales),
    activityRepositoryProvider.overrideWithValue(activity),
    membersRepositoryProvider.overrideWithValue(membersRepo),
    todayProvider.overrideWithValue(DateTime(2026, 12, 12)),
    isOnlineProvider.overrideWith((ref) => Stream.value(online)),
    operationsToReviewCountProvider.overrideWithValue(reviewCount),
    devicesProvider.overrideWith(
      (ref) async => [
        for (final id in ['d1', 'd2'])
          Device(
            id: id,
            name: 'Téléphone $id',
            platform: 'android',
            appBuild: 20,
            enrolledAt: DateTime(2026, 11),
            isCurrent: id == 'd1',
          ),
      ],
    ),
    stepUpSessionProvider.overrideWith(ValidStepUp.new),
  ];

  /// Monte [home] à la taille [size].
  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(400, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(theme: AppTheme.light(), home: home),
      ),
    );
    await tester.pumpAndSettle();
  }
}
