import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../devices/presentation/widgets/step_up_sheet.dart';
import '../../../subscription/domain/entities/subscription.dart';
import '../../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../../domain/entities/store_member.dart';
import '../providers/members_providers.dart';

/// « Employés » (propriétaire) : les membres de la boutique, ajout d'un
/// gérant ou d'un caissier, nouveau code, renommage, rôle, désactivation.
/// En ligne uniquement ; chaque écriture demande le mot de passe du compte
/// (gardé 5 minutes en mémoire).
class MembersPage extends ConsumerWidget {
  /// Crée l'écran.
  const MembersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(storeMembersProvider);
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Employés'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(storeMembersProvider.future),
        child: members.when(
          loading: () => const Center(child: AppLoadingIndicator()),
          error: (e, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Impossible de charger les employés',
                message: errorToFrench(e),
                actionLabel: 'Réessayer',
                onAction: () => ref.invalidate(storeMembersProvider),
              ),
            ],
          ),
          data: (members) => _MemberList(members: members),
        ),
      ),
    );
  }
}

class _MemberList extends ConsumerWidget {
  const _MemberList({required this.members});

  final List<StoreMember> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final active = [
      for (final m in members)
        if (m.isActive) m,
    ];
    final disabled = [
      for (final m in members)
        if (!m.isActive) m,
    ];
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
            'Chaque employé ouvre la caisse avec son propre code PIN : ses '
            'ventes et ses opérations de caisse portent son nom.',
            style: AppTypography.metaRegular.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: PrimaryButton(
            label: 'Ajouter un employé',
            icon: Icons.person_add_alt_1_outlined,
            onPressed: () => _addMember(context, ref),
          ),
        ),
        const OverlineHeader('Membres'),
        FlatList(children: [for (final m in active) _MemberTile(member: m)]),
        if (disabled.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          const OverlineHeader('Désactivés'),
          FlatList(
            children: [for (final m in disabled) _MemberTile(member: m)],
          ),
        ],
      ],
    );
  }

  Future<void> _addMember(BuildContext context, WidgetRef ref) async {
    if (!await requireFeature(context, ref, PlanFeature.employees) ||
        !context.mounted) {
      return;
    }
    if (!await ensureOnline(context, ref, action: 'L’ajout d’un employé') ||
        !context.mounted) {
      return;
    }
    final created = await showModalBottomSheet<(String, ActivationCode)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _MemberFormSheet(
        title: 'Ajouter un employé',
        submitLabel: 'Ajouter',
        onSubmit: (sheetContext, name, role) async {
          final code = await withStepUp(
            sheetContext,
            () => ref.read(memberActionsProvider.notifier).create(name, role),
          );
          return code == null ? null : (name, code);
        },
      ),
    );
    if (created != null && context.mounted) {
      await showActivationCode(context, name: created.$1, code: created.$2);
    }
  }
}

/// Lance [call] avec le jeton d'authentification renforcée ; le mot de
/// passe est demandé s'il n'y a pas de jeton valable, et une seule fois de
/// plus si le serveur refuse le jeton. Null si l'utilisateur renonce.
Future<T?> withStepUp<T>(
  BuildContext context,
  Future<T> Function() call,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final stepUp = container.read(stepUpSessionProvider.notifier);
  if (stepUp.validToken == null && !await showStepUpSheet(context)) {
    return null;
  }
  try {
    return await call();
  } on StepUpRequiredException {
    if (!context.mounted || !await showStepUpSheet(context)) return null;
    return call();
  }
}

/// Libellé et ton du statut d'un membre.
(String, StatusTone) memberStatus(StoreMember member) => switch (member) {
  StoreMember(
    isActive: false,
    disabledReason: MemberDisabledReason.planDowngrade,
  ) =>
    ('Suspendu : formule Business expirée', StatusTone.warning),
  StoreMember(isActive: false) => ('Désactivé', StatusTone.neutral),
  StoreMember(pinSet: false, isOwner: false) => (
    'En attente d’activation',
    StatusTone.warning,
  ),
  _ => ('Actif', StatusTone.success),
};

class _MemberTile extends ConsumerWidget {
  const _MemberTile({required this.member});

  final StoreMember member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final (status, tone) = memberStatus(member);
    final content = Padding(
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
                Text(member.displayName, style: AppTypography.bodyStrong),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  member.role.label,
                  style: AppTypography.metaRegular.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                StatusIndicator(label: status, tone: tone),
              ],
            ),
          ),
          if (!member.isOwner)
            Icon(Icons.more_horiz, color: cs.onSurfaceVariant),
        ],
      ),
    );
    // Le propriétaire se modifie depuis son compte (OWNER_NOT_EDITABLE).
    // Une seule annonce par employé : nom, rôle, statut.
    if (member.isOwner) return MergeSemantics(child: content);
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: 'Actions',
        child: InkWell(onTap: () => _showActions(context, ref), child: content),
      ),
    );
  }

  Future<void> _showActions(BuildContext context, WidgetRef ref) async {
    final canViewActivity = ref
        .read(permissionsProvider)
        .can(AppPermission.activityView);
    final action = await showModalBottomSheet<_MemberAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                member.displayName,
                style: AppTypography.sectionTitle,
              ),
            ),
            for (final action in _MemberAction.values)
              if (action.availableFor(member, canViewActivity: canViewActivity))
                ListTile(
                  title: Text(action.label(member)),
                  onTap: () => Navigator.of(context).pop(action),
                ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    if (!await ensureOnline(
          context,
          ref,
          action: action == _MemberAction.activity
              ? 'L’activité'
              : 'La modification',
        ) ||
        !context.mounted) {
      return;
    }
    final actions = ref.read(memberActionsProvider.notifier);
    switch (action) {
      case _MemberAction.activity:
        // Écran en ligne, formule Business.
        if (await requireFeature(context, ref, PlanFeature.employeeActivity) &&
            context.mounted) {
          unawaited(
            context.push(
              Uri(
                path: Routes.activity,
                queryParameters: {'member': member.id},
              ).toString(),
            ),
          );
        }
      case _MemberAction.newCode:
        await _run(context, () async {
          final code = await withStepUp(
            context,
            () => actions.resetPin(member.id),
          );
          if (code != null && context.mounted) {
            await showActivationCode(
              context,
              name: member.displayName,
              code: code,
            );
          }
        });
      case _MemberAction.edit:
        await showModalBottomSheet<(String, ActivationCode?)>(
          context: context,
          isScrollControlled: true,
          builder: (_) => _MemberFormSheet(
            title: 'Modifier ${member.displayName}',
            submitLabel: 'Enregistrer',
            initialName: member.displayName,
            initialRole: member.role,
            onSubmit: (sheetContext, name, role) async {
              final done = await withStepUp(sheetContext, () async {
                await actions.update(
                  member.id,
                  displayName: name == member.displayName ? null : name,
                  role: role == member.role ? null : role,
                );
                return true;
              });
              return done == null ? null : (name, null);
            },
          ),
        );
      case _MemberAction.toggleActive:
        if (member.isActive) {
          final confirmed = await showConfirmDialog(
            context,
            title: 'Désactiver ${member.displayName} ?',
            message:
                'Son code PIN ne fonctionnera plus sur aucun appareil. Ses '
                'ventes restent dans l’historique. Vous pourrez le '
                'réactiver.',
            confirmLabel: 'Désactiver',
            isDangerous: true,
          );
          if (!confirmed || !context.mounted) return;
        } else if (!await requireFeature(context, ref, PlanFeature.employees) ||
            !context.mounted) {
          return;
        }
        await _run(
          context,
          () => withStepUp(
            context,
            () => actions.update(member.id, isActive: !member.isActive),
          ),
        );
    }
  }

  /// Lance [action] et affiche son erreur en français.
  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (e) {
      if (!context.mounted) return;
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
}

enum _MemberAction {
  activity,
  newCode,
  edit,
  toggleActive;

  /// [canViewActivity] : permission `activity.view`.
  bool availableFor(StoreMember member, {required bool canViewActivity}) =>
      switch (this) {
        activity => canViewActivity,
        newCode || edit => member.isActive,
        toggleActive => true,
      };

  String label(StoreMember member) => switch (this) {
    newCode =>
      member.pinSet
          ? 'Nouveau code (PIN oublié ou bloqué)'
          : 'Nouveau code d’activation',
    edit => 'Renommer ou changer le rôle',
    toggleActive => member.isActive ? 'Désactiver' : 'Réactiver',
    activity => 'Voir l’activité',
  };
}

/// Nom et rôle d'un employé. [onSubmit] fait l'écriture et renvoie un
/// résultat (la feuille se ferme) ou null (abandon) ; une erreur est
/// affichée dans la feuille (`MEMBER_NAME_TAKEN` sous le champ).
class _MemberFormSheet extends StatefulWidget {
  const _MemberFormSheet({
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    this.initialName = '',
    this.initialRole = MemberRole.cashier,
  });

  final String title;
  final String submitLabel;
  final String initialName;
  final MemberRole initialRole;
  final Future<(String, ActivationCode?)?> Function(
    BuildContext context,
    String name,
    MemberRole role,
  )
  onSubmit;

  @override
  State<_MemberFormSheet> createState() => _MemberFormSheetState();
}

class _MemberFormSheetState extends State<_MemberFormSheet> {
  late final _name = TextEditingController(text: widget.initialName);
  late MemberRole _role = widget.initialRole;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Saisissez un nom.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await widget.onSubmit(context, name, _role);
      if (result != null && mounted) Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) setState(() => _error = errorToFrench(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: AppTypography.sectionTitle),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Nom',
              hint: 'Ex. : Awa',
              controller: _name,
              autofocus: widget.initialName.isEmpty,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              errorText: _error,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Rôle',
              style: AppTypography.meta.copyWith(color: cs.onSurface),
            ),
            const SizedBox(height: AppSpacing.xs),
            SegmentedControl<MemberRole>(
              segments: [
                for (final role in const [
                  MemberRole.cashier,
                  MemberRole.manager,
                ])
                  (value: role, label: role.label),
              ],
              selected: _role,
              onChanged: (role) => setState(() => _role = role),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _role == MemberRole.cashier
                  ? 'Vend et encaisse ; ne voit que ses ventes du jour.'
                  : 'Vend, gère le stock et la caisse, voit toutes les '
                        'ventes.',
              style: AppTypography.metaRegular.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: widget.submitLabel,
              isLoading: _saving,
              onPressed: _saving ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Montre **une seule fois** le code d'activation de [name] : il n'est ni
/// gardé ni journalisé ; perdu, le propriétaire en demande un nouveau.
Future<void> showActivationCode(
  BuildContext context, {
  required String name,
  required ActivationCode code,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    // Petit écran : le bouton « C’est noté » reste atteignable.
    isScrollControlled: true,
    builder: (context) => _ActivationCodeSheet(name: name, code: code),
  );
}

class _ActivationCodeSheet extends StatelessWidget {
  const _ActivationCodeSheet({required this.name, required this.code});

  final String name;
  final ActivationCode code;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final value = code.code;
    final grouped = value.length == 8
        ? '${value.substring(0, 4)} ${value.substring(4)}'
        : value;
    final expires = DateFormat(
      "d MMM 'à' HH:mm",
      'fr_FR',
    ).format(code.expiresAt.toLocal());
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Code d’activation de $name',
              style: AppTypography.sectionTitle,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sur la caisse, $name choisit son profil puis saisit ce code. '
              'Il ne sera plus affiché : notez-le ou donnez-le maintenant.',
              style: AppTypography.body.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              label: 'Code ${value.split('').join(' ')}',
              child: ExcludeSemantics(
                child: Text(
                  grouped,
                  textAlign: TextAlign.center,
                  style: AppTypography.figureHero.copyWith(
                    color: cs.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Valable jusqu’au $expires, une seule fois.',
              textAlign: TextAlign.center,
              style: AppTypography.metaRegular.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Code copié'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copier le code'),
            ),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: 'C’est noté',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
