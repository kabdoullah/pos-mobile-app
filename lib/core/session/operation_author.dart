/// Comment le PIN de l'opérateur a été vérifié (enveloppe `author`, phase 6a
/// du backend).
enum AuthLevel {
  /// Session ouverte par le serveur (`POST /auth/operator`).
  server,

  /// PIN vérifié localement, hors ligne.
  device;

  /// Valeur envoyée au serveur.
  String get wire => name;
}

/// Opérateur courant : le membre au nom duquel les opérations sont créées.
typedef Operator = ({String memberId, AuthLevel level});

/// Auteur d'une opération, figé à sa création, même hors ligne : la file ne
/// dépend plus de l'opérateur connecté au moment de l'envoi.
class OperationAuthor {
  /// Crée l'enveloppe.
  const OperationAuthor({
    required this.memberId,
    required this.deviceId,
    required this.deviceSeq,
    required this.authLevel,
  });

  /// Membre de la session au moment de la création.
  final String memberId;

  /// `store_devices.id` de l'enregistrement courant.
  final String deviceId;

  /// Séquence de l'appareil (1 ≤ seq < 2^53).
  final int deviceSeq;

  /// Niveau de vérification du PIN.
  final AuthLevel authLevel;

  /// Enveloppe `author` de la charge utile.
  Map<String, Object> toJson() => {
    'member_id': memberId,
    'device_id': deviceId,
    'device_seq': deviceSeq,
    'auth_level': authLevel.wire,
  };
}
