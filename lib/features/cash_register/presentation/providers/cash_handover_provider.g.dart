// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cash_handover_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Passation de caisse au changement d'opérateur (TD-5) : proposée, jamais
/// imposée. L'écart d'une session est imputé à celui qui l'a ouverte ; quand
/// un autre membre reprend une caisse ouverte sans la clôturer, l'événement
/// `cash_handover_skipped` le signale au propriétaire.
///
/// L'état est la passation à proposer au membre qui vient de déverrouiller
/// (feuille ouverte par le shell), null sinon. Les décisions sont gardées en
/// mémoire pour ne pas reposer la question au même membre pour la même
/// session.

@ProviderFor(CashHandover)
final cashHandoverProvider = CashHandoverProvider._();

/// Passation de caisse au changement d'opérateur (TD-5) : proposée, jamais
/// imposée. L'écart d'une session est imputé à celui qui l'a ouverte ; quand
/// un autre membre reprend une caisse ouverte sans la clôturer, l'événement
/// `cash_handover_skipped` le signale au propriétaire.
///
/// L'état est la passation à proposer au membre qui vient de déverrouiller
/// (feuille ouverte par le shell), null sinon. Les décisions sont gardées en
/// mémoire pour ne pas reposer la question au même membre pour la même
/// session.
final class CashHandoverProvider
    extends $NotifierProvider<CashHandover, HandoverProposal?> {
  /// Passation de caisse au changement d'opérateur (TD-5) : proposée, jamais
  /// imposée. L'écart d'une session est imputé à celui qui l'a ouverte ; quand
  /// un autre membre reprend une caisse ouverte sans la clôturer, l'événement
  /// `cash_handover_skipped` le signale au propriétaire.
  ///
  /// L'état est la passation à proposer au membre qui vient de déverrouiller
  /// (feuille ouverte par le shell), null sinon. Les décisions sont gardées en
  /// mémoire pour ne pas reposer la question au même membre pour la même
  /// session.
  CashHandoverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cashHandoverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cashHandoverHash();

  @$internal
  @override
  CashHandover create() => CashHandover();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HandoverProposal? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HandoverProposal?>(value),
    );
  }
}

String _$cashHandoverHash() => r'40e2da3f20756fa025f09af6413365f021343340';

/// Passation de caisse au changement d'opérateur (TD-5) : proposée, jamais
/// imposée. L'écart d'une session est imputé à celui qui l'a ouverte ; quand
/// un autre membre reprend une caisse ouverte sans la clôturer, l'événement
/// `cash_handover_skipped` le signale au propriétaire.
///
/// L'état est la passation à proposer au membre qui vient de déverrouiller
/// (feuille ouverte par le shell), null sinon. Les décisions sont gardées en
/// mémoire pour ne pas reposer la question au même membre pour la même
/// session.

abstract class _$CashHandover extends $Notifier<HandoverProposal?> {
  HandoverProposal? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HandoverProposal?, HandoverProposal?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HandoverProposal?, HandoverProposal?>,
              HandoverProposal?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
