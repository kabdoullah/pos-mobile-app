import 'permission.dart';

/// Membre de la boutique (ADR-0020 du backend). En phase 4, seul le
/// propriétaire existe ; les employés arrivent avec la gestion de l'équipe.
class Member {
  /// Crée un membre.
  const Member({
    required this.id,
    required this.displayName,
    required this.role,
    required this.credentialVersion,
    required this.pinSet,
    this.permissions = const {},
  });

  /// Identifiant serveur.
  final String id;

  /// Nom affiché.
  final String displayName;

  /// Rôle (`owner`, …).
  final String role;

  /// Version du PIN : augmente à chaque changement. Un vérificateur local
  /// d'une autre version ne vaut plus.
  final int credentialVersion;

  /// False tant que le membre n'a pas de PIN serveur (propriétaire : ancien
  /// PIN à 4 chiffres, migration à faire).
  final bool pinSet;

  /// Permissions accordées par le rôle (liste du serveur, dernière connue
  /// hors ligne).
  final Set<AppPermission> permissions;

  /// True pour le propriétaire de la boutique.
  bool get isOwner => role == 'owner';

  /// Ce que ce membre peut faire : tout pour le propriétaire.
  OperatorPermissions get operatorPermissions =>
      isOwner ? OperatorPermissions.all : OperatorPermissions.only(permissions);
}
