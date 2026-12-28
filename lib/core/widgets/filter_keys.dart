import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'quick_choice_button.dart';

/// Un filtre de [FilterKeys].
typedef FilterKey<T> = ({T value, String label});

/// Rangée de filtres (catégories, stock, périodes) : une petite touche par
/// filtre, défilante. La valeur active est fournie par l'appelant.
class FilterKeys<T> extends StatelessWidget {
  /// Crée les filtres.
  const FilterKeys({
    required this.filters,
    required this.selected,
    required this.onSelected,
    this.margin = AppSpacing.md,
    super.key,
  });

  /// Filtres, de gauche à droite.
  final List<FilterKey<T>> filters;

  /// Valeur du filtre actif.
  final T selected;

  /// Appelé au toucher d'un filtre.
  final ValueChanged<T> onSelected;

  /// Marge à gauche et à droite.
  final double margin;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.symmetric(horizontal: margin, vertical: AppSpacing.xs),
    child: Row(
      children: [
        for (final (i, filter) in filters.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          QuickChoiceButton(
            label: filter.label,
            isSelected: filter.value == selected,
            onTap: () => onSelected(filter.value),
          ),
        ],
      ],
    ),
  );
}
