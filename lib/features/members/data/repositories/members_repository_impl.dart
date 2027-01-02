import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../database/app_database.dart';
import '../../domain/entities/store_member.dart';
import '../../domain/repositories/members_repository.dart';
import '../datasources/members_remote_datasource.dart';
import '../models/member_dtos.dart';

/// Implémentation de [MembersRepository] : API pour le propriétaire, table
/// drift `Members` (miroir tenu par les deltas `roster`) pour le choix du
/// profil.
class MembersRepositoryImpl implements MembersRepository {
  /// Crée le dépôt.
  MembersRepositoryImpl({
    required MembersRemoteDataSource remote,
    required AppDatabase db,
  }) : _remote = remote,
       _db = db;

  final MembersRemoteDataSource _remote;
  final AppDatabase _db;

  @override
  Stream<List<StoreMember>> watchActiveMembers() => (_db.select(
    _db.members,
  )..where((m) => m.isActive.equals(true))).watch().map(_sorted);

  @override
  Future<List<StoreMember>> localMembers() async =>
      _sorted(await _db.select(_db.members).get());

  /// Propriétaire d'abord, puis par nom.
  List<StoreMember> _sorted(List<Member> rows) => rows.map(_fromRow).toList()
    ..sort(
      (a, b) => a.isOwner != b.isOwner
          ? (a.isOwner ? -1 : 1)
          : a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );

  @override
  Future<StoreMember?> findLocal(String id) async {
    final row = await (_db.select(
      _db.members,
    )..where((m) => m.id.equals(id))).getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<void> recordPinSet(String id, {required int credentialVersion}) =>
      (_db.update(_db.members)..where((m) => m.id.equals(id))).write(
        MembersCompanion(
          pinSet: const Value(true),
          credentialVersion: Value(credentialVersion),
        ),
      );

  @override
  Future<List<StoreMember>> listMembers() => _guard(() async {
    final dtos = await _remote.listMembers();
    await _recordActivations(dtos);
    return dtos.map(_fromDto).toList();
  });

  @override
  Future<(StoreMember, ActivationCode)> createMember({
    required String displayName,
    required MemberRole role,
    required String stepUpToken,
  }) => _guard(() async {
    final dto = await _remote.createMember(
      MemberCreateDto(displayName: displayName, role: role.key),
      stepUpToken,
    );
    await _mirror(dto.member);
    return (
      _fromDto(dto.member),
      ActivationCode(
        memberId: dto.member.id,
        code: dto.activationCode,
        expiresAt: DateTime.parse(dto.expiresAt),
      ),
    );
  });

  @override
  Future<ActivationCode> resetPin(
    String memberId, {
    required String stepUpToken,
  }) => _guard(() async {
    final dto = await _remote.resetPin(memberId, stepUpToken);
    // Le PIN de l'employé est effacé : il devra s'activer de nouveau.
    await (_db.update(_db.members)..where((m) => m.id.equals(memberId))).write(
      const MembersCompanion(pinSet: Value(false)),
    );
    return ActivationCode(
      memberId: dto.memberId,
      code: dto.activationCode,
      expiresAt: DateTime.parse(dto.expiresAt),
    );
  });

  @override
  Future<StoreMember> updateMember(
    String memberId, {
    required String stepUpToken,
    String? displayName,
    MemberRole? role,
    bool? isActive,
  }) => _guard(() async {
    final dto = await _remote.updateMember(
      memberId,
      MemberUpdateDto(
        displayName: displayName,
        role: role?.key,
        isActive: isActive,
      ),
      stepUpToken,
    );
    await _mirror(dto);
    return _fromDto(dto);
  });

  /// Employés activés depuis un autre téléphone : le delta `roster` ne
  /// l'annonce pas. Seuls les membres encore « à activer » ici sont
  /// corrigés ; un rôle ou un PIN changé reste au delta, qui oublie aussi
  /// l'ancien vérificateur.
  Future<void> _recordActivations(List<MemberSummaryDto> dtos) async {
    final pending = {
      for (final member in await localMembers())
        if (!member.pinSet) member.id,
    };
    for (final dto in dtos) {
      if (dto.pinSet && pending.contains(dto.id)) {
        await recordPinSet(dto.id, credentialVersion: dto.credentialVersion);
      }
    }
  }

  /// Membre renvoyé par le serveur appliqué au miroir : le choix du profil
  /// est à jour sans attendre le prochain delta `roster`.
  Future<void> _mirror(MemberSummaryDto dto) => _db
      .into(_db.members)
      .insertOnConflictUpdate(
        MembersCompanion.insert(
          id: dto.id,
          displayName: dto.displayName,
          role: dto.role,
          isActive: dto.isActive,
          disabledReason: Value(dto.disabledReason),
          credentialVersion: dto.credentialVersion,
          pinSet: dto.pinSet,
        ),
      );

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      // Exception déjà convertie par un intercepteur : la garder.
      final wrapped = e.error;
      if (wrapped is NetworkException) throw wrapped;
      throw parseException(e);
    }
  }

  static StoreMember _fromDto(MemberSummaryDto dto) => StoreMember(
    id: dto.id,
    displayName: dto.displayName,
    role: MemberRole.fromKey(dto.role),
    isActive: dto.isActive,
    disabledReason: MemberDisabledReason.fromKey(dto.disabledReason),
    pinSet: dto.pinSet,
    credentialVersion: dto.credentialVersion,
    activatedAt: switch (dto.activatedAt) {
      final at? => DateTime.parse(at),
      null => null,
    },
  );

  static StoreMember _fromRow(Member row) => StoreMember(
    id: row.id,
    displayName: row.displayName,
    role: MemberRole.fromKey(row.role),
    isActive: row.isActive,
    disabledReason: MemberDisabledReason.fromKey(row.disabledReason),
    pinSet: row.pinSet,
    credentialVersion: row.credentialVersion,
  );
}
