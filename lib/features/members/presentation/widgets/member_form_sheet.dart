import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/store_member.dart';
import '../member_labels.dart';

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

  static const int _maxNameLength = 60;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Deux appuis avant l'affichage du chargement créeraient deux employés.
    if (_saving) return;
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
      if (result != null && mounted) popOnce(context, result);
    } catch (e) {
      if (mounted) setState(() => _error = errorToFrench(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            AppSheetHeader(
              title: widget.title,
              onClose: _saving ? null : () => popOnce<void>(context),
            ),
            AppTextField(
              label: 'Nom',
              hint: 'Ex. : Awa',
              controller: _name,
              autofocus: widget.initialName.isEmpty,
              maxLength: _maxNameLength,
              counterFrom: _maxNameLength - 10,
              textCapitalization: TextCapitalization.words,
              errorText: _error,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const Text('Rôle', style: AppTypography.bodyStrong),
            for (final role in const [MemberRole.cashier, MemberRole.manager])
              _RoleKey(
                role: role,
                isSelected: role == _role,
                onTap: () => setState(() => _role = role),
              ),
            PrimaryButton(
              label: widget.submitLabel,
              height: 58,
              isLoading: _saving,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Un rôle et ce qu'il permet, sur une touche.
class _RoleKey extends StatelessWidget {
  const _RoleKey({
    required this.role,
    required this.isSelected,
    required this.onTap,
  });

  final MemberRole role;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).textPrimary;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      child: KeySurface(
        onTap: onTap,
        isSelected: isSelected,
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                role.label,
                style: AppTypography.price.copyWith(color: color),
              ),
              Text(
                roleDescription(role),
                style: AppTypography.metaRegular.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
