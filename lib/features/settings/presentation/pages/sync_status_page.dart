import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/sync/sync_orchestrator.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/widgets/index.dart';

/// « 3 modifications en attente ». La file mêle ventes, retours, produits et
/// caisse : terme neutre, comme la bannière de synchro.
String pendingChangesLabel(int count) => count == 1
    ? '1 modification en attente'
    : '$count modifications en attente';

/// Nom, au bon nombre, d'un type d'entrée de la file.
String _pendingTypeLabel(String type, int count) {
  final (one, many) = switch (type) {
    'sale' => ('Vente', 'Ventes'),
    'sale_return' => ('Retour client', 'Retours clients'),
    'cash_movement' => ('Mouvement de caisse', 'Mouvements de caisse'),
    'cash_session_open' => ('Ouverture de caisse', 'Ouvertures de caisse'),
    'cash_session_close' => ('Clôture de caisse', 'Clôtures de caisse'),
    'product' => ('Produit', 'Produits'),
    'category' => ('Catégorie', 'Catégories'),
    _ => ('Autre changement', 'Autres changements'),
  };
  return count == 1 ? one : many;
}

/// Synchronisation : ce qui attend sur ce téléphone, l'éventuel échec, le
/// dernier envoi réussi, et « Envoyer maintenant ». Rassure d'abord : rien
/// n'est perdu tant que c'est sur le téléphone.
class SyncStatusPage extends ConsumerWidget {
  /// Crée la page.
  const SyncStatusPage({this.isPanel = false, super.key});

  /// Affichée à droite des Paramètres (tablette).
  final bool isPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final status = ref.watch(syncOrchestratorProvider);
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final byType = ref.watch(pendingSyncByTypeProvider).value ?? const {};
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final isSyncing = status is SyncStatusSyncing;
    final margin = ShellPage.marginOf(context, isPanel: isPanel);
    final device = context.isTablet ? 'cette tablette' : 'ce téléphone';
    final lastSyncAt = switch (status) {
      SyncStatusIdle(:final lastSyncAt) => lastSyncAt,
      SyncStatusError(:final lastSyncAt) => lastSyncAt,
      SyncStatusSyncing() => null,
    };

    void send() => ref.read(syncOrchestratorProvider.notifier).syncNow();
    // Tout est parti : renvoyer reste possible, sans être l'action attendue.
    final isDone = pending == 0 && status is SyncStatusIdle;

    return ShellPage(
      branch: ShellBranch.settings,
      title: 'Synchronisation',
      isPanel: isPanel,
      bottom: isDone || !isOnline
          ? SecondaryButton(
              label: 'Envoyer maintenant',
              icon: AppIcons.arrowsClockwise,
              height: AppSpacing.buttonHeight,
              onPressed: isOnline ? send : null,
            )
          : PrimaryButton(
              label: 'Envoyer maintenant',
              icon: AppIcons.arrowsClockwise,
              height: AppSpacing.buttonHeight,
              isLoading: isSyncing,
              loadingLabel: 'Envoi en cours…',
              onPressed: isSyncing ? null : send,
            ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
        children: [
          _card(status, pending: pending, isOnline: isOnline, device: device),
          const SizedBox(height: AppSpacing.md),
          if (byType.isNotEmpty) ...[
            const SectionHeader('En attente d’envoi'),
            // Dans l'ordre de la file : ventes, retours, caisse, catalogue.
            for (final MapEntry(key: type, value: count) in byType.entries)
              DefinitionRow(
                label: _pendingTypeLabel(type, count),
                value: '$count',
              ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (!isSyncing) ...[
            DefinitionRow(
              label: 'Dernier envoi réussi',
              value: lastSyncAt == null
                  ? 'Pas encore depuis l’ouverture de l’app'
                  : _dayAndTime(lastSyncAt),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            'Tout est gardé sur $device. Rien n’est perdu.',
            style: AppTypography.body.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _card(
    SyncStatus status, {
    required int pending,
    required bool isOnline,
    required String device,
  }) {
    const canWork =
        'Ventes et caisse fonctionnent. L’envoi reprendra tout seul au retour '
        'de la connexion.';
    return switch (status) {
      SyncStatusSyncing() => const _StatusCard(
        icon: AppIcons.arrowsClockwise,
        title: 'Envoi en cours…',
        message: 'Vous pouvez continuer à vendre.',
      ),
      _ when !isOnline => _StatusCard(
        icon: AppIcons.cloudSlash,
        title: pending == 0 ? 'Pas de réseau' : pendingChangesLabel(pending),
        message: pending == 0
            ? 'Tout est envoyé. $canWork'
            : 'Pas de réseau. $canWork',
      ),
      SyncStatusError(:final failedAt, message: final cause) => _StatusCard(
        icon: AppIcons.warning,
        tone: StatusTone.warning,
        title: failedAt == null
            ? 'Envoi échoué'
            : 'Envoi échoué à ${DateFormat.Hm('fr_FR').format(failedAt)}',
        message: '$cause Nouvel essai automatique dans quelques minutes.',
      ),
      SyncStatusIdle() when pending > 0 => _StatusCard(
        icon: AppIcons.clock,
        title: pendingChangesLabel(pending),
        message: 'Gardées sur $device, elles partiront automatiquement.',
      ),
      SyncStatusIdle() => const _StatusCard(
        icon: AppIcons.cloudCheck,
        tone: StatusTone.success,
        title: 'Tout est envoyé',
        message:
            'Ventes, retours, produits et caisse sont à jour sur le serveur.',
      ),
    };
  }

  /// « Aujourd’hui, 11:35 » ou « 10 nov., 11:35 ».
  static String _dayAndTime(DateTime at) {
    final time = DateFormat.Hm('fr_FR').format(at);
    return DateUtils.isSameDay(at, clock.now())
        ? 'Aujourd’hui, $time'
        : '${DateFormat('d MMM', 'fr_FR').format(at)}, $time';
  }
}

/// État de l'envoi, en grand : une icône, un titre et ce que cela change. La
/// couleur n'est jamais seule.
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.message,
    this.tone = StatusTone.neutral,
  });

  final IconData icon;
  final String title;
  final String message;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, accent) = switch (tone) {
      StatusTone.success => (colors.successSubtle, colors.success),
      StatusTone.warning => (colors.warningSubtle, colors.warning),
      StatusTone.error => (colors.errorSubtle, colors.onErrorSubtle),
      StatusTone.neutral => (colors.surfaceSunken, colors.textPrimary),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSpacing.radiusBanner),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            ExcludeSemantics(child: Icon(icon, size: 40, color: accent)),
            Text(
              title,
              style: AppTypography.stepTitle.copyWith(
                fontSize: 23,
                color: accent,
              ),
            ),
            Text(
              message,
              style: AppTypography.body.copyWith(color: colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
