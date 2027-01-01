import '../entities/tour.dart';

/// Visites guidées déjà vues, gardées sur l'appareil pour chaque personne.
abstract class TourRepository {
  /// Visites déjà vues par [personId].
  Future<Set<Tour>> seenBy(String personId);

  /// Retient que [personId] a vu [tours], et rien d'autre.
  Future<void> saveSeen(String personId, Set<Tour> tours);
}
