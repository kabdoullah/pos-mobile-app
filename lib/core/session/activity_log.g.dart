// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_log.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Journal d'activité de l'appareil.

@ProviderFor(activityLog)
final activityLogProvider = ActivityLogProvider._();

/// Journal d'activité de l'appareil.

final class ActivityLogProvider
    extends $FunctionalProvider<ActivityLog, ActivityLog, ActivityLog>
    with $Provider<ActivityLog> {
  /// Journal d'activité de l'appareil.
  ActivityLogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activityLogProvider',
        isAutoDispose: false,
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

String _$activityLogHash() => r'381a500ff2f1149a914567b703500fdf34620e96';
