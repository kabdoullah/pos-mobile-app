import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../app/theme/theme_mode_provider.dart';
import '../../../../core/config.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/sync/sync_orchestrator.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../../core/widgets/split_view.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/pages/store_setup_page.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/providers/profile_providers.dart';
import '../../../auth/providers/seller_profile_provider.dart';
import '../../../auth/providers/store_provider.dart';
import '../../../cash_register/presentation/widgets/handover_sheet.dart';
import '../../../onboarding/presentation/providers/seen_tours_provider.dart';
import '../../../printing/presentation/pages/bluetooth_setup_page.dart';
import '../../../printing/presentation/providers/printer_provider.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/pages/subscription_page.dart';
import '../../../subscription/presentation/providers/subscription_providers.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../settings_flows.dart';
import '../settings_pane.dart';
import '../widgets/settings_row.dart';
import 'account_page.dart';
import 'receipt_settings_page.dart';
import 'sync_status_page.dart';

/// Onglet Paramètres. Les rubriques suivent les permissions du membre
/// connecté. Sur tablette et téléphone en paysage, le réglage choisi s'affiche
/// à droite de la liste.
class SettingsPage extends ConsumerStatefulWidget {
  /// Crée la page des paramètres.
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  /// Réglage affiché à droite, quand il y a la place.
  SettingsPane _pane = SettingsPane.printer;

  /// Formulaire affiché à droite : une clé par réglage, pour lire sa saisie.
  final _paneKeys = {for (final pane in SettingsPane.values) pane: GlobalKey()};

  bool _isExporting = false;

  /// Réglages que le membre connecté peut ouvrir.
  Set<SettingsPane> _allowedPanes() {
    final can = ref.watch(permissionsProvider).can;
    final hasStore = ref.watch(storeConfigProvider).value != null;
    return {
      if (can(AppPermission.storeSettings)) SettingsPane.store,
      if (can(AppPermission.storeSettings) && hasStore) SettingsPane.receipts,
      SettingsPane.printer,
      if (can(AppPermission.subscriptionManage)) SettingsPane.subscription,
      if (can(AppPermission.accountManage) && _phone() != null)
        SettingsPane.account,
      SettingsPane.sync,
    };
  }

  String? _phone() => switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final user) => user.phoneNumber,
    _ => null,
  };

  Future<void> _open(SettingsPane pane, {required bool isSplit}) async {
    if (!isSplit || (pane.isForm && isShortWindow(context))) {
      unawaited(context.push(pane.route));
      return;
    }
    if (pane == _pane) return;
    // Une saisie commencée à droite n'est pas jetée sur un appui à côté.
    final shown = _paneKeys[_pane]?.currentState;
    if (shown is UnsavedForm && !await shown.confirmLeave()) return;
    if (mounted) setState(() => _pane = pane);
  }

  Future<void> _export() async {
    setState(() => _isExporting = true);
    await exportSalesCsv(context, ref);
    if (mounted) setState(() => _isExporting = false);
  }

  Future<void> _openActivity() async {
    if (await requireFeature(context, ref, PlanFeature.employeeActivity) &&
        mounted) {
      unawaited(context.push(Routes.activity));
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final opened = await launchUrl(
      Uri.parse(AppConfig.privacyPolicyUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      showSettingsMessage(context, 'Impossible d’ouvrir la page.');
    }
  }

  Future<void> _replayTours() async {
    await ref.read(seenToursProvider.notifier).replayAll();
    if (!mounted) return;
    showSettingsMessage(
      context,
      'Chaque visite s’ouvrira avec son écran : commencez par l’accueil.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      left: false,
      right: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final allowed = _allowedPanes();
          final shown = allowed.contains(_pane) ? _pane : SettingsPane.printer;
          return SplitView(
            listWidth: math.min(430, constraints.maxWidth * 0.45),
            list: (context, {required isSplit}) => _list(
              context,
              allowed: allowed,
              selected: isSplit ? shown : null,
            ),
            detail: (context) => _detail(shown),
          );
        },
      ),
    ),
  );

  Widget _detail(SettingsPane pane) {
    final key = _paneKeys[pane];
    return switch (pane) {
      SettingsPane.store => StoreSetupPage(
        key: key,
        isEditMode: true,
        isPanel: true,
      ),
      SettingsPane.receipts => ReceiptSettingsPage(key: key, isPanel: true),
      SettingsPane.printer => BluetoothSetupPage(key: key, isPanel: true),
      SettingsPane.subscription => SubscriptionPage(key: key, isPanel: true),
      SettingsPane.account => AccountPage(key: key, isPanel: true),
      SettingsPane.sync => SyncStatusPage(key: key, isPanel: true),
    };
  }

  Widget _list(
    BuildContext context, {
    required Set<SettingsPane> allowed,
    required SettingsPane? selected,
  }) {
    final isSplit = selected != null;
    final isShort = isSplit && isShortWindow(context);
    final margin = isSplit && !isShort ? AppSpacing.s20 : AppSpacing.md;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSplit)
          PanelHeader(
            title: 'Paramètres',
            isCompact: isShort,
            titleStyle: isShort ? null : AppTypography.tabTitleWide,
            actions: [OfflineStatusIndicator(iconOnly: isShort)],
          )
        else
          Padding(
            padding: EdgeInsets.fromLTRB(margin, AppSpacing.xs, margin, 10),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TabTitle('Paramètres'),
                    ),
                  ),
                ),
                OfflineStatusIndicator(iconOnly: context.hasLargeText),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.only(
              bottom: AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            children: _groups(
              context,
              allowed: allowed,
              selected: selected,
              margin: margin,
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _groups(
    BuildContext context, {
    required Set<SettingsPane> allowed,
    required SettingsPane? selected,
    required double margin,
  }) {
    final colors = AppColors.of(context);
    final can = ref.watch(permissionsProvider).can;
    final managesTeam = can(AppPermission.membersManage);
    final managesAccount = can(AppPermission.accountManage);
    final store = ref.watch(storeConfigProvider).value;
    final footer = store?.receiptFooterText;
    final sellerName = ref.watch(sellerProfileProvider).value;
    final rejected = ref.watch(rejectedOperationsProvider).value?.length ?? 0;
    final (printerLabel, hasPrinterFailed) = _printerLabel();

    SettingsRow pane(
      SettingsPane pane, {
      required IconData icon,
      required String title,
      required String subtitle,
      Color? subtitleColor,
    }) => SettingsRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      subtitleColor: subtitleColor,
      margin: margin,
      isSelected: pane == selected,
      onTap: () => _open(pane, isSplit: selected != null),
    );

    SettingsRow link({
      required IconData icon,
      required String title,
      required VoidCallback onTap,
      String? subtitle,
      Color? iconColor,
      bool hasCaret = true,
      bool isBusy = false,
    }) => SettingsRow(
      icon: icon,
      iconColor: iconColor,
      title: title,
      subtitle: subtitle,
      margin: margin,
      hasCaret: hasCaret,
      isBusy: isBusy,
      onTap: onTap,
    );

    SettingsGroup group(String? title, List<Widget> children) =>
        SettingsGroup(title: title, margin: margin, children: children);

    // Appareil partagé : rendre la main sans se déconnecter.
    final switchUser = [
      if (ref.watch(hasSeveralProfilesProvider))
        link(
          icon: AppIcons.signOut,
          title: 'Changer d’utilisateur',
          subtitle: switch (ref.watch(authProvider).value) {
            AuthAuthenticated(:final member?) =>
              'Connecté : ${member.displayName}',
            _ => null,
          },
          onTap: () => startOperatorSwitch(context, ref),
        ),
    ];

    return [
      group(
        allowed.contains(SettingsPane.store) ||
                allowed.contains(SettingsPane.subscription)
            ? 'Commerce'
            : null,
        [
          if (allowed.contains(SettingsPane.store))
            pane(
              SettingsPane.store,
              icon: AppIcons.storefront,
              title: store == null ? 'Configurer ma boutique' : 'Mon magasin',
              subtitle: store?.name ?? 'Nom et adresse du commerce',
            ),
          if (allowed.contains(SettingsPane.receipts))
            pane(
              SettingsPane.receipts,
              icon: AppIcons.receipt,
              title: 'Reçus',
              subtitle: footer == null || footer.isEmpty
                  ? 'Personnaliser le pied de page'
                  : footer,
            ),
          pane(
            SettingsPane.printer,
            icon: AppIcons.printer,
            title: 'Imprimante',
            subtitle: printerLabel,
            subtitleColor: hasPrinterFailed ? colors.error : null,
          ),
          if (allowed.contains(SettingsPane.subscription))
            pane(
              SettingsPane.subscription,
              icon: AppIcons.star,
              title: 'Mon abonnement',
              subtitle: subscriptionSummary(
                ref.watch(currentSubscriptionProvider).value ??
                    MySubscription.free,
              ),
            ),
          if (!managesTeam && !managesAccount) ...switchUser,
        ],
      ),
      if (managesTeam || managesAccount)
        group('Équipe et compte', [
          if (managesTeam)
            link(
              icon: AppIcons.users,
              title: 'Équipe',
              subtitle: 'Employés, activité, appareils',
              onTap: () => context.push(Routes.team),
            ),
          if (allowed.contains(SettingsPane.account))
            pane(
              SettingsPane.account,
              icon: AppIcons.user,
              title: 'Mon compte',
              subtitle: sellerName == null || sellerName.isEmpty
                  ? 'Nom du vendeur à définir'
                  : 'Vendeur : $sellerName',
            ),
          ...switchUser,
        ]),
      // Le propriétaire trouve ces entrées dans « Équipe » ; un gérant qui en
      // a la permission les garde ici.
      if (!managesTeam)
        group('Équipe', [
          // Boutique avec employés (formule) : opérations d'un employé dont
          // les droits ont changé pendant qu'il travaillait hors ligne.
          if (can(AppPermission.activityView) &&
              ref.watch(entitlementsProvider).can(PlanFeature.employees))
            link(
              icon: AppIcons.warning,
              title: 'Opérations à vérifier',
              subtitle: _reviewLabel(),
              onTap: () => context.push(Routes.operationsToReview),
            ),
          // Activité par employé : formule Business, sinon la feuille de
          // formule s'ouvre.
          if (can(AppPermission.activityView))
            link(
              icon: AppIcons.clock,
              title: 'Activité',
              subtitle: 'Qui a fait quoi',
              onTap: _openActivity,
            ),
          if (can(AppPermission.devicesRevoke))
            link(
              icon: AppIcons.deviceMobile,
              title: 'Appareils',
              subtitle: 'Téléphones connectés à la boutique',
              onTap: () => context.push(Routes.devices),
            ),
        ]),
      group('Application', [
        pane(
          SettingsPane.sync,
          icon: AppIcons.arrowsClockwise,
          title: 'Synchronisation',
          subtitle: _syncLabel(),
        ),
        if (managesTeam && rejected > 0)
          link(
            icon: AppIcons.warning,
            iconColor: colors.error,
            title: 'Opérations refusées',
            subtitle: rejected == 1
                ? '1 opération non enregistrée'
                : '$rejected opérations non enregistrées',
            onTap: () => context.push(Routes.rejectedOperations),
          ),
        AppearanceRow(
          icon: AppIcons.sun,
          margin: margin,
          selected: ref.watch(themeModeProvider),
          onChanged: ref.read(themeModeProvider.notifier).setMode,
        ),
        if (can(AppPermission.salesViewAll))
          link(
            icon: AppIcons.export,
            title: 'Exporter les ventes',
            subtitle: 'Fichier CSV à partager',
            isBusy: _isExporting,
            onTap: _export,
          ),
      ]),
      group('Aide', [
        link(
          icon: AppIcons.question,
          title: 'Revoir les visites guidées',
          subtitle: 'Accueil, Vendre, Stock, Caisse…',
          hasCaret: false,
          onTap: _replayTours,
        ),
        link(
          icon: AppIcons.shieldCheck,
          title: 'Politique de confidentialité',
          onTap: _openPrivacyPolicy,
        ),
      ]),
      group('Compte', [
        // Déconnecter l'appareil partagé demande le mot de passe du compte
        // pour revenir : réservé à qui gère le compte.
        if (managesAccount)
          link(
            icon: AppIcons.signOut,
            title: 'Se déconnecter',
            hasCaret: false,
            onTap: () => confirmLogout(context, ref),
          ),
        if (can(AppPermission.storeDelete))
          link(
            icon: AppIcons.trash,
            iconColor: colors.error,
            title: 'Supprimer mon compte',
            subtitle: 'Compte, boutique et ventes effacés',
            hasCaret: false,
            onTap: () => confirmDeleteAccount(context, ref),
          ),
      ]),
    ];
  }

  /// État de synchro en mots simples (jamais de jargon technique).
  String _syncLabel() {
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final status = ref.watch(syncOrchestratorProvider);
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    if (!isOnline) return 'Hors ligne, reprise automatique';
    return switch (status) {
      SyncStatusSyncing() => 'Envoi en cours…',
      SyncStatusError() => 'Dernier envoi échoué',
      SyncStatusIdle() when pending > 0 => pendingChangesLabel(pending),
      SyncStatusIdle(lastSyncAt: final at?) =>
        'Synchronisé à ${DateFormat.Hm('fr_FR').format(at)}',
      SyncStatusIdle() => 'Synchronisé',
    };
  }

  /// État de l'imprimante, et s'il signale un échec.
  (String, bool) _printerLabel() => switch (ref.watch(printerProvider)) {
    PrinterConnected(:final name) => ('$name connectée', false),
    PrinterConnecting() => ('Connexion…', false),
    PrinterDisconnected(savedName: final name?) => (
      '$name, non connectée',
      false,
    ),
    PrinterDisconnected() => ('Aucune connectée', false),
    PrinterError() => ('Connexion échouée', true),
  };

  /// Nombre à vérifier s'il est connu (il vient du serveur).
  String _reviewLabel() => switch (ref.watch(operationsToReviewCountProvider)) {
    null => 'Faites hors ligne pendant un changement',
    (count: 0, more: _) => 'Aucune opération à vérifier',
    (count: 1, more: false) => '1 opération à vérifier',
    (:final count, :final more) =>
      '$count${more ? '+' : ''} opérations à vérifier',
  };
}
