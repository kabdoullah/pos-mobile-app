import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/store.dart';
import '../../../auth/providers/seller_profile_provider.dart';
import '../../../auth/providers/store_provider.dart';
import '../../../sales/presentation/providers/last_receipt_provider.dart';
import '../../../sales/presentation/sale_payment_lines.dart';
import '../../../sales/presentation/widgets/confirmation_ticket.dart';
import '../settings_flows.dart';

/// Longueur maximale du pied de reçu (colonne `receipt_footer_text` côté
/// serveur : 200 caractères).
const receiptFooterMaxLength = 200;

/// « Reçus » : logo, pied de page, et l'aperçu avec la dernière vente.
class ReceiptSettingsPage extends ConsumerStatefulWidget {
  /// Crée la page.
  const ReceiptSettingsPage({this.isPanel = false, super.key});

  /// Affichée à droite des Paramètres (tablette).
  final bool isPanel;

  @override
  ConsumerState<ReceiptSettingsPage> createState() =>
      _ReceiptSettingsPageState();
}

class _ReceiptSettingsPageState extends ConsumerState<ReceiptSettingsPage>
    with UnsavedForm {
  final _footer = TextEditingController();

  /// Pied de page enregistré ; `null` tant que la boutique n'est pas lue.
  String? _saved;
  bool _isSaving = false;
  String? _error;

  @override
  bool get isSaving => _isSaving;

  @override
  bool get hasChanges => _saved != null && _footer.text.trim() != _saved;

  @override
  void dispose() {
    _footer.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = ref.read(storeConfigProvider).value;
    if (_isSaving || store == null) return;
    if (!await ensureOnline(
          context,
          ref,
          action: 'L’enregistrement des réglages du reçu',
        ) ||
        !mounted) {
      return;
    }
    final footer = _footer.text.trim();
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      // État courant : le logo a pu changer depuis l'ouverture.
      await ref
          .read(storeConfigProvider.notifier)
          .save(
            (ref.read(storeConfigProvider).value ?? store).copyWith(
              receiptFooterText: footer.isEmpty ? null : footer,
            ),
          );
      if (!mounted) return;
      setState(() {
        _saved = footer;
        _isSaving = false;
      });
      if (widget.isPanel) {
        showSettingsMessage(context, 'Reçus enregistrés');
      } else {
        popOnce<void>(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = errorToFrench(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeConfigProvider).value;
    if (_saved == null && store != null) {
      _saved = store.receiptFooterText?.trim() ?? '';
      _footer.text = _saved!;
    }
    final margin = ShellPage.marginOf(context, isPanel: widget.isPanel);
    final page = ShellPage(
      branch: ShellBranch.settings,
      title: 'Reçus',
      backLabel: 'Paramètres',
      isPanel: widget.isPanel,
      confirmLeave: confirmLeave,
      bottom: PrimaryButton(
        label: 'Enregistrer',
        loadingLabel: 'Enregistrement…',
        height: AppSpacing.buttonHeight,
        isLoading: _isSaving,
        onPressed: store == null ? null : () => unawaited(_save()),
      ),
      body: store == null
          ? const Center(child: AppLoadingIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
              children: [
                const _LogoRow(),
                const SizedBox(height: 14),
                if (_error case final error?) ...[
                  NoticeBanner(
                    tone: StatusTone.error,
                    title: 'Enregistrement impossible',
                    message: error,
                  ),
                  const SizedBox(height: 14),
                ],
                AppTextField(
                  label: 'Pied de page',
                  hint: 'Ex. : Ouvert 7j/7, Tél. 07 00 00 00 00',
                  controller: _footer,
                  maxLength: receiptFooterMaxLength,
                  counterFrom: 150,
                  maxLines: 3,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                const SectionHeader('Aperçu'),
                const SizedBox(height: 14),
                _preview(store),
              ],
            ),
    );
    return widget.isPanel ? page : guardBack(page);
  }

  /// Le reçu tel qu'il sera imprimé, avec la dernière vente du téléphone.
  Widget _preview(Store store) {
    final receipt = ref.watch(lastReceiptProvider).value;
    final sale = receipt?.sale;
    final logo = ref.watch(storeLogoBytesProvider).value;
    final seller = ref.watch(sellerProfileProvider).value;
    final footer = _footer.text.trim();
    final phone = store.phone;
    return ConfirmationTicket(
      logo: logo == null ? null : Uint8List.fromList(logo),
      storeName: store.name,
      storeDetails: [
        if (store.ncc case final ncc? when ncc.isNotEmpty) 'NCC : $ncc',
        if (store.address case final address? when address.isNotEmpty) address,
        if (phone != null && phone.isNotEmpty)
          'Tél. ${formatPhoneCiDisplay(phone)}',
      ],
      caption: sale == null
          ? null
          : [
              if (sale.receiptNumber > 0) 'Reçu n° ${sale.receiptNumber}',
              DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(sale.createdAt),
            ].join(', '),
      items: receipt?.items ?? const [],
      sale: sale,
      payments: sale == null
          ? const []
          : salePaymentLines(sale, mobileMoney: sale.mobileMoneyAmount),
      footer: [
        if (seller != null && seller.isNotEmpty) 'Vendeur : $seller',
        if (footer.isNotEmpty) footer,
        'Merci de votre visite !',
      ],
    );
  }
}

/// Logo de la boutique : aperçu, choix et retrait (en ligne uniquement).
class _LogoRow extends ConsumerStatefulWidget {
  const _LogoRow();

  @override
  ConsumerState<_LogoRow> createState() => _LogoRowState();
}

class _LogoRowState extends ConsumerState<_LogoRow> {
  bool _isBusy = false;

  Future<void> _edit({required bool hasLogo}) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await ensureOnline(context, ref, action: 'Le changement de logo') ||
        !mounted) {
      return;
    }
    final choice = await showImageSourceSheet(
      context,
      title: 'Logo de la boutique',
      canRemove: hasLogo,
    );
    if (choice == null || !mounted) return;
    setState(() => _isBusy = true);
    final store = ref.read(storeConfigProvider.notifier);
    try {
      if (choice is File) {
        await store.uploadLogo(choice);
      } else if (choice == ImageSourceChoice.remove) {
        await store.deleteLogo();
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Logo non enregistré : ${errorToFrench(e)}')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLogo = ref.watch(storeConfigProvider).value?.logoVersion != null;
    final bytes = ref.watch(storeLogoBytesProvider).value;
    return IconRow(
      leading: bytes == null
          ? const IconTile(AppIcons.storefront, size: 46)
          : ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusFilter),
              child: ColoredBox(
                color: AppColors.of(context).surfaceSunken,
                child: Image.memory(
                  Uint8List.fromList(bytes),
                  width: 46,
                  height: 46,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
      isStacked: context.hasLargeText,
      title: 'Logo de la boutique',
      subtitle: hasLogo ? 'Imprimé en tête des reçus' : 'Aucun logo',
      trailing: _isBusy
          ? const AppLoadingIndicator.small()
          : TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => _edit(hasLogo: hasLogo),
              child: Text(hasLogo ? 'Changer' : 'Ajouter'),
            ),
    );
  }
}
