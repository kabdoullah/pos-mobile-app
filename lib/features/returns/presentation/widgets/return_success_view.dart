import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/domain/entities/sale.dart';
import '../../../sales/presentation/widgets/confirmation_header.dart';
import '../../../sales/presentation/widgets/late_tap_guard.dart';
import '../../../sales/presentation/widgets/sale_step_layout.dart';
import '../../domain/entities/return_labels.dart';
import '../../domain/entities/returnable_line.dart';
import '../../domain/entities/sale_return.dart';
import '../print_return.dart';
import '../providers/returns_providers.dart';

/// Confirmation après enregistrement : montant et moyen, numéro, date, stock
/// et envoi (suivi en direct : le numéro arrive avec la synchro).
class ReturnSuccessView extends ConsumerStatefulWidget {
  /// Crée une [ReturnSuccessView].
  const ReturnSuccessView({
    required this.sale,
    required this.saved,
    required this.lines,
    required this.layout,
    required this.onDone,
    super.key,
  });

  /// Vente d'origine.
  final Sale sale;

  /// Retour tel qu'enregistré.
  final SaleReturn saved;

  /// Lignes de la vente (noms des articles pour le reçu).
  final List<ReturnableLine> lines;

  /// Page ou panneau.
  final SaleStepLayout layout;

  /// Fin du parcours.
  final VoidCallback onDone;

  @override
  ConsumerState<ReturnSuccessView> createState() => _ReturnSuccessViewState();
}

class _ReturnSuccessViewState extends ConsumerState<ReturnSuccessView> {
  bool _isPrinting = false;

  Future<void> _print(SaleReturn saleReturn) async {
    setState(() => _isPrinting = true);
    await printReturnReceipt(
      context,
      ref,
      sale: widget.sale,
      saleReturn: saleReturn,
      lines: widget.lines,
    );
    if (mounted) setState(() => _isPrinting = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final sale = widget.sale;
    final live = ref
        .watch(saleReturnsProvider(sale.id))
        .value
        ?.where((r) => r.id == widget.saved.id)
        .firstOrNull;
    final r = live ?? widget.saved;
    final (String status, Color color) = switch (r.syncStatus) {
      ReturnSyncStatus.synced => ('Synchronisé', colors.success),
      ReturnSyncStatus.pending => ('En attente de synchro', colors.warning),
      ReturnSyncStatus.rejected => (
        returnRejectionMessage(r.rejectionCode),
        colors.error,
      ),
    };
    final restocked = r.lines
        .where((l) => l.restocked)
        .fold(0, (sum, l) => sum + l.quantity);
    final isPanel = widget.layout == SaleStepLayout.panel;
    final margin = isPanel ? AppSpacing.s20 : AppSpacing.md;
    final refunded =
        'Remboursé, ${r.refundMethod == RefundMethod.cash ? 'espèces' : r.refundMethod.label}';

    // « Terminé » fixé en bas : visible même sur un petit écran.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              margin,
              isPanel ? AppSpacing.s20 : 14,
              margin,
              AppSpacing.lg,
            ),
            children: [
              ConfirmationHeader(
                layout: widget.layout,
                title: 'Retour enregistré',
                announcement:
                    'Retour enregistré. $refunded, '
                    '${formatFcfa(r.refundAmount)}',
                status: Text(
                  'La vente n° ${sale.receiptNumber} n’est pas modifiée.',
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              DefinitionRow(
                label: refunded,
                value: formatFcfa(r.refundAmount),
                emphasized: true,
              ),
              DefinitionRow(
                label: 'N° de retour',
                value: r.returnNumber > 0 ? '${r.returnNumber}' : 'À venir',
              ),
              DefinitionRow(
                label: 'Date',
                value: DateFormat(
                  'dd/MM/yyyy HH:mm',
                  'fr_FR',
                ).format(r.createdAt.toLocal()),
              ),
              DefinitionRow(
                label: 'Stock',
                value: restocked == 0
                    ? 'Rien remis en stock'
                    : '+ $restocked remis en stock',
                valueColor: restocked == 0 ? null : colors.success,
              ),
              DefinitionRow(label: 'Synchro', value: status, valueColor: color),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                label: 'Imprimer le reçu de retour',
                icon: AppIcons.printer,
                isLoading: _isPrinting,
                onPressed: () => _print(r),
              ),
            ],
          ),
        ),
        BottomActionBar(
          margin: margin,
          child: LateTapGuard(
            child: PrimaryButton(
              label: 'Terminé',
              height: AppSpacing.buttonHeight,
              onPressed: widget.onDone,
            ),
          ),
        ),
      ],
    );
  }
}
