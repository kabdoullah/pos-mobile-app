import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/subscription.dart';
import '../providers/subscription_providers.dart';
import '../widgets/plan_card.dart';

/// « Business, actif » : formule et statut, pour la ligne des Paramètres.
String subscriptionSummary(MySubscription subscription) {
  if (subscription.hasPendingRequest) return 'Paiement en vérification';
  return switch (subscription.status) {
    SubscriptionStatus.free => '${subscription.plan.label}, gratuit',
    SubscriptionStatus.pending => 'Paiement en vérification',
    SubscriptionStatus.active => '${subscription.plan.label}, actif',
    SubscriptionStatus.rejected => 'Demande refusée',
    SubscriptionStatus.expired => 'Formule expirée',
  };
}

/// « Mon abonnement » : au besoin un message (vérification, refus, formule
/// expirée), puis les formules, celle de la boutique d'abord. Prix et
/// contenus viennent du serveur (ADR-0017).
class SubscriptionPage extends ConsumerWidget {
  /// Crée la page.
  const SubscriptionPage({this.isPanel = false, super.key});

  /// Affichée à droite des Paramètres (tablette).
  final bool isPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscription =
        ref.watch(currentSubscriptionProvider).value ?? MySubscription.free;
    final catalog = ref.watch(subscriptionCatalogProvider);
    final margin = ShellPage.marginOf(context, isPanel: isPanel);

    Future<void> reload() async {
      ref.invalidate(subscriptionCatalogProvider);
      await ref.read(currentSubscriptionProvider.notifier).refresh();
    }

    return ShellPage(
      branch: ShellBranch.settings,
      title: 'Mon abonnement',
      isPanel: isPanel,
      body: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            margin,
            0,
            margin,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ..._notice(subscription, catalog.value),
            ...switch (catalog) {
              AsyncData(:final value) => _plans(context, value, subscription),
              AsyncError(:final error) => [
                NoticeBanner(
                  tone: StatusTone.error,
                  title: 'Formules indisponibles',
                  message: subscriptionErrorMessage(error),
                  actionLabel: 'Réessayer',
                  onAction: () => ref.invalidate(subscriptionCatalogProvider),
                ),
              ],
              _ => const [
                SkeletonBox(height: 220),
                SizedBox(height: AppSpacing.s12),
                SkeletonBox(height: 220),
              ],
            },
          ],
        ),
      ),
    );
  }

  /// Un seul message à la fois : demande en cours, refus, formule expirée, ou
  /// paiement pas encore ouvert.
  List<Widget> _notice(
    MySubscription subscription,
    SubscriptionCatalog? catalog,
  ) {
    final request = subscription.latestRequest;
    if (request != null && subscription.hasPendingRequest) {
      return [
        NoticeBanner(
          title: 'Paiement en vérification',
          message:
              'Nous vérifions votre transfert Wave de '
              '${formatFcfa(request.amount)}. La formule '
              '${request.plan.label} sera activée dès la vérification. Vous '
              'pouvez continuer à vendre normalement.',
        ),
        const SizedBox(height: 14),
        DefinitionRow(label: 'Formule demandée', value: request.plan.label),
        const SizedBox(height: 14),
        DefinitionRow(
          label: 'Date du paiement',
          value: DateFormat('d MMMM yyyy', 'fr_FR').format(request.paidOn),
        ),
        const SizedBox(height: 14),
      ];
    }
    final canPay = catalog?.payment.available ?? true;
    final notice = switch (subscription.status) {
      SubscriptionStatus.rejected when request != null => NoticeBanner(
        tone: StatusTone.error,
        title: 'Demande refusée',
        message:
            '${request.rejectionReason ?? 'Paiement non retrouvé'}. '
            'Vous pouvez envoyer une nouvelle demande.',
      ),
      // La date de fin n'est plus connue : le serveur ne la renvoie pas.
      SubscriptionStatus.expired => NoticeBanner(
        tone: StatusTone.warning,
        title: 'Formule expirée',
        message: switch (_expiredPlan(subscription)) {
          final plan? =>
            'Votre formule ${plan.label} a expiré. Vos ventes et vos données '
                'restent accessibles.',
          null =>
            'Votre formule a expiré. Vos ventes et vos données restent '
                'accessibles.',
        },
      ),
      _ => null,
    };
    return [
      if (notice != null) ...[notice, const SizedBox(height: AppSpacing.s12)],
      if (!canPay) ...const [
        NoticeBanner(
          title: 'Souscription bientôt disponible',
          message: 'Le paiement par Wave n’est pas encore ouvert.',
        ),
        SizedBox(height: AppSpacing.s12),
      ],
    ];
  }

  /// Formule terminée : celle du dernier paiement validé, si on la connaît.
  static PlanId? _expiredPlan(MySubscription subscription) =>
      switch (subscription.latestRequest) {
        PaymentRequest(status: PaymentRequestStatus.approved, :final plan) =>
          plan,
        _ => null,
      };

  List<Widget> _plans(
    BuildContext context,
    SubscriptionCatalog catalog,
    MySubscription subscription,
  ) {
    final current = subscription.plan;
    if (subscription.hasPendingRequest) {
      // Rien à choisir pendant la vérification : la formule en vigueur seule.
      final offer = catalog.offer(current);
      return [
        if (offer != null)
          PlanCard(offer: offer, subscription: subscription, isCurrent: true),
      ];
    }
    // Formule à mettre en avant : celle à renouveler ou à redemander, sinon la
    // suivante ; tout en haut, celle de la boutique.
    final wanted = switch (subscription.status) {
      SubscriptionStatus.expired => _expiredPlan(subscription),
      SubscriptionStatus.rejected => subscription.latestRequest?.plan,
      _ => null,
    };
    final isExpired =
        subscription.status == SubscriptionStatus.expired && wanted != null;
    final others = catalog.plans.where(
      (o) => o.plan != current && o.plan != wanted,
    );
    final above = others.where((o) => o.plan.index > current.index);
    final below = others.where((o) => o.plan.index < current.index);
    final wantedOffer = wanted == null || wanted == current
        ? null
        : catalog.offer(wanted);
    final currentOffer = catalog.offer(current);
    final ordered = [
      if (!isExpired) ?currentOffer,
      ?wantedOffer,
      ...above,
      ...below.toList().reversed,
      if (isExpired) ?currentOffer,
    ];
    final highlighted = wanted ?? above.firstOrNull?.plan ?? current;

    return [
      for (final offer in ordered)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
          child: PlanCard(
            offer: offer,
            subscription: subscription,
            isCurrent: offer.plan == current,
            isHighlighted: offer.plan == highlighted,
            actionLabel:
                offer.plan == PlanId.discovery || !catalog.payment.available
                ? null
                : _actionLabel(
                    offer,
                    isRenewal:
                        offer.plan == current ||
                        (isExpired && offer.plan == wanted),
                    isUpgrade:
                        wanted == null && offer.plan.index > current.index,
                  ),
            onAction: () => unawaited(
              context.push(Routes.subscriptionPayment, extra: offer.plan),
            ),
          ),
        ),
    ];
  }

  static String _actionLabel(
    PlanOffer offer, {
    required bool isRenewal,
    required bool isUpgrade,
  }) => isRenewal
      ? 'Renouveler ${offer.name}'
      : isUpgrade
      ? 'Passer à ${offer.name}'
      : 'Choisir ${offer.name}';
}
