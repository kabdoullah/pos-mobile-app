import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_mode_provider.dart';
import '../../../../core/config.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/sync/sync_orchestrator.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/pages/store_setup_page.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/providers/store_provider.dart';
import '../../../cash_register/presentation/cash_logout_guard.dart';
import '../../../printing/presentation/providers/printer_provider.dart';
import '../../../sales/domain/entities/payment_method_label.dart';
import '../../../sales/providers/sales_di_providers.dart';
import '../../../auth/providers/seller_profile_provider.dart';
import '../widgets/account_email_tile.dart';
import '../widgets/delete_account_sheet.dart';
import '../widgets/receipt_settings_sheet.dart';
import '../widgets/seller_name_sheet.dart';
import '../widgets/settings_section.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/pages/subscription_page.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/providers/profile_providers.dart';
import '../../../cash_register/presentation/widgets/handover_sheet.dart';

/// Paramètres, par sections : commerce, caisse, application, compte.
class SettingsPage extends ConsumerStatefulWidget {
  /// Crée la page des paramètres.
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  // Protection contre le double tap sur les actions asynchrones.
  bool _exporting = false;
  bool _syncing = false;

  // Toast neutre (thème) même pour une erreur : l'aplat de couleur est
  // réservé au message bloquant.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeConfigProvider).value;
    final auth = ref.watch(authProvider).value;
    final phone = auth is AuthAuthenticated ? auth.user.phoneNumber : null;
    final operatorName = auth is AuthAuthenticated
        ? auth.member?.displayName
        : null;
    final severalProfiles = ref.watch(hasSeveralProfilesProvider);
    final sellerName = ref.watch(sellerProfileProvider).value;
    final can = ref.watch(permissionsProvider).can;
    final rejected = ref.watch(rejectedOperationsProvider).value?.length ?? 0;
    final storeAddress = store?.address;
    final footer = store?.receiptFooterText;
    final subscription =
        ref.watch(currentSubscriptionProvider).value ?? MySubscription.free;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.md,
        title: const Text('Paramètres'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: AppSpacing.md),
            child: OfflineStatusIndicator(),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (can(AppPermission.storeSettings))
            SettingsSection(
              title: 'Commerce',
              children: [
                SettingsTile(
                  title: store == null
                      ? 'Configurer ma boutique'
                      : 'Mon magasin',
                  subtitle: Text(
                    store == null
                        ? 'Nom et adresse du commerce'
                        : [
                            store.name,
                            if (storeAddress != null && storeAddress.isNotEmpty)
                              storeAddress,
                          ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  showChevron: true,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) => const StoreSetupPage(isEditMode: true),
                    ),
                  ),
                ),
                if (store != null)
                  SettingsTile(
                    title: 'Reçus',
                    subtitle: Text(
                      footer == null || footer.isEmpty
                          ? 'Personnaliser le pied de page'
                          // Seul, le texte du pied de page (souvent un
                          // numéro) ne disait pas ce qu'il était.
                          : 'Pied de page : $footer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    showChevron: true,
                    onTap: () => showReceiptSettingsSheet(context, store),
                  ),
              ],
            ),
          if (can(AppPermission.subscriptionManage))
            SettingsSection(
              title: 'Abonnement',
              children: [
                SettingsTile(
                  title: 'Mon abonnement',
                  subtitle: Text(
                    '${subscription.plan.label} · '
                    '${subscriptionStatusLabel(subscription.status).$1}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  showChevron: true,
                  onTap: () => context.push(Routes.subscription),
                ),
              ],
            ),
          SettingsSection(
            title: 'Caisse',
            children: [
              SettingsTile(
                title: 'Imprimante',
                subtitle: _PrinterStatus(state: ref.watch(printerProvider)),
                showChevron: true,
                onTap: () => context.push(Routes.bluetoothSetup),
              ),
            ],
          ),
          SettingsSection(
            title: 'Application',
            children: [
              SettingsTile(
                title: 'Synchronisation',
                subtitle: Text(_syncLabel()),
                busy: _syncing,
                // Le détail (en attente, échec, dernier envoi) ; « Relancer »
                // reste l'action rapide.
                onTap: () => context.push(Routes.syncStatus),
                trailing: TextButton(
                  onPressed: _syncNow,
                  child: const Text('Relancer'),
                ),
              ),
              if (can(AppPermission.membersManage) && rejected > 0)
                SettingsTile(
                  title: 'Opérations refusées',
                  subtitle: Text(
                    rejected == 1
                        ? '1 opération non enregistrée'
                        : '$rejected opérations non enregistrées',
                  ),
                  showChevron: true,
                  onTap: () => context.push(Routes.rejectedOperations),
                ),
              // Boutique avec employés (formule) : les opérations classées
              // « à vérifier » viennent d'un employé dont les droits ont
              // changé pendant qu'il travaillait hors ligne.
              // Le propriétaire les trouve dans « Équipe » ; un gérant avec
              // `activity.view` garde ces entrées.
              if (!can(AppPermission.membersManage) &&
                  can(AppPermission.activityView) &&
                  ref.watch(entitlementsProvider).can(PlanFeature.employees))
                SettingsTile(
                  title: 'Opérations à vérifier',
                  subtitle: const Text(
                    'Faites hors ligne pendant un changement',
                  ),
                  showChevron: true,
                  onTap: () => context.push(Routes.operationsToReview),
                ),
              // Activité par employé : formule Business, sinon la feuille
              // de formule s'ouvre.
              if (!can(AppPermission.membersManage) &&
                  can(AppPermission.activityView))
                SettingsTile(
                  title: 'Activité',
                  subtitle: const Text(
                    'Ventes, caisse et changements par employé',
                  ),
                  showChevron: true,
                  onTap: () async {
                    if (await requireFeature(
                          context,
                          ref,
                          PlanFeature.employeeActivity,
                        ) &&
                        context.mounted) {
                      unawaited(context.push(Routes.activity));
                    }
                  },
                ),
              SettingsTile(
                title: 'Apparence',
                below: SegmentedControl<ThemeMode>(
                  segments: const [
                    (value: ThemeMode.light, label: 'Clair'),
                    (value: ThemeMode.system, label: 'Système'),
                    (value: ThemeMode.dark, label: 'Sombre'),
                  ],
                  selected: ref.watch(themeModeProvider),
                  onChanged: ref.read(themeModeProvider.notifier).setMode,
                ),
              ),
              if (can(AppPermission.salesViewAll))
                SettingsTile(
                  title: 'Exporter les ventes',
                  subtitle: const Text('Fichier CSV à partager'),
                  busy: _exporting,
                  onTap: _exportCsv,
                ),
              SettingsTile(
                title: 'Revoir le tutoriel',
                subtitle: const Text('Visite guidée de l’application'),
                showChevron: true,
                onTap: () => context.push(Routes.tutorial),
              ),
              SettingsTile(
                title: 'Politique de confidentialité',
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openUrl(AppConfig.privacyPolicyUrl),
              ),
            ],
          ),
          SettingsSection(
            title: 'Compte',
            children: [
              // Appareil partagé : rendre la main sans se déconnecter.
              if (severalProfiles)
                SettingsTile(
                  title: 'Changer d’utilisateur',
                  subtitle: operatorName == null
                      ? null
                      : Text('Connecté : $operatorName'),
                  showChevron: true,
                  onTap: () => startOperatorSwitch(context, ref),
                ),
              if (phone != null && can(AppPermission.accountManage))
                SettingsTile(
                  title: 'Mon compte',
                  subtitle: Text(
                    [
                      formatPhoneCiDisplay(phone),
                      sellerName == null || sellerName.isEmpty
                          ? 'Nom du vendeur à définir'
                          : 'Vendeur : $sellerName',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  showChevron: true,
                  onTap: () =>
                      showSellerNameSheet(context, sellerName, phone: phone),
                ),
              if (phone != null && can(AppPermission.accountManage))
                const AccountEmailTile(),
              if (can(AppPermission.membersManage))
                SettingsTile(
                  title: 'Équipe',
                  subtitle: const Text('Employés, activité, appareils'),
                  showChevron: true,
                  onTap: () => context.push(Routes.team),
                ),
              if (!can(AppPermission.membersManage) &&
                  can(AppPermission.devicesRevoke))
                SettingsTile(
                  title: 'Appareils',
                  subtitle: const Text('Téléphones connectés à la boutique'),
                  showChevron: true,
                  onTap: () => context.push(Routes.devices),
                ),
              // Déconnecter l'appareil partagé demande le mot de passe du
              // compte pour revenir : réservé à qui gère le compte.
              if (can(AppPermission.accountManage))
                SettingsTile(title: 'Se déconnecter', onTap: _confirmLogout),
              if (can(AppPermission.storeDelete))
                SettingsTile(
                  title: 'Supprimer mon compte',
                  subtitle: const Text('Compte, boutique et ventes effacés'),
                  destructive: true,
                  onTap: _confirmDeleteAccount,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// État de synchro en mots simples (jamais de jargon technique).
  String _syncLabel() {
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final status = ref.watch(syncOrchestratorProvider);
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    if (!isOnline) return 'Hors ligne — reprise automatique';
    return switch (status) {
      SyncStatusSyncing() => 'Synchronisation…',
      SyncStatusError() => 'Échec — touchez pour réessayer',
      SyncStatusIdle() when pending > 0 =>
        // La file mêle ventes, retours, produits et caisse : terme neutre,
        // comme la bannière de synchro.
        pending == 1
            ? '1 modification en attente'
            : '$pending modifications en attente',
      SyncStatusIdle(lastSyncAt: final at?) =>
        'Synchronisé à ${DateFormat.Hm('fr_FR').format(at)}',
      SyncStatusIdle() => 'Synchronisé',
    };
  }

  Future<void> _syncNow() async {
    if (!(ref.read(isOnlineProvider).value ?? false)) {
      _showMessage(
        'Hors ligne : la synchronisation reprendra au retour du réseau.',
      );
      return;
    }
    setState(() => _syncing = true);
    // syncNow() ne lève pas : le résultat se lit dans l'état de l'orchestrateur.
    await ref.read(syncOrchestratorProvider.notifier).syncNow();
    if (!mounted) return;
    final hasPending =
        await ref.read(syncQueueRepositoryProvider).pendingCount() > 0;
    if (!mounted) return;
    setState(() => _syncing = false);
    const salesKept = 'Vos ventes restent enregistrées sur ce téléphone.';
    switch (ref.read(syncOrchestratorProvider)) {
      case SyncStatusError(:final message):
        _showMessage(hasPending ? '$message $salesKept' : message);
      case SyncStatusSyncing():
        _showMessage('Synchronisation déjà en cours…');
      case SyncStatusIdle() when hasPending:
        _showMessage('Tout n’est pas encore envoyé. $salesKept');
      case SyncStatusIdle():
        _showMessage('Tout est synchronisé');
    }
  }

  Future<void> _confirmLogout() async {
    // Caisse ouverte ou opérations de caisse non envoyées : elles seraient
    // perdues au changement de compte.
    final block = await cashLogoutBlock(ref);
    if (!mounted) return;
    if (block != null) {
      // La règle expliquée, avec l'action qui lève le blocage.
      final act = await showConfirmDialog(
        context,
        title: block.title,
        message: block.message,
        confirmLabel: block.actionLabel,
      );
      if (!act || !mounted) return;
      switch (block) {
        case CashLogoutBlock.openSession:
          unawaited(context.push(Routes.cashClose));
        case CashLogoutBlock.closeAwaitingNote:
          unawaited(context.push(Routes.cashRegister));
        case CashLogoutBlock.pendingOperations:
          await _syncNow();
      }
      return;
    }
    final pending = ref.read(pendingSyncCountProvider).value ?? 0;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Se déconnecter ?',
      // Si un autre compte se connecte ensuite, la synchro efface les données
      // locales de l'ancien compte (y compris les ventes non envoyées).
      message: pending == 0
          ? 'Vous devrez saisir votre numéro et votre mot de passe pour vous '
                'reconnecter.'
          : pending == 1
          ? '1 modification pas encore synchronisée. Synchronisez avant de '
                'vous déconnecter : si un autre compte se connecte sur ce '
                'téléphone, elle sera effacée.'
          : '$pending modifications pas encore synchronisées. Synchronisez '
                'avant de vous déconnecter : si un autre compte se connecte '
                'sur ce téléphone, elles seront effacées.',
      confirmLabel: 'Se déconnecter',
      isDangerous: true,
    );
    if (confirmed && mounted) {
      unawaited(ref.read(authProvider.notifier).logout());
    }
  }

  Future<void> _confirmDeleteAccount() async {
    if (!await ensureOnline(context, ref, action: 'La suppression du compte') ||
        !mounted) {
      return;
    }
    final pending = ref.read(pendingSyncCountProvider).value ?? 0;
    final choice = await showDialog<_DeleteAccountChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final colors = AppColors.of(context);
        return AppDialog(
          title: 'Supprimer votre compte ?',
          message:
              'La boutique, le catalogue et l’historique des ventes et '
              'retours seront effacés, sur le serveur et sur ce téléphone.',
          body: [
            if (pending > 0)
              Text(
                pending == 1
                    ? '1 modification n’est pas encore synchronisée.'
                    : '$pending modifications ne sont pas encore '
                          'synchronisées.',
                style: AppTypography.bodyStrong.copyWith(color: colors.error),
              ),
          ],
          actions: [
            SecondaryButton(
              label: 'Exporter les ventes d’abord',
              onPressed: () =>
                  Navigator.pop(context, _DeleteAccountChoice.export),
            ),
            PrimaryButton(
              label: 'Continuer',
              isDangerous: true,
              onPressed: () =>
                  Navigator.pop(context, _DeleteAccountChoice.proceed),
            ),
            AppDialogTextAction(
              label: 'Annuler',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        );
      },
    );
    if (!mounted) return;
    switch (choice) {
      case _DeleteAccountChoice.export:
        await _exportCsv();
      case _DeleteAccountChoice.proceed:
        await showDeleteAccountSheet(context);
      case null:
        break;
    }
  }

  Future<void> _openUrl(String url) async {
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) _showMessage('Impossible d’ouvrir la page.');
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final dir = await getTemporaryDirectory();
      final filename =
          'ventes_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';
      final file = File('${dir.path}/$filename');
      final sink = file.openWrite();

      sink.writeln('Date,Reçu N°,Total (FCFA),TVA (FCFA),Mode de paiement');

      // Pagination par tranches de 200 pour éviter de saturer la mémoire sur
      // les appareils d'entrée de gamme.
      const chunkSize = 200;
      String? cursor;
      while (true) {
        final chunk = await ref
            .read(salesRepositoryProvider)
            .getSales(limit: chunkSize, cursor: cursor);

        for (final sale in chunk) {
          sink.writeln(
            [
              sale.createdAt.toIso8601String(),
              sale.receiptNumber,
              sale.totalAmount,
              sale.vatAmount,
              sale.paymentMethod.label,
            ].join(','),
          );
        }

        if (chunk.length < chunkSize) break;
        cursor = chunk.last.createdAt.toIso8601String();
      }

      await sink.close();

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'Export ventes POS',
        ),
      );
    } catch (e) {
      if (mounted) {
        _showMessage('Export impossible : ${errorToFrench(e)}');
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
}

/// État de l'imprimante en point + mot.
class _PrinterStatus extends StatelessWidget {
  const _PrinterStatus({required this.state});

  final PrinterState state;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (state) {
      PrinterConnected(:final name) => ('$name connectée', StatusTone.success),
      PrinterConnecting() => ('Connexion…', StatusTone.neutral),
      PrinterDisconnected(savedName: final name?) => (
        '$name · non connectée',
        StatusTone.neutral,
      ),
      PrinterDisconnected() => (
        'Aucune imprimante configurée',
        StatusTone.warning,
      ),
      PrinterError() => (
        'Connexion échouée · touchez pour vérifier',
        StatusTone.error,
      ),
    };
    return StatusIndicator(label: label, tone: tone);
  }
}

/// Choix du premier dialogue de suppression du compte.
enum _DeleteAccountChoice { export, proceed }
