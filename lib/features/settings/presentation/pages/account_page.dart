import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/providers/seller_profile_provider.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../devices/presentation/widgets/step_up_sheet.dart';
import '../settings_flows.dart';
import '../widgets/account_email_row.dart';

/// Longueur maximale du nom du vendeur (colonne serveur : 80).
const sellerNameMaxLength = 80;

/// « Mon compte » : téléphone, adresse e-mail, nom du vendeur imprimé sur les
/// reçus et code PIN.
class AccountPage extends ConsumerStatefulWidget {
  /// Crée la page.
  const AccountPage({this.isPanel = false, super.key});

  /// Affichée à droite des Paramètres (tablette).
  final bool isPanel;

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> with UnsavedForm {
  final _name = TextEditingController();

  /// Nom enregistré ; `null` tant qu'il n'est pas lu.
  String? _saved;
  bool _isSaving = false;
  bool _isOpeningPin = false;
  String? _error;

  @override
  bool get isSaving => _isSaving;

  @override
  bool get hasChanges => _name.text.trim() != (_saved ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!await ensureOnline(
          context,
          ref,
          action: 'L’enregistrement du nom du vendeur',
        ) ||
        !mounted) {
      return;
    }
    final name = _name.text.trim();
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref.read(sellerProfileProvider.notifier).save(name);
      if (!mounted) return;
      setState(() {
        _saved = name;
        _isSaving = false;
      });
      if (widget.isPanel) {
        showSettingsMessage(context, 'Compte enregistré');
      } else {
        popOnce<void>(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = errorToFrench(e);
        });
      }
    }
  }

  /// Le mot de passe d'abord ; l'ancien code reste valable jusqu'à
  /// l'enregistrement du nouveau.
  Future<void> _changePin() async {
    if (_isOpeningPin) return;
    _isOpeningPin = true;
    try {
      if (!await ensureOnline(
            context,
            ref,
            action: 'La modification du code PIN',
          ) ||
          !mounted) {
        return;
      }
      final isConfirmed =
          ref.read(stepUpSessionProvider.notifier).validToken != null ||
          await showStepUpSheet(context);
      if (isConfirmed && mounted) await context.push(Routes.changePin);
    } finally {
      _isOpeningPin = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seller = ref.watch(sellerProfileProvider);
    // Nom illisible (erreur) : le champ reste vide, sans pouvoir l'effacer.
    if (_saved == null && seller is AsyncData<String?>) {
      _saved = seller.value?.trim() ?? '';
      _name.text = _saved!;
    }
    final auth = ref.watch(authProvider).value;
    final (phone, canChangePin) = switch (auth) {
      AuthAuthenticated(:final user, :final member) => (
        user.phoneNumber,
        // Seul le propriétaire change son code avec le mot de passe du compte.
        member != null && member.isOwner && member.pinSet,
      ),
      _ => (null, false),
    };
    final name = _name.text.trim();
    final margin = ShellPage.marginOf(context, isPanel: widget.isPanel);
    final page = ShellPage(
      branch: ShellBranch.settings,
      title: 'Mon compte',
      backLabel: 'Paramètres',
      isPanel: widget.isPanel,
      confirmLeave: confirmLeave,
      bottom: PrimaryButton(
        label: 'Enregistrer',
        loadingLabel: 'Enregistrement…',
        height: AppSpacing.buttonHeight,
        isLoading: _isSaving,
        onPressed: _saved == null && !hasChanges
            ? null
            : () => unawaited(_save()),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
        children: [
          if (phone != null)
            DefinitionRow(
              label: 'Téléphone',
              value: formatPhoneCiDisplay(phone),
            ),
          const SizedBox(height: AppSpacing.md),
          const AccountEmailRow(),
          const SizedBox(height: AppSpacing.md),
          if (_error case final error?) ...[
            NoticeBanner(
              tone: StatusTone.error,
              title: 'Enregistrement impossible',
              message: error,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppTextField(
            label: 'Nom du vendeur',
            hint: 'Ex. : Awa',
            controller: _name,
            maxLength: sellerNameMaxLength,
            counterFrom: 60,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            helper: FieldHint(
              'Imprimé « Vendeur : ${name.isEmpty ? '…' : name} » sur les '
              'reçus. Laissez vide pour ne pas l’afficher.',
            ),
          ),
          if (canChangePin) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => unawaited(_changePin()),
                icon: const Icon(AppIcons.lockSimple),
                label: const Text('Modifier le PIN'),
              ),
            ),
          ],
        ],
      ),
    );
    return widget.isPanel ? page : guardBack(page);
  }
}
