import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/stock_adjustment_reasons.dart';
import '../../domain/entities/stock_movement.dart';

/// Moment affiché par une [StockMovementTile].
enum MovementMoment {
  /// « 11:42 » : la liste porte déjà le jour en titre.
  time,

  /// « Aujourd'hui 11:42 », « 24 déc. 09:10 ».
  dayAndTime,
}

/// Jour d'un mouvement, en titre de groupe : « Aujourd'hui », « Hier », « 24
/// décembre », avec l'année si ce n'est pas celle en cours.
String movementDayLabel(DateTime day, {DateTime? now}) =>
    _dayLabel(day, now: now, pattern: 'd MMMM');

String _dayLabel(DateTime date, {required String pattern, DateTime? now}) {
  final local = date.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  bool isSameDay(DateTime other) =>
      local.year == other.year &&
      local.month == other.month &&
      local.day == other.day;
  if (isSameDay(today)) return 'Aujourd’hui';
  if (isSameDay(DateTime(today.year, today.month, today.day - 1))) {
    return 'Hier';
  }
  return DateFormat(
    local.year == today.year ? pattern : '$pattern y',
    'fr_FR',
  ).format(local);
}

/// Ligne d'un mouvement de stock : ce qui s'est passé, quand, la variation
/// signée et le stock qui en reste.
class StockMovementTile extends StatelessWidget {
  /// Crée la ligne. [productName] s'affiche en titre dans la vue « tous les
  /// produits ».
  const StockMovementTile({
    required this.movement,
    this.productName,
    this.moment = MovementMoment.time,
    super.key,
  });

  /// Mouvement affiché.
  final StockMovement movement;

  /// Nom du produit concerné (vue globale uniquement).
  final String? productName;

  /// Moment affiché.
  final MovementMoment moment;

  /// La note d'un ajustement en est le motif : « Réception fournisseur ».
  static String _reasonLabel(StockMovement movement) {
    final note = movement.note?.trim() ?? '';
    return switch (movement.reason) {
      _ when movement.isInitial => 'Stock de départ',
      StockMovementReason.sale => 'Vente',
      StockMovementReason.manualAdjustment =>
        note.isEmpty ? 'Ajustement' : note,
      StockMovementReason.catalogUpdate => 'Modification du produit',
      StockMovementReason.customerReturn => 'Retour client',
    };
  }

  static bool _isLoss(StockMovement movement) =>
      movement.reason == StockMovementReason.manualAdjustment &&
      StockAdjustmentReasons.losses.any(
        (loss) => movement.note?.startsWith(loss) ?? false,
      );

  static IconData _icon(StockMovement movement) => switch (movement.reason) {
    _ when movement.isInitial => AppIcons.package,
    StockMovementReason.sale => AppIcons.money,
    StockMovementReason.customerReturn => AppIcons.arrowUUpLeft,
    StockMovementReason.catalogUpdate => AppIcons.pencilSimple,
    StockMovementReason.manualAdjustment when _isLoss(movement) =>
      AppIcons.warning,
    StockMovementReason.manualAdjustment => switch (movement.note) {
      StockAdjustmentReasons.supplierDelivery => AppIcons.package,
      StockAdjustmentReasons.customerReturn => AppIcons.arrowUUpLeft,
      _ => AppIcons.pencilSimple,
    },
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final delta = movement.quantityDelta;
    final productName = this.productName;
    final resulting = movement.resultingStock;
    final note = movement.note;
    final time = DateFormat.Hm('fr_FR').format(movement.createdAt.toLocal());
    final details = [
      if (productName != null) _reasonLabel(movement),
      switch (moment) {
        MovementMoment.time => time,
        MovementMoment.dayAndTime =>
          '${_dayLabel(movement.createdAt, pattern: 'd MMM')} $time',
      },
      if (movement.reason != StockMovementReason.manualAdjustment &&
          note != null &&
          note.isNotEmpty)
        note,
    ].join(', ');

    return MergeSemantics(
      child: IconRow(
        minHeight: 60,
        leading: IconTile(_icon(movement)),
        title: productName ?? _reasonLabel(movement),
        subtitle: details,
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              delta == null
                  ? '—'
                  : delta >= 0
                  ? '+\u00A0$delta'
                  : '−\u00A0${delta.abs()}',
              style: AppTypography.price.copyWith(
                color: delta == null
                    ? colors.textSecondary
                    : delta > 0
                    ? colors.success
                    : _isLoss(movement)
                    ? colors.error
                    : colors.textPrimary,
              ),
            ),
            if (resulting != null)
              Text(
                'reste ${resulting < 0 ? '−\u00A0' : ''}${resulting.abs()}',
                style: AppTypography.caption.copyWith(
                  color: colors.textSecondary,
                  fontFeatures: AppTypography.tabularFigures,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
