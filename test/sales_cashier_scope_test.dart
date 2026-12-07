import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/database/app_database.dart' hide Member;
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/providers/permissions_provider.dart';
import 'package:mobile/features/sales/data/repositories/sales_repository_impl.dart';

/// TD-6 : un caissier ne voit que ses propres ventes du jour.
void main() {
  late AppDatabase db;
  late SalesRepositoryImpl repo;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));

  Future<void> sale(String id, String? member, DateTime at, String total) => db
      .into(db.sales)
      .insert(
        SalesCompanion.insert(
          id: id,
          receiptNumber: 0,
          totalAmount: total,
          vatAmount: '0',
          paymentMethod: 'cash',
          createdAt: at,
          performedByMemberId: Value(member),
        ),
      );

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SalesRepositoryImpl(
      db: db,
      syncQueue: SyncQueueRepository(db: db),
      dio: Dio(),
    );
    final noon = today.add(const Duration(hours: 12));
    await sale('mine', 'c1', noon, '1000');
    await sale('other', 'c2', noon, '5000');
    await sale('owner', null, noon, '7000');
    await sale(
      'mine-yesterday',
      'c1',
      yesterday.add(const Duration(hours: 9)),
      '300',
    );
  });

  tearDown(() => db.close());

  test('ventes du jour : celles du membre seulement', () async {
    final mine = await repo
        .watchSalesByDateRange(today, today, performedBy: 'c1')
        .first;
    expect(mine.map((s) => s.id), ['mine']);
    expect(mine.single.performedByMemberId, 'c1');

    final all = await repo.watchSalesByDateRange(today, today).first;
    expect(all, hasLength(3));
  });

  test('totaux du jour : ceux du membre seulement', () async {
    final stats = await repo.watchTodayStats(performedBy: 'c1').first;
    expect(stats.saleCount, 1);
    expect(stats.totalAmount.toString(), '1000');

    final all = await repo.watchTodayStats().first;
    expect(all.saleCount, 3);
  });

  group('salesScopeProvider', () {
    test('caissier (sales.view_own) : ses ventes', () async {
      const cashier = Member(
        id: 'c1',
        displayName: 'Koffi',
        role: 'cashier',
        credentialVersion: 1,
        pinSet: true,
        permissions: {},
      );
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(() => _SignedIn(cashier))],
      );
      addTearDown(container.dispose);
      container.listen(authProvider, (_, _) {});
      await container.read(authProvider.future);
      expect(container.read(salesScopeProvider), 'c1');
    });

    test('propriétaire : toutes les ventes', () async {
      const owner = Member(
        id: 'o1',
        displayName: 'Zoé',
        role: 'owner',
        credentialVersion: 1,
        pinSet: true,
      );
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(() => _SignedIn(owner))],
      );
      addTearDown(container.dispose);
      container.listen(authProvider, (_, _) {});
      await container.read(authProvider.future);
      expect(container.read(salesScopeProvider), isNull);
    });
  });
}

class _SignedIn extends Auth {
  _SignedIn(this._member);

  final Member _member;

  @override
  Future<AuthStatus> build() async => AuthAuthenticated(
    const User(id: 'u1', phoneNumber: '+2250700000001'),
    member: _member,
  );
}
