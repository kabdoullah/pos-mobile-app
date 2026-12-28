import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/icons/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/index.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';
import '../widgets/support_contact_buttons.dart';

/// Écran affiché quand la plateforme a suspendu la boutique.
///
/// L'app reste bloquée ici (même après un redémarrage hors ligne) jusqu'à ce
/// que « Réessayer » obtienne du serveur la confirmation de la réactivation :
/// le routeur quitte alors l'écran. Pas de déconnexion proposée : elle
/// risquerait d'effacer des ventes pas encore envoyées.
class StoreSuspendedPage extends ConsumerStatefulWidget {
  /// Crée l'écran de suspension.
  const StoreSuspendedPage({super.key});

  @override
  ConsumerState<StoreSuspendedPage> createState() => _StoreSuspendedPageState();
}

class _StoreSuspendedPageState extends ConsumerState<StoreSuspendedPage> {
  bool _checking = false;

  Future<void> _retry() async {
    setState(() => _checking = true);
    final message = await ref
        .read(authProvider.notifier)
        .retryAfterSuspension();
    if (!mounted) return;
    setState(() => _checking = false);
    if (message != null) _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(authProvider).value;
    final contact = status is AuthStoreSuspended ? status.supportContact : null;
    final whatsApp = status is AuthStoreSuspended
        ? status.supportWhatsApp
        : null;

    final hasContact = contact != null || whatsApp != null;

    return AuthScaffold(
      centered: true,
      child: AuthStateView(
        icon: AppIcons.lockSimple,
        title: 'Boutique suspendue',
        message:
            'Contactez le support pour la réactiver. Vos ventes et vos '
            'données restent sur ce téléphone : elles seront envoyées dès la '
            'réactivation.',
        actions: [
          if (hasContact) ...[
            SupportContactButtons(
              contact: contact,
              whatsApp: whatsApp,
              prominent: true,
            ),
            SecondaryButton(
              label: _checking ? 'Vérification…' : 'Réessayer',
              isLoading: _checking,
              icon: AppIcons.arrowsClockwise,
              onPressed: _retry,
            ),
          ] else
            PrimaryButton(
              label: 'Réessayer',
              loadingLabel: 'Vérification…',
              isLoading: _checking,
              icon: AppIcons.arrowsClockwise,
              height: AppSpacing.buttonHeight,
              onPressed: _retry,
            ),
        ],
      ),
    );
  }
}
