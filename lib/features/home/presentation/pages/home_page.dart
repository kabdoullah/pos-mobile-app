import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show BoxParentData, RenderShiftedBox;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/sync/sync_orchestrator.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/widgets/app_navigation.dart';
import '../../../../core/widgets/index.dart';
import '../../../auth/domain/entities/permission.dart';
import '../../../auth/presentation/providers/permissions_provider.dart';
import '../../../auth/presentation/widgets/require_permission.dart';
import '../../../auth/providers/store_provider.dart';
import '../../../cash_register/presentation/pages/open_cash_session_page.dart';
import '../../../cash_register/presentation/providers/cash_register_providers.dart';
import '../../../onboarding/presentation/providers/welcome_provider.dart';
import '../providers/home_providers.dart';
import '../widgets/account_email_banner.dart';
import '../widgets/cash_box.dart';
import '../widgets/first_steps_section.dart';
import '../widgets/low_stock_section.dart';
import '../widgets/operator_chip.dart';
import '../widgets/recent_sales_section.dart';
import '../widgets/today_summary.dart';

/// Accueil : le chiffre du jour, l'action du moment, puis la caisse et le
/// stock. Le caissier n'y voit que ses ventes (TD-6).
///
/// Trois mises en page selon la place : une colonne sur téléphone, deux sur
/// tablette, deux plus serrées sur un téléphone en paysage.
class HomePage extends ConsumerWidget {
  /// Crée l'accueil.
  const HomePage({super.key});

  /// Espace entre deux blocs.
  static const _gap = AppSpacing.md;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Juste après l'inscription : « boutique prête » puis tutoriel, une fois
    // (WelcomePage efface le drapeau avant de se fermer).
    ref.listen(welcomePendingProvider, (previous, next) {
      if (next.value == true && previous?.value != true) {
        unawaited(context.push(Routes.welcome));
      }
    });
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final steps = watchShownFirstSteps(ref);
    final window = MediaQuery.sizeOf(context);
    final short =
        window.height - MediaQuery.viewPaddingOf(context).vertical <
        AppRail.compactHeight;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= ResponsiveBreakpoints.medium;
              if (steps != null && !steps.product && !steps.register) {
                return const Column(
                  children: [
                    _Header(),
                    Expanded(child: NewStoreView()),
                  ],
                );
              }
              if (!wide) return _phone(context, steps);
              return short
                  ? _landscape(context, steps)
                  : _tablet(context, steps, constraints.maxWidth);
            },
          ),
        ),
      ),
    );
  }

  Widget _phone(BuildContext context, FirstSteps? steps) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Header(),
      Expanded(
        child: _Blocks(
          children: [
            const _SyncNotice(),
            if (steps != null) FirstStepsSection(steps: steps),
            const _Summary(size: SummarySize.regular),
            if (steps == null) const _MainAction(),
            if (steps == null || steps.register) const CashBox(),
            if (steps == null) const _BeforeOpening(),
            const _OwnerFigures(),
            const AccountEmailBanner(),
            const _LowStock(),
            // Sur téléphone, le propriétaire a l'onglet Historique ; le
            // caissier garde ses dernières ventes sous la main.
            const _RecentSales(ownOnly: true),
          ],
        ),
      ),
    ],
  );

  Widget _landscape(BuildContext context, FirstSteps? steps) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(showDate: false),
            Expanded(
              child: _Blocks(
                children: [
                  const _SyncNotice(),
                  if (steps != null) FirstStepsSection(steps: steps),
                  const _Summary(size: SummarySize.short),
                  const _OwnerFigures(),
                ],
              ),
            ),
          ],
        ),
      ),
      SizedBox(
        width: 330,
        child: _Blocks(
          top: 14,
          children: [
            if (steps == null) const _MainAction(),
            if (steps == null || steps.register) const CashBox(),
            if (steps == null) const _BeforeOpening(),
            const AccountEmailBanner(),
            const _LowStock(),
            const _RecentSales(ownOnly: true),
          ],
        ),
      ),
    ],
  );

  Widget _tablet(BuildContext context, FirstSteps? steps, double width) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(large: true, showOperator: false),
            Expanded(
              child: _Blocks(
                gutter: AppSpacing.s20,
                children: [
                  const _SyncNotice(),
                  if (steps != null) FirstStepsSection(steps: steps),
                  _Summary(
                    size: context.isPortrait
                        ? SummarySize.tall
                        : SummarySize.large,
                  ),
                  if (steps == null) const _MainAction(),
                  if (steps == null) const _BeforeOpening(),
                  const _OwnerFigures(),
                ],
              ),
            ),
          ],
        ),
      ),
      const VerticalDivider(width: 1),
      SizedBox(
        width: width >= 900 ? 400 : 330,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.s20,
                AppSpacing.s20,
                AppSpacing.s20,
                AppSpacing.s12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _PendingSync(),
                  Flexible(child: OperatorChip()),
                ],
              ),
            ),
            Expanded(
              child: _Blocks(
                gutter: AppSpacing.s20,
                children: [
                  if (steps == null || steps.register) const CashBox(),
                  const AccountEmailBanner(),
                  const _LowStock(),
                  const _RecentSales(compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Blocs qui défilent, séparés d'un même espace. Un bloc vide n'en laisse pas.
class _Blocks extends StatelessWidget {
  const _Blocks({
    required this.children,
    this.top = 0,
    this.gutter = AppSpacing.md,
  });

  final List<Widget> children;
  final double top;
  final double gutter;

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.fromLTRB(
      gutter,
      top,
      gutter,
      AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
    ),
    children: [for (final child in children) _Block(child: child)],
  );
}

/// Ajoute l'espace sous un bloc seulement s'il a une hauteur : les blocs
/// décident eux-mêmes de se masquer.
class _Block extends SingleChildRenderObjectWidget {
  const _Block({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBlock();
}

class _RenderBlock extends RenderShiftedBox {
  _RenderBlock() : super(null);

  @override
  void performLayout() {
    final child = this.child!..layout(constraints, parentUsesSize: true);
    final height = child.size.height;
    size = constraints.constrain(
      Size(child.size.width, height == 0 ? 0 : height + HomePage._gap),
    );
    (child.parentData! as BoxParentData).offset = Offset.zero;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final size = child!.getDryLayout(constraints);
    return constraints.constrain(
      Size(size.width, size.height == 0 ? 0 : size.height + HomePage._gap),
    );
  }
}

/// Nom de la boutique, date et opérateur.
class _Header extends ConsumerWidget {
  const _Header({
    this.large = false,
    this.showDate = true,
    this.showOperator = true,
  });

  /// Tablette : titre plus grand.
  final bool large;
  final bool showDate;
  final bool showOperator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final storeName = ref.watch(storeConfigProvider).value?.name;
    final date = DateFormat(
      'EEEE d MMMM',
      'fr_FR',
    ).format(ref.watch(todayProvider));
    return Padding(
      padding: large
          ? const EdgeInsets.fromLTRB(20, 24, 20, AppSpacing.s12)
          : const EdgeInsets.fromLTRB(16, 4, 16, AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    storeName == null || storeName.isEmpty
                        ? 'Accueil'
                        : storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (large
                                ? AppTypography.stepTitle
                                : AppTypography.screenTitle)
                            .copyWith(color: colors.textPrimary),
                  ),
                ),
                if (showDate)
                  Text(
                    toBeginningOfSentenceCase(date, 'fr_FR'),
                    style: AppTypography.metaRegular.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (showOperator) ...[
            const SizedBox(width: AppSpacing.sm),
            const _PendingSync(),
            // Qui tient la caisse ; menu : changer d'utilisateur (TD-5),
            // verrouiller (R9).
            const OperatorChip(),
          ],
        ],
      ),
    );
  }
}

/// Chiffre du jour : celui de la boutique, ou celui du caissier (TD-6).
class _Summary extends StatelessWidget {
  const _Summary({required this.size});

  final SummarySize size;

  @override
  Widget build(BuildContext context) => RequirePermission(
    permission: AppPermission.salesViewAll,
    fallback: RequirePermission(
      permission: AppPermission.salesViewOwn,
      child: MyDaySummary(size: size),
    ),
    child: TodaySummary(size: size),
  );
}

/// Bénéfice, ventes et panier moyen : jamais montrés à un caissier.
class _OwnerFigures extends StatelessWidget {
  const _OwnerFigures();

  @override
  Widget build(BuildContext context) => const RequirePermission(
    permission: AppPermission.salesViewAll,
    child: DayFigures(),
  );
}

/// Le bouton du moment : ouvrir la caisse quand elle est fermée, vendre sinon.
class _MainAction extends ConsumerWidget {
  const _MainAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(permissionsProvider);
    if (_isClosed(ref)) {
      if (!permissions.can(AppPermission.cashOpen)) {
        return const SizedBox.shrink();
      }
      return PrimaryButton(
        label: 'Ouvrir la caisse',
        icon: AppIcons.money,
        height: AppSpacing.buttonHeight,
        onPressed: () => showOpenCashSession(context),
      );
    }
    if (!permissions.can(AppPermission.salesCreate)) {
      return const SizedBox.shrink();
    }
    return PrimaryButton(
      label: 'Nouvelle vente',
      icon: AppIcons.plus,
      height: AppSpacing.buttonHeight,
      onPressed: () =>
          StatefulNavigationShell.of(context).goBranch(ShellBranch.sale.index),
    );
  }
}

/// Vrai si la caisse est lue et fermée ; faux tant qu'on ne sait pas.
bool _isClosed(WidgetRef ref) {
  final session = ref.watch(activeCashSessionProvider);
  return session.hasValue && session.value == null;
}

/// Pourquoi compter le tiroir, avant la première vente du jour.
class _BeforeOpening extends ConsumerWidget {
  const _BeforeOpening();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sales = ref.watch(dailySummaryProvider).value?.saleCount;
    final canOpen = ref.watch(permissionsProvider).can(AppPermission.cashOpen);
    if (!_isClosed(ref) || sales != 0 || !canOpen) {
      return const SizedBox.shrink();
    }
    return Text(
      'Comptez l’argent du tiroir avant la première vente. Vous saurez ce '
      'soir s’il manque quelque chose.',
      style: AppTypography.body.copyWith(
        color: AppColors.of(context).textSecondary,
      ),
    );
  }
}

class _LowStock extends StatelessWidget {
  const _LowStock();

  @override
  Widget build(BuildContext context) => LowStockSection(
    onSeeStock: () => StatefulNavigationShell.of(
      context,
    ).goBranch(ShellBranch.inventory.index),
  );
}

class _RecentSales extends ConsumerWidget {
  const _RecentSales({this.ownOnly = false, this.compact = false});

  /// Seulement pour un opérateur limité à ses propres ventes.
  final bool ownOnly;

  /// Tablette : un chevron à la place de l'icône.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ownOnly && ref.watch(salesScopeProvider) == null) {
      return const SizedBox.shrink();
    }
    return RequirePermission(
      permission: AppPermission.salesViewOwn,
      child: RecentSalesSection(
        compact: compact,
        onSeeAll: () => StatefulNavigationShell.of(
          context,
        ).goBranch(ShellBranch.salesHistory.index),
      ),
    );
  }
}

/// Ce qui empêche les ventes de partir : envois refusés, ou pas de réseau.
/// Dans les deux cas, rien n'est perdu.
class _SyncNotice extends ConsumerWidget {
  const _SyncNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(isOnlineProvider).value ?? true;
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    if (!online) {
      return NoticeBanner(
        icon: AppIcons.cloudSlash,
        title: 'Pas de réseau',
        message:
            'Vos ventes sont gardées sur ce téléphone. Elles partiront toutes '
            'seules au retour de la connexion.'
            '${pending == 0 ? '' : ' $pending en attente.'}',
      );
    }
    if (ref.watch(syncOrchestratorProvider) is! SyncStatusError ||
        pending == 0) {
      return const SizedBox.shrink();
    }
    return NoticeBanner(
      tone: StatusTone.warning,
      title: pending == 1 ? '1 envoi en échec' : '$pending envois en échec',
      message: 'Ils sont gardés sur ce téléphone. Rien n’est perdu.',
      actionLabel: 'Réessayer',
      actionIcon: AppIcons.arrowsClockwise,
      onAction: () =>
          unawaited(ref.read(syncOrchestratorProvider.notifier).syncNow()),
    );
  }
}

/// Icône discrète tant que des opérations restent à envoyer, en ligne et sans
/// échec (D-10). Les autres cas ont leur bandeau.
class _PendingSync extends ConsumerWidget {
  const _PendingSync();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(isOnlineProvider).value ?? true;
    final pending = ref.watch(pendingSyncCountProvider).value ?? 0;
    final status = ref.watch(syncOrchestratorProvider);
    if (!online || pending == 0 || status is SyncStatusError) {
      return const SizedBox.shrink();
    }
    final label = status is SyncStatusSyncing
        ? 'Envoi en cours…'
        : '$pending en attente';
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Tooltip(
        message: label,
        triggerMode: TooltipTriggerMode.tap,
        excludeFromSemantics: true,
        child: Semantics(
          label: 'Synchronisation : $label',
          child: SizedBox(
            width: 28,
            height: AppSpacing.minTapTarget,
            child: Icon(
              AppIcons.arrowsClockwise,
              size: 22,
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
