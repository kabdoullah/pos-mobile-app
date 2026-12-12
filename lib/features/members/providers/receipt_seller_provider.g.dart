// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receipt_seller_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Nom « Vendeur : … » du reçu d'une vente faite par [memberId] : le nom de
/// l'employé auteur (miroir local, donc hors ligne aussi) ; pour le
/// propriétaire, une vente sans auteur ou un membre inconnu, le nom du
/// vendeur des réglages. Null : ligne absente.
///
/// Seul point de choix du nom : ticket imprimé et texte WhatsApp le
/// partagent.

@ProviderFor(receiptSellerName)
final receiptSellerNameProvider = ReceiptSellerNameFamily._();

/// Nom « Vendeur : … » du reçu d'une vente faite par [memberId] : le nom de
/// l'employé auteur (miroir local, donc hors ligne aussi) ; pour le
/// propriétaire, une vente sans auteur ou un membre inconnu, le nom du
/// vendeur des réglages. Null : ligne absente.
///
/// Seul point de choix du nom : ticket imprimé et texte WhatsApp le
/// partagent.

final class ReceiptSellerNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// Nom « Vendeur : … » du reçu d'une vente faite par [memberId] : le nom de
  /// l'employé auteur (miroir local, donc hors ligne aussi) ; pour le
  /// propriétaire, une vente sans auteur ou un membre inconnu, le nom du
  /// vendeur des réglages. Null : ligne absente.
  ///
  /// Seul point de choix du nom : ticket imprimé et texte WhatsApp le
  /// partagent.
  ReceiptSellerNameProvider._({
    required ReceiptSellerNameFamily super.from,
    required String? super.argument,
  }) : super(
         retry: null,
         name: r'receiptSellerNameProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$receiptSellerNameHash();

  @override
  String toString() {
    return r'receiptSellerNameProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    final argument = this.argument as String?;
    return receiptSellerName(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ReceiptSellerNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$receiptSellerNameHash() => r'a2bcad44f7d24a303182957e6a0dd9fea1d58aba';

/// Nom « Vendeur : … » du reçu d'une vente faite par [memberId] : le nom de
/// l'employé auteur (miroir local, donc hors ligne aussi) ; pour le
/// propriétaire, une vente sans auteur ou un membre inconnu, le nom du
/// vendeur des réglages. Null : ligne absente.
///
/// Seul point de choix du nom : ticket imprimé et texte WhatsApp le
/// partagent.

final class ReceiptSellerNameFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, String?> {
  ReceiptSellerNameFamily._()
    : super(
        retry: null,
        name: r'receiptSellerNameProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Nom « Vendeur : … » du reçu d'une vente faite par [memberId] : le nom de
  /// l'employé auteur (miroir local, donc hors ligne aussi) ; pour le
  /// propriétaire, une vente sans auteur ou un membre inconnu, le nom du
  /// vendeur des réglages. Null : ligne absente.
  ///
  /// Seul point de choix du nom : ticket imprimé et texte WhatsApp le
  /// partagent.

  ReceiptSellerNameProvider call(String? memberId) =>
      ReceiptSellerNameProvider._(argument: memberId, from: this);

  @override
  String toString() => r'receiptSellerNameProvider';
}
