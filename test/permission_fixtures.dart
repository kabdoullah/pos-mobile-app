import 'package:flutter_riverpod/misc.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/presentation/providers/permissions_provider.dart';

/// Opérateur avec toutes les permissions (propriétaire) : pour les tests
/// d'écrans qui ne passent pas par l'authentification.
final Override allPermissionsOverride = permissionsProvider.overrideWithValue(
  OperatorPermissions.all,
);

/// Opérateur limité à [granted] (caissier, gérant).
Override onlyPermissionsOverride(Set<AppPermission> granted) =>
    permissionsProvider.overrideWithValue(OperatorPermissions.only(granted));
