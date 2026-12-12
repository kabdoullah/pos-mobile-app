import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/network/refresh_interceptor.dart';
import '../../../../core/network/token_storage.dart';
import '../../../../core/session/roster.dart';
import '../../../../core/sync/device_sequence.dart';
import '../../../../database/app_database.dart';
import '../datasources/member_pin_verifier_storage.dart';
import '../models/auth_models.dart';

/// `ApplyRosterDelta` (phase 7a du backend) : applique les membres changés
/// sur cet appareil.
///
/// Pour chaque membre reçu : ligne du miroir remplacée ; désactivé ou PIN
/// changé ailleurs → vérificateur local effacé. Membre de l'appareil :
/// profil en cache mis à jour, session terminée s'il est désactivé ou si son
/// PIN a changé, permissions relues si son rôle a changé. La version n'est
/// enregistrée **qu'après** : c'est elle que `X-Roster-Version` annonce.
class RosterStoreImpl implements RosterStore {
  /// Crée le service.
  RosterStoreImpl({
    required AppDatabase db,
    required TokenStorage tokenStorage,
    required MemberPinVerifierStorage verifiers,
    required void Function(SessionEndReason reason) onSessionEnded,
  }) : _db = db,
       _tokens = tokenStorage,
       _verifiers = verifiers,
       _onSessionEnded = onSessionEnded,
       _sequence = DeviceSequence(db);

  final AppDatabase _db;
  final TokenStorage _tokens;
  final MemberPinVerifierStorage _verifiers;
  final void Function(SessionEndReason reason) _onSessionEnded;
  final DeviceSequence _sequence;

  @override
  Future<void> apply(RosterDelta delta) async {
    final deviceMember = await _deviceMember();
    SessionEndReason? reaction;

    for (final member in delta.members) {
      final previous = await (_db.select(
        _db.members,
      )..where((m) => m.id.equals(member.id))).getSingleOrNull();
      await _db.into(_db.members).insertOnConflictUpdate(_row(member));

      if (deviceMember == null || deviceMember.id != member.id) {
        final pinChanged =
            previous != null &&
            previous.credentialVersion != member.credentialVersion;
        // Rôle changé : ses permissions gardées pour le hors ligne sont
        // périmées ; sa prochaine session passe par le serveur.
        final roleChanged = previous != null && previous.role != member.role;
        if (!member.isActive || pinChanged || roleChanged) {
          await _verifiers.forget(member.id);
        }
        continue;
      }
      // Membre de l'appareil : comparé à son profil en cache, à jour après
      // un PIN changé sur ce téléphone (le miroir, lui, peut être en retard
      // et effacerait le vérificateur qui vient d'être enregistré).
      final cached = deviceMember;
      if (!member.isActive ||
          cached.credentialVersion != member.credentialVersion) {
        await _verifiers.forget(member.id);
        await _tokens.clearOperatorToken();
        reaction = SessionEndReason.operatorEnded;
      } else if (cached.role != member.role) {
        // Les permissions du nouveau rôle sont relues sur `/members/me`.
        reaction ??= SessionEndReason.permissionsChanged;
      }
      await _verifiers.writeDeviceMember(
        jsonEncode(
          cached
              .copyWith(
                displayName: member.displayName,
                role: member.role,
                credentialVersion: member.credentialVersion,
                pinSet: member.pinSet,
              )
              .toJson(),
        ),
      );
    }

    if (await _tokens.getDeviceId() case final deviceId?) {
      await _sequence.setRosterVersion(deviceId, delta.rosterVersion);
    }
    if (reaction != null) _onSessionEnded(reaction);
  }

  Future<MemberDto?> _deviceMember() async {
    final raw = await _verifiers.readDeviceMember();
    if (raw == null) return null;
    try {
      return MemberDto.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      return null;
    }
  }

  static MembersCompanion _row(RosterMember m) => MembersCompanion.insert(
    id: m.id,
    displayName: m.displayName,
    role: m.role,
    isActive: m.isActive,
    disabledReason: Value(m.disabledReason),
    credentialVersion: m.credentialVersion,
    pinSet: m.pinSet,
  );
}
