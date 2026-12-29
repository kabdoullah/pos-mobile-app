import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/widgets/profile_avatar.dart';
import '../../../members/domain/entities/store_member.dart';

/// Choisit le membre qui filtre l'activité, désactivés compris. Retourne `null`
/// si l'utilisateur ferme, et un `id` nul pour toute l'équipe.
Future<({String? id})?> showMemberChoiceSheet(
  BuildContext context, {
  required List<StoreMember> members,
  required String? selectedId,
}) => showAppSheet(
  context: context,
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: AppSheetHeader(
          title: 'Membre',
          onClose: () => popOnce<void>(context),
        ),
      ),
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            26 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            _MemberChoice(
              leading: const IconTile(AppIcons.users, size: 44),
              title: 'Toute l’équipe',
              isSelected: selectedId == null,
              onTap: () => popOnce(context, (id: null as String?)),
            ),
            for (final member in members)
              _MemberChoice(
                leading: ExcludeSemantics(
                  child: ProfileAvatar(name: member.displayName, size: 44),
                ),
                title: member.isActive
                    ? member.displayName
                    : '${member.displayName} (désactivé)',
                isSelected: member.id == selectedId,
                onTap: () => popOnce(context, (id: member.id as String?)),
              ),
          ],
        ),
      ),
    ],
  ),
);

class _MemberChoice extends StatelessWidget {
  const _MemberChoice({
    required this.leading,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: isSelected,
    child: IconRow(
      leading: leading,
      title: title,
      trailing: isSelected
          ? Icon(
              AppIcons.check,
              size: 22,
              color: AppColors.of(context).selectedBorder,
            )
          : null,
      onTap: onTap,
    ),
  );
}
