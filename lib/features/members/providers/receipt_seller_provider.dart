import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/providers/seller_profile_provider.dart';
import 'members_di_providers.dart';

part 'receipt_seller_provider.g.dart';

/// Nom « Vendeur : … » du reçu d'une vente faite par [memberId] : le nom de
/// l'employé auteur (miroir local, donc hors ligne aussi) ; pour le
/// propriétaire, une vente sans auteur ou un membre inconnu, le nom du
/// vendeur des réglages. Null : ligne absente.
///
/// Seul point de choix du nom : ticket imprimé et texte WhatsApp le
/// partagent.
@riverpod
Future<String?> receiptSellerName(Ref ref, String? memberId) async {
  if (memberId != null) {
    final member = await ref
        .read(membersRepositoryProvider)
        .findLocal(memberId);
    if (member != null && !member.isOwner) return member.displayName;
  }
  try {
    return await ref.read(sellerProfileProvider.future);
  } on Exception {
    // Nom du vendeur inconnu : ligne absente du reçu.
    return null;
  }
}
