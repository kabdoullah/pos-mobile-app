import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/tour.dart';
import '../../domain/repositories/tour_repository.dart';

/// [TourRepository] dans les préférences de l'appareil : pas sensible, et
/// gardé à la déconnexion. Une autre personne ne l'hérite pas.
class TourRepositoryImpl implements TourRepository {
  /// Crée le dépôt.
  TourRepositoryImpl({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static String _key(String personId) => 'tours_seen_$personId';

  @override
  Future<Set<Tour>> seenBy(String personId) async {
    final names = await _prefs.getStringList(_key(personId)) ?? const [];
    return {
      for (final tour in Tour.values)
        if (names.contains(tour.name)) tour,
    };
  }

  @override
  Future<void> saveSeen(String personId, Set<Tour> tours) => _prefs
      .setStringList(_key(personId), [for (final tour in tours) tour.name]);
}
