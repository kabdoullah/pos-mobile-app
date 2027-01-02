import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

/// Ouvre la feuille de confirmation par mot de passe de la suppression du
/// compte (ADR-0011).
Future<void> showDeleteAccountSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    // Le second appui d'un double appui refermerait la feuille.
    isDismissible: false,
    builder: (_) => const DeleteAccountSheet(),
  );
}

/// Saisie du mot de passe puis suppression définitive du compte. En cas de
/// succès, l'état d'auth passe à `Unauthenticated` et le routeur ramène à la
/// connexion ; en cas d'échec, l'erreur s'affiche et rien n'est effacé.
class DeleteAccountSheet extends ConsumerStatefulWidget {
  /// Crée la feuille.
  const DeleteAccountSheet({super.key});

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
  final _controller = TextEditingController();
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final password = _controller.text;
    if (password.isEmpty || _deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      // Auth est surveillé par le routeur et la page Réglages : il survit à
      // la fermeture de cette feuille pendant l'appel.
      await ref.read(authProvider.notifier).deleteAccount(password);
      // Le routeur ramène à la connexion ; la feuille ne doit pas rester
      // au-dessus si elle n'a pas déjà été retirée.
      if (mounted) popOnce<void>(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _deleting = false;
          _error = errorToFrench(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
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
            title: 'Confirmez avec votre mot de passe',
            onClose: _deleting ? null : () => popOnce<void>(context),
          ),
          Text(
            'Saisissez votre mot de passe pour confirmer. Cette action est '
            'définitive.',
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
          AppTextField(
            label: 'Mot de passe',
            controller: _controller,
            obscureText: true,
            errorText: _error,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _delete(),
          ),
          ValueListenableBuilder(
            valueListenable: _controller,
            builder: (context, value, _) => PrimaryButton(
              label: 'Supprimer définitivement',
              loadingLabel: 'Suppression…',
              isDangerous: true,
              height: 58,
              isLoading: _deleting,
              onPressed: value.text.isEmpty ? null : _delete,
            ),
          ),
        ],
      ),
    ),
  );
}
