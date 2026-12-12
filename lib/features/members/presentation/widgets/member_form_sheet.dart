import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/store_member.dart';

/// Nom et rôle d'un employé. [onSubmit] fait l'écriture et renvoie un
/// résultat (la feuille se ferme) ou null (abandon) ; une erreur est
/// affichée dans la feuille (`MEMBER_NAME_TAKEN` sous le champ).
class MemberFormSheet extends StatefulWidget {
  /// Crée la feuille.
  const MemberFormSheet({
    required this.title,
    required this.submitLabel,
    required this.onSubmit,
    this.initialName = '',
    this.initialRole = MemberRole.cashier,
    super.key,
  });

  /// Titre de la feuille.
  final String title;

  /// Libellé du bouton.
  final String submitLabel;

  /// Nom proposé.
  final String initialName;

  /// Rôle proposé.
  final MemberRole initialRole;

  /// Écriture ; résultat (fermeture) ou null (abandon).
  final Future<(String, ActivationCode?)?> Function(
    BuildContext context,
    String name,
    MemberRole role,
  )
  onSubmit;

  @override
  State<MemberFormSheet> createState() => _MemberFormSheetState();
}

class _MemberFormSheetState extends State<MemberFormSheet> {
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
