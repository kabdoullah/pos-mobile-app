import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';

/// Heure de la plus grosse tranche de ventes du jour ; `null` sans vente.
int? peakHour(List<Decimal>? hourly) {
  if (hourly == null) return null;
  var best = -1;
  var bestAmount = Decimal.zero;
  for (final (hour, amount) in hourly.indexed) {
    if (amount > bestAmount) {
      best = hour;
      bestAmount = amount;
    }
  }
  return best < 0 ? null : best;
}

/// Ventes du jour heure par heure : l'heure de pointe en plein, les autres en
/// teinte claire.
///
/// Sur téléphone, de la première à la dernière heure vendue. Avec plus de
/// place, au moins de 8 h à 18 h : la journée entière se lit.
class HourlyBars extends StatelessWidget {
  /// Crée le graphique ; [height] est la hauteur de la plus grande barre.
  const HourlyBars({required this.hourly, required this.height, super.key});

  /// 24 montants, index = heure locale.
  final List<Decimal> hourly;

  /// Hauteur de la plus grande barre.
  final double height;

  static const _gap = 6.0;

  /// Barres affichées au minimum : une seule heure vendue ne remplit pas
  /// toute la largeur.
  static const _minBars = 4;

  /// Heures à afficher quand il y a la place pour une journée entière.
  static const _fullDay = (first: 8, last: 18);

  @override
  Widget build(BuildContext context) {
    final peak = peakHour(hourly);
    if (peak == null) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final base = AppTypography.weight(
      AppTypography.caption,
      600,
    ).copyWith(fontSize: 13, fontFeatures: AppTypography.tabularFigures);
    final max = hourly[peak];

    return Semantics(
      container: true,
      label: 'Ventes par heure, pic entre $peak h et ${peak + 1} h',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hours = _hours(
            wide: constraints.maxWidth >= 340 && height > 64,
          );
          // « 10 h » a besoin d'environ 30 points : sinon, une heure sur deux
          // ou trois est nommée, et toujours le pic.
          final slot = (constraints.maxWidth + _gap) / hours.length;
          final labelWidth = MediaQuery.textScalerOf(context).scale(30);
          final step = math.max(1, (labelWidth / slot).ceil());
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: _gap,
            children: [
              for (final hour in hours)
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      // Les barres montent une fois, à l'affichage.
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: _barHeight(hour, max)),
                        duration: AppMotion.of(context, AppAnimations.standard),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) =>
                            SizedBox(height: value, child: child),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: hour == peak
                                ? colors.chartActive
                                : colors.chartMuted,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          child: const SizedBox(width: double.infinity),
                        ),
                      ),
                      _HourLabel(
                        hour: hour,
                        visible: (hour - peak) % step == 0,
                        style: hour == peak
                            ? AppTypography.weight(
                                base,
                                800,
                              ).copyWith(color: colors.textPrimary)
                            : base.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Une heure sans vente garde un trait.
  double _barHeight(int hour, Decimal max) => hourly[hour] == Decimal.zero
      ? 2
      : math.max(4, height * (hourly[hour] / max).toDouble().clamp(0, 1));

  List<int> _hours({required bool wide}) {
    var first = hourly.indexWhere((amount) => amount > Decimal.zero);
    var last = hourly.lastIndexWhere((amount) => amount > Decimal.zero);
    if (wide) {
      first = math.min(first, _fullDay.first);
      last = math.max(last, _fullDay.last);
    }
    // Complète à gauche, puis à droite quand la journée commence à minuit.
    first = math.max(0, math.min(first, last - _minBars + 1));
    last = math.max(last, first + _minBars - 1);
    return [for (var hour = first; hour <= last; hour++) hour];
  }
}

/// « 10 h » sous sa barre ; il peut dépasser sur les barres voisines, dont le
/// libellé est alors masqué.
class _HourLabel extends StatelessWidget {
  const _HourLabel({
    required this.hour,
    required this.visible,
    required this.style,
  });

  final int hour;
  final bool visible;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * 1.3;
    return SizedBox(
      height: line,
      child: visible
          ? OverflowBox(
              maxWidth: double.infinity,
              child: Text('$hour h', maxLines: 1, style: style),
            )
          : null,
    );
  }
}
