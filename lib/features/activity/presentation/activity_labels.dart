import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/amount_display.dart';
import '../domain/entities/activity_item.dart';

/// Libellés en français des événements du journal (`ActivityEvent` du
/// backend). Un type inconnu s'affiche « Événement ».
const _eventLabels = {
  'device_enrolled': 'Appareil ajouté',
  'device_revoked': 'Appareil retiré',
  'device_refresh_reuse': 'Appareil révoqué par sécurité',
  'member_activated': 'Employé activé',
  'member_created': 'Employé ajouté',
  'member_renamed': 'Employé renommé',
  'member_role_changed': 'Rôle modifié',
  'member_disabled': 'Employé désactivé',
  'member_reactivated': 'Employé réactivé',
  'members_plan_suspended': 'Employés suspendus (formule expirée)',
  'members_plan_restored': 'Employés rétablis',
  'owner_pin_initialized': 'PIN du propriétaire créé',
  'pin_changed': 'PIN modifié',
  'pin_reset': 'Nouveau code d’activation',
  'pin_blocked': 'PIN bloqué',
  'attribution_anomaly': 'Opération anormale',
  'product_created': 'Produit ajouté',
  'product_updated': 'Produit modifié',
  'product_deleted': 'Produit supprimé',
  'product_restored': 'Produit restauré',
  'category_created': 'Catégorie ajoutée',
  'category_updated': 'Catégorie modifiée',
  'category_deleted': 'Catégorie supprimée',
  'category_restored': 'Catégorie restaurée',
  'operator_switched': 'Changement d’utilisateur',
  'pin_locked': 'PIN bloqué (hors ligne)',
  'cash_handover_skipped': 'Passation de caisse ignorée',
};

/// Champs du catalogue suivis par le serveur, par leur nom affiché. Le prix
/// d'achat n'est jamais montré, seulement nommé.
const _fieldLabels = {
  'name': 'nom',
  'barcode': 'code-barres',
  'selling_price': 'prix de vente',
  'purchase_price': 'prix d’achat',
  'category_id': 'catégorie',
  'min_stock': 'stock minimum',
  'image_version': 'photo',
};

/// Titre d'une ligne : « Vente n° 12 », « Produit modifié : Riz 5kg »…
String activityTitle(ActivityItem item) {
  final details = item.details;
  return switch (item.kind) {
    ActivityKind.sale => _numbered('Vente', details['receipt_number']),
    ActivityKind.saleReturn => _numbered('Retour', details['return_number']),
    ActivityKind.cashMovement => switch (details['type']) {
      'cash_in' => 'Entrée d’espèces',
      'cash_out' => 'Sortie d’espèces',
      _ => 'Mouvement de caisse',
    },
    ActivityKind.cashOpen => 'Ouverture de caisse',
    ActivityKind.cashClose => 'Clôture de caisse',
    ActivityKind.stockAdjustment => 'Ajustement de stock',
    ActivityKind.event => _eventTitle(item.eventType, details['name']),
  };
}

String _numbered(String label, Object? number) =>
    number is int && number > 0 ? '$label n° $number' : label;

String _eventTitle(String? eventType, Object? name) {
  final label = _eventLabels[eventType] ?? 'Événement';
  final catalog =
      eventType != null &&
      (eventType.startsWith('product_') || eventType.startsWith('category_'));
  return catalog && name is String && name.isNotEmpty
      ? '$label : $name'
      : label;
}

/// Détail court d'une ligne, null s'il n'y en a pas : prix modifié, champs
/// modifiés, écart de clôture, quantité de stock, motif d'un mouvement.
String? activityDetail(ActivityItem item) {
  final details = item.details;
  switch (item.kind) {
    case ActivityKind.cashMovement:
      final reason = details['reason'];
      return reason is String && reason.isNotEmpty ? reason : null;
    case ActivityKind.cashClose:
      final gap = _decimal(details['discrepancy_amount']);
      if (gap == null) return null;
      if (gap == Decimal.zero) return 'Caisse équilibrée';
      final sign = gap > Decimal.zero ? '+' : '−';
      return 'Écart : $sign${formatFcfa(gap.abs())}';
    case ActivityKind.stockAdjustment:
      final delta = details['quantity_delta'];
      final stock = details['resulting_stock'];
      if (delta is! int) return null;
      final quantity = delta > 0 ? '+$delta' : '$delta';
      return stock is int ? '$quantity, stock $stock' : quantity;
    case ActivityKind.event:
      return _catalogDetail(details);
    case ActivityKind.sale || ActivityKind.saleReturn || ActivityKind.cashOpen:
      return null;
  }
}

/// Modification du catalogue : ancien et nouveau prix de vente, sinon les
/// champs modifiés.
String? _catalogDetail(Map<String, Object?> details) {
  final price = details['selling_price'];
  if (price is Map) {
    final before = _decimal(price['old']);
    final after = _decimal(price['new']);
    if (before != null && after != null) {
      return 'Prix : ${formatAmount(before)} → ${formatFcfa(after)}';
    }
  }
  final changed = details['changed'];
  if (changed is! List || changed.isEmpty) return null;
  final names = [for (final field in changed) ?_fieldLabels[field]];
  if (names.isEmpty) return null;
  return 'Modifié : ${names.join(', ')}';
}

Decimal? _decimal(Object? value) => switch (value) {
  final String text => Decimal.tryParse(text),
  final int number => Decimal.fromInt(number),
  _ => null,
};

/// Qui : « Par Koffi », « Koffi → Awa » quand un membre est visé,
/// « Système » sans auteur. [author] et [target] sont les noms lus dans le
/// miroir local (null : membre inconnu sur ce téléphone).
String activityPeople(
  ActivityItem item, {
  required String? author,
  required String? target,
}) {
  final who = item.memberId == null ? 'Système' : author ?? 'Membre inconnu';
  if (item.targetMemberId == null || item.targetMemberId == item.memberId) {
    return item.memberId == null ? who : 'Par $who';
  }
  final other = target ?? 'Membre inconnu';
  // Changement d'utilisateur : l'auteur est celui qui prend la main, le
  // membre visé celui d'avant ; la flèche suit le passage.
  return item.eventType == 'operator_switched'
      ? '$other → $who'
      : '$who → $other';
}

/// Écart au-delà duquel une opération est dite « faite hors ligne » (R4) :
/// en deçà, c'est un simple délai réseau.
const offlineThreshold = Duration(minutes: 2);

/// Heure du téléphone d'une opération faite hors ligne (reçue par le
/// serveur plus de [offlineThreshold] après), null sinon.
DateTime? offlineAt(ActivityItem item) {
  final client = item.clientAt;
  if (client == null) return null;
  return item.at.difference(client) > offlineThreshold ? client : null;
}

/// Événement de sécurité (R5) : appareils, PIN, membres et anomalies
/// d'attribution. Catalogue, changements d'utilisateur et passations
/// restent des événements métier.
bool isSecurityEvent(ActivityItem item) {
  final type = item.eventType;
  if (item.kind != ActivityKind.event || type == null) return false;
  return type.startsWith('device_') ||
      type.startsWith('pin_') ||
      type.startsWith('member_') ||
      type.startsWith('members_') ||
      type == 'owner_pin_initialized' ||
      type == 'attribution_anomaly';
}

/// Montant signé tel qu'affiché : une sortie d'espèces et un retour
/// (remboursement) diminuent la caisse.
Decimal? signedAmount(ActivityItem item) {
  final amount = item.amount;
  if (amount == null) return null;
  final outgoing =
      item.kind == ActivityKind.saleReturn ||
      (item.kind == ActivityKind.cashMovement &&
          item.details['type'] == 'cash_out');
  return outgoing ? -amount.abs() : amount;
}

/// Compteur de la pastille « À vérifier » : lignes marquées parmi celles
/// chargées, « + » s'il reste des pages. Null s'il n'y en a aucune.
String? reviewCount(List<ActivityItem> items, {required bool more}) {
  final count = items.where((item) => item.toReview).length;
  if (count == 0) return null;
  return more ? '$count+' : '$count';
}

/// Jour de la frise : son titre (« Aujourd'hui », « Hier », « Lundi 7 déc. »),
/// sa date courte (« sam. 12 déc. ») pour les deux premiers, et ses lignes.
typedef ActivityDay = ({String label, String? date, List<ActivityItem> items});

/// Regroupe [items] (du plus récent au plus ancien) par jour local.
List<ActivityDay> groupByDay(List<ActivityItem> items, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final short = DateFormat('EEE d MMM', 'fr_FR');
  final long = DateFormat('EEEE d MMM', 'fr_FR');
  final days = <ActivityDay>[];
  DateTime? current;
  for (final item in items) {
    final local = item.at.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (day != current) {
      current = day;
      final ago = today.difference(day).inDays;
      final (label, date) = switch (ago) {
        0 => ('Aujourd’hui', short.format(day)),
        1 => ('Hier', short.format(day)),
        _ => (_capitalized(long.format(day)), null),
      };
      days.add((label: label, date: date, items: []));
    }
    days.last.items.add(item);
  }
  return days;
}

String _capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// « 1 opération », « 3 opérations ».
String operationCount(int count) =>
    count == 1 ? '1 opération' : '$count opérations';
