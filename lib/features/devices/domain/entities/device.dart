/// Raison de la révocation d'un appareil (`revoke_reason` de l'API).
enum DeviceRevokeReason {
  /// Révoqué par le propriétaire.
  ownerRevoked('owner_revoked'),

  /// Révoqué par sécurité : un ancien secret a été présenté.
  refreshReuse('refresh_reuse'),

  /// Mot de passe du compte réinitialisé.
  passwordReset('password_reset'),

  /// Retiré depuis l'appareil lui-même.
  unenrolled('unenrolled'),

  /// Remplacé par une nouvelle connexion de la même installation.
  replaced('replaced'),

  /// Inutilisé depuis 60 jours.
  inactive('inactive'),

  /// Raison inconnue de cette version de l'app.
  other('other');

  const DeviceRevokeReason(this.key);

  /// Clé de l'API.
  final String key;

  /// Raison correspondant à la clé API, [other] si inconnue.
  static DeviceRevokeReason fromKey(String key) =>
      values.firstWhere((r) => r.key == key, orElse: () => other);
}

/// Appareil enregistré de la boutique (écran « Appareils »).
class Device {
  /// Crée un appareil.
  const Device({
    required this.id,
    required this.name,
    required this.platform,
    required this.appBuild,
    required this.enrolledAt,
    required this.isCurrent,
    this.lastSeenAt,
    this.revokedAt,
    this.revokeReason,
  });

  /// Identifiant serveur de l'enregistrement.
  final String id;

  /// Nom (modèle du téléphone).
  final String name;

  /// `android` ou `ios`.
  final String platform;

  /// Build de l'app au dernier contact.
  final int appBuild;

  /// Date d'enregistrement.
  final DateTime enrolledAt;

  /// Dernier renouvellement de session (précision d'environ 15 minutes).
  final DateTime? lastSeenAt;

  /// Date de révocation, null si l'appareil est actif.
  final DateTime? revokedAt;

  /// Raison de la révocation, null si l'appareil est actif.
  final DeviceRevokeReason? revokeReason;

  /// True pour l'appareil qui fait la requête (« Cet appareil »).
  final bool isCurrent;

  /// True si l'appareil peut encore se connecter.
  bool get isActive => revokedAt == null;
}

/// Jeton d'authentification renforcée (mot de passe revérifié), exigé par
/// les actions sensibles. Gardé en mémoire seulement.
class StepUpToken {
  /// Crée un jeton.
  const StepUpToken({required this.value, required this.expiresAt});

  /// Valeur de l'en-tête `X-Step-Up-Token`.
  final String value;

  /// Fin de validité (5 minutes après l'émission).
  final DateTime expiresAt;
}
