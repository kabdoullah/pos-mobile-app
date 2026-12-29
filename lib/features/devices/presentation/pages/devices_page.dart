import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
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
    return ShellPage(
      branch: ShellBranch.settings,
      title: 'Appareils',
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(devicesProvider.future),
        child: devices.when(
          loading: () => ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            children: const [
              SkeletonBox(height: 60),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(height: 60),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(height: 60),
            ],
          ),
          error: (e, _) => _FullHeight(
            child: EmptyState(
              icon: AppIcons.cloudSlash,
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
    final active = devices.where((d) => d.isActive);
    final retired = devices.where((d) => !d.isActive);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(
          'Un téléphone perdu ou qui ne sert plus peut être révoqué : il est '
          'bloqué dès sa prochaine connexion.',
          style: AppTypography.body.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        const SectionHeader('Actifs'),
        for (final device in active)
          device.isCurrent
              ? _ThisDeviceRow(key: ValueKey(device.id), device: device)
              : _OtherDeviceRow(key: ValueKey(device.id), device: device),
        if (retired.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionHeader('Retirés'),
          for (final device in retired) _RetiredRow(device: device),
        ],
      ],
    );
  }
}

/// Un appareil actif et son action en rouge.
class _ActiveRow extends StatelessWidget {
  const _ActiveRow({
    required this.device,
    required this.actionLabel,
    required this.onAction,
    required this.isLoading,
  });

  final Device device;
  final String actionLabel;
  final VoidCallback onAction;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => IconRow(
    leading: const IconTile(AppIcons.deviceMobile, size: 44),
    title: device.name,
    subtitle: deviceDetails(device),
    minHeight: 70,
    isStacked: context.hasLargeText,
    trailing: isLoading
        ? const AppLoadingIndicator.small()
        : TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.of(context).error,
              padding: EdgeInsets.only(
                left: context.hasLargeText ? 0 : AppSpacing.sm,
              ),
              minimumSize: const Size.square(AppSpacing.minTapTarget),
            ),
            child: Text(
              actionLabel,
              semanticsLabel: '$actionLabel ${device.name}',
            ),
          ),
  );
}

/// Un appareil retiré : pourquoi, et quand.
class _RetiredRow extends StatelessWidget {
  const _RetiredRow({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reason = device.revokeReason ?? DeviceRevokeReason.other;
    final at = device.revokedAt;
    return IconRow(
      leading: IconTile(
        AppIcons.deviceMobile,
        size: 44,
        color: colors.textSecondary,
      ),
      title: device.name,
      subtitleSpan: TextSpan(
        children: [
          TextSpan(
            text: revokeReasonLabel(reason),
            style: reason == DeviceRevokeReason.refreshReuse
                ? AppTypography.strong.copyWith(color: colors.error)
                : null,
          ),
          if (at != null)
            TextSpan(
              text: ', ${DateFormat('d MMM', 'fr_FR').format(at.toLocal())}',
            ),
        ],
      ),
      minHeight: 66,
    );
  }
}

void _showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );

/// Un autre appareil actif, avec « Révoquer ».
class _OtherDeviceRow extends ConsumerStatefulWidget {
  const _OtherDeviceRow({required this.device, super.key});

  final Device device;

  @override
  ConsumerState<_OtherDeviceRow> createState() => _OtherDeviceRowState();
}

class _OtherDeviceRowState extends ConsumerState<_OtherDeviceRow> {
  /// Le parcours est ouvert : un second appui ne le relance pas.
  bool _isBusy = false;
  bool _revoking = false;

  Future<void> _start() async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      await _revoke();
    } finally {
      _isBusy = false;
    }
  }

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
      if (mounted) _showMessage(context, errorToFrench(e));
      return true;
    } finally {
      if (mounted) setState(() => _revoking = false);
    }
  }

  @override
  Widget build(BuildContext context) => _ActiveRow(
    device: widget.device,
    actionLabel: 'Révoquer',
    isLoading: _revoking,
    onAction: () => unawaited(_start()),
  );
}

/// Plateforme, version de l'app et dernier contact d'un appareil actif.
String deviceDetails(Device device) {
  final platform = device.platform == 'ios' ? 'iPhone' : 'Android';
  final details = '$platform, version ${device.appBuild}';
  if (device.isCurrent) return 'Cet appareil, $details';
  final seen = (device.lastSeenAt ?? device.enrolledAt).toLocal();
  return '$details, vu le ${DateFormat("d MMM 'à' HH:mm", 'fr_FR').format(seen)}';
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

/// Cet appareil, avec « Retirer » : déconnexion définitive, caisse fermée et
/// file de synchronisation vide.
class _ThisDeviceRow extends ConsumerStatefulWidget {
  const _ThisDeviceRow({required this.device, super.key});

  final Device device;

  @override
  ConsumerState<_ThisDeviceRow> createState() => _ThisDeviceRowState();
}

class _ThisDeviceRowState extends ConsumerState<_ThisDeviceRow> {
  /// Le parcours est ouvert : un second appui ne le relance pas.
  bool _isBusy = false;
  bool _removing = false;

  Future<void> _start() async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      await _remove();
    } finally {
      _isBusy = false;
    }
  }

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
    // Le serveur exige une file vide : rien ne doit rester sur l'appareil. Le
    // nombre est lu dans la file, le flux affiché ailleurs peut être en pause.
    final pending = await ref.read(syncQueueRepositoryProvider).pendingCount();
    if (!mounted) return;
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
      _showMessage(context, errorToFrench(e));
    }
  }

  @override
  Widget build(BuildContext context) => _ActiveRow(
    device: widget.device,
    actionLabel: 'Retirer',
    isLoading: _removing,
    onAction: () => unawaited(_start()),
  );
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
