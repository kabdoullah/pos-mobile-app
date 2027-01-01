import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';

/// Groupe de réglages : un titre, facultatif, et ses lignes.
class SettingsGroup extends StatelessWidget {
  /// Crée le groupe.
  const SettingsGroup({
    required this.margin,
    required this.children,
    this.title,
    super.key,
  });

  /// Titre ; `null` pour les premières lignes d'un employé.
  final String? title;

  /// Marge à gauche et à droite du titre ; les lignes gèrent la leur.
  final double margin;

  /// Lignes du groupe.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Toutes les lignes masquées (permissions d'un employé) : pas de titre
    // seul.
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title case final title?)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: margin),
              child: SectionHeader(title),
            ),
          ...children,
        ],
      ),
    );
  }
}

/// Ligne de réglage : une icône, un titre, son état dessous.
class SettingsRow extends StatelessWidget {
  /// Crée la ligne.
  const SettingsRow({
    required this.icon,
    required this.title,
    required this.margin,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
    this.iconColor,
    this.hasCaret = true,
    this.isBusy = false,
    this.isSelected = false,
    super.key,
  });

  /// Icône de la tuile.
  final IconData icon;

  /// Couleur de l'icône ; rouge pour ce qui alerte ou efface.
  final Color? iconColor;

  /// Titre.
  final String title;

  /// État ou précision, sur une ligne.
  final String? subtitle;

  /// Couleur de [subtitle], quand il signale un problème.
  final Color? subtitleColor;

  /// Marge à gauche et à droite de la liste.
  final double margin;

  /// Chevron : la ligne ouvre un écran.
  final bool hasCaret;

  /// Action en cours : un indicateur remplace le chevron.
  final bool isBusy;

  /// Réglage affiché à côté (tablette).
  final bool isSelected;

  /// Action.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SelectedRowFrame(
    margin: margin,
    isSelected: isSelected,
    child: IconRow(
      leading: IconTile(icon, color: iconColor),
      title: title,
      subtitleSpan: subtitle == null
          ? null
          : TextSpan(
              text: subtitle,
              style: subtitleColor == null
                  ? null
                  : TextStyle(color: subtitleColor),
            ),
      // Texte agrandi : deux lignes, pour ne pas couper l'état.
      subtitleMaxLines: MediaQuery.textScalerOf(context).scale(1) > 1.2 ? 3 : 1,
      minHeight: 62,
      trailing: isBusy
          ? const AppLoadingIndicator.small()
          : hasCaret
          ? const RowCaret()
          : null,
      onTap: isBusy ? null : onTap,
    ),
  );
}

/// « Apparence » : une ligne et trois touches.
class AppearanceRow extends StatelessWidget {
  /// Crée la ligne.
  const AppearanceRow({
    required this.icon,
    required this.margin,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Icône de la tuile.
  final IconData icon;

  /// Marge à gauche et à droite.
  final double margin;

  /// Thème choisi.
  final ThemeMode selected;

  /// Appelé au choix d'un thème.
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: margin),
    child: Container(
      padding: const EdgeInsets.only(top: 14, bottom: AppSpacing.s12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.of(context).border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              spacing: AppSpacing.s12,
              children: [
                IconTile(icon),
                Expanded(
                  child: Text(
                    'Apparence',
                    style: AppTypography.bodyStrong.copyWith(
                      color: AppColors.of(context).textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SegmentedControl<ThemeMode>(
            segments: const [
              (value: ThemeMode.light, label: 'Clair'),
              (value: ThemeMode.system, label: 'Système'),
              (value: ThemeMode.dark, label: 'Sombre'),
            ],
            selected: selected,
            onChanged: onChanged,
          ),
        ],
      ),
    ),
  );
}
