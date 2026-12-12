import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../domain/entities/permission.dart';
import 'auth_providers.dart';

part 'permissions_provider.g.dart';

/// Permissions de l'opérateur courant, lues de son profil (dernière liste
/// connue hors ligne ; le serveur fait autorité).
///
/// Propriétaire et ancien jeton sans membre : toutes. Hors session : aucune.
/// Les écrans consultent ce provider (ou `RequirePermission`) et ne
/// comparent jamais les rôles eux-mêmes.
@riverpod
OperatorPermissions permissions(Ref ref) {
  return switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final member) =>
      member?.operatorPermissions ?? OperatorPermissions.all,
    _ => OperatorPermissions.none,
  };
}

/// Ventes visibles par l'opérateur courant (TD-6) : null = toutes
/// (`sales.view_all`) ; sinon l'id du membre, dont seules les ventes du
/// jour sont montrées (caissier : `sales.view_own`).
@riverpod
String? salesScope(Ref ref) {
  if (ref.watch(permissionsProvider).can(AppPermission.salesViewAll)) {
    return null;
  }
  return switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final member?) => member.id,
    // Sans membre connu : rien à montrer (id qui ne correspond à aucune
    // vente).
    _ => '',
  };
}
