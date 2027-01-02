import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_animations.dart';
import '../icons/app_icons.dart';
import 'status_indicator.dart';

import '../providers/connectivity_provider.dart';
import '../sync/sync_orchestrator.dart';
import '../sync/sync_providers.dart';

/// Pastille compacte d'état réseau/synchro pour les en-têtes (caisse,
/// accueil).
///
/// N'apparaît que s'il y a quelque chose à signaler : hors ligne, ventes en
/// attente ou en échec. Tout envoyé, rien ne s'affiche (l'heure de la
/// dernière synchro reste dans Paramètres) : un « À jour » répété en haut de
/// chaque onglet n'apprenait rien et chargeait l'en-tête.
///
/// Purement informative : la vente reste possible dans tous les états.
class OfflineStatusIndicator extends ConsumerWidget {
  /// Crée l'état de synchro.
  const OfflineStatusIndicator({
    this.iconOnly = false,
    this.wrap = false,
    super.key,
  });

  /// En-tête sans place pour les mots : une icône, le mot restant lu par les
  /// lecteurs d'écran.
  final bool iconOnly;

  /// Laisse le mot passer sur deux lignes.
  final bool wrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Tant que l'état réseau est inconnu, on suppose en ligne (pas d'alerte
    // parasite à l'ouverture).
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final syncStatus = ref.watch(syncOrchestratorProvider);
    final pendingCount = ref.watch(pendingSyncCountProvider).value ?? 0;

    final state = switch ((isOnline, syncStatus)) {
      (false, _) => ('Pas de réseau', StatusTone.neutral, AppIcons.cloudSlash),
      _ when pendingCount == 0 => null,
      (true, SyncStatusSyncing()) => (
        'Envoi en cours…',
        StatusTone.neutral,
        AppIcons.arrowsClockwise,
      ),
      (true, SyncStatusError()) => (
        'Envoi échoué',
        StatusTone.warning,
        AppIcons.warning,
      ),
      _ => ('$pendingCount en attente', StatusTone.neutral, AppIcons.clock),
    };

    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppAnimations.quick),
      child: switch (state) {
        null => const SizedBox.shrink(),
        (final label, final tone, final icon) => Semantics(
          key: ValueKey(label),
          label: 'Synchronisation : $label',
          excludeSemantics: true,
          child: iconOnly
              ? Tooltip(
                  message: label,
                  child: Icon(icon, size: 24, color: tone.colorIn(context)),
                )
              : StatusIndicator(label: label, tone: tone, wrap: wrap),
        ),
      },
    );
  }
}
