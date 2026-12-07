import 'dart:typed_data';

import 'package:decimal/decimal.dart';

import '../entities/cart_item.dart';
import '../entities/discount.dart';
import '../entities/margin_summary.dart';
import '../entities/sale.dart';
import '../entities/sale_item_brief.dart';

/// Totaux agrégés d'une journée — calculés en SQL.
///
/// [totalAmount], [cashTotal] et [mobileMoneyTotal] sont nets des
/// remboursements faits ce jour-là (retours refusés par le serveur exclus),
/// chacun imputé à son moyen ; [refundTotal] en est la somme (ADR-0010).
typedef DailyStats = ({
  int saleCount,
  Decimal totalAmount,
  Decimal cashTotal,
  Decimal mobileMoneyTotal,
  Decimal refundTotal,
});

/// Repository abstrait pour les opérations de vente.
abstract class SalesRepository {
  /// Crée et enregistre une nouvelle vente avec ses articles, en figeant les
  /// prix, réductions et prix d'achat de chaque ligne (ADR-0009).
  ///
  /// [discount] : remise globale, appliquée au sous-total des lignes.
  /// [cashSessionId] : session de caisse ouverte, null si vendue hors session.
  Future<Sale> createSale({
    required List<CartItem> items,
    required Decimal totalAmount,
    required Decimal vatAmount,
    required PaymentMethod paymentMethod,
    Discount? discount,
    Decimal? cashAmount,
    Decimal? mobileMoneyAmount,
    String? cashSessionId,
  });

  /// Récupère l'historique des ventes, paginé en option.
  Future<List<Sale>> getSales({String? cursor, int limit = 50});

  /// Récupère une vente par ID.
  Future<Sale?> getSale(String id);

  /// Observe une vente par ID — réémet quand la synchro lui attribue son
  /// numéro de reçu.
  Stream<Sale?> watchSale(String id);

  /// Observe les lignes d'une vente enregistrée sur cet appareil. Liste vide
  /// pour une vente reçue du serveur (le pull ne rapatrie pas les lignes).
  Stream<List<CartItem>> watchSaleItems(String saleId);

  /// Retourne toutes les ventes créées aujourd'hui (fuseau horaire local de
  /// l'appareil).
  Future<List<Sale>> getTodaySales();

  /// Observe les totaux agrégés du jour — réémet à chaque vente ou retour.
  /// [performedBy] : seulement les ventes et retours de ce membre (caissier).
  Stream<DailyStats> watchTodayStats({String? performedBy});

  /// Observe s'il existe au moins une vente sur l'appareil (« Premiers pas » :
  /// première vente faite). Requête légère, sans charger les ventes.
  Stream<bool> watchHasSales();

  /// Retourne toutes les ventes créées dans [startDate, endDate] inclus (fuseau
  /// horaire local de l'appareil).
  Future<List<Sale>> getSalesByDateRange(DateTime startDate, DateTime endDate);

  /// Observe toutes les ventes créées dans [startDate, endDate] inclus — réémet
  /// à chaque changement.
  /// [performedBy] : seulement les ventes de ce membre (caissier).
  Stream<List<Sale>> watchSalesByDateRange(
    DateTime startDate,
    DateTime endDate, {
    String? performedBy,
  });

  /// Observe les articles des ventes créées dans [startDate, endDate] inclus,
  /// groupés par id de vente (résumé et recherche par produit de
  /// l'historique). Une vente sans articles locaux est absente.
  Stream<Map<String, List<SaleItemBrief>>> watchSaleItemsByDateRange(
    DateTime startDate,
    DateTime endDate, {
    String? performedBy,
  });

  /// Observe chiffre d'affaires, coût d'achat et marge des ventes créées dans
  /// [startDate, endDate] inclus (fuseau local) — valeurs figées à la vente,
  /// nettes des retours faits sur la période (voir
  /// [MarginSummary.withReturns]).
  Stream<MarginSummary> watchMarginSummary(
    DateTime startDate,
    DateTime endDate,
  );

  /// Télécharge le reçu PDF d'une vente depuis le serveur (ponctuel, pas mis en
  /// cache localement).
  Future<Uint8List> downloadReceiptPdf(String saleId);
}
