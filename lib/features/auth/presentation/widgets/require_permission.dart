import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/permission.dart';
import '../providers/permissions_provider.dart';

/// Affiche [child] si l'opérateur a [permission], sinon [fallback] (rien par
/// défaut). Le serveur refuse de toute façon l'action (`403
/// PERMISSION_DENIED`) : masquer évite seulement de la proposer.
class RequirePermission extends ConsumerWidget {
  /// Crée la garde.
  const RequirePermission({
    required this.permission,
    required this.child,
    this.fallback = const SizedBox.shrink(),
    super.key,
  });

  /// Permission exigée.
  final AppPermission permission;

  /// Contenu autorisé.
  final Widget child;

  /// Contenu affiché sans la permission.
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(permissionsProvider).can(permission) ? child : fallback;
}

/// Onglet ou page dont le rôle de l'opérateur n'accorde pas l'accès.
/// « Retour » seulement s'il y a une page dessous : un onglet n'en a pas.
class NoAccessView extends StatelessWidget {
  /// Crée la vue.
  const NoAccessView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: EmptyState(
        icon: AppIcons.lockSimple,
        title: 'Accès réservé',
        message:
            'Votre rôle ne donne pas accès à cet écran. '
            'Demandez au propriétaire.',
        moreActions: [
          if (Navigator.of(context).canPop())
            SecondaryButton(
              label: 'Retour',
              height: 56,
              onPressed: () => unawaited(Navigator.of(context).maybePop()),
            ),
        ],
      ),
    ),
  );
}
