import '../../../core/widgets/index.dart';
import '../domain/entities/store_member.dart';

/// Libellé et ton du statut d'un membre.
(String, StatusTone) memberStatus(StoreMember member) => switch (member) {
  StoreMember(
    isActive: false,
    disabledReason: MemberDisabledReason.planDowngrade,
  ) =>
    ('Suspendu : formule Business expirée', StatusTone.warning),
  StoreMember(isActive: false) => ('Désactivé', StatusTone.neutral),
  StoreMember(pinSet: false, isOwner: false) => (
    'En attente d’activation',
    StatusTone.warning,
  ),
  _ => ('Actif', StatusTone.success),
};

/// Rôle affiché devant le statut, null s'il répète le nom (le
/// propriétaire s'appelle souvent « Propriétaire »).
String? memberRoleLabel(StoreMember member) {
  final role = member.role.label;
  return role.trim().toLowerCase() == member.displayName.trim().toLowerCase()
      ? null
      : role;
}

/// Ce que permet le rôle [role], en une phrase.
String roleDescription(MemberRole role) => switch (role) {
  MemberRole.owner => 'Tous les droits sur la boutique et le compte.',
  MemberRole.manager =>
    'Vend, gère le stock et la caisse, voit toutes les ventes.',
  MemberRole.cashier => 'Vend et encaisse ; ne voit que ses ventes du jour.',
};

/// Filtre de statut de l'écran « Équipe ».
enum MemberFilter {
  /// Tous les membres.
  all('Tous'),

  /// Actifs (PIN défini).
  active('Actifs'),

  /// En attente d'activation.
  pending('En attente'),

  /// Désactivés ou suspendus (fin de formule).
  disabled('Désactivés');

  const MemberFilter(this.label);

  /// Libellé de la pastille.
  final String label;

  /// True si [member] est retenu par ce filtre.
  bool accepts(StoreMember member) => switch (this) {
    all => true,
    active => member.isActive && (member.pinSet || member.isOwner),
    pending => member.isActive && !member.pinSet && !member.isOwner,
    disabled => !member.isActive,
  };
}
