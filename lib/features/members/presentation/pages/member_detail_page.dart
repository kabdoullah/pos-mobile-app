import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/error_mapper.dart';
import '../../../../core/widgets/index.dart';
import '../providers/members_providers.dart';
import '../widgets/member_detail_view.dart';

/// Fiche d'un employé sur téléphone (`Routes.teamMember`). Le membre est lu
/// dans la liste de « Équipe », rechargée après chaque modification.
class MemberDetailPage extends ConsumerWidget {
  /// Crée la page du membre [memberId].
  const MemberDetailPage({required this.memberId, super.key});

  /// Identifiant du membre.
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(storeMembersProvider);
    return Scaffold(
      appBar: AppBar(leading: const BackButton(), title: const Text('Équipe')),
      body: members.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Impossible de charger la fiche',
          message: errorToFrench(e),
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(storeMembersProvider),
        ),
        data: (members) {
          final member = members.where((m) => m.id == memberId).firstOrNull;
          if (member == null) {
            return const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Employé introuvable',
              message: 'Il a peut-être été retiré de la boutique.',
            );
          }
          return MemberDetailView(member: member);
        },
      ),
    );
  }
}
