// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'printing_di_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Fournit une implémentation unique de [PrinterRepository].
///
/// Retourne l'interface abstraite ; les consommateurs ne doivent pas dépendre
/// de l'implémentation concrète [PrinterService].

@ProviderFor(printerRepository)
final printerRepositoryProvider = PrinterRepositoryProvider._();

/// Fournit une implémentation unique de [PrinterRepository].
///
/// Retourne l'interface abstraite ; les consommateurs ne doivent pas dépendre
/// de l'implémentation concrète [PrinterService].

final class PrinterRepositoryProvider
    extends
        $FunctionalProvider<
          PrinterRepository,
          PrinterRepository,
          PrinterRepository
        >
    with $Provider<PrinterRepository> {
  /// Fournit une implémentation unique de [PrinterRepository].
  ///
  /// Retourne l'interface abstraite ; les consommateurs ne doivent pas dépendre
  /// de l'implémentation concrète [PrinterService].
  PrinterRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'printerRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$printerRepositoryHash();

  @$internal
  @override
  $ProviderElement<PrinterRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PrinterRepository create(Ref ref) {
    return printerRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PrinterRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PrinterRepository>(value),
    );
  }
}

String _$printerRepositoryHash() => r'12dc50495b14aa16f4be73503fba9626d3b6cd7b';

/// Fournit le stockage de l'imprimante mémorisée.

@ProviderFor(savedPrinterRepository)
final savedPrinterRepositoryProvider = SavedPrinterRepositoryProvider._();

/// Fournit le stockage de l'imprimante mémorisée.

final class SavedPrinterRepositoryProvider
    extends
        $FunctionalProvider<
          SavedPrinterRepository,
          SavedPrinterRepository,
          SavedPrinterRepository
        >
    with $Provider<SavedPrinterRepository> {
  /// Fournit le stockage de l'imprimante mémorisée.
  SavedPrinterRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedPrinterRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedPrinterRepositoryHash();

  @$internal
  @override
  $ProviderElement<SavedPrinterRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SavedPrinterRepository create(Ref ref) {
    return savedPrinterRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedPrinterRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedPrinterRepository>(value),
    );
  }
}

String _$savedPrinterRepositoryHash() =>
    r'08c1bdda2a17051fbc2c6312fed9fd6a36f68361';

/// Fournit la mémoire du dernier refus de l'autorisation Bluetooth.

@ProviderFor(bluetoothRefusalRepository)
final bluetoothRefusalRepositoryProvider =
    BluetoothRefusalRepositoryProvider._();

/// Fournit la mémoire du dernier refus de l'autorisation Bluetooth.

final class BluetoothRefusalRepositoryProvider
    extends
        $FunctionalProvider<
          BluetoothRefusalRepository,
          BluetoothRefusalRepository,
          BluetoothRefusalRepository
        >
    with $Provider<BluetoothRefusalRepository> {
  /// Fournit la mémoire du dernier refus de l'autorisation Bluetooth.
  BluetoothRefusalRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bluetoothRefusalRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bluetoothRefusalRepositoryHash();

  @$internal
  @override
  $ProviderElement<BluetoothRefusalRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BluetoothRefusalRepository create(Ref ref) {
    return bluetoothRefusalRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BluetoothRefusalRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BluetoothRefusalRepository>(value),
    );
  }
}

String _$bluetoothRefusalRepositoryHash() =>
    r'0c04ba978a9ee27d498f6681159f278474dd3c80';
