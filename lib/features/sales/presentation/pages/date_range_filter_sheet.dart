import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/index.dart';
import '../providers/sales_period.dart';
import '../widgets/range_calendar.dart';

/// Feuille « Période » : trois périodes toutes prêtes, ou des jours choisis
/// dans le calendrier. Rien ne change avant « Afficher… ».
///
/// Renvoie les jours choisis, ou `null` si la feuille est fermée.
class DateRangeFilterSheet extends StatefulWidget {
  /// Crée une [DateRangeFilterSheet].
  const DateRangeFilterSheet({required this.initialRange, super.key});

  /// Plage actuellement appliquée.
  final DateTimeRange initialRange;

  @override
  State<DateRangeFilterSheet> createState() => _DateRangeFilterSheetState();
}

class _DateRangeFilterSheetState extends State<DateRangeFilterSheet> {
  static const _presets = [
    (value: SalesPeriod.yesterday, label: 'Hier'),
    (value: SalesPeriod.week, label: '7 derniers jours'),
    (value: SalesPeriod.month, label: 'Ce mois-ci'),
  ];

  /// Aussi loin que l'ancien choix de dates.
  static const _daysBack = 90;

  late final DateTime _today;
  late final DateTime _firstDay;
  late DateTimeRange _range = widget.initialRange;
  late DateTime _month = _monthOf(_range.end);

  /// Le prochain jour touché termine la suite commencée.
  bool _isPickingEnd = false;

  static DateTime _monthOf(DateTime day) => DateTime(day.year, day.month);

  @override
  void initState() {
    super.initState();
    final now = clock.now();
    _today = DateTime(now.year, now.month, now.day);
    final oldest = DateTime(now.year, now.month, now.day - _daysBack);
    final start = widget.initialRange.start;
    _firstDay = start.isBefore(oldest) ? start : oldest;
  }

  void _selectPreset(SalesPeriod period) => setState(() {
    _range = period.rangeAt(_today);
    _month = _monthOf(_range.end);
    _isPickingEnd = false;
  });

  void _selectDay(DateTime day) => setState(() {
    final completes = _isPickingEnd && !day.isBefore(_range.start);
    _range = DateTimeRange(start: completes ? _range.start : day, end: day);
    _isPickingEnd = !completes;
  });

  /// « Afficher le 27 déc. », « Afficher du 21 au 27 déc. ».
  String get _applyLabel {
    final full = DateFormat('d MMM', 'fr_FR');
    final DateTimeRange(:start, :end) = _range;
    if (start == end) return 'Afficher le ${full.format(end)}';
    final isSameMonth = _monthOf(start) == _monthOf(end);
    return 'Afficher du ${isSameMonth ? start.day : full.format(start)} '
        'au ${full.format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final preset = SalesPeriod.of(_range, _today);
    const margin = EdgeInsets.symmetric(horizontal: AppSpacing.md);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: margin.copyWith(top: AppSpacing.md),
            child: AppSheetHeader(
              title: 'Période',
              onClose: () => Navigator.of(context).pop(),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: margin.copyWith(top: AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final (:value, :label) in _presets)
                        QuickChoiceButton(
                          label: label,
                          isSelected: preset == value,
                          onTap: () => _selectPreset(value),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  RangeCalendar(
                    month: _month,
                    range: _range,
                    firstDay: _firstDay,
                    lastDay: _today,
                    onMonthChanged: (month) => setState(() => _month = month),
                    onDaySelected: _selectDay,
                  ),
                ],
              ),
            ),
          ),
          // Hors du défilement : visible même sur un petit écran.
          Padding(
            padding: margin.copyWith(top: 14, bottom: AppSpacing.md),
            child: PrimaryButton(
              label: _applyLabel,
              height: 58,
              onPressed: () => Navigator.of(context).pop(_range),
            ),
          ),
        ],
      ),
    );
  }
}
