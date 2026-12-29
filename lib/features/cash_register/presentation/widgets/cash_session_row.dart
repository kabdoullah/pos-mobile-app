import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/index.dart';
import '../../../activity/presentation/providers/activity_providers.dart';
import '../../domain/entities/cash_session.dart';
import '../cash_session_labels.dart';
import 'discrepancy.dart';

/// Session dans l'historique, sous le titre de son jour : heures, fond ou
/// montant compté, et résultat.
class CashSessionRow extends StatelessWidget {
  /// Crée la ligne.
  const CashSessionRow({required this.session, super.key});

  /// Session.
  final CashSession session;

  @override
  Widget build(BuildContext context) {
    final closedAt = session.closedAt;
    final counted = session.countedAmount;
    final isOpen = session.status == CashSessionStatus.open || closedAt == null;
    return _Row(
      session: session,
      icon: isOpen ? AppIcons.money : AppIcons.lockSimple,
      title: isOpen
          ? 'Ouverte à '
                '${DateFormat.Hm('fr_FR').format(session.openedAt.toLocal())}'
          : sessionHoursLabel(session.openedAt, closedAt),
      subtitle: isOpen
          ? 'Fond ${formatAmount(session.openingAmount)}'
          : counted == null
          ? null
          : 'Compté ${formatAmount(counted)}',
      isShort: false,
    );
  }
}

/// Clôture rappelée sur « Ma caisse » : jour, montant compté et résultat.
class ClosureRow extends ConsumerWidget {
  /// Crée la ligne.
  const ClosureRow({required this.session, super.key});

  /// Session clôturée.
  final CashSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opener = session.openedByMemberId;
    final name = opener == null
        ? null
        : ref.watch(memberDisplayNameProvider(opener)).value;
    final counted = session.countedAmount;
    return _Row(
      session: session,
      icon: AppIcons.lockSimple,
      title: sessionDayLabel(session.openedAt),
      subtitle: [
        if (counted != null) formatFcfa(counted),
        if (name != null) 'par $name',
      ].join(', '),
      isShort: true,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.session,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isShort,
  });

  final CashSession session;
  final IconData icon;
  final String title;
  final String? subtitle;

  /// Résultat abrégé : « − 500 » au lieu de « Écart − 500 ».
  final bool isShort;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (label, color) = _result(colors);
    final result = Text(
      label,
      style: AppTypography.weight(
        AppTypography.meta,
        700,
      ).copyWith(color: color, fontFeatures: AppTypography.tabularFigures),
    );
    void open() =>
        context.push(Routes.cashSessionDetail.replaceFirst(':id', session.id));
    // Texte agrandi : le résultat passe sous les heures.
    if (context.hasLargeText) {
      return _StackedRow(
        title: title,
        subtitle: subtitle,
        result: result,
        onTap: open,
      );
    }
    return IconRow(
      leading: IconTile(icon, size: isShort ? 40 : 42),
      title: title,
      subtitle: subtitle,
      minHeight: isShort ? 62 : 66,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s12,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: DefaultTextStyle.merge(
              textAlign: TextAlign.end,
              child: result,
            ),
          ),
          ExcludeSemantics(
            child: Icon(
              AppIcons.caretRight,
              size: 18,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
      onTap: open,
    );
  }

  (String, Color) _result(AppColors colors) {
    final gap = session.discrepancyAmount;
    return switch (session) {
      CashSession(status: CashSessionStatus.open) => (
        'En cours',
        colors.textPrimary,
      ),
      CashSession(rejectionCode: _?) => ('Refusée', colors.error),
      CashSession(syncStatus: CashSyncStatus.pending) => (
        'En attente de synchro',
        colors.warning,
      ),
      _ when gap == null => ('Clôturée', colors.textPrimary),
      _ when gap == Decimal.zero => ('Équilibrée', colors.success),
      _ when isShort => (signedDiscrepancy(gap), colors.warning),
      _ when gap > Decimal.zero => (
        'Excédent ${signedDiscrepancy(gap)}',
        colors.warning,
      ),
      _ => ('Écart ${signedDiscrepancy(gap)}', colors.warning),
    };
  }
}

class _StackedRow extends StatelessWidget {
  const _StackedRow({
    required this.title,
    required this.subtitle,
    required this.result,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final subtitle = this.subtitle;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.bodyStrong.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              result,
            ],
          ),
        ),
      ),
    );
  }
}

/// Remboursements refusés par le serveur : l'argent est sorti, mais le montant
/// attendu ne le compte pas.
class RejectedRefundsNotice extends StatelessWidget {
  /// Crée le bandeau.
  const RejectedRefundsNotice(this.amount, {super.key});

  /// Total rendu et refusé.
  final Decimal amount;

  @override
  Widget build(BuildContext context) => NoticeBanner(
    tone: StatusTone.warning,
    title: 'Retour refusé',
    message: '${formatFcfa(amount)} rendus, non comptés dans le tiroir.',
  );
}
