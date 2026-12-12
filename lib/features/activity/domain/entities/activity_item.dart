import 'package:decimal/decimal.dart';

/// Nature d'une ligne d'activité (`GET /activity`).
enum ActivityKind {
  /// Vente.
  sale('sale'),

  /// Retour client.
  saleReturn('return'),

  /// Entrée ou sortie d'espèces.
  cashMovement('cash_movement'),

  /// Ouverture de caisse (l'identifiant est celui de la session).
  cashOpen('cash_open'),

  /// Clôture de caisse (l'identifiant est celui de la session).
  cashClose('cash_close'),

  /// Ajustement manuel du stock.
  stockAdjustment('stock_adjustment'),

  /// Événement du journal (`event_type`).
  event('event');

  const ActivityKind(this.key);

  /// Valeur du serveur.
  final String key;

  /// Lit la valeur du serveur, null si inconnue (ligne ignorée).
  static ActivityKind? fromKey(String key) {
    for (final kind in values) {
      if (kind.key == key) return kind;
    }
    return null;
  }
}

/// Une ligne de l'activité de la boutique : opération ou événement.
class ActivityItem {
  /// Crée la ligne.
  const ActivityItem({
    required this.kind,
    required this.id,
    required this.at,
    this.eventType,
    this.memberId,
    this.targetMemberId,
    this.clientAt,
    this.amount,
    this.toReview = false,
    this.details = const {},
  });

  /// Nature.
  final ActivityKind kind;

  /// Type d'un événement (`product_updated`, `operator_switched`…).
  final String? eventType;

  /// Identifiant de l'opération ou de l'événement.
  final String id;

  /// Auteur ; null pour une ancienne opération, le système ou le support.
  final String? memberId;

  /// Membre visé (désactivation, changement d'utilisateur…).
  final String? targetMemberId;

  /// Heure du serveur (ordre de la liste).
  final DateTime at;

  /// Heure du téléphone, informative.
  final DateTime? clientAt;

  /// Montant (vente, remboursement, mouvement, fond, montant compté).
  final Decimal? amount;

  /// Faite hors ligne pendant un changement de droits de l'auteur
  /// (`attribution_status = offline_window`).
  final bool toReview;

  /// Détail propre à la nature (numéro de reçu, prix modifié…).
  final Map<String, Object?> details;
}

/// Filtre de l'activité. Égalité de valeur : sert de clé de provider.
class ActivityQuery {
  /// Crée le filtre. [to] est exclu.
  const ActivityQuery({
    required this.from,
    required this.to,
    this.memberId,
    this.kinds = const {},
  });

  /// Début (inclus), heure serveur.
  final DateTime from;

  /// Fin (exclue), heure serveur.
  final DateTime to;

  /// Membre auteur ou visé, null pour tous.
  final String? memberId;

  /// Natures retenues, vide pour toutes.
  final Set<ActivityKind> kinds;

  /// Copie avec d'autres valeurs ; [memberId] rend le nouveau membre (null
  /// pour tous).
  ActivityQuery copyWith({
    DateTime? from,
    DateTime? to,
    String? Function()? memberId,
    Set<ActivityKind>? kinds,
  }) => ActivityQuery(
    from: from ?? this.from,
    to: to ?? this.to,
    memberId: memberId == null ? this.memberId : memberId(),
    kinds: kinds ?? this.kinds,
  );

  @override
  bool operator ==(Object other) =>
      other is ActivityQuery &&
      other.from == from &&
      other.to == to &&
      other.memberId == memberId &&
      other.kinds.length == kinds.length &&
      other.kinds.containsAll(kinds);

  @override
  int get hashCode =>
      Object.hash(from, to, memberId, Object.hashAllUnordered(kinds));
}

/// Une page de l'activité.
class ActivityFeedPage {
  /// Crée la page.
  const ActivityFeedPage({required this.items, this.nextCursor});

  /// Lignes, de la plus récente à la plus ancienne.
  final List<ActivityItem> items;

  /// Curseur de la page suivante, null s'il n'y en a pas.
  final String? nextCursor;
}
