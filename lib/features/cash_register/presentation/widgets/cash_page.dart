import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';

/// Vrai si la fenêtre est trop basse pour une page ordinaire : téléphone en
/// paysage.
bool isShortWindow(BuildContext context) =>
    MediaQuery.sizeOf(context).height -
        MediaQuery.viewPaddingOf(context).vertical <
    AppRail.compactHeight;

/// Page de la caisse : une colonne sur téléphone ; deux colonnes sur tablette
/// et téléphone en paysage, l'action principale en bas de celle de droite.
class CashPage extends StatelessWidget {
  /// Crée la page.
  const CashPage({
    required this.title,
    required this.children,
    this.side,
    this.after = const [],
    this.sideTitle,
    this.footer,
    this.actions = const [],
    this.backLabel,
    this.confirmLeave,
    this.hasHeader = true,
    this.hasNavigation = true,
    this.hasPanelBack = true,
    this.columnsFrom = ResponsiveBreakpoints.medium,
    this.gap = AppSpacing.s12,
    super.key,
  }) : body = null;

  /// Page dont le contenu occupe toute la place (caisse fermée, chargement,
  /// liste).
  const CashPage.body({
    required this.title,
    required Widget this.body,
    this.actions = const [],
    this.backLabel,
    this.hasPanelBack = true,
    super.key,
  }) : children = const [],
       side = null,
       after = const [],
       sideTitle = null,
       footer = null,
       confirmLeave = null,
       hasHeader = true,
       hasNavigation = true,
       columnsFrom = ResponsiveBreakpoints.medium,
       gap = 0;

  /// Titre.
  final String title;

  /// Blocs de la colonne principale.
  final List<Widget> children;

  /// Blocs de la colonne de droite, à la suite des autres sur téléphone ;
  /// `null` = une seule colonne partout.
  final List<Widget>? side;

  /// Blocs qui finissent la colonne principale ; sur téléphone, après [side].
  final List<Widget> after;

  /// Titre de la colonne de droite, sur téléphone en paysage seulement.
  final String? sideTitle;

  /// Contenu de la barre fixée en bas.
  final Widget? footer;

  /// Actions de l'en-tête.
  final List<Widget> actions;

  /// Écran d'où l'on vient, sur iPhone.
  final String? backLabel;

  /// Demande avant de quitter la page par le menu latéral.
  final Future<bool> Function()? confirmLeave;

  /// Faux pour un écran de fin, qui porte son propre titre.
  final bool hasHeader;

  /// Faux si la page interrompt une action (encaisser, rembourser) : changer
  /// d'onglet la perdrait.
  final bool hasNavigation;

  /// Faux pour « Ma caisse » sur tablette : le menu latéral suffit.
  final bool hasPanelBack;

  /// Largeur à partir de laquelle deux colonnes tiennent.
  final double columnsFrom;

  /// Espace entre deux blocs.
  final double gap;

  /// Contenu unique, à la place de [children].
  final Widget? body;

  @override
  Widget build(BuildContext context) => hasNavigation
      ? ShellFrame(
          branch: ShellBranch.home,
          confirmLeave: confirmLeave,
          child: _content(),
        )
      : _content();

  Widget _content() => LayoutBuilder(
    builder: (context, constraints) {
      final isShort = isShortWindow(context);
      final width = constraints.maxWidth;
      // Texte très agrandi : une seule colonne, plus lisible.
      return width >= columnsFrom && side != null && !context.hasLargeText
          ? _columns(context, width, isShort: isShort)
          : _page(
              context,
              isPanel: width >= ResponsiveBreakpoints.medium && !isShort,
            );
    },
  );

  Widget _list(BuildContext context, List<Widget> blocks, double margin) =>
      ListView(
        padding: EdgeInsets.fromLTRB(
          margin,
          0,
          margin,
          AppSpacing.lg +
              (footer == null ? MediaQuery.paddingOf(context).bottom : 0),
        ),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          for (final (index, block) in blocks.indexed) ...[
            if (index > 0) SizedBox(height: gap),
            block,
          ],
        ],
      );

  Widget _page(BuildContext context, {required bool isPanel}) {
    final body = this.body;
    final footer = this.footer;
    return Scaffold(
      appBar: hasHeader && !isPanel
          ? PageAppBar(
              title: title,
              backLabel: backLabel,
              actions: [
                ...actions,
                const SizedBox(width: AppSpacing.sm),
              ],
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasHeader && isPanel) _panelHeader(isCompact: false),
            Expanded(
              child: ContentWidth(
                child:
                    body ??
                    _list(context, [
                      ...children,
                      ...?side,
                      ...after,
                    ], AppSpacing.md),
              ),
            ),
            if (footer != null)
              BottomActionBar(child: ContentWidth.bottom(child: footer)),
          ],
        ),
      ),
    );
  }

  Widget _columns(BuildContext context, double width, {required bool isShort}) {
    final margin = isShort ? AppSpacing.md : AppSpacing.s20;
    final footer = this.footer;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasHeader)
                    _panelHeader(isCompact: isShort)
                  else
                    SizedBox(height: margin),
                  Expanded(
                    child: _list(context, [...children, ...after], margin),
                  ),
                ],
              ),
            ),
            VerticalDivider(width: 1, color: AppColors.of(context).border),
            SizedBox(
              width: (width * 0.46).clamp(340, 465),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isShort && sideTitle != null)
                    PanelHeader(title: sideTitle!, isCompact: true)
                  else
                    SizedBox(height: isShort ? AppSpacing.s12 : 84),
                  Expanded(child: _list(context, side!, margin)),
                  if (footer != null)
                    BottomActionBar(margin: margin, child: footer),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panelHeader({required bool isCompact}) => PanelHeader(
    title: title,
    isCompact: isCompact,
    leading: hasPanelBack || isCompact ? const _BackKey() : null,
    actions: actions,
  );
}

class _BackKey extends StatelessWidget {
  const _BackKey();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Retour',
    onPressed: () => unawaited(Navigator.of(context).maybePop()),
    icon: Icon(
      Theme.of(context).platform == TargetPlatform.iOS
          ? AppIcons.caretLeft
          : AppIcons.arrowLeft,
    ),
  );
}

/// « 1 sur 2 », à droite du titre.
class CashStepCount extends StatelessWidget {
  /// Crée l'indication de l'étape [step].
  const CashStepCount(this.step, {super.key});

  /// Étape affichée.
  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    child: Text(
      '$step sur 2',
      semanticsLabel: 'Étape $step sur 2',
      style: AppTypography.metaRegular.copyWith(
        color: AppColors.of(context).textSecondary,
      ),
    ),
  );
}

/// Chargement d'une page de caisse.
class CashPageSkeleton extends StatelessWidget {
  /// Crée le chargement.
  const CashPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    physics: const NeverScrollableScrollPhysics(),
    children: const [
      Align(
        alignment: Alignment.centerLeft,
        child: SkeletonBox(width: 200, height: 18),
      ),
      SizedBox(height: AppSpacing.sm),
      Align(
        alignment: Alignment.centerLeft,
        child: SkeletonBox(width: 240, height: 48),
      ),
      SizedBox(height: AppSpacing.lg),
      SkeletonBox(height: 200),
    ],
  );
}
