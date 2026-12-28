import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../responsive/responsive.dart';

/// Liste à gauche et détail à droite quand la place le permet ; la liste seule
/// sinon.
///
/// Mesure la largeur reçue, pas celle de l'écran : le rail et le menu latéral
/// en prennent une partie. La liste garde son défilement et ses saisies quand
/// le détail apparaît ou disparaît.
class SplitView extends StatelessWidget {
  /// Crée la vue.
  const SplitView({
    required this.list,
    required this.detail,
    this.listWidth = 400,
    super.key,
  });

  /// Construit la liste ; `isSplit` dit si le détail est affiché à côté, donc
  /// si un appui choisit la ligne ou ouvre un écran.
  final Widget Function(BuildContext context, {required bool isSplit}) list;

  /// Construit le détail, seulement quand il est affiché.
  final WidgetBuilder detail;

  /// Largeur de la liste à côté du détail.
  final double listWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isSplit = constraints.maxWidth >= ResponsiveBreakpoints.medium;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: isSplit ? listWidth : constraints.maxWidth,
            child: list(context, isSplit: isSplit),
          ),
          if (isSplit) ...[
            VerticalDivider(width: 1, color: AppColors.of(context).border),
            Expanded(child: detail(context)),
          ],
        ],
      );
    },
  );
}
