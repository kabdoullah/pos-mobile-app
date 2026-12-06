import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'roster.g.dart';

/// Membre reçu dans un delta `roster` (phase 7a du backend).
class RosterMember {
  /// Crée un membre.
  const RosterMember({
    required this.id,
    required this.displayName,
    required this.role,
    required this.isActive,
    required this.credentialVersion,
    required this.pinSet,
    this.disabledReason,
    this.permissions = const [],
  });

  /// Lit un membre du JSON du serveur.
  factory RosterMember.fromJson(Map<String, Object?> json) => RosterMember(
    id: json['id']! as String,
    displayName: json['display_name']! as String,
    role: json['role']! as String,
    isActive: json['is_active'] as bool? ?? true,
    disabledReason: json['disabled_reason'] as String?,
    credentialVersion: (json['credential_version'] as num?)?.toInt() ?? 0,
    pinSet: json['pin_set'] as bool? ?? false,
    permissions: [
      for (final key in json['permissions'] as List<Object?>? ?? const [])
        if (key is String) key,
    ],
  );

  /// Identifiant serveur.
  final String id;

  /// Nom affiché.
  final String displayName;

  /// Rôle (`owner`, `manager`, `cashier`).
  final String role;

  /// False pour un membre désactivé.
  final bool isActive;

  /// `manual` ou `plan_downgrade`, null si actif.
  final String? disabledReason;

  /// Version du PIN.
  final int credentialVersion;

  /// True si le membre a un PIN serveur.
  final bool pinSet;

  /// Clés de permission du rôle.
  final List<String> permissions;
}

/// Membres changés depuis la version envoyée (`X-Roster-Version`), tous si
/// l'en-tête manquait.
class RosterDelta {
  /// Crée un delta.
  const RosterDelta({required this.rosterVersion, required this.members});

  /// Delta du JSON du serveur (`roster` du refresh ou de `/sync/changes`),
  /// ou null s'il est absent.
  static RosterDelta? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final version = json['roster_version'];
    if (version is! num) return null;
    return RosterDelta(
      rosterVersion: version.toInt(),
      members: [
        for (final m in json['members'] as List<Object?>? ?? const [])
          if (m is Map<String, Object?>) RosterMember.fromJson(m),
      ],
    );
  }

  /// Version des membres après ce delta.
  final int rosterVersion;

  /// Membres changés.
  final List<RosterMember> members;
}

/// Applique les deltas de membres (`ApplyRosterDelta`, phase 7a) : miroir
/// local, vérificateurs de PIN effacés, session terminée, permissions, et
/// **seulement ensuite** la version appliquée.
abstract interface class RosterStore {
  /// Applique [delta].
  Future<void> apply(RosterDelta delta);
}

/// Implémentation fournie par la couche auth (surchargée dans `main.dart`,
/// comme le stockage des jetons).
@Riverpod(keepAlive: true)
RosterStore rosterStore(Ref ref) {
  throw UnimplementedError('Override rosterStoreProvider in main');
}
