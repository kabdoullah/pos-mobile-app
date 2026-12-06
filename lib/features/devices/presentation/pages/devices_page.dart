import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../cash_register/presentation/cash_logout_guard.dart';
import '../../domain/entities/device.dart';
import '../providers/devices_providers.dart';
import '../widgets/step_up_sheet.dart';

/// « Appareils » (propriétaire) : téléphones enregistrés de la boutique,
/// révocation d'un téléphone perdu, retrait de cet appareil. En ligne
/// uniquement.
class DevicesPage extends ConsumerWidget {
  /// Crée l'écran.
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devices = ref.watch(devicesProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Appareils'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(devicesProvider.future),
        child: devices.when(
          loading: () => const Center(child: AppLoadingIndicator()),
          error: (e, _) => _FullHeight(
            child: EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Impossible de charger les appareils',
              message: errorToFrench(e),
              actionLabel: 'Réessayer',
              onAction: () => ref.invalidate(devicesProvider),
            ),
          ),
          data: (devices) => _DeviceList(devices: devices),
        ),
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList({required this.devices});

  final List<Device> devices;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final active = [
      for (final d in devices)
        if (d.isActive) d,
    ];
    final revoked = [
      for (final d in devices)
        if (!d.isActive) d,
    ];
    final thisDeviceEnrolled = active.any((d) => d.isCurrent);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Text(
            'Les téléphones connectés à votre boutique. Un téléphone perdu ou '
            'qui ne sert plus peut être révoqué : il est bloqué dès sa '
            'prochaine connexion.',
            style: AppTypography.metaRegular.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        const OverlineHeader('Actifs'),
        FlatList(children: [for (final d in active) _DeviceTile(device: d)]),
        if (revoked.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          const OverlineHeader('Retirés'),
          FlatList(children: [for (final d in revoked) _DeviceTile(device: d)]),
        ],
        if (thisDeviceEnrolled) ...[
          const SizedBox(height: AppSpacing.lg),
          const _RemoveThisDevice(),
        ],
      ],
    );
  }
}

/// Un appareil : nom, plateforme, version et dernier contact ; « Révoquer »
/// pour un autre appareil actif, le statut pour un appareil retiré.
class _DeviceTile extends ConsumerStatefulWidget {
  const _DeviceTile({required this.device});

  final Device device;

  @override
  ConsumerState<_DeviceTile> createState() => _DeviceTileState();
}

class _DeviceTileState extends ConsumerState<_DeviceTile> {
  bool _revoking = false;

  Future<void> _revoke() async {
    final device = widget.device;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Révoquer « ${device.name} » ?',
      message:
          'Ce téléphone sera bloqué dès sa prochaine connexion. Ses ventes '
          'non envoyées partiront quand le propriétaire s’y reconnectera.',
      confirmLabel: 'Révoquer',
      isDangerous: true,
    );
    if (!confirmed || !mounted) return;
    if (!await ensureOnline(context, ref, action: 'La révocation') ||
        !mounted) {
      return;
    }
    final stepUp = ref.read(stepUpSessionProvider.notifier);
    if (stepUp.validToken == null && !await showStepUpSheet(context)) return;
    // Jeton en mémoire refusé par le serveur : mot de passe redemandé, une
    // seule fois.
    if (!await _send(device.id) && mounted && await showStepUpSheet(context)) {
      await _send(device.id);
    }
  }

  /// Révoque avec le jeton en mémoire. False si le serveur l'a refusé
  /// (`STEP_UP_REQUIRED`) ; toute autre erreur est affichée.
  Future<bool> _send(String deviceId) async {
    if (!mounted) return true;
    setState(() => _revoking = true);
    try {
      await ref.read(deviceActionsProvider.notifier).revoke(deviceId);
      return true;
    } on StepUpRequiredException {
      return false;
    } catch (e) {
      if (mounted) _showMessage(errorToFrench(e));
      return true;
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final device = widget.device;
    final reason = device.revokeReason;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.isCurrent
                      ? '${device.name} · Cet appareil'
                      : device.name,
                  style: AppTypography.bodyStrong,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  deviceDetails(device),
                  style: AppTypography.metaRegular.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                if (reason != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  StatusIndicator(
                    label: revokeReasonLabel(reason),
                    tone: reason == DeviceRevokeReason.refreshReuse
                        ? StatusTone.error
                        : StatusTone.neutral,
                  ),
                ],
              ],
            ),
          ),
          if (device.isActive && !device.isCurrent)
            _revoking
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.sm),
                    child: AppLoadingIndicator.small(),
                  )
                : TextButton(onPressed: _revoke, child: const Text('Révoquer')),
        ],
      ),
    );
  }
}

/// Plateforme, version de l'app et dernier contact d'un appareil.
String deviceDetails(Device device) {
  final platform = device.platform == 'ios' ? 'iPhone' : 'Android';
  final seen = device.lastSeenAt ?? device.enrolledAt;
  final at = DateFormat("d MMM 'à' HH:mm", 'fr_FR').format(seen.toLocal());
  final when = device.isActive ? 'vu le $at' : 'dernier contact le $at';
  return '$platform · version ${device.appBuild} · $when';
}

/// Libellé de la raison d'une révocation, du point de vue du propriétaire.
String revokeReasonLabel(DeviceRevokeReason reason) => switch (reason) {
  DeviceRevokeReason.ownerRevoked => 'Révoqué par vous',
  DeviceRevokeReason.refreshReuse => 'Révoqué par sécurité',
  DeviceRevokeReason.passwordReset => 'Mot de passe réinitialisé',
  DeviceRevokeReason.unenrolled => 'Retiré depuis l’appareil',
  DeviceRevokeReason.replaced => 'Remplacé par une reconnexion',
  DeviceRevokeReason.inactive => 'Inutilisé depuis 60 jours',
  DeviceRevokeReason.other => 'Retiré',
};

/// « Retirer cet appareil » : déconnexion définitive, caisse fermée et file
/// de synchronisation vide.
class _RemoveThisDevice extends ConsumerStatefulWidget {
  const _RemoveThisDevice();

  @override
  ConsumerState<_RemoveThisDevice> createState() => _RemoveThisDeviceState();
}

class _RemoveThisDeviceState extends ConsumerState<_RemoveThisDevice> {
  bool _removing = false;

  Future<void> _remove() async {
    // Mêmes règles qu'une déconnexion : caisse ouverte ou opérations de
    // caisse non envoyées bloquent.
    final block = await cashLogoutBlock(ref);
    if (!mounted) return;
    if (block != null) {
      final act = await showConfirmDialog(
        context,
        title: block.title,
        message: block.message,
        confirmLabel: block.actionLabel,
      );
      if (act && mounted) {
        await context.push(switch (block) {
          CashLogoutBlock.openSession => Routes.cashClose,
          CashLogoutBlock.closeAwaitingNote => Routes.cashRegister,
          CashLogoutBlock.pendingOperations => Routes.syncStatus,
        });
      }
      return;
    }
    // Le serveur exige une file vide : rien ne doit rester sur l'appareil.
    final pending = ref.read(pendingSyncCountProvider).value ?? 0;
    if (pending > 0) {
      final open = await showConfirmDialog(
        context,
        title: 'Synchronisez d’abord',
        message: pending == 1
            ? '1 modification n’est pas encore envoyée. Synchronisez avant de '
                  'retirer cet appareil.'
            : '$pending modifications ne sont pas encore envoyées. '
                  'Synchronisez avant de retirer cet appareil.',
        confirmLabel: 'Voir la synchronisation',
      );
      if (open && mounted) await context.push(Routes.syncStatus);
      return;
    }
    if (!mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Retirer cet appareil ?',
      message:
          'Il quittera la boutique et vous serez déconnecté. Pour l’utiliser '
          'à nouveau, reconnectez-vous avec le numéro et le mot de passe du '
          'compte.',
      confirmLabel: 'Retirer',
      isDangerous: true,
    );
    if (!confirmed || !mounted) return;
    if (!await ensureOnline(context, ref, action: 'Le retrait') || !mounted) {
      return;
    }
    setState(() => _removing = true);
    try {
      // Auth est surveillé par le routeur : il survit à la fermeture de
      // l'écran pendant l'appel.
      await ref.read(authProvider.notifier).removeThisDevice();
    } catch (e) {
      if (!mounted) return;
      setState(() => _removing = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(errorToFrench(e)),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SecondaryButton(
            label: 'Retirer cet appareil',
            icon: Icons.logout,
            isLoading: _removing,
            onPressed: _remove,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Déconnexion définitive : l’appareil quitte la boutique.',
            textAlign: TextAlign.center,
            style: AppTypography.metaRegular.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Occupe toute la hauteur pour que le tirer-pour-rafraîchir marche aussi
/// sur un message d'erreur.
class _FullHeight extends StatelessWidget {
  const _FullHeight({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: child,
      ),
    ),
  );
}
