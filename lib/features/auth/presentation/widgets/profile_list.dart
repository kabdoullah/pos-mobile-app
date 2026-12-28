import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/key_surface.dart';
import '../../../members/domain/entities/store_member.dart';
import '../providers/profile_providers.dart';
import 'profile_avatar.dart';

/// Ligne sous le nom : le rôle, suivi de « à activer » ou « en ligne requis ».
/// Le rôle disparaît quand il répéterait le nom (propriétaire nommé
/// « Propriétaire »). Null s'il ne reste rien à dire.
String? _statusLabel(ProfileChoice choice) {
  final member = choice.member;
  final role = member.role.label;
  final state = !choice.available
      ? 'en ligne requis'
      : !member.pinSet && !member.isOwner
      ? 'à activer'
      : null;
  final parts = [
    if (role.toLowerCase() != member.displayName.trim().toLowerCase()) role,
    ?state,
  ];
  return parts.isEmpty ? null : parts.join(', ');
}

/// Profils de la boutique, une touche par membre : en liste sur téléphone, en
/// colonnes dès que la largeur le permet.
///
/// Un profil indisponible hors ligne reste ouvrable : l'écran suivant explique
/// alors pourquoi.
class ProfileList extends StatelessWidget {
  /// Crée la liste.
  const ProfileList({required this.choices, required this.onSelect, super.key});

  /// Profils actifs, dans l'ordre du miroir local.
  final List<ProfileChoice> choices;

  /// Appelé au choix d'un profil.
  final ValueChanged<StoreMember> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / 260).floor().clamp(1, 3);
      final gap = columns == 1 ? 10.0 : 14.0;
      return Column(
        children: [
          for (var first = 0; first < choices.length; first += columns) ...[
            if (first > 0) SizedBox(height: gap),
            // Une même ligne garde des touches de même hauteur, même quand un
            // rôle passe sur deux lignes.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) SizedBox(width: gap),
                    Expanded(
                      child: first + column < choices.length
                          ? _ProfileKey(
                              choice: choices[first + column],
                              onSelect: onSelect,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _ProfileKey extends StatelessWidget {
  const _ProfileKey({required this.choice, required this.onSelect});

  final ProfileChoice choice;
  final ValueChanged<StoreMember> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = choice.member.displayName;
    final status = _statusLabel(choice);
    void select() {
      unawaited(HapticFeedback.selectionClick());
      onSelect(choice.member);
    }

    return Semantics(
      button: true,
      label: status == null ? name : '$name, $status',
      onTap: select,
      excludeSemantics: true,
      child: KeySurface(
        onTap: select,
        minHeight: 76,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            ProfileAvatar(name: name, size: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.groupTitle.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (status != null)
                    Text(
                      status,
                      style: AppTypography.metaRegular.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              choice.available ? AppIcons.caretRight : AppIcons.cloudSlash,
              size: 22,
              color: colors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}
