import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/widgets/index.dart';
import '../providers/members_providers.dart';
import '../widgets/member_detail_view.dart';

/// Fiche d'un membre sur téléphone (`Routes.teamMember`). Le membre est lu
/// dans la liste de « Équipe », rechargée après chaque modification.
class MemberDetailPage extends ConsumerWidget {
  /// Crée la page du membre [memberId].
  const MemberDetailPage({required this.memberId, super.key});

  /// Identifiant du membre.
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(storeMembersProvider);
    final member = members.value?.where((m) => m.id == memberId).firstOrNull;
    return ShellPage(
      branch: ShellBranch.settings,
      title: member?.displayName ?? 'Employé',
      backLabel: 'Équipe',
      body: switch (members) {
        _ when member != null => MemberDetailView(
          member: member,
          showsSource: true,
        ),
        AsyncError(:final error) => EmptyState(
          icon: AppIcons.cloudSlash,
          title: 'Impossible de charger la fiche',
          message: errorToFrench(error),
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(storeMembersProvider),
        ),
        AsyncData() => const EmptyState(
          icon: AppIcons.user,
          title: 'Employé introuvable',
          message: 'Il a peut-être été retiré de la boutique.',
        ),
        _ => const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Align(
            alignment: Alignment.topCenter,
            child: SkeletonBox(height: 200),
          ),
        ),
      },
    );
  }
}
