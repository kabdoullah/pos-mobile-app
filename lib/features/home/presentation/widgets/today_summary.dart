import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../../sales/domain/repositories/sales_repository.dart';
import '../providers/home_providers.dart';
import 'hourly_bars.dart';

/// Taille du résumé, selon la place : montant et hauteur du graphique.
enum SummarySize {
  /// Téléphone.
  regular(amount: 52, chart: 64),

  /// Téléphone en paysage.
  short(amount: 44, chart: 60),

  /// Tablette en paysage.
  large(amount: 68, chart: 150),

  /// Tablette en portrait : plus de hauteur.
  tall(amount: 68, chart: 190);

  const SummarySize({required this.amount, required this.chart});

  /// Corps du montant.
  final double amount;

  /// Hauteur de la plus grande barre.
  final double chart;
}

/// Chiffre d'affaires du jour, seul grand montant de l'accueil : écart avec
/// hier à la même heure, puis ventes heure par heure.
class TodaySummary extends ConsumerWidget {
  /// Crée le résumé.
  const TodaySummary({this.size = SummarySize.regular, super.key});

  /// Taille du montant et du graphique.
  final SummarySize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dailySummaryProvider);
    final stats = summary.value;
    if (stats == null) return _Pending(summary: summary, size: size);

    const title = _Caption('Chiffre d’affaires');
    if (stats.saleCount == 0) {
      final yesterday = ref.watch(yesterdayAtSameTimeProvider).value?.amount;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          const _NoSaleYet(),
          // Un repère plutôt qu'un zéro : ce que la boutique avait fait hier
          // à cette heure-ci.
          if (yesterday != null && yesterday > Decimal.zero)
            _Detail('Hier à la même heure : ${formatFcfa(yesterday)}'),
        ],
      );
    }
    final hourly = ref.watch(todayHourlySalesProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title,
        _HeroAmount(amount: stats.totalAmount, fontSize: size.amount),
        // Sans cette précision, le montant ne serait pas la somme des ventes.
        if (stats.refundTotal > Decimal.zero)
          _Detail('net de ${formatFcfa(stats.refundTotal)} remboursés'),
        _VersusYesterday(todayGross: stats.totalAmount + stats.refundTotal),
        if (hourly != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: HourlyBars(hourly: hourly, height: size.chart),
          ),
      ],
    );
  }
}

/// « Mes ventes du jour » (caissier, TD-6) : son montant et son nombre de
/// ventes, sans bénéfice, comparaison ni ventes des autres.
class MyDaySummary extends ConsumerWidget {
  /// Crée le résumé.
  const MyDaySummary({this.size = SummarySize.regular, super.key});

  /// Taille du montant.
  final SummarySize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dailySummaryProvider);
    final stats = summary.value;
    if (stats == null) return _Pending(summary: summary, size: size);

    final last = ref.watch(recentSalesProvider).value?.firstOrNull;
    final count = stats.saleCount == 1
        ? '1 vente'
        : '${stats.saleCount} ventes';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Caption('Mes ventes du jour'),
        if (stats.saleCount == 0)
          const _NoSaleYet()
        else ...[
          _HeroAmount(amount: stats.totalAmount, fontSize: size.amount),
          Text(
            last == null
                ? count
                : '$count, dernière vente à '
                      '${DateFormat.Hm('fr_FR').format(last.createdAt.toLocal())}',
            style: AppTypography.meta.copyWith(
              color: AppColors.of(context).textPrimary,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ],
      ],
    );
  }
}

/// Bénéfice estimé, nombre de ventes et panier moyen, sur une ligne. Absent
/// sans vente : trois zéros n'apprendraient rien.
class DayFigures extends ConsumerWidget {
  /// Crée la ligne.
  const DayFigures({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dailySummaryProvider).value;
    if (stats == null || stats.saleCount == 0) return const SizedBox.shrink();
    final margin = ref.watch(todayMarginSummaryProvider).value;
    final average = averageBasket(stats);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FigureRow(
          figures: [
            (
              label: 'Bénéfice estimé',
              value: margin == null ? '—' : formatAmount(margin.margin),
              money: margin != null,
            ),
            (label: 'Ventes', value: '${stats.saleCount}', money: false),
            (
              label: 'Panier moyen',
              value: average == null ? '—' : formatAmount(average),
              money: average != null,
            ),
          ],
        ),
        if (margin?.hasUnknownCost ?? false)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              'Bénéfice partiel : des produits n’ont pas de prix d’achat.',
              style: AppTypography.metaRegular.copyWith(
                color: AppColors.of(context).textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

typedef _Figure = ({String label, String value, bool money});

class _FigureRow extends StatelessWidget {
  const _FigureRow({required this.figures});

  final List<_Figure> figures;

  @override
  Widget build(BuildContext context) {
    // Très grande police : trois colonnes deviendraient illisibles.
    if (context.hasLargeText) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [for (final figure in figures) _FigureCell(figure)],
      );
    }
    final border = BorderSide(color: AppColors.of(context).border);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          for (final (index, figure) in figures.indexed)
            Expanded(
              // Le premier libellé est le plus long.
              flex: index == 0 ? 5 : 4,
              child: index == 0
                  ? _FigureCell(figure)
                  : DecoratedBox(
                      decoration: BoxDecoration(border: Border(left: border)),
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.s12),
                        child: _FigureCell(figure),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

class _FigureCell extends StatelessWidget {
  const _FigureCell(this.figure);

  final _Figure figure;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // L'unité, absente de la ligne pour gagner de la place, est lue.
    return Semantics(
      label: '${figure.label} : ${figure.value}${figure.money ? ' FCFA' : ''}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              figure.label,
              style: AppTypography.metaRegular.copyWith(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              figure.value,
              style: AppTypography.figureSmall.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: AppTypography.weight(
        AppTypography.body,
        600,
      ).copyWith(color: AppColors.of(context).textSecondary),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.body.copyWith(
      color: AppColors.of(context).textSecondary,
      fontFeatures: AppTypography.tabularFigures,
    ),
  );
}

/// Début de journée : une phrase plutôt qu'un « 0 FCFA » en grand.
class _NoSaleYet extends StatelessWidget {
  const _NoSaleYet();

  @override
  Widget build(BuildContext context) => Text(
    'Pas encore de vente',
    style: AppTypography.entryTitle.copyWith(
      color: AppColors.of(context).textPrimary,
    ),
  );
}

/// Le grand montant ; l'unité est deux fois plus petite. Un très gros montant
/// rétrécit au lieu d'être coupé.
class _HeroAmount extends StatelessWidget {
  const _HeroAmount({required this.amount, required this.fontSize});

  final Decimal amount;
  final double fontSize;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text.rich(
      TextSpan(
        text: formatAmount(amount),
        style: AppTypography.figureDisplay.copyWith(
          fontSize: fontSize,
          color: AppColors.of(context).textPrimary,
        ),
        children: [
          TextSpan(
            text: ' FCFA',
            style: AppTypography.weight(
              AppTypography.body,
              700,
            ).copyWith(fontSize: fontSize / 2),
          ),
        ],
      ),
      maxLines: 1,
      softWrap: false,
    ),
  );
}

/// Écart du chiffre d'affaires brut avec celui d'hier à la même heure. Une
/// baisse reste neutre : ce n'est pas une erreur. Rien sans vente hier à
/// cette heure.
class _VersusYesterday extends ConsumerWidget {
  const _VersusYesterday({required this.todayGross});

  /// Ventes brutes du jour (avant remboursements), comme la référence.
  final Decimal todayGross;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reference = ref.watch(yesterdayAtSameTimeProvider).value;
    if (reference == null) return const SizedBox.shrink();
    final change = percentChange(todayGross, reference.amount);
    if (change == null) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final time = DateFormat.Hm('fr_FR').format(reference.at);
    return Row(
      children: [
        if (change != 0) ...[
          ExcludeSemantics(
            child: Icon(
              change > 0 ? AppIcons.caretUp : AppIcons.caretDown,
              size: 16,
              color: change > 0 ? colors.success : colors.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            switch (change) {
              0 => 'Autant qu’hier à $time',
              > 0 => '$change % de plus qu’hier à $time',
              _ => '${-change} % de moins qu’hier à $time',
            },
            style: AppTypography.meta.copyWith(
              color: colors.textPrimary,
              fontFeatures: AppTypography.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

/// Résumé pas encore lu, ou illisible. L'erreur reste locale : la vente et la
/// caisse fonctionnent.
class _Pending extends ConsumerWidget {
  const _Pending({required this.summary, required this.size});

  final AsyncValue<DailyStats> summary;
  final SummarySize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (summary.hasError) {
      return NoticeBanner(
        title: 'Résumé du jour indisponible',
        message: 'Vos ventes sont bien enregistrées.',
        actionLabel: 'Réessayer',
        actionIcon: AppIcons.arrowsClockwise,
        onAction: () => ref.invalidate(dailySummaryProvider),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        const SkeletonBox(width: 130, height: 18),
        SkeletonBox(width: 250, height: size.amount, radius: 10),
        const SkeletonBox(width: 210, height: 16),
        SkeletonBox(height: size.chart + 22, radius: 10),
      ],
    );
  }
}
