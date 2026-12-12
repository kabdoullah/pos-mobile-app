// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Membres actifs du miroir local.

@ProviderFor(activeMembers)
final activeMembersProvider = ActiveMembersProvider._();

/// Membres actifs du miroir local.

final class ActiveMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<StoreMember>>,
          List<StoreMember>,
          Stream<List<StoreMember>>
        >
    with
        $FutureModifier<List<StoreMember>>,
        $StreamProvider<List<StoreMember>> {
  /// Membres actifs du miroir local.
  ActiveMembersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeMembersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeMembersHash();

  @$internal
  @override
  $StreamProviderElement<List<StoreMember>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<StoreMember>> create(Ref ref) {
    return activeMembers(ref);
  }
}

String _$activeMembersHash() => r'b213d9885ef42621907cfa28b9ad549747de1ba2';

/// True s'il y a au moins deux membres actifs : le lien « Changer de
/// profil » n'apparaît que dans ce cas (boutique sans employé inchangée).

@ProviderFor(hasSeveralProfiles)
final hasSeveralProfilesProvider = HasSeveralProfilesProvider._();

/// True s'il y a au moins deux membres actifs : le lien « Changer de
/// profil » n'apparaît que dans ce cas (boutique sans employé inchangée).

final class HasSeveralProfilesProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// True s'il y a au moins deux membres actifs : le lien « Changer de
  /// profil » n'apparaît que dans ce cas (boutique sans employé inchangée).
  HasSeveralProfilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hasSeveralProfilesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hasSeveralProfilesHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return hasSeveralProfiles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$hasSeveralProfilesHash() =>
    r'670421bf085b38959f3f373d45c9fd6ff0b8fc0d';

/// Profils du sélecteur. Hors ligne, seuls ceux qui peuvent ouvrir leur
/// session sur ce téléphone sont disponibles : vérificateur local à jour,
/// ou ancien PIN du propriétaire, et moins de 7 jours sans contact pour un
/// employé (TD-9). Une activation demande le réseau.

@ProviderFor(profileChoices)
final profileChoicesProvider = ProfileChoicesProvider._();

/// Profils du sélecteur. Hors ligne, seuls ceux qui peuvent ouvrir leur
/// session sur ce téléphone sont disponibles : vérificateur local à jour,
/// ou ancien PIN du propriétaire, et moins de 7 jours sans contact pour un
/// employé (TD-9). Une activation demande le réseau.

final class ProfileChoicesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ProfileChoice>>,
          List<ProfileChoice>,
          FutureOr<List<ProfileChoice>>
        >
    with
        $FutureModifier<List<ProfileChoice>>,
        $FutureProvider<List<ProfileChoice>> {
  /// Profils du sélecteur. Hors ligne, seuls ceux qui peuvent ouvrir leur
  /// session sur ce téléphone sont disponibles : vérificateur local à jour,
  /// ou ancien PIN du propriétaire, et moins de 7 jours sans contact pour un
  /// employé (TD-9). Une activation demande le réseau.
  ProfileChoicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileChoicesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileChoicesHash();

  @$internal
  @override
  $FutureProviderElement<List<ProfileChoice>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProfileChoice>> create(Ref ref) {
    return profileChoices(ref);
  }
}

String _$profileChoicesHash() => r'5c443b2f3c1c1afa6ac9a65920b953e803d189d3';
