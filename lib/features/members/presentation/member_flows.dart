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
  final actions = ref.read(memberActionsProvider.notifier);
  // Création en cours : si la feuille est tirée vers le bas entre-temps, le
  // code arrive quand même et doit être montré.
  Future<(String, ActivationCode)?>? creation;
  Future<(String, ActivationCode)?> create(
    BuildContext sheetContext,
    String name,
    MemberRole role,
  ) async {
    final code = await withStepUp(
      sheetContext,
      () => actions.create(name, role),
    );
    return code == null ? null : (name, code);
  }

  final submitted = await showAppSheet<(String, ActivationCode?)>(
    context: context,
    // Le second appui d'un double appui refermerait la feuille ; un appui à
    // côté perdrait la saisie.
    isDismissible: false,
    builder: (_) => MemberFormSheet(
      title: 'Ajouter un employé',
      submitLabel: 'Ajouter',
      onSubmit: (sheetContext, name, role) async {
        try {
          return await (creation = create(sheetContext, name, role));
        } finally {
          // Feuille encore là : elle montre elle-même le résultat ou l'erreur.
          if (sheetContext.mounted) creation = null;
        }
      },
    ),
  );
  if (!context.mounted) return;
  final (String, ActivationCode?)? created;
  if (submitted == null) {
    created = await _run(context, () async => creation);
  } else {
    created = submitted;
  }
  if (created case (
    final name,
    final ActivationCode code,
  ) when context.mounted) {
    await showActivationCode(context, name: name, code: code);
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
  final saved = await showAppSheet<(String, ActivationCode?)>(
    context: context,
    // Le second appui d'un double appui refermerait la feuille ; un appui à
    // côté perdrait la saisie.
    isDismissible: false,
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
/// d'activation perdu), montré une fois. [onBusy] encadre l'écriture.
Future<void> resetMemberPin(
  BuildContext context,
  WidgetRef ref,
  StoreMember member, {
  ValueChanged<bool>? onBusy,
}) async {
  if (!await ensureOnline(context, ref, action: 'La modification') ||
      !context.mounted) {
    return;
  }
  onBusy?.call(true);
  final ActivationCode? code;
  try {
    code = await _run(
      context,
      () => withStepUp(
        context,
        () => ref.read(memberActionsProvider.notifier).resetPin(member.id),
      ),
    );
  } finally {
    onBusy?.call(false);
  }
  if (code != null && context.mounted) {
    await showActivationCode(context, name: member.displayName, code: code);
  }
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

/// Réactive [member] (formule Business requise). True si c'est fait. [onBusy]
/// encadre l'écriture.
Future<bool> reactivateMember(
  BuildContext context,
  WidgetRef ref,
  StoreMember member, {
  ValueChanged<bool>? onBusy,
}) async {
  if (!await requireFeature(context, ref, PlanFeature.employees) ||
      !context.mounted) {
    return false;
  }
  if (!await ensureOnline(context, ref, action: 'La réactivation') ||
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
            .update(member.id, isActive: true);
        return true;
      }),
    );
  } finally {
    onBusy?.call(false);
  }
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
