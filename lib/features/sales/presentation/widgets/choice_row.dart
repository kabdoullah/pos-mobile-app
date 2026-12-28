import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/index.dart';

/// Un choix de [ChoiceRow].
typedef Choice<T> = ({T value, String label});

/// Rangée de choix rapides (montants, quantités) : touches plates de 44, le
/// choix actif en or pâle cerclé de cacao.
class ChoiceRow<T> extends StatelessWidget {
  /// Crée la rangée.
  const ChoiceRow({
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.isExpanded = true,
    super.key,
  });

  /// Choix, de gauche à droite.
  final List<Choice<T>> choices;

  /// Valeur active ; `null` = aucune.
  final T? selected;

  /// Appelé au choix d'une valeur.
  final ValueChanged<T> onSelected;

  /// Largeurs égales sur toute la rangée ; sinon chaque touche suit son texte
  /// et passe à la ligne quand la place manque.
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final keys = [
      for (final choice in choices)
        QuickChoiceButton(
          label: choice.label,
          isSelected: choice.value == selected,
          onTap: () => onSelected(choice.value),
        ),
    ];
    if (!isExpanded) {
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: keys,
      );
    }
    return Row(
      spacing: AppSpacing.sm,
      children: [for (final key in keys) Expanded(child: key)],
    );
  }
}
