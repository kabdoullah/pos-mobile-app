import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/utils/whatsapp_link.dart';
import '../../../../core/widgets/index.dart';
import '../../../members/providers/receipt_seller_provider.dart';
import '../../../auth/providers/store_provider.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/sale.dart';
import '../receipt_text.dart';

/// Ouvre une application externe ; `false` si aucune ne sait ouvrir [uri].
typedef ExternalLauncher = Future<bool> Function(Uri uri);

Future<bool> _launchExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Exception {
    return false;
  }
}

/// Ouvre la feuille d'envoi du reçu de [sale] par WhatsApp.
Future<void> showWhatsAppReceiptSheet(
  BuildContext context, {
  required Sale sale,
  List<CartItem>? items,
}) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => WhatsAppReceiptSheet(sale: sale, items: items),
  );
}

/// Envoi du reçu en texte par WhatsApp, possible avant la synchronisation
/// (reçu provisoire).
///
/// Numéro du client facultatif : rempli, WhatsApp s'ouvre sur ce numéro (le
/// client n'a pas besoin d'être dans les contacts) ; vide, WhatsApp propose
/// de choisir le contact.
///
/// Hors connexion, WhatsApp ne peut pas ouvrir un numéro (il le vérifie en
/// ligne) : seul le choix d'un contact déjà enregistré marche, le message
/// partant au retour du réseau. La feuille le signale.
class WhatsAppReceiptSheet extends ConsumerStatefulWidget {
  /// Crée la feuille ; [launcher] est remplaçable en test.
  const WhatsAppReceiptSheet({
    required this.sale,
    this.items,
    this.launcher = _launchExternal,
    super.key,
  });

  /// Vente dont le reçu est envoyé.
  final Sale sale;

  /// Articles vendus ; null s'ils ne sont pas disponibles.
  final List<CartItem>? items;

  /// Ouvre le lien WhatsApp.
  final ExternalLauncher launcher;

  @override
  ConsumerState<WhatsAppReceiptSheet> createState() =>
      _WhatsAppReceiptSheetState();
}

class _WhatsAppReceiptSheetState extends ConsumerState<WhatsAppReceiptSheet> {
  final _phoneController = TextEditingController();
  String? _phoneError;
  String? _error;
  bool _opening = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final phone = _phoneController.text.trim();
    // Seuls les mobiles (01, 05, 07) ont WhatsApp.
    if (phone.isNotEmpty && !isValidMobilePhoneCi(phone)) {
      setState(
        () => _phoneError = 'Numéro mobile invalide (ex. 07 00 00 00 00).',
      );
      return;
    }
    setState(() {
      _phoneError = null;
      _error = null;
      _opening = true;
    });

    final store = await ref.read(storeConfigProvider.future);
    // Même nom que le ticket imprimé : l'employé auteur de la vente.
    final sellerName = await ref.read(
      receiptSellerNameProvider(widget.sale.performedByMemberId).future,
    );
    if (store == null) {
      _fail('Boutique non configurée : reçu indisponible.');
      return;
    }

    final text = buildReceiptText(
      store: store,
      sale: widget.sale,
      items: widget.items,
      sellerName: sellerName,
    );
    final e164 = phone.isEmpty ? null : toE164Ci(phone);
    final webUri = e164 == null
        ? whatsAppShareUri(text)
        : whatsAppUri(e164, text: text)!;

    // L'application d'abord (pas de choix « Ouvrir avec »), wa.me en secours.
    final opened =
        await widget.launcher(whatsAppAppUri(text, phone: e164)) ||
        await widget.launcher(webUri);
    if (!mounted) return;
    if (opened) {
      Navigator.of(context).pop();
    } else {
      _fail('Impossible d’ouvrir WhatsApp sur ce téléphone.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _opening = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final error = _error;
    final isOnline = ref.watch(isOnlineProvider).value ?? true;

    // Tout défile : clavier ouvert, en paysage ou en texte agrandi, chaque
    // commande reste atteignable.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: AppSpacing.s20,
            bottom: math.max(26, MediaQuery.paddingOf(context).bottom),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                // Moins de marge à droite : la croix s'aligne sur le contenu.
                padding: const EdgeInsets.only(left: AppSpacing.md, right: 6),
                child: AppSheetHeader(
                  title: 'Envoyer le reçu par WhatsApp',
                  onClose: () => Navigator.of(context).pop(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.s12,
                  AppSpacing.md,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    AppTextField(
                      label: 'Numéro du client',
                      hint: '07 00 00 00 00',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [SpacedPhoneFormatter()],
                      errorText: _phoneError,
                      textInputAction: TextInputAction.send,
                      autofocus: true,
                      onSubmitted: (_) => _send(),
                      helper: Text(
                        'Laissez vide pour choisir le contact dans WhatsApp.',
                        style: AppTypography.metaRegular.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                    if (!isOnline)
                      const NoticeBanner(
                        tone: StatusTone.warning,
                        icon: AppIcons.cloudSlash,
                        message:
                            'Sans connexion, WhatsApp ne peut pas ouvrir un '
                            'numéro : laissez vide et choisissez le contact, '
                            'le message partira au retour du réseau.',
                      ),
                    if (error != null)
                      Semantics(
                        liveRegion: true,
                        child: NoticeBanner(
                          tone: StatusTone.error,
                          message: error,
                        ),
                      ),
                    PrimaryButton(
                      label: 'Ouvrir WhatsApp',
                      icon: AppIcons.whatsappLogo,
                      height: 58,
                      isLoading: _opening,
                      loadingLabel: 'Ouverture…',
                      onPressed: _opening ? null : _send,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
