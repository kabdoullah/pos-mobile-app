import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/network_providers.dart';
import '../data/activity_remote_datasource.dart';
import '../data/activity_repository_impl.dart';
import '../domain/repositories/activity_repository.dart';

part 'activity_di_providers.g.dart';

/// Dépôt du journal d'activité.
@riverpod
ActivityRepository activityRepository(Ref ref) => ActivityRepositoryImpl(
  remote: ActivityRemoteDataSource(ref.read(dioProvider)),
);
