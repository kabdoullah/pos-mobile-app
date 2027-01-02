import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';

/// Calendrier d'un mois où l'on choisit une suite de jours.
class RangeCalendar extends StatelessWidget {
  /// Crée le calendrier.
  const RangeCalendar({
    required this.month,
    required this.range,
    required this.firstDay,
    required this.lastDay,
    required this.onMonthChanged,
    required this.onDaySelected,
    super.key,
  });

  /// Mois affiché (son premier jour).
  final DateTime month;

  /// Jours choisis, premier et dernier compris.
  final DateTimeRange range;

  /// Premier jour qu'on peut choisir.
  final DateTime firstDay;

  /// Dernier jour qu'on peut choisir.
  final DateTime lastDay;

  /// Change de mois.
  final ValueChanged<DateTime> onMonthChanged;

  /// Choisit un jour.
  final ValueChanged<DateTime> onDaySelected;

  static const _weekDays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  static const double _cellHeight = 44;

  static int _leadingBlanks(DateTime month) => month.weekday - 1;

  static int _weeks(DateTime month) {
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    return ((_leadingBlanks(month) + days) / 7).ceil();
  }

  /// Autant de semaines que le mois le plus long qu'on peut afficher : les
  /// flèches ne bougent pas sous le doigt d'un mois à l'autre.
  int get _rowCount {
    var rows = 0;
    var current = DateTime(firstDay.year, firstDay.month);
    while (!current.isAfter(lastDay)) {
      final weeks = _weeks(current);
      if (weeks > rows) rows = weeks;
      current = DateTime(current.year, current.month + 1);
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final previous = DateTime(month.year, month.month - 1);
    final next = DateTime(month.year, month.month + 1);
    final title = toBeginningOfSentenceCase(
      DateFormat('MMMM yyyy', 'fr_FR').format(month),
      'fr_FR',
    );
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final blanks = _leadingBlanks(month);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Mois précédent',
                onPressed:
                    previous.isBefore(DateTime(firstDay.year, firstDay.month))
                    ? null
                    : () => onMonthChanged(previous),
                icon: const Icon(AppIcons.caretLeft),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.weight(
                      AppTypography.price,
                      800,
                    ).copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Mois suivant',
                onPressed: next.isAfter(lastDay)
                    ? null
                    : () => onMonthChanged(next),
                icon: const Icon(AppIcons.caretRight),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final day in _weekDays)
                  Expanded(
                    child: Text(
                      day,
                      textAlign: TextAlign.center,
                      style: AppTypography.weight(
                        AppTypography.meta,
                        700,
                      ).copyWith(fontSize: 13, color: colors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var week = 0; week < _rowCount; week++)
            SizedBox(
              height: _cellHeight,
              child: Row(
                children: [
                  for (
                    var i = week * 7 - blanks + 1;
                    i <= week * 7 - blanks + 7;
                    i++
                  )
                    Expanded(
                      child: i < 1 || i > days
                          ? const SizedBox.shrink()
                          : _day(DateTime(month.year, month.month, i)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _day(DateTime day) {
    final isEnabled = !day.isBefore(firstDay) && !day.isAfter(lastDay);
    return _Day(
      day: day,
      isStart: day == range.start,
      isEnd: day == range.end,
      isInside: day.isAfter(range.start) && day.isBefore(range.end),
      onTap: isEnabled ? () => onDaySelected(day) : null,
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.isStart,
    required this.isEnd,
    required this.isInside,
    required this.onTap,
  });

  final DateTime day;
  final bool isStart;
  final bool isEnd;
  final bool isInside;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isBound = isStart || isEnd;
    final isSelected = isBound || isInside;
    const corner = Radius.circular(AppSpacing.radiusFilter);
    final radius = BorderRadius.horizontal(
      left: isStart || !isSelected ? corner : Radius.zero,
      right: isEnd || !isSelected ? corner : Radius.zero,
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isSelected,
      label: DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(day),
      onTap: onTap,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Material(
          color: isBound
              ? colors.action
              : isInside
              ? colors.actionSubtle
              : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Center(
              child: Text(
                '${day.day}',
                style:
                    AppTypography.weight(
                      AppTypography.body,
                      isSelected ? 800 : 600,
                    ).copyWith(
                      color: isBound
                          ? colors.onAction
                          : onTap == null
                          ? colors.borderStrong
                          : colors.textPrimary,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
