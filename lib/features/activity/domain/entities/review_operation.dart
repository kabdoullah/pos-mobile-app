import 'package:decimal/decimal.dart';

/// Nature d'une opération à vérifier.
enum ReviewOperationKind {
  /// Vente.
  sale('sale', 'Vente'),

  /// Retour client.
  saleReturn('return', 'Retour'),

  /// Entrée ou sortie d'espèces.
  cashMovement('cash_movement', 'Mouvement de caisse'),

  /// Ouverture de caisse (l'identifiant est celui de la session).
  cashOpen('cash_open', 'Ouverture de caisse'),

  /// Clôture de caisse (l'identifiant est celui de la session).
  cashClose('cash_close', 'Clôture de caisse');

  const ReviewOperationKind(this.key, this.label);

  /// Valeur du serveur.
  final String key;

  /// Libellé affiché.
  final String label;

  /// Lit la valeur du serveur, null si inconnue (ligne ignorée).
  static ReviewOperationKind? fromKey(String key) {
    for (final kind in values) {
      if (kind.key == key) return kind;
    }
    return null;
  }
}

/// Opération faite hors ligne pendant que les droits de son auteur
/// changeaient (`attribution_status = offline_window`) : acceptée par le
/// serveur, signalée au propriétaire et au gérant.
class ReviewOperation {
  /// Crée l'opération.
  const ReviewOperation({
    required this.kind,
    required this.id,
    required this.createdAt,
    required this.receivedAt,
    this.memberId,
    this.amount,
  });

  /// Nature.
  final ReviewOperationKind kind;

  /// Identifiant de l'opération (de la session pour l'ouverture et la
  /// clôture).
  final String id;

  /// Auteur.
  final String? memberId;

  /// Heure du téléphone à la création (informative).
  final DateTime createdAt;

  /// Heure de réception par le serveur (ordre de la liste).
  final DateTime receivedAt;

  /// Montant (vente, remboursement, mouvement, fond ou montant compté).
  final Decimal? amount;
}

/// Une page de la liste.
class ReviewPage {
  /// Crée la page.
  const ReviewPage({required this.items, this.nextCursor});

  /// Opérations, de la plus récemment reçue à la plus ancienne.
  final List<ReviewOperation> items;

  /// Curseur de la page suivante, null s'il n'y en a pas.
  final String? nextCursor;
}
