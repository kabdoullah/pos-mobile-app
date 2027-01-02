import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/member.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/operator_since_provider.dart';
import '../../../auth/presentation/providers/profile_providers.dart';
import '../../../cash_register/presentation/widgets/handover_sheet.dart';
import '../../../members/domain/entities/store_member.dart';

/// Touche de l'opérateur en tête de l'accueil : son prénom.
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
        icon: const Icon(AppIcons.users),
        onPressed: () => startOperatorSwitch(context, ref),
      );
    }
    final colors = AppColors.of(context);
    final role = MemberRole.fromKey(member.role).label.toLowerCase();
    return Semantics(
      button: true,
      label: 'Connecté : ${member.displayName}, $role. Ouvrir le menu',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showMenu(context, ref, member),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            constraints: const BoxConstraints(minHeight: 44, maxWidth: 160),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(AppIcons.user, size: 20, color: colors.textPrimary),
                Flexible(
                  child: Text(
                    member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.weight(
                      AppTypography.meta,
                      700,
                    ).copyWith(color: colors.textPrimary),
                  ),
                ),
              ],
            ),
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
    final choice = await showAppSheet<_MenuChoice>(
      context: context,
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
        'depuis ${DateFormat.Hm('fr_FR').format(since.toLocal())}',
    ].join(', ');
    void choose(_MenuChoice choice) => Navigator.of(context).pop(choice);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSheetHeader(
              title: member.displayName,
              onClose: () => Navigator.of(context).pop(),
            ),
            if (meta.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                child: Text(
                  toBeginningOfSentenceCase(meta),
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
              ),
            if (ref.watch(hasSeveralProfilesProvider)) ...[
              _MenuRow(
                icon: AppIcons.users,
                title: 'Changer d’utilisateur',
                subtitle: 'Passer la main sans fermer l’application',
                onTap: () => choose(_MenuChoice.switchUser),
              ),
              const Divider(height: 1),
            ],
            _MenuRow(
              icon: AppIcons.lockSimple,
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
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                IconTile(icon),
                const SizedBox(width: AppSpacing.s12),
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
                const SizedBox(width: AppSpacing.sm),
                ExcludeSemantics(
                  child: Icon(
                    AppIcons.caretRight,
                    size: 20,
                    color: colors.textSecondary,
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
