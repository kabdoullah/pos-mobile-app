import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/network_providers.dart';
import '../../../database/database_provider.dart';
import '../data/datasources/members_remote_datasource.dart';
import '../data/repositories/members_repository_impl.dart';
import '../domain/repositories/members_repository.dart';

part 'members_di_providers.g.dart';

/// Dépôt des membres de la boutique.
@riverpod
MembersRepository membersRepository(Ref ref) {
  return MembersRepositoryImpl(
    remote: MembersRemoteDataSource(ref.read(dioProvider)),
    db: ref.read(databaseProvider),
  );
}
