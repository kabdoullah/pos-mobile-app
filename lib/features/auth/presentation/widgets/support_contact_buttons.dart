import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/whatsapp_link.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/index.dart';

/// Boutons de contact du support : WhatsApp, puis e-mail (ou appel si le
/// contact est un numéro). Rien n'est affiché pour une coordonnée absente.
///
/// [prominent] : le premier moyen devient l'action principale de l'écran.
class SupportContactButtons extends StatelessWidget {
  /// Crée les boutons pour [contact] (email ou numéro) et [whatsApp].
  const SupportContactButtons({
    required this.contact,
    required this.whatsApp,
    this.prominent = false,
    super.key,
  });

  /// Email ou numéro du support, null s'il n'est pas configuré.
  final String? contact;

  /// Numéro WhatsApp dédié ; à défaut, [contact] s'il s'agit d'un numéro.
  final String? whatsApp;

  /// Premier bouton en action principale : « Écrire au support ».
  final bool prominent;

  static bool _isEmail(String contact) => contact.contains('@');

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception catch (_) {
      // Aucune app ne sait ouvrir ce lien : message ci-dessous.
    }
    if (!opened) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Impossible d’ouvrir le contact.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = this.contact;
    final whatsAppLink = whatsAppUri(whatsApp ?? contact ?? '');
    final channels = [
      if (whatsAppLink != null)
        (label: 'WhatsApp', icon: AppIcons.whatsappLogo, uri: whatsAppLink),
      if (contact != null)
        _isEmail(contact)
            ? (
                label: contact,
                icon: AppIcons.envelope,
                uri: Uri(scheme: 'mailto', path: contact),
              )
            : (
                label: contact,
                icon: AppIcons.phone,
                uri: Uri(scheme: 'tel', path: contact.replaceAll(' ', '')),
              ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, channel) in channels.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.sm),
          if (index == 0 && prominent)
            PrimaryButton(
              label: channel.uri.scheme == 'tel'
                  ? 'Appeler le support'
                  : 'Écrire au support',
              icon: channel.icon,
              height: AppSpacing.buttonHeight,
              onPressed: () => _open(context, channel.uri),
            )
          else
            SecondaryButton(
              label: channel.label,
              icon: channel.icon,
              onPressed: () => _open(context, channel.uri),
            ),
        ],
      ],
    );
  }
}
