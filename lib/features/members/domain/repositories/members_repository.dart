import '../entities/store_member.dart';

/// Membres de la boutique : miroir local (choix du profil) et gestion par le
/// propriétaire (écran « Employés », phase 7a du backend).
abstract interface class MembersRepository {
  /// Membres actifs du miroir local, propriétaire d'abord puis par nom.
  Stream<List<StoreMember>> watchActiveMembers();

  /// Membre [id] du miroir local (désactivés compris), ou null.
  Future<StoreMember?> findLocal(String id);

  /// Le serveur a accepté le PIN du membre [id] : le miroir local le note,
  /// sans attendre de synchronisation. Sans effet sur un membre inconnu.
  Future<void> recordPinSet(String id, {required int credentialVersion});

  /// Tous les membres du miroir local, désactivés compris, propriétaire
  /// d'abord puis par nom (filtre de l'activité).
  Future<List<StoreMember>> localMembers();

  /// Tous les membres, désactivés compris (`GET /members`).
  Future<List<StoreMember>> listMembers();

  /// Ajoute un employé ; renvoie son code d'activation.
  Future<(StoreMember, ActivationCode)> createMember({
    required String displayName,
    required MemberRole role,
    required String stepUpToken,
  });

  /// Nouveau code d'activation (code expiré, PIN oublié ou bloqué).
  Future<ActivationCode> resetPin(
    String memberId, {
    required String stepUpToken,
  });

  /// Renomme, change le rôle, désactive ou réactive ; champs null inchangés.
  Future<StoreMember> updateMember(
    String memberId, {
    required String stepUpToken,
    String? displayName,
    MemberRole? role,
    bool? isActive,
  });
}
