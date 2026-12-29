import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/cash_session.dart';
import '../cash_session_labels.dart';
import '../providers/cash_register_providers.dart';
import '../widgets/cash_page.dart';
import '../widgets/cash_session_row.dart';

/// « Historique des caisses » : liste à plat du serveur en ligne (tous les
/// téléphones, paginée), sessions de ce téléphone hors ligne.
class CashSessionHistoryPage extends ConsumerWidget {
  /// Crée l'historique.
  const CashSessionHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(isOnlineProvider);
    return CashPage.body(
      title: 'Historique des caisses',
      backLabel: 'Caisse',
      body: online.when(
        loading: () => const CashPageSkeleton(),
        // Connectivité inconnue : on montre ce qui est sur le téléphone.
        error: (_, _) => const _LocalHistory(),
        data: (isOnline) =>
            isOnline ? const _RemoteHistory() : const _LocalHistory(),
      ),
    );
  }
}

/// Sessions de la boutique lues sur le serveur, page par page.
class _RemoteHistory extends ConsumerWidget {
  const _RemoteHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(cashSessionHistoryProvider);
    final notifier = ref.read(cashSessionHistoryProvider.notifier);
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: history.when(
        loading: () => const CashPageSkeleton(),
        error: (_, _) => _FullHeight(
          child: EmptyState(
            icon: AppIcons.cloudSlash,
            title: "Impossible de charger l'historique",
            message: 'Vérifiez votre connexion puis réessayez.',
            actionLabel: 'Réessayer',
            onAction: notifier.refresh,
          ),
        ),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const _FullHeight(child: _EmptyHistory());
          }
          return NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollEndNotification) {
                final metrics = notification.metrics;
                if (metrics.pixels >= metrics.maxScrollExtent - 300) {
                  unawaited(notifier.loadMore());
                }
              }
              return false;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _listPadding(context),
              children: [
                ..._sessionsByDay(sessions),
                const SizedBox(height: AppSpacing.sm),
                // Bouton en plus du défilement : une première page courte ne
                // déclenche aucun défilement.
                if (notifier.hasMore)
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTapTarget),
                      ),
                      onPressed: notifier.loadMore,
                      child: Text(
                        notifier.loadMoreFailed
                            ? 'Échec du chargement. Réessayer'
                            : 'Voir les sessions plus anciennes',
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Sessions enregistrées sur ce téléphone (hors ligne).
class _LocalHistory extends ConsumerWidget {
  const _LocalHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(localCashSessionHistoryProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: NoticeBanner(
            icon: AppIcons.cloudSlash,
            title: 'Hors ligne',
            message:
                'Sessions de ce téléphone uniquement. Les autres '
                's’afficheront au retour du réseau.',
          ),
        ),
        Expanded(
          child: local.when(
            loading: () => const CashPageSkeleton(),
            error: (_, _) => EmptyState(
              icon: AppIcons.warning,
              title: "Impossible de lire l'historique",
              message: 'Les sessions de ce téléphone sont illisibles.',
              actionLabel: 'Réessayer',
              onAction: () => ref.invalidate(localCashSessionHistoryProvider),
            ),
            data: (sessions) => sessions.isEmpty
                ? const _EmptyHistory()
                : ListView(
                    padding: _listPadding(context),
                    children: _sessionsByDay(sessions),
                  ),
          ),
        ),
      ],
    );
  }
}

EdgeInsets _listPadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.md,
  0,
  AppSpacing.md,
  AppSpacing.md + MediaQuery.paddingOf(context).bottom,
);

/// Sessions sous le titre de leur jour d'ouverture, dans l'ordre reçu.
List<Widget> _sessionsByDay(List<CashSession> sessions) {
  String? day;
  return [
    for (final session in sessions) ...[
      if (sessionDayLabel(session.openedAt) case final label when label != day)
        SectionHeader(day = label),
      CashSessionRow(session: session),
    ],
  ];
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: AppIcons.clock,
      title: 'Aucune session de caisse',
      message: 'Les caisses ouvertes et clôturées apparaîtront ici.',
    );
  }
}

/// Garde l'état vide ou d'erreur défilable pour « tirer pour rafraîchir ».
class _FullHeight extends StatelessWidget {
  const _FullHeight({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(height: constraints.maxHeight, child: child),
      ),
    );
  }
}
