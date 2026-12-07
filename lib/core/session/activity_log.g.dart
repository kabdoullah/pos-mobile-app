// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_log.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Journal d'activité de l'appareil. Objet sans état : lu puis utilisé
/// aussitôt, il survit à la libération du provider.

@ProviderFor(activityLog)
final activityLogProvider = ActivityLogProvider._();

/// Journal d'activité de l'appareil. Objet sans état : lu puis utilisé
/// aussitôt, il survit à la libération du provider.

final class ActivityLogProvider
    extends $FunctionalProvider<ActivityLog, ActivityLog, ActivityLog>
    with $Provider<ActivityLog> {
  /// Journal d'activité de l'appareil. Objet sans état : lu puis utilisé
  /// aussitôt, il survit à la libération du provider.
  ActivityLogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityLogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activityLogHash();

  @$internal
  @override
  $ProviderElement<ActivityLog> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ActivityLog create(Ref ref) {
    return activityLog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ActivityLog value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ActivityLog>(value),
    );
  }
}

String _$activityLogHash() => r'4cbd3882ae75730275014b447e113dce3a900b2f';
