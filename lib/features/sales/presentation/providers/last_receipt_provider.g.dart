// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'last_receipt_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Dernière vente gardée sur ce téléphone, pour l'aperçu du reçu ; `null` s'il
/// n'y en a pas, ou si elle est d'un autre membre et que l'on ne voit que les
/// siennes.

@ProviderFor(lastReceipt)
final lastReceiptProvider = LastReceiptProvider._();

/// Dernière vente gardée sur ce téléphone, pour l'aperçu du reçu ; `null` s'il
/// n'y en a pas, ou si elle est d'un autre membre et que l'on ne voit que les
/// siennes.

final class LastReceiptProvider
    extends
        $FunctionalProvider<
          AsyncValue<SaleReceipt?>,
          SaleReceipt?,
          FutureOr<SaleReceipt?>
        >
    with $FutureModifier<SaleReceipt?>, $FutureProvider<SaleReceipt?> {
  /// Dernière vente gardée sur ce téléphone, pour l'aperçu du reçu ; `null` s'il
  /// n'y en a pas, ou si elle est d'un autre membre et que l'on ne voit que les
  /// siennes.
  LastReceiptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lastReceiptProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lastReceiptHash();

  @$internal
  @override
  $FutureProviderElement<SaleReceipt?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SaleReceipt?> create(Ref ref) {
    return lastReceipt(ref);
  }
}

String _$lastReceiptHash() => r'5eeaa6031113448d10a9ea095f4ff072dfa9c8e3';
