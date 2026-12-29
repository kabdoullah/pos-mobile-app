import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../domain/entities/return_labels.dart';
import '../../domain/entities/sale_return.dart';
import '../../domain/usecases/create_sale_return_usecase.dart';

/// Récapitulatif avant enregistrement : articles, motif, état, conséquence sur
/// le stock, montant et moyen. Le commerçant atteste avoir rendu l'argent
/// (remboursement manuel, ADR-0010). Retourne true s'il confirme.
Future<bool> showReturnConfirmationSheet(
  BuildContext context, {
  required List<ReturnSelection> selections,
  required ReturnReason reason,
  required String note,
  required RefundMethod refundMethod,
  required Decimal total,
}) async {
  final confirmed = await showAppSheet<bool>(
    context: context,
    // Le voile apparaît avant la feuille : le second appui d'un double appui
    // sur « Rembourser » le toucherait et refermerait tout.
    isDismissible: false,
    builder: (context) => _ConfirmationSheet(
      selections: selections,
      reason: reason,
      note: note,
      refundMethod: refundMethod,
      total: total,
    ),
  );
  return confirmed ?? false;
}

class _ConfirmationSheet extends StatefulWidget {
  const _ConfirmationSheet({
    required this.selections,
    required this.reason,
    required this.note,
    required this.refundMethod,
    required this.total,
  });

  final List<ReturnSelection> selections;
  final ReturnReason reason;
  final String note;
  final RefundMethod refundMethod;
  final Decimal total;

  @override
  State<_ConfirmationSheet> createState() => _ConfirmationSheetState();
}

class _ConfirmationSheetState extends State<_ConfirmationSheet> {
  // Case à cocher éphémère, propre à la feuille : pas de provider.
  bool _isRefunded = false;
  bool _isClosing = false;

  /// Ferme la feuille une seule fois : un second appui fermerait la page
  /// dessous.
  void _close({required bool isConfirmed}) {
    if (_isClosing) return;
    _isClosing = true;
    Navigator.of(context).pop(isConfirmed);
  }

  @override
  Widget build(BuildContext context) {
    final restocked = widget.selections
        .where((s) => s.condition.restocks)
        .fold(0, (sum, s) => sum + s.quantity);
    final notRestocked = widget.selections
        .where((s) => !s.condition.restocks)
        .fold(0, (sum, s) => sum + s.quantity);

    // « Revenir » arrive sous le doigt, là où était « Rembourser » : le second
    // appui d'un double appui refermerait la feuille.
    return LateTapGuard(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHeader(
                title: 'Confirmer le retour',
                onClose: () => _close(isConfirmed: false),
              ),
              const SizedBox(height: AppSpacing.s12),
              for (final s in widget.selections)
                DefinitionRow(
                  label: '${s.quantity} × ${s.line.productName}',
                  value: s.condition.label,
                ),
              DefinitionRow(
                label: 'Motif',
                value: widget.reason == ReturnReason.other
                    ? widget.note.trim()
                    : widget.reason.label,
              ),
              DefinitionRow(
                label: 'Stock',
                value: [
                  if (restocked > 0) '$restocked remis en stock',
                  if (notRestocked > 0) '$notRestocked non remis en stock',
                ].join(', '),
              ),
              DefinitionRow(
                label: 'Remboursement',
                value: formatFcfa(widget.total),
                emphasized: true,
              ),
              const SizedBox(height: AppSpacing.s12),
              _RefundedCheck(
                label: keepCurrencyWithAmount(
                  'J’ai remis ${formatFcfa(widget.total)} au client, '
                  '${widget.refundMethod.phrase}',
                ),
                isChecked: _isRefunded,
                onChanged: (value) => setState(() => _isRefunded = value),
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'Enregistrer le retour',
                height: 58,
                onPressed: _isRefunded ? () => _close(isConfirmed: true) : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => _close(isConfirmed: false),
                child: const Text('Revenir'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « J'ai remis … au client » : toute la carte coche la case.
class _RefundedCheck extends StatelessWidget {
  const _RefundedCheck({
    required this.label,
    required this.isChecked,
    required this.onChanged,
  });

  final String label;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpacing.radiusKey);
    return MergeSemantics(
      child: Material(
        color: isChecked ? colors.actionSubtle : colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isChecked ? colors.selectedBorder : colors.keyBorder,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => onChanged(!isChecked),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: AppSpacing.s12,
              ),
              child: Row(
                spacing: AppSpacing.s12,
                children: [
                  SizedBox.square(
                    dimension: 24,
                    child: Checkbox(
                      value: isChecked,
                      onChanged: (value) => onChanged(value ?? false),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.label.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
