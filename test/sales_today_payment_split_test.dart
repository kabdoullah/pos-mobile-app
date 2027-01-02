import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/sync/sync_queue_repository.dart';
import 'package:mobile/database/app_database.dart';
import 'package:mobile/features/sales/data/repositories/sales_repository_impl.dart';

/// Totaux du jour : une vente payée « Les deux » se partage entre les espèces
/// et le mobile money, comme dans le montant attendu du tiroir.
void main() {
  late AppDatabase db;
  late SalesRepositoryImpl repo;
  final now = DateTime.now();
  final noon = DateTime(now.year, now.month, now.day, 12);

  Future<void> sale(
    String id,
    String method,
    String total, {
    String? cash,
    String? mobile,
  }) => db
      .into(db.sales)
      .insert(
        SalesCompanion.insert(
          id: id,
          receiptNumber: 0,
          totalAmount: total,
          vatAmount: '0',
          paymentMethod: method,
          createdAt: noon,
          cashAmount: Value(cash),
          mobileMoneyAmount: Value(mobile),
        ),
      );

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = SalesRepositoryImpl(
      db: db,
      syncQueue: SyncQueueRepository(db: db),
      dio: Dio(),
    );
  });

  tearDown(() => db.close());

  Future<void> expectSplit({
    required int total,
    required int cash,
    required int mobile,
  }) async {
    final stats = await repo.watchTodayStats().first;
    expect(stats.totalAmount, Decimal.fromInt(total));
    expect(stats.cashTotal, Decimal.fromInt(cash), reason: 'espèces');
    expect(
      stats.mobileMoneyTotal,
      Decimal.fromInt(mobile),
      reason: 'mobile money',
    );
  }

  test('vente mixte : chaque part va à son moyen de paiement', () async {
    await sale('cash', 'cash', '1750');
    await sale('orange', 'mobile_money_orange', '1250');
    // Pas encore envoyée, puis renvoyée par le serveur avec des centimes.
    await sale('local', 'mixed', '4500', cash: '2000', mobile: '2500');
    await sale(
      'server',
      'mixed',
      '4500.00',
      cash: '1500.00',
      mobile: '3000.00',
    );

    await expectSplit(total: 12000, cash: 5250, mobile: 6750);
  });

  test(
    'vente mixte remboursée en espèces : la sortie vient du tiroir',
    () async {
      await sale('mixed', 'mixed', '4500', cash: '3000', mobile: '1500');
      await db
          .into(db.saleReturns)
          .insert(
            SaleReturnsCompanion.insert(
              id: 'return',
              saleId: 'mixed',
              reason: 'other',
              refundMethod: 'cash',
              refundAmount: '1000',
              createdAt: noon,
            ),
          );

      await expectSplit(total: 3500, cash: 2000, mobile: 1500);
    },
  );
}
