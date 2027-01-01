import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/icons/app_icons.dart';
import '../../../core/network/error_mapper.dart';
import '../../../core/providers/connectivity_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/sync/sync_orchestrator.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/widgets/index.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../cash_register/presentation/cash_logout_guard.dart';
import '../../sales/domain/entities/payment_method_label.dart';
import '../../sales/providers/sales_di_providers.dart';
import 'widgets/delete_account_sheet.dart';

/// Toast neutre (thème), même pour une erreur : l'aplat de couleur est réservé
/// au message bloquant.
void showSettingsMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
}

/// Envoie ce qui attend et dit le résultat, avant une déconnexion.
Future<void> syncBeforeLogout(BuildContext context, WidgetRef ref) async {
  if (!(ref.read(isOnlineProvider).value ?? false)) {
    showSettingsMessage(
      context,
      'Hors ligne : la synchronisation reprendra au retour du réseau.',
    );
    return;
  }
  // syncNow() ne lève pas : le résultat se lit dans l'état de l'orchestrateur.
  await ref.read(syncOrchestratorProvider.notifier).syncNow();
  if (!context.mounted) return;
  final hasPending =
      await ref.read(syncQueueRepositoryProvider).pendingCount() > 0;
  if (!context.mounted) return;
  const salesKept = 'Vos ventes restent enregistrées sur ce téléphone.';
  showSettingsMessage(context, switch (ref.read(syncOrchestratorProvider)) {
    SyncStatusError(:final message) =>
      hasPending ? '$message $salesKept' : message,
    SyncStatusSyncing() => 'Synchronisation déjà en cours…',
    SyncStatusIdle() when hasPending =>
      'Tout n’est pas encore envoyé. $salesKept',
    SyncStatusIdle() => 'Tout est synchronisé',
  });
}

/// « Se déconnecter » : bloqué par la caisse, sinon confirmé.
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  // Caisse ouverte ou opérations de caisse non envoyées : elles seraient
  // perdues au changement de compte.
  final block = await cashLogoutBlock(ref);
  if (!context.mounted) return;
  if (block != null) {
    // La règle expliquée, avec l'action qui lève le blocage.
    final act = await showConfirmDialog(
      context,
      title: block.title,
      message: block.message,
      confirmLabel: block.actionLabel,
    );
    if (!act || !context.mounted) return;
    switch (block) {
      case CashLogoutBlock.openSession:
        unawaited(context.push(Routes.cashClose));
      case CashLogoutBlock.closeAwaitingNote:
        unawaited(context.push(Routes.cashRegister));
      case CashLogoutBlock.pendingOperations:
        await syncBeforeLogout(context, ref);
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
  if (confirmed && context.mounted) {
    unawaited(ref.read(authProvider.notifier).logout());
  }
}

/// « Supprimer mon compte » : ce qui sera perdu, l'export proposé d'abord,
/// puis le mot de passe.
Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  if (!await ensureOnline(context, ref, action: 'La suppression du compte') ||
      !context.mounted) {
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
            icon: AppIcons.export,
            onPressed: () => popOnce(context, _DeleteAccountChoice.export),
          ),
          PrimaryButton(
            label: 'Continuer',
            isDangerous: true,
            onPressed: () => popOnce(context, _DeleteAccountChoice.proceed),
          ),
          AppDialogTextAction(
            label: 'Annuler',
            onPressed: () => popOnce<void>(context),
          ),
        ],
      );
    },
  );
  if (!context.mounted) return;
  switch (choice) {
    case _DeleteAccountChoice.export:
      await exportSalesCsv(context, ref);
    case _DeleteAccountChoice.proceed:
      await showDeleteAccountSheet(context);
    case null:
      break;
  }
}

/// Partage toutes les ventes de ce téléphone en CSV.
Future<void> exportSalesCsv(BuildContext context, WidgetRef ref) async {
  try {
    final dir = await getTemporaryDirectory();
    final filename = 'ventes_${DateFormat('yyyyMMdd').format(clock.now())}.csv';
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
    if (context.mounted) {
      showSettingsMessage(context, 'Export impossible : ${errorToFrench(e)}');
    }
  }
}

/// Choix du premier dialogue de suppression du compte.
enum _DeleteAccountChoice { export, proceed }
