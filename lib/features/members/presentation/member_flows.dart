import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/error_mapper.dart';
import '../../../core/widgets/index.dart';
import '../../subscription/domain/entities/subscription.dart';
import '../../subscription/presentation/widgets/upgrade_sheet.dart';
import '../domain/entities/store_member.dart';
import 'providers/members_providers.dart';
import 'step_up.dart';
import 'widgets/activation_code_sheet.dart';
import 'widgets/deactivate_member_dialog.dart';
import 'widgets/member_form_sheet.dart';

// Parcours d'écriture des écrans « Équipe » et fiche employé. Tous passent
// par le contrôleur keepAlive `MemberActions` et demandent le mot de passe
// du compte (`withStepUp`) ; une erreur s'affiche en français.

/// Ajoute un gérant ou un caissier, puis montre son code d'activation.
Future<void> addMember(BuildContext context, WidgetRef ref) async {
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
    builder: (_) => MemberFormSheet(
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

/// Renomme [member] ou change son rôle.
Future<void> editMember(
  BuildContext context,
  WidgetRef ref,
  StoreMember member,
) async {
  if (!await ensureOnline(context, ref, action: 'La modification') ||
      !context.mounted) {
    return;
  }
  final actions = ref.read(memberActionsProvider.notifier);
  final saved = await showModalBottomSheet<(String, ActivationCode?)>(
    context: context,
    isScrollControlled: true,
    builder: (_) => MemberFormSheet(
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
  if (saved != null && context.mounted) {
    _confirm(context, 'Modifications enregistrées');
  }
}

/// Nouveau code d'activation pour [member] (PIN oublié, bloqué, ou code
/// d'activation perdu), montré une fois.
Future<void> resetMemberPin(
  BuildContext context,
  WidgetRef ref,
  StoreMember member,
) async {
  if (!await ensureOnline(context, ref, action: 'La modification') ||
      !context.mounted) {
    return;
  }
  await _run(context, () async {
    final code = await withStepUp(
      context,
      () => ref.read(memberActionsProvider.notifier).resetPin(member.id),
    );
    if (code != null && context.mounted) {
      await showActivationCode(context, name: member.displayName, code: code);
    }
    return null;
  });
}

/// Désactive [member] après la confirmation détaillée. True si c'est fait.
/// [onBusy] encadre l'écriture seule (chargement sur place), pas le
/// dialogue.
Future<bool> deactivateMember(
  BuildContext context,
  WidgetRef ref,
  StoreMember member, {
  ValueChanged<bool>? onBusy,
}) async {
  if (!await ensureOnline(context, ref, action: 'La désactivation') ||
      !context.mounted) {
    return false;
  }
  if (!await showDeactivateMemberDialog(context, member.displayName) ||
      !context.mounted) {
    return false;
  }
  onBusy?.call(true);
  final bool? done;
  try {
    done = await _run(
      context,
      () => withStepUp(context, () async {
        await ref
            .read(memberActionsProvider.notifier)
            .update(member.id, isActive: false);
        return true;
      }),
    );
  } finally {
    onBusy?.call(false);
  }
  if (done == true && context.mounted) {
    _confirm(context, '${member.displayName} est désactivé');
    return true;
  }
  return false;
}

/// Réactive [member] (formule Business requise). True si c'est fait.
Future<bool> reactivateMember(
  BuildContext context,
  WidgetRef ref,
  StoreMember member,
) async {
  if (!await requireFeature(context, ref, PlanFeature.employees) ||
      !context.mounted) {
    return false;
  }
  if (!await ensureOnline(context, ref, action: 'La réactivation') ||
      !context.mounted) {
    return false;
  }
  final done = await _run(
    context,
    () => withStepUp(context, () async {
      await ref
          .read(memberActionsProvider.notifier)
          .update(member.id, isActive: true);
      return true;
    }),
  );
  if (done == true && context.mounted) {
    _confirm(context, '${member.displayName} est réactivé');
    return true;
  }
  return false;
}

/// Lance [action] ; son erreur s'affiche en français et donne null.
Future<T?> _run<T>(BuildContext context, Future<T?> Function() action) async {
  try {
    return await action();
  } catch (e) {
    if (context.mounted) _message(context, errorToFrench(e));
    return null;
  }
}

/// Action réussie : vibration légère et message court (3 s).
void _confirm(BuildContext context, String text) {
  unawaited(HapticFeedback.lightImpact());
  _message(context, text);
}

void _message(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
}
