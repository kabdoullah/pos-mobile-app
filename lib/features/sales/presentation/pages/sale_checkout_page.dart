import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../providers/sales_providers.dart';
import '../widgets/sale_checkout_view.dart';
import '../widgets/sale_confirmation_view.dart';
import '../widgets/sale_step_layout.dart';

/// Fin de vente sur téléphone : « Encaisser », puis « Vente enregistrée » à la
/// même place, sans nouvelle route. Quitter la page mène donc toujours à
/// Vendre, avec un panier vide une fois la vente enregistrée.
class SaleCheckoutPage extends ConsumerStatefulWidget {
  /// Crée la page.
  const SaleCheckoutPage({super.key});

  @override
  ConsumerState<SaleCheckoutPage> createState() => _SaleCheckoutPageState();
}

class _SaleCheckoutPageState extends ConsumerState<SaleCheckoutPage> {
  /// Vente enregistrée ; `null` tant qu'on encaisse.
  CompletedSale? _completed;

  /// Passe par `maybePop` : rien ne se ferme pendant l'enregistrement.
  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final completed = _completed;
    return PopScope(
      // Partir pendant l'enregistrement ferait perdre la confirmation.
      canPop: !ref.watch(saleSubmissionProvider),
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            // Téléphone en paysage : même critère que Vendre.
            final layout =
                constraints.maxWidth >= ResponsiveBreakpoints.medium &&
                    MediaQuery.sizeOf(context).height < AppRail.compactHeight
                ? SaleStepLayout.compact
                : SaleStepLayout.page;
            return completed == null
                ? SaleCheckoutView(
                    layout: layout,
                    onBack: _close,
                    onCompleted: (sale) => setState(() => _completed = sale),
                  )
                : SaleConfirmationView(
                    completed: completed,
                    layout: layout,
                    onNewSale: _close,
                  );
          },
        ),
      ),
    );
  }
}
