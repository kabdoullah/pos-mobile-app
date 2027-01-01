import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/repositories/tour_repository_impl.dart';
import '../domain/repositories/tour_repository.dart';

part 'onboarding_di_providers.g.dart';

/// Visites guidées déjà vues, sur l'appareil.
@riverpod
TourRepository tourRepository(Ref ref) => TourRepositoryImpl();
