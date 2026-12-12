import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../member_labels.dart';

/// Pastilles de statut de « Équipe », chacune avec son compte. La pastille
/// choisie est à l'encre foncée ; un choix fait un `selectionClick`.
class MemberFilterBar extends StatelessWidget {
  /// Crée la barre.
  const MemberFilterBar({
    required this.selected,
    required this.counts,
    required this.onChanged,
    super.key,
  });

  /// Filtre choisi.
  final MemberFilter selected;

  /// Nombre de membres par filtre.
  final Map<MemberFilter, int> counts;

  /// Appelé au choix d'un autre filtre.
  final ValueChanged<MemberFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          for (final (i, filter) in MemberFilter.values.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            _Pill(
              label: filter.label,
              count: counts[filter] ?? 0,
              selected: filter == selected,
              onTap: () {
                if (filter == selected) return;
                unawaited(HapticFeedback.selectionClick());
                onChanged(filter);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fg = selected ? colors.surface : colors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '$label, $count',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? colors.textPrimary : colors.surface,
            border: Border.all(
              color: selected ? colors.textPrimary : colors.border,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppTypography.meta.copyWith(color: fg)),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: AppTypography.meta.copyWith(
                  color: selected ? fg : colors.textSecondary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
