/// Rôle d'un membre de la boutique.
enum MemberRole {
  /// Propriétaire du compte (tous les droits).
  owner('owner', 'Propriétaire'),

  /// Gérant.
  manager('manager', 'Gérant'),

  /// Caissier.
  cashier('cashier', 'Caissier');

  const MemberRole(this.key, this.label);

  /// Valeur de l'API.
  final String key;

  /// Libellé affiché.
  final String label;

  /// Rôle de la clé [key] ; caissier pour une clé inconnue (droits minimaux).
  static MemberRole fromKey(String key) => values.firstWhere(
    (role) => role.key == key,
    orElse: () => MemberRole.cashier,
  );
}

/// Motif de désactivation d'un membre.
enum MemberDisabledReason {
  /// Désactivé par le propriétaire.
  manual,

  /// Fin de la formule Business : réactivé au retour de la formule.
  planDowngrade;

  /// Motif de la clé de l'API, ou null.
  static MemberDisabledReason? fromKey(String? key) => switch (key) {
    'manual' => manual,
    'plan_downgrade' => planDowngrade,
    _ => null,
  };
}

/// Membre de la boutique (propriétaire, gérant ou caissier).
class StoreMember {
  /// Crée un membre.
  const StoreMember({
    required this.id,
    required this.displayName,
    required this.role,
    required this.isActive,
    required this.pinSet,
    required this.credentialVersion,
    this.disabledReason,
    this.activatedAt,
  });

  /// Identifiant serveur.
  final String id;

  /// Nom affiché.
  final String displayName;

  /// Rôle.
  final MemberRole role;

  /// False pour un membre désactivé.
  final bool isActive;

  /// Motif de la désactivation, null si actif.
  final MemberDisabledReason? disabledReason;

  /// True s'il a un PIN (activé) ; false : en attente d'activation.
  final bool pinSet;

  /// Version du PIN.
  final int credentialVersion;

  /// Date d'activation, si connue.
  final DateTime? activatedAt;

  /// True pour le propriétaire.
  bool get isOwner => role == MemberRole.owner;
}

/// Employé créé, ou nouveau code : le code d'activation n'est montré
/// **qu'une fois** (jamais gardé ni journalisé).
class ActivationCode {
  /// Crée le résultat.
  const ActivationCode({
    required this.memberId,
    required this.code,
    required this.expiresAt,
  });

  /// Membre concerné.
  final String memberId;

  /// Code à 8 chiffres, valable 24 h.
  final String code;

  /// Expiration du code.
  final DateTime expiresAt;
}
