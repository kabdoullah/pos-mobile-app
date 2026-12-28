import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';

/// Deux champs côte à côte ; l'un sous l'autre quand le texte est agrandi.
class FieldPair extends StatelessWidget {
  /// Crée la paire.
  const FieldPair({required this.first, required this.second, super.key});

  /// Champ de gauche.
  final Widget first;

  /// Champ de droite.
  final Widget second;

  @override
  Widget build(BuildContext context) => context.hasLargeText
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s12,
          children: [first, second],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s12,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );
}

/// Marge estimée, recalculée à chaque frappe. Donnée interne au commerçant.
///
/// Une vente à perte reste permise (ADR-0009) : c'est un avertissement, pas
/// une erreur.
class EstimatedMargin extends StatelessWidget {
  /// Crée la ligne.
  const EstimatedMargin({
    required this.selling,
    required this.purchase,
    this.showRate = false,
    super.key,
  });

  /// Prix de vente saisi.
  final Decimal selling;

  /// Prix d'achat saisi.
  final Decimal purchase;

  /// Ajoute le taux : « (22 %) ».
  final bool showRate;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final margin = selling - purchase;
    final isLoss = margin < Decimal.zero;
    final rate = !showRate || selling == Decimal.zero
        ? null
        : (margin * Decimal.fromInt(100) / selling).round();
    return Text(
      isLoss
          ? 'Marge estimée : − ${formatFcfa(margin.abs())} par unité, vente à '
                'perte'
          : 'Marge estimée : ${formatFcfa(margin)} par unité'
                '${rate == null ? '' : ' ($rate %)'}',
      style: AppTypography.weight(AppTypography.meta, 700).copyWith(
        color: isLoss ? colors.warning : colors.success,
        fontFeatures: AppTypography.tabularFigures,
      ),
    );
  }
}

/// « Ajouter une photo » à la création ; ensuite la photo choisie, à toucher
/// pour la changer.
class ProductPhotoField extends StatelessWidget {
  /// Crée la zone.
  const ProductPhotoField({
    required this.photo,
    required this.onTap,
    super.key,
  });

  /// Photo choisie ; `null` = aucune.
  final File? photo;

  /// Ouvre le choix d'une photo.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final photo = this.photo;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Icon(AppIcons.camera, size: 24, color: colors.actionText),
        Flexible(
          child: Text(
            photo == null ? 'Ajouter une photo' : 'Changer la photo',
            style: AppTypography.label.copyWith(color: colors.actionText),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: photo == null
                ? Center(heightFactor: 1, child: label)
                : Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.s12),
                        child: AppThumbnail(image: FileImage(photo), size: 60),
                      ),
                      Expanded(child: label),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Signale un nom venu du référentiel de codes-barres : souvent abrégé, à
/// relire avant d'enregistrer.
class SuggestedNameHint extends StatelessWidget {
  /// Crée l'indication.
  const SuggestedNameHint({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // Annoncé par le lecteur d'écran : le nom se remplit sans action directe.
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          ExcludeSemantics(
            child: Icon(AppIcons.info, size: 18, color: colors.textSecondary),
          ),
          Expanded(
            child: Text(
              'Nom suggéré d’après le code-barres. Vérifiez-le.',
              style: AppTypography.metaRegular.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
