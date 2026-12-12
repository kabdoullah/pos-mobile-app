import 'dart:convert';

import 'package:decimal/decimal.dart';

import '../../database/app_database.dart';

/// Opération refusée définitivement par le serveur (`rejected`) : jamais
/// renvoyée, montrée au propriétaire dans « Opérations refusées ».
class RejectedOperation {
  /// Crée l'opération.
  const RejectedOperation({
    required this.entityType,
    required this.entityId,
    required this.code,
    required this.createdAt,
    this.amount,
    this.eventType,
  });

  /// Lit une entrée `rejected` de la file. `lastError` commence par le code
  /// du refus (`code` ou `code: détail`).
  factory RejectedOperation.fromQueue(SyncQueueData entry) {
    final raw = entry.lastError ?? '';
    final colon = raw.indexOf(':');
    final code = (colon < 0 ? raw : raw.substring(0, colon)).trim();
    Decimal? amount;
    String? eventType;
    try {
      final payload = jsonDecode(entry.payload) as Map<String, dynamic>;
      final event = payload['event_type'];
      if (event is String) eventType = event;
      final value =
          payload['total_amount'] ??
          payload['refund_amount'] ??
          payload['amount'] ??
          payload['counted_amount'] ??
          payload['opening_amount'];
      if (value is String) amount = Decimal.tryParse(value);
    } on FormatException {
      amount = null;
    }
    return RejectedOperation(
      entityType: entry.entityType,
      entityId: entry.entityId,
      code: code.toLowerCase(),
      createdAt: entry.createdAt,
      amount: amount,
      eventType: eventType,
    );
  }

  /// Type de l'opération (`sale`, `sale_return`, `cash_…`).
  final String entityType;

  /// Identifiant local de l'opération.
  final String entityId;

  /// Motif du refus, en minuscules (`member_disabled`…).
  final String code;

  /// Date de création sur le téléphone.
  final DateTime createdAt;

  /// Montant de l'opération, s'il y en a un.
  final Decimal? amount;

  /// Type d'un événement d'appareil (`operator_switched`…), sinon null.
  final String? eventType;

  /// Nature de l'opération, en français.
  String get typeLabel => switch (entityType) {
    'sale' => 'Vente',
    'sale_return' => 'Retour client',
    'cash_session_open' => 'Ouverture de caisse',
    'cash_movement' => 'Entrée ou sortie d’espèces',
    'cash_session_close' => 'Clôture de caisse',
    'activity_event' => switch (eventType) {
      'operator_switched' => 'Changement d’utilisateur',
      'pin_locked' => 'PIN bloqué',
      'cash_handover_skipped' => 'Passation de caisse ignorée',
      _ => 'Événement de l’appareil',
    },
    _ => 'Opération',
  };

  /// Motif du refus, en français.
  String get reasonLabel => switch (code) {
    'member_disabled' => 'Membre désactivé',
    'member_not_in_store' => 'Membre inconnu de la boutique',
    'permission_denied' => 'Rôle insuffisant',
    'device_mismatch' => 'Appareil inconnu',
    'author_device_revoked' => 'Appareil retiré avant l’opération',
    'author_not_seen_on_device' => 'Membre jamais connecté sur cet appareil',
    'plan_required' => 'Abonnement requis',
    'sale_not_found' => 'Vente introuvable',
    'item_not_in_sale' => 'Article absent de la vente',
    'quantity_exceeded' => 'Quantité supérieure à la vente',
    'amount_mismatch' => 'Montant différent de la vente',
    'session_open_rejected' => 'Ouverture de caisse refusée',
    'cash_session_already_open' => 'Une caisse était déjà ouverte',
    'cash_session_not_found' => 'Caisse inconnue du serveur',
    _ => 'Refusée par le serveur',
  };
}
