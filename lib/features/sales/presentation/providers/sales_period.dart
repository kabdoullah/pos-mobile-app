import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Période de l'historique.
enum SalesPeriod {
  /// Aujourd'hui.
  today,

  /// Hier.
  yesterday,

  /// Les 7 derniers jours, aujourd'hui compris.
  week,

  /// Du premier du mois à aujourd'hui.
  month,

  /// Dates choisies dans le calendrier.
  custom;

  /// Période qui correspond aux dates [range] quand on est le [today].
  static SalesPeriod of(DateTimeRange range, DateTime today) =>
      values.firstWhere(
        (period) => period != custom && period.rangeAt(today) == range,
        orElse: () => custom,
      );

  /// Jours de la période, premier et dernier compris, quand on est le [today]
  /// ([custom] : aujourd'hui, faute de dates choisies).
  DateTimeRange rangeAt(DateTime today) {
    DateTime day(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    return switch (this) {
      SalesPeriod.today || custom => DateTimeRange(start: today, end: today),
      yesterday => DateTimeRange(start: day(-1), end: day(-1)),
      week => DateTimeRange(start: day(-6), end: today),
      month => DateTimeRange(
        start: DateTime(today.year, today.month),
        end: today,
      ),
    };
  }
}

/// Libellé court d'une période (« Aujourd'hui », « Hier »…), ou ses dates
/// pour une période personnalisée.
String periodLabel(DateTimeRange range) {
  final now = clock.now();
  final today = DateTime(now.year, now.month, now.day);
  return switch (SalesPeriod.of(range, today)) {
    SalesPeriod.today => 'Aujourd’hui',
    SalesPeriod.yesterday => 'Hier',
    SalesPeriod.week => '7 derniers jours',
    SalesPeriod.month => 'Ce mois-ci',
    SalesPeriod.custom => _dates(range),
  };
}

String _dates(DateTimeRange range) {
  final format = DateFormat('d MMM', 'fr_FR');
  final start = format.format(range.start);
  final end = format.format(range.end);
  return start == end ? start : '$start – $end';
}
