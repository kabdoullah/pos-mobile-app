import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/measure_label.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';

/// Reçu montré juste après la vente : boutique, numéro, articles, total et
/// paiement, sur un papier au bord inférieur dentelé.
class ConfirmationTicket extends StatelessWidget {
  /// Crée le ticket.
  const ConfirmationTicket({
    required this.storeName,
    required this.caption,
    required this.items,
    required this.sale,
    required this.payments,
    super.key,
  });

  /// Nom de la boutique ; `null` tant qu'il n'est pas chargé.
  final String? storeName;

  /// Ligne sous le nom : « Reçu n° 13, 27/12/2026 11:42 ».
  final String caption;

  /// Articles vendus.
  final List<CartItem> items;

  /// Vente : total et remise.
  final Sale sale;

  /// Montants payés, par moyen de paiement.
  final List<(String, Decimal)> payments;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = storeName;
    final line = AppTypography.body.copyWith(
      height: 1.7,
      color: colors.textPrimary,
      fontFeatures: AppTypography.tabularFigures,
    );
    final muted = line.copyWith(color: colors.textSecondary);
    final detail = AppTypography.metaRegular.copyWith(
      color: colors.textSecondary,
      fontFeatures: AppTypography.tabularFigures,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 326),
        child: CustomPaint(
          painter: _PaperPainter(
            paper: colors.surface,
            outline: colors.keyBorder,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s20,
              18,
              AppSpacing.s20,
              10 + _PaperPainter.toothHeight,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (name != null)
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: AppTypography.price.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                Text(
                  caption,
                  textAlign: TextAlign.center,
                  style: detail.copyWith(height: 1.2),
                ),
                const _Dashes(),
                for (final item in items) ...[
                  _TicketRow(
                    label: keepMeasureTogether(item.productName),
                    value: formatAmount(item.grossTotal),
                    style: line,
                  ),
                  if (item.quantity > 1)
                    Text(
                      '${item.quantity} × ${formatAmount(item.unitPrice)}',
                      style: detail,
                    ),
                  if (item.discountAmount > Decimal.zero)
                    _TicketRow(
                      label: 'Réduction',
                      value: '−${formatAmount(item.discountAmount)}',
                      style: detail,
                    ),
                ],
                if (items.isNotEmpty) const _Dashes(),
                if (sale.discountAmount > Decimal.zero) ...[
                  _TicketRow(
                    label: 'Sous-total',
                    value: formatAmount(sale.subtotalAmount),
                    style: muted,
                  ),
                  _TicketRow(
                    label: 'Remise',
                    value: '−${formatAmount(sale.discountAmount)}',
                    style: muted,
                  ),
                ],
                _TicketRow(
                  label: 'Total',
                  value: formatFcfa(sale.totalAmount),
                  style: AppTypography.actionLabel.copyWith(
                    height: 1.7,
                    color: colors.textPrimary,
                    fontFeatures: AppTypography.tabularFigures,
                  ),
                ),
                for (final (label, amount) in payments)
                  _TicketRow(
                    label: label,
                    value: formatAmount(amount),
                    style: muted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Libellé à gauche, montant en gras à droite.
///
/// Texte agrandi : le montant passe sous le libellé, pour ne couper aucun mot.
class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.label,
    required this.value,
    required this.style,
  });

  final String label;
  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final amount = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(value, style: AppTypography.weight(style, 700)),
    );
    final isStacked = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    return MergeSemantics(
      child: isStacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(label, style: style),
                Align(alignment: Alignment.centerRight, child: amount),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s12,
              children: [
                Expanded(child: Text(label, style: style)),
                amount,
              ],
            ),
    );
  }
}

/// Tirets entre deux parties du ticket.
class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: CustomPaint(
      size: const Size.fromHeight(2),
      painter: _DashPainter(AppColors.of(context).keyBorder),
    ),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 10) {
      final end = x + 6 < size.width ? x + 6 : size.width;
      canvas.drawLine(Offset(x, 1), Offset(end, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}

/// Papier du ticket : fond, contour fin et dents en bas.
class _PaperPainter extends CustomPainter {
  const _PaperPainter({required this.paper, required this.outline});

  /// Hauteur des dents, à réserver sous le contenu.
  static const double toothHeight = 10;
  static const double _toothWidth = 16.3;

  final Color paper;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - toothHeight;
    final teeth = (size.width / _toothWidth).round();
    final step = size.width / teeth;
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, bottom);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo((i - 0.5) * step, size.height)
        ..lineTo((i - 1) * step, bottom);
    }
    path.close();
    canvas
      ..drawPath(path, Paint()..color = paper)
      ..drawPath(
        path,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) =>
      oldDelegate.paper != paper || oldDelegate.outline != outline;
}
