import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../providers/subscription_providers.dart';

/// Paiement d'une formule par Wave, en quatre temps : combien, à quel
/// numéro, comment, puis la demande de validation (ADR-0017).
///
/// Aucun paiement automatique : le commerçant envoie l'argent depuis son
/// application Wave, puis l'équipe vérifie avant d'activer la formule.
class SubscriptionPaymentPage extends ConsumerStatefulWidget {
  /// Crée la page pour la formule [plan].
  const SubscriptionPaymentPage({required this.plan, super.key});

  /// Formule à payer.
  final PlanId plan;

  @override
  ConsumerState<SubscriptionPaymentPage> createState() =>
      _SubscriptionPaymentPageState();
}

class _SubscriptionPaymentPageState
    extends ConsumerState<SubscriptionPaymentPage> {
  final _phone = TextEditingController();
  final _reference = TextEditingController();
  late DateTime _paidOn = clock.now();
  File? _proof;
  String? _phoneError;
  bool _sent = false;

  /// Début du formulaire, montré quand l'envoi signale une erreur.
  final _formKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Un envoi précédent (succès ou erreur) ne doit pas s'afficher ici.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(paymentRequestSubmissionProvider.notifier).reset();
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = clock.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidOn,
      firstDate: now.subtract(const Duration(days: 31)),
      lastDate: now,
    );
    if (picked != null) setState(() => _paidOn = picked);
  }

  Future<void> _pickProof() async {
    final choice = await showImageSourceSheet(
      context,
      title: 'Capture du paiement Wave',
      canRemove: _proof != null,
    );
    if (!mounted || choice == null) return;
    setState(() => _proof = choice is File ? choice : null);
  }

  Future<void> _submit(PlanOffer offer) async {
    final phone = isValidMobilePhoneCi(_phone.text)
        ? toE164Ci(_phone.text)
        : null;
    if (phone == null) {
      setState(
        () => _phoneError =
            'Numéro Wave à 10 chiffres, commençant par 01, 05 ou 07.',
      );
      _showForm();
      return;
    }
    setState(() => _phoneError = null);
    final reference = _reference.text.trim();
    final ok = await ref
        .read(paymentRequestSubmissionProvider.notifier)
        .submit(
          PaymentRequestDraft(
            plan: offer.plan,
            amountFcfa: offer.price.toBigInt().toInt(),
            senderPhone: phone,
            paidOn: _paidOn,
            waveReference: reference.isEmpty ? null : reference,
            proofPath: _proof?.path,
          ),
        );
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
    } else {
      _showForm();
    }
  }

  /// Le bouton reste en bas de l'écran : l'erreur, plus haut, peut être hors
  /// de vue.
  void _showForm() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final form = _formKey.currentContext;
    if (form == null || !form.mounted) return;
    unawaited(
      Scrollable.ensureVisible(
        form,
        duration: AppMotion.of(form, AppAnimations.quick),
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(subscriptionCatalogProvider);
    final value = catalog.value;
    final offer = value?.offer(widget.plan);
    final receiver = value?.payment.receiverPhone;
    if (_sent && offer != null) return _SentView(offer: offer);

    final isOpen =
        offer != null &&
        receiver != null &&
        (value?.payment.available ?? false);
    final submission = ref.watch(paymentRequestSubmissionProvider);
    return ShellPage(
      branch: ShellBranch.settings,
      title: 'Payer ${widget.plan.label}',
      bottom: isOpen
          ? PrimaryButton(
              label: 'Envoyer ma demande',
              height: AppSpacing.buttonHeight,
              isLoading: submission.isLoading,
              loadingLabel: 'Envoi…',
              onPressed: () => unawaited(_submit(offer)),
            )
          : null,
      body: switch (catalog) {
        AsyncData() when isOpen => _content(
          offer,
          receiver,
          receiverName: value?.payment.receiverName,
          error: submission.error,
        ),
        AsyncData() => const EmptyState(
          icon: AppIcons.clock,
          title: 'Bientôt disponible',
          message: 'La souscription par Wave n’est pas encore ouverte.',
        ),
        AsyncError(:final error) => EmptyState(
          icon: AppIcons.warning,
          title: 'Paiement indisponible',
          message: subscriptionErrorMessage(error),
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(subscriptionCatalogProvider),
        ),
        _ => const Center(child: AppLoadingIndicator()),
      },
    );
  }

  Widget _content(
    PlanOffer offer,
    String receiver, {
    required String? receiverName,
    required Object? error,
  }) {
    final colors = AppColors.of(context);
    final steps = [
      'Ouvrez votre application Wave.',
      'Choisissez « Envoyer » et saisissez le numéro ci-dessus.',
      'Envoyez exactement ${formatFcfa(offer.price)}.',
      'Revenez ici et envoyez votre demande.',
    ];
    final date = SecondaryButton(
      label: 'Date : ${DateFormat('d MMM', 'fr_FR').format(_paidOn)}',
      icon: AppIcons.calendarBlank,
      height: 50,
      onPressed: _pickDate,
    );
    final proof = SecondaryButton(
      label: _proof == null ? 'Capture du reçu' : 'Capture ajoutée',
      icon: _proof == null ? AppIcons.camera : AppIcons.check,
      height: 50,
      onPressed: _pickProof,
    );

    // Une colonne, pas une liste paresseuse : le formulaire doit exister pour
    // qu'on puisse y défiler.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Montant à envoyer, ${offer.durationMonths} mois',
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    amountSpan(
                      offer.price,
                      AppTypography.figureQuantity.copyWith(
                        color: colors.textPrimary,
                        fontFeatures: AppTypography.tabularFigures,
                      ),
                    ),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          _ReceiverRow(phone: receiver, name: receiverName),
          const SizedBox(height: AppSpacing.s12),
          const SectionHeader('Comment payer'),
          for (final (index, step) in steps.indexed)
            _PaymentStep(number: index + 1, text: step),
          const SizedBox(height: AppSpacing.s12),
          SectionHeader('Votre demande de validation', key: _formKey),
          const SizedBox(height: AppSpacing.s12),
          if (error != null) ...[
            Semantics(
              liveRegion: true,
              child: NoticeBanner(
                tone: StatusTone.error,
                title: 'Demande non envoyée',
                message: subscriptionErrorMessage(error),
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          AppTextField(
            label: 'Numéro Wave utilisé pour payer',
            hint: '07 00 00 00 00',
            controller: _phone,
            keyboardType: TextInputType.phone,
            errorText: _phoneError,
            // 10 chiffres, espaces de lecture compris (« 07 00 00 00 00 »).
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9 ]')),
              LengthLimitingTextInputFormatter(14),
            ],
            onChanged: (_) {
              if (_phoneError != null) setState(() => _phoneError = null);
            },
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.s12),
          AppTextField(
            label: 'Référence (facultatif)',
            hint: 'Écrite sur le reçu Wave',
            controller: _reference,
            maxLength: 64,
            counterFrom: 50,
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: AppSpacing.s12),
          if (context.hasLargeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [date, proof],
            )
          else
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(child: date),
                Expanded(child: proof),
              ],
            ),
        ],
      ),
    );
  }
}

/// Numéro Wave de réception, à copier.
class _ReceiverRow extends StatelessWidget {
  const _ReceiverRow({required this.phone, this.name});

  final String phone;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final display = phone.startsWith('+225')
        ? formatPhoneCiDisplay(phone)
        : phone;
    return IconRow(
      leading: const IconTile(AppIcons.deviceMobile, size: 44),
      title: 'Numéro Wave de Ma Caisse',
      subtitle: name == null ? display : '$display\n$name',
      isStacked: context.hasLargeText,
      trailing: KeySurface(
        minHeight: 46,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: display));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Numéro copié')));
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Icon(
              AppIcons.copy,
              size: 20,
              color: AppColors.of(context).textPrimary,
            ),
            Text(
              'Copier',
              style: AppTypography.bodyStrong.copyWith(
                color: AppColors.of(context).textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Étape numérotée du paiement.
class _PaymentStep extends StatelessWidget {
  const _PaymentStep({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.body.copyWith(
      color: AppColors.of(context).textPrimary,
      fontFeatures: AppTypography.tabularFigures,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s12,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 18),
              child: Text('$number', style: AppTypography.weight(style, 800)),
            ),
            Expanded(child: Text(text, style: style)),
          ],
        ),
      ),
    );
  }
}

/// « Demande envoyée » : ce qui se passe ensuite.
class _SentView extends StatelessWidget {
  const _SentView({required this.offer});

  final PlanOffer offer;

  @override
  Widget build(BuildContext context) => ShellFrame(
    branch: ShellBranch.settings,
    child: Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: AppIcons.check,
          title: 'Demande envoyée',
          message:
              'Nous vérifions votre paiement de ${formatFcfa(offer.price)}. '
              'La formule ${offer.name} sera activée dès la vérification. '
              'Vous pouvez continuer à vendre normalement.',
          actionLabel: 'Terminé',
          onAction: () => popOnce<void>(context),
        ),
      ),
    ),
  );
}
