import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/network_providers.dart';
import '../data/datasources/devices_remote_datasource.dart';
import '../data/repositories/device_repository_impl.dart';
import '../domain/repositories/device_repository.dart';

part 'devices_di_providers.g.dart';

/// Dépôt des appareils enregistrés de la boutique.
@riverpod
DeviceRepository deviceRepository(Ref ref) {
  return DeviceRepositoryImpl(
    remote: DevicesRemoteDataSource(ref.read(dioProvider)),
  );
}
