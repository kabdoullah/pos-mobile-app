import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'key_label.dart';
import 'key_surface.dart';

/// Un segment de [SegmentedControl].
typedef Segment<T> = ({T value, String label});

/// Choix unique en touches séparées, de largeurs égales ; la touche choisie est
/// or pâle, cerclée de cacao.
///
/// Un mot n'est jamais coupé : si les touches deviennent trop étroites (petit
/// écran, texte agrandi), elles passent sur plusieurs rangées.
class SegmentedControl<T> extends StatelessWidget {
  /// Crée le choix.
  const SegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Segments, de gauche à droite (largeurs égales).
  final List<Segment<T>> segments;

  /// Valeur sélectionnée ; `null` = aucun segment actif.
  final T? selected;

  /// Appelé au choix d'un segment.
  final ValueChanged<T> onChanged;

  static const double _padding = 6;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.weight(
      AppTypography.meta,
      700,
    ).copyWith(color: AppColors.of(context).textPrimary);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _columnsFor(
          constraints.maxWidth,
          longestWordWidth(
            segments.map((s) => s.label),
            style,
            MediaQuery.textScalerOf(context),
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var start = 0; start < segments.length; start += columns) ...[
              if (start > 0) const SizedBox(height: AppSpacing.sm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + columns; i++) ...[
                      if (i > start) const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: i < segments.length
                            ? _key(segments[i], style)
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

  Widget _key(Segment<T> segment, TextStyle style) => KeySurface(
    onTap: () => onChanged(segment.value),
    isSelected: segment.value == selected,
    minHeight: AppSpacing.buttonHeightSm,
    padding: const EdgeInsets.symmetric(horizontal: _padding),
    child: Text(segment.label, textAlign: TextAlign.center, style: style),
  );

  /// Nombre de touches par rangée : toutes, sinon la moitié, sinon une.
  int _columnsFor(double width, double longestWord) {
    var columns = segments.length;
    while (columns > 1) {
      final key = (width - AppSpacing.sm * (columns - 1)) / columns;
      if (longestWord <= key - 2 * _padding) return columns;
      columns = (columns / 2).ceil();
    }
    return 1;
  }
}
