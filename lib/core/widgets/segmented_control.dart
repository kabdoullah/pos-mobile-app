import 'dart:math';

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
/// Sur une seule rangée, un libellé long prend un peu de place aux autres pour
/// tenir sur une ligne. Un mot n'est jamais coupé : si les touches deviennent trop étroites (petit
/// écran, texte agrandi), elles passent sur plusieurs rangées.
class SegmentedControl<T> extends StatelessWidget {
  /// Crée le choix.
  const SegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Segments, de gauche à droite.
  final List<Segment<T>> segments;

  /// Valeur sélectionnée ; `null` = aucun segment actif.
  final T? selected;

  /// Appelé au choix d'un segment.
  final ValueChanged<T> onChanged;

  static const double _padding = 4;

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
        final widths = columns < segments.length
            ? null
            : _oneLineWidths(
                constraints.maxWidth,
                style,
                MediaQuery.textScalerOf(context),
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
                      if (widths != null)
                        SizedBox(
                          width: widths[i],
                          child: _key(segments[i], style),
                        )
                      else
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

  /// Largeurs qui gardent chaque libellé sur une ligne : ceux qui dépassent
  /// d'une part égale prennent leur largeur, les autres se partagent le reste.
  /// `null` = parts égales, si tout y tient déjà ou si la place manque.
  List<double>? _oneLineWidths(
    double width,
    TextStyle style,
    TextScaler scaler,
  ) {
    final needed = [
      for (final segment in segments)
        // Arrondi au-dessus : une fraction en moins couperait la ligne.
        lineWidth(segment.label, style, scaler).ceilToDouble() + 2 * _padding,
    ];
    final available = width - AppSpacing.sm * (segments.length - 1);
    if (needed.fold(0.0, (sum, w) => sum + w) > available) return null;
    var share = available / segments.length;
    if (needed.every((w) => w <= share)) return null;
    final sorted = [...needed]..sort();
    var rest = available;
    for (var count = sorted.length; count > 0; count--) {
      share = rest / count;
      if (sorted[count - 1] <= share) break;
      rest -= sorted[count - 1];
    }
    return [for (final w in needed) max(w, share)];
  }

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
