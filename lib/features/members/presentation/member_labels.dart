import '../../../core/widgets/index.dart';
import '../domain/entities/store_member.dart';

/// Statut d'un membre qui ne peut pas vendre, avec son ton ; `null` pour un
/// membre actif, le cas ordinaire.
(String, StatusTone)? memberStatus(StoreMember member) => switch (member) {
  StoreMember(
    isActive: false,
    disabledReason: MemberDisabledReason.planDowngrade,
  ) =>
    ('suspendu : formule Business expirée', StatusTone.warning),
  StoreMember(isActive: false) => ('désactivé', StatusTone.neutral),
  StoreMember(pinSet: false, isOwner: false) => (
    'en attente d’activation',
    StatusTone.warning,
  ),
  _ => null,
};

/// [text] avec une majuscule, pour un statut écrit seul.
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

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

  /// Libellé du filtre.
  final String label;

  /// True si [member] est retenu par ce filtre.
  bool accepts(StoreMember member) => switch (this) {
    all => true,
    active => member.isActive && (member.pinSet || member.isOwner),
    pending => member.isActive && !member.pinSet && !member.isOwner,
    disabled => !member.isActive,
  };
}
