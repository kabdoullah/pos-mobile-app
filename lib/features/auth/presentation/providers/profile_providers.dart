import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/providers/connectivity_provider.dart';
import '../../../members/domain/entities/store_member.dart';
import '../../../members/providers/members_di_providers.dart';
import '../../providers/auth_di_providers.dart';

part 'profile_providers.g.dart';

/// Profil proposé dans le sélecteur ; [available] faux : « Connexion
/// internet requise pour ce profil ». [offlineTooLong] : indisponible parce
/// que le téléphone est resté plus de `AppConfig.maxOfflineDays` jours sans
/// contact (TD-9), et non parce que son code n'a jamais été vérifié ici.
typedef ProfileChoice = ({
  StoreMember member,
  bool available,
  bool offlineTooLong,
});

/// Membres actifs du miroir local.
@riverpod
Stream<List<StoreMember>> activeMembers(Ref ref) =>
    ref.watch(membersRepositoryProvider).watchActiveMembers();

/// True s'il y a au moins deux membres actifs : le lien « Changer de
/// profil » n'apparaît que dans ce cas (boutique sans employé inchangée).
@riverpod
bool hasSeveralProfiles(Ref ref) =>
    (ref.watch(activeMembersProvider).value?.length ?? 0) >= 2;

/// Profils du sélecteur. Hors ligne, seuls ceux qui peuvent ouvrir leur
/// session sur ce téléphone sont disponibles : vérificateur local à jour,
/// ou ancien PIN du propriétaire, et moins de 7 jours sans contact pour un
/// employé (TD-9). Une activation demande le réseau.
@riverpod
Future<List<ProfileChoice>> profileChoices(Ref ref) async {
  final members = await ref.watch(activeMembersProvider.future);
  final online = ref.watch(isOnlineProvider).value ?? true;
  final repo = ref.read(authRepositoryProvider);
  // TD-9 : au-delà de 7 jours sans contact, seul le propriétaire ouvre hors
  // ligne.
  final tooLong = !online && await repo.offlineTooLong();
  return [
    for (final member in members)
      (
        member: member,
        available:
            online ||
            (member.isOwner && !member.pinSet) ||
            (member.pinSet &&
                (member.isOwner || !tooLong) &&
                await repo.canOpenOffline(member.id, member.credentialVersion)),
        offlineTooLong: tooLong && !member.isOwner,
      ),
  ];
}
