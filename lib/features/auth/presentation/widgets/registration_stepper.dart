import 'package:flutter/material.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

/// Progression de l'inscription : trois barres et « Étape N sur 3 : … ».
class RegistrationStepper extends StatelessWidget {
  /// Crée l'indicateur d'étapes.
  const RegistrationStepper({required this.currentStep, super.key});

  /// Étape courante, de 1 à 3.
  final int currentStep;

  static const List<String> _labels = ['Compte', 'Boutique', 'Sécurité'];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var step = 1; step <= _labels.length; step++) ...[
              if (step > 1) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: AppMotion.of(context, AppAnimations.viewSwitch),
                  height: 6,
                  decoration: BoxDecoration(
                    color: step <= currentStep
                        ? colors.selectedBorder
                        : colors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Étape $currentStep sur ${_labels.length} : '
          '${_labels[currentStep - 1]}',
          style: AppTypography.weight(
            AppTypography.meta,
            700,
          ).copyWith(color: colors.textPrimary),
        ),
      ],
    );
  }
}
