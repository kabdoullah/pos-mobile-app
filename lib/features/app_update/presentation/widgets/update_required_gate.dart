import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/config.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../providers/update_required_provider.dart';

/// Recouvre toute l'app d'un écran non fermable quand une mise à jour est
/// obligatoire (voir [UpdateRequired]).
///
/// Placé dans `MaterialApp.builder`, au-dessus du routeur : il bloque tous
/// les écrans, connexion et PIN compris, sans toucher à la navigation.
class UpdateRequiredGate extends ConsumerWidget {
  /// Crée le garde autour de [child].
  const UpdateRequiredGate({required this.child, super.key});

  /// L'application.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final required = ref.watch(updateRequiredProvider);
    if (!required) return child;
    return Stack(
      children: [
        // L'app reste dessous mais n'est plus accessible, ni au toucher ni
        // aux lecteurs d'écran.
        ExcludeSemantics(child: ExcludeFocus(child: child)),
        const _UpdateRequiredView(),
      ],
    );
  }
}

class _UpdateRequiredView extends StatelessWidget {
  const _UpdateRequiredView();

  /// Ouvre la fiche Play Store : l'app Play si présente (lien vérifié),
  /// sinon le navigateur. Pas de `market://` : certains Android (MIUI)
  /// proposent alors d'autres boutiques (GetApps…) où l'app n'est pas.
  Future<void> _openStore() async {
    final store = Uri.https('play.google.com', '/store/apps/details', {
      'id': AppConfig.playStoreAppId,
    });
    try {
      await launchUrl(store, mode: LaunchMode.externalApplication);
    } on Exception catch (_) {
      // Rien pour ouvrir le lien : l'écran reste affiché.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Une seule sortie : ni retour ni « Plus tard ».
    return AuthScaffold(
      centered: true,
      child: AuthStateView(
        icon: AppIcons.arrowsClockwise,
        title: 'Mise à jour requise',
        message:
            'Cette version n’est plus prise en charge. Installez la nouvelle '
            'pour continuer. Vos ventes et vos données sont conservées.',
        actions: [
          PrimaryButton(
            label: 'Mettre à jour',
            height: AppSpacing.buttonHeight,
            onPressed: _openStore,
          ),
        ],
      ),
    );
  }
}
