import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../auth/domain/entities/member.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/operator_since_provider.dart';
import '../../../auth/presentation/providers/profile_providers.dart';
import '../../../auth/presentation/widgets/profile_strip.dart';
import '../../../cash_register/presentation/widgets/handover_sheet.dart';
import '../../../members/domain/entities/store_member.dart';

/// Chip de l'opérateur dans la barre de l'accueil : initiales et prénom.
/// Ouvre le menu utilisateur (changer d'utilisateur, verrouiller).
///
/// Sans membre connu (ancien PIN à 4 chiffres), seule l'icône « Changer
/// d'utilisateur » reste, et seulement s'il y a plusieurs profils.
class OperatorChip extends ConsumerWidget {
  /// Crée le chip.
  const OperatorChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider).value;
    final member = auth is AuthAuthenticated ? auth.member : null;
    final several = ref.watch(hasSeveralProfilesProvider);
    if (member == null) {
      if (!several) return const SizedBox.shrink();
      return IconButton(
        tooltip: 'Changer d’utilisateur',
        icon: const Icon(Icons.switch_account_outlined),
        onPressed: () => startOperatorSwitch(context, ref),
      );
    }
    final colors = AppColors.of(context);
    final role = MemberRole.fromKey(member.role).label.toLowerCase();
    return Semantics(
      button: true,
      label: 'Connecté : ${member.displayName}, $role. Ouvrir le menu',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        onTap: () => _showMenu(context, ref, member),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
          constraints: const BoxConstraints(minHeight: 40, maxWidth: 160),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileAvatar(name: member.displayName, size: 30, ring: false),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.meta.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.expand_more, size: 18, color: colors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showMenu(
    BuildContext context,
    WidgetRef ref,
    Member member,
  ) async {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final choice = await showModalBottomSheet<_MenuChoice>(
      context: context,
      // Au-dessus de la barre d'onglets du shell.
      useRootNavigator: true,
      sheetAnimationStyle: reduceMotion
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 220),
              reverseDuration: Duration(milliseconds: 180),
            ),
      builder: (_) => _OperatorMenu(member: member),
    );
    if (!context.mounted) return;
    switch (choice) {
      case _MenuChoice.switchUser:
        await startOperatorSwitch(context, ref);
      case _MenuChoice.lock:
        ref.read(authProvider.notifier).lock();
      case null:
        return;
    }
  }
}

enum _MenuChoice { switchUser, lock }

/// Menu utilisateur : qui est connecté et depuis quand, puis les actions.
class _OperatorMenu extends ConsumerWidget {
  const _OperatorMenu({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final role = MemberRole.fromKey(member.role).label;
    final since = ref.watch(operatorSinceProvider);
    final meta = [
      // Le propriétaire s'appelle souvent « Propriétaire » : pas de répétition.
      if (role.toLowerCase() != member.displayName.trim().toLowerCase()) role,
      if (since != null)
        'depuis ${DateFormat('H:mm', 'fr_FR').format(since.toLocal())}',
    ].join(' · ');
    void choose(_MenuChoice choice) => Navigator.of(context).pop(choice);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: MergeSemantics(
                child: Row(
                  children: [
                    ProfileAvatar(
                      name: member.displayName,
                      size: 48,
                      ring: false,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.displayName,
                            style: AppTypography.sectionTitle.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          if (meta.isNotEmpty)
                            Text(
                              meta,
                              style: AppTypography.metaRegular.copyWith(
                                color: colors.textSecondary,
                                fontFeatures: AppTypography.tabularFigures,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: colors.border),
            if (ref.watch(hasSeveralProfilesProvider))
              _MenuRow(
                icon: Icons.swap_horiz,
                title: 'Changer d’utilisateur',
                subtitle: 'Passer la main sans fermer l’application',
                onTap: () => choose(_MenuChoice.switchUser),
              ),
            _MenuRow(
              icon: Icons.lock_outline,
              title: 'Verrouiller',
              subtitle: 'Le code PIN sera demandé pour reprendre',
              onTap: () => choose(_MenuChoice.lock),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Row(
              children: [
                ExcludeSemantics(child: Icon(icon, color: colors.actionText)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.bodyStrong.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
