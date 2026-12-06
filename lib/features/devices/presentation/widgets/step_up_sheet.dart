import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/widgets/index.dart';
import '../providers/devices_providers.dart';

/// Demande le mot de passe du compte avant une action sensible
/// (authentification renforcée, valable 5 minutes). True si le serveur l'a
/// accepté : le jeton est alors gardé en mémoire ([StepUpSession]).
Future<bool> showStepUpSheet(BuildContext context) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const StepUpSheet(),
  );
  return confirmed ?? false;
}

/// Saisie du mot de passe pour l'authentification renforcée.
class StepUpSheet extends ConsumerStatefulWidget {
  /// Crée la feuille.
  const StepUpSheet({super.key});

  @override
  ConsumerState<StepUpSheet> createState() => _StepUpSheetState();
}

class _StepUpSheetState extends ConsumerState<StepUpSheet> {
  final _controller = TextEditingController();
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final password = _controller.text;
    if (password.isEmpty || _checking) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      // StepUpSession est keepAlive : il survit à la fermeture de la feuille.
      await ref.read(stepUpSessionProvider.notifier).confirm(password);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _checking = false;
          _error = errorToFrench(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Confirmez avec votre mot de passe',
                style: AppTypography.sectionTitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Le mot de passe de votre compte protège cette action. Il '
                'reste valable 5 minutes.',
                style: AppTypography.metaRegular.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Mot de passe',
                controller: _controller,
                obscureText: true,
                errorText: _error,
                prefixIcon: Icons.lock_outlined,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _confirm(),
              ),
              const SizedBox(height: AppSpacing.md),
              ValueListenableBuilder(
                valueListenable: _controller,
                builder: (context, value, _) => PrimaryButton(
                  label: 'Confirmer',
                  loadingLabel: 'Vérification…',
                  isLoading: _checking,
                  onPressed: value.text.isEmpty ? null : _confirm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
