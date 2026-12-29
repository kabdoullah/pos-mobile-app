import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../printing/domain/repositories/printer_repository.dart';
import '../../../printing/presentation/providers/printer_provider.dart';
import '../../domain/entities/sale.dart';
import '../providers/sales_providers.dart';

/// Touche « Imprimer le reçu » de l'en-tête d'une vente. Inactive pendant
/// l'impression : un double appui n'imprime qu'un reçu.
class PrintReceiptButton extends ConsumerStatefulWidget {
  /// Crée la touche.
  const PrintReceiptButton({required this.sale, super.key});

  /// Vente à imprimer.
  final Sale sale;

  @override
  ConsumerState<PrintReceiptButton> createState() => _PrintReceiptButtonState();
}

class _PrintReceiptButtonState extends ConsumerState<PrintReceiptButton> {
  bool _isPrinting = false;

  Future<void> _print() async {
    if (_isPrinting) return;
    setState(() => _isPrinting = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.maybeOf(context);
    SnackBar outcome;
    try {
      // Sans lignes sur ce téléphone, le ticket n'imprime que les totaux.
      final items = ref.read(saleItemsProvider(widget.sale.id)).value;
      await ref
          .read(printerProvider.notifier)
          .print(
            sale: widget.sale,
            items: items == null || items.isEmpty ? null : items,
          );
      outcome = const SnackBar(content: Text('Reçu imprimé'));
    } on PrintException catch (e) {
      outcome = e.reason == PrintFailureReason.noPrinterConfigured
          ? SnackBar(
              content: const Text('Aucune imprimante configurée'),
              action: SnackBarAction(
                label: 'Configurer',
                onPressed: () => unawaited(router?.push(Routes.bluetoothSetup)),
              ),
            )
          : SnackBar(content: Text('Reçu non imprimé. ${e.userMessage}'));
    } catch (e) {
      outcome = SnackBar(
        content: Text('Reçu non imprimé. ${errorToFrench(e)}'),
      );
    }
    if (!mounted) return;
    setState(() => _isPrinting = false);
    messenger.showSnackBar(outcome);
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _isPrinting ? 'Impression en cours' : 'Imprimer le reçu',
    onPressed: _isPrinting ? null : _print,
    icon: _isPrinting
        ? const AppLoadingIndicator.small()
        : const Icon(AppIcons.printer),
  );
}
