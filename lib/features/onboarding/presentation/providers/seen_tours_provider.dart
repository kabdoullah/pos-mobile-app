import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/tour.dart';
import '../../providers/onboarding_di_providers.dart';

part 'seen_tours_provider.g.dart';

/// Personne qui tient l'appareil : le membre déverrouillé, ou le compte s'il
/// n'a pas encore d'équipe. `null` hors session.
@riverpod
String? tourPerson(Ref ref) => switch (ref.watch(authProvider).value) {
  AuthAuthenticated(:final user, :final member) => member?.id ?? user.id,
  _ => null,
};

/// Visites déjà vues par la personne qui tient l'appareil. Hors session, ou si
/// l'appareil ne sait pas répondre, toutes : aucune visite ne s'ouvre.
@Riverpod(keepAlive: true)
class SeenTours extends _$SeenTours {
  static final _logger = Logger();

  @override
  Future<Set<Tour>> build() async {
    final person = ref.watch(tourPersonProvider);
    if (person == null) return Tour.values.toSet();
    try {
      return await ref.read(tourRepositoryProvider).seenBy(person);
    } on Object catch (e) {
      _logger.w('[SeenTours] Unreadable: $e');
      return Tour.values.toSet();
    }
  }

  /// [tour] a été vue ou passée : elle ne s'ouvrira plus.
  Future<void> markSeen(Tour tour) async {
    final seen = state.value;
    if (seen != null) await _save({...seen, tour});
  }

  /// « Revoir les visites guidées » : chacune se rouvre avec son écran.
  Future<void> replayAll() => _save({});

  /// À l'écran tout de suite, puis sur l'appareil. Une écriture impossible ne
  /// gêne pas le travail : la visite reviendra au prochain lancement.
  Future<void> _save(Set<Tour> tours) async {
    final person = ref.read(tourPersonProvider);
    if (person == null) return;
    state = AsyncData(tours);
    try {
      await ref.read(tourRepositoryProvider).saveSeen(person, tours);
    } on Object catch (e) {
      _logger.w('[SeenTours] Not saved: $e');
    }
  }
}
