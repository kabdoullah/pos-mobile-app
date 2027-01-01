import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';

import '../../../../core/device/device_descriptor.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/session_refresher.dart';
import '../../../../core/storage/pin_storage.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../../../core/time/monotonic_clock.dart';
import '../../domain/entities/member.dart';
import '../../domain/entities/permission.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/entities/support_contact.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/pin_lockout_schedule.dart';
import '../../domain/usecases/pin_policy.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/member_pin_verifier_storage.dart';
import '../models/auth_models.dart';

/// Implémentation concrète de [AuthRepository].
class AuthRepositoryImpl implements AuthRepository {
  /// Crée un AuthRepositoryImpl.
  AuthRepositoryImpl({
    required this.dataSource,
    required this.tokenStorage,
    required this.pinStorage,
    required this.sessionRefresher,
    required this.deviceDescriptor,
    required this.verifiers,
    required this.monotonicClock,
    Future<bool> Function()? isOfflineTooLong,
    this.onPinLocked,
  }) : isOfflineTooLong = isOfflineTooLong ?? _never;

  /// Vérificateurs locaux des PIN de membre, leur barème et le membre en
  /// cache.
  final MemberPinVerifierStorage verifiers;

  /// Horloge monotone du barème hors ligne.
  final MonotonicClock monotonicClock;

  /// True si l'appareil est hors ligne depuis plus de 7 jours (TD-9).
  final Future<bool> Function() isOfflineTooLong;

  static Future<bool> _never() async => false;

  /// Appelé quand le PIN d'un membre se bloque hors ligne (attente ou
  /// blocage) : événement `pin_locked` (phase 9). Un échec est ignoré.
  final Future<void> Function(String memberId)? onPinLocked;

  /// Data source distante.
  final AuthRemoteDataSource dataSource;

  /// Stockage sécurisé des tokens.
  final SecureTokenStorage tokenStorage;

  /// Stockage du PIN.
  final PinStorage pinStorage;

  /// Seul point de renouvellement de la session.
  final SessionRefresher sessionRefresher;

  /// Description de cet appareil, envoyée au login pour l'enregistrer.
  final Future<DeviceDescriptor> Function() deviceDescriptor;

  @override
  Future<User> register({
    required String phoneNumber,
    required String password,
    required String email,
  }) async {
    try {
      final registerRes = await dataSource.register(
        RegisterRequestDto(
          phoneNumber: phoneNumber,
          password: password,
          email: email,
        ),
      );

      // Connexion automatique après l'inscription.
      await _signIn(phoneNumber: phoneNumber, password: password);

      final userId = await tokenStorage.getUserId() ?? registerRes.userId;
      // Persisté : si l'app est fermée avant la configuration de la boutique,
      // le prochain lancement y revient au lieu de passer au PIN.
      await tokenStorage.saveStoreSetupPending(userId);
      // Accueil « boutique prête » + tutoriel après le PIN : seulement pour
      // une inscription, pas pour une connexion sur un nouvel appareil.
      await tokenStorage.saveWelcomePending(userId);
      return User(
        id: userId,
        phoneNumber: phoneNumber,
        email: email,
        storeId: await tokenStorage.getStoreId(),
      );
    } on DioException catch (e) {
      throw _parseException(e);
    }
  }

  @override
  Future<User> login({
    required String phoneNumber,
    required String password,
  }) async {
    try {
      await _signIn(phoneNumber: phoneNumber, password: password);

      final userId = await tokenStorage.getUserId();
      if (userId == null) {
        throw Exception('Login failed: user ID missing from token');
      }
      return User(
        id: userId,
        phoneNumber: phoneNumber,
        storeId: await tokenStorage.getStoreId(),
      );
    } on DioException catch (e) {
      throw _parseException(e);
    }
  }

  /// Connexion avec l'objet `device` : cette installation devient un appareil
  /// enregistré de la boutique (secret rotatif). Une réponse sans secret
  /// (serveur antérieur à la phase 3) garde une session historique.
  Future<void> _signIn({
    required String phoneNumber,
    required String password,
  }) async {
    final tokenRes = await dataSource.login(
      LoginRequestDto(
        phoneNumber: phoneNumber,
        password: password,
        device: (await deviceDescriptor()).toJson(),
      ),
    );
    final deviceId = tokenRes.deviceId;
    final deviceRefresh = tokenRes.deviceRefresh;
    final refreshToken = tokenRes.refreshToken;
    if (deviceId != null && deviceRefresh != null) {
      await tokenStorage.saveDeviceSession(
        accessToken: tokenRes.accessToken,
        deviceId: deviceId,
        deviceRefresh: deviceRefresh,
      );
    } else if (refreshToken != null) {
      await tokenStorage.saveTokens(
        accessToken: tokenRes.accessToken,
        refreshToken: refreshToken,
      );
    } else {
      throw ApiException(
        statusCode: 500,
        code: 'INVALID_LOGIN_RESPONSE',
        detail: 'Réponse serveur invalide.',
      );
    }
    // Absente avec un ancien serveur, ou si le propriétaire a déjà un PIN :
    // celle d'une connexion précédente ne vaut plus.
    final firstPinToken = tokenRes.firstPinToken;
    await (firstPinToken == null
        ? tokenStorage.clearFirstPinToken()
        : tokenStorage.saveFirstPinToken(firstPinToken));
    await tokenStorage.savePhone(phoneNumber);
  }

  @override
  Future<void> setupPin(String pin) async {
    await pinStorage.savePinHash(pin);
  }

  @override
  Future<void> verifyPin(String pin) async {
    final bool isCorrect;
    try {
      isCorrect = await pinStorage.verifyPin(pin);
    } on PinLockedException catch (e) {
      throw PinLocked(until: e.lockedUntil);
    }
    if (isCorrect) return;

    // Cet échec a pu déclencher le blocage.
    final until = await pinStorage.lockedUntil();
    if (until != null) throw PinLocked(until: until);
    final attempts = await pinStorage.getPinAttempts();
    throw WrongPin(remainingAttempts: PinStorage.maxAttempts - attempts);
  }

  @override
  Future<DateTime?> pinLockedUntil() => pinStorage.lockedUntil();

  @override
  Future<Member?> cachedMember() async {
    final raw = await verifiers.readDeviceMember();
    if (raw == null) return null;
    try {
      return _toMember(
        MemberDto.fromJson(jsonDecode(raw) as Map<String, dynamic>),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<Member> fetchMember() async {
    try {
      return await _remember(await dataSource.getMyMember());
    } on DioException catch (e) {
      throw _networkError(e);
    }
  }

  @override
  Future<Member> openOperatorSession(Member member, String pin) async {
    // Un jeton d'opérateur périmé ferait refuser l'appel lui-même
    // (OPERATOR_SESSION_EXPIRED) : la nouvelle session le remplace.
    await tokenStorage.clearOperatorToken();
    final OperatorTokenDto response;
    try {
      response = await dataSource.openOperatorSession(
        OperatorLoginRequestDto(memberId: member.id, pin: pin),
      );
    } on DioException catch (e) {
      final error = _networkError(e);
      if (error is ConnectionException) return _openOffline(member, pin);
      throw switch (error) {
        PinInvalidException(:final retryAfter) => WrongPin(
          retryAfter: retryAfter,
        ),
        PinWaitException(:final retryAfter) => PinLocked(
          until: clock.now().add(retryAfter),
        ),
        PinBlockedException() => const PinBlocked(),
        final other => other,
      };
    }
    return _openedOnline(response, pin);
  }

  /// Hors ligne : le vérificateur local (même `credential_version`) et le
  /// barème local, décompté avec l'horloge monotone. PIN reconnu : session
  /// locale, sans jeton d'opérateur (les requêtes partiront avec le jeton de
  /// l'appareil).
  Future<Member> _openOffline(Member member, String pin) async {
    // TD-9 : au-delà de 7 jours sans contact, seul le propriétaire ouvre
    // hors ligne. Vérifié avant le PIN : aucun essai n'est compté.
    if (!member.isOwner && await isOfflineTooLong()) {
      throw const OfflineTooLong();
    }
    final now = await monotonicClock.elapsed();
    final check = (await verifiers.readLockout(member.id)).remaining(now);
    var lockout = check.state;
    if (lockout.isBlocked) throw const PinBlocked();
    if (check.wait > Duration.zero) {
      // Réarmée après un redémarrage : à mémoriser.
      await verifiers.writeLockout(member.id, lockout);
      throw PinLocked(until: clock.now().add(check.wait));
    }
    final result = await verifiers.check(
      member.id,
      pin,
      credentialVersion: member.credentialVersion,
    );
    switch (result) {
      case VerifierCheck.unavailable:
        throw const PinNeedsNetwork();
      case VerifierCheck.match:
        await verifiers.writeLockout(member.id, lockout.succeeded());
        // Profil gardé à la dernière session en ligne (permissions) ; il
        // devient le membre de l'appareil, comme en ligne.
        final profile = await verifiers.readProfile(member.id);
        if (profile == null) return member;
        await verifiers.writeDeviceMember(profile);
        return _toMember(
          MemberDto.fromJson(jsonDecode(profile) as Map<String, dynamic>),
        );
      case VerifierCheck.mismatch:
        lockout = lockout.failed(now: now);
        await verifiers.writeLockout(member.id, lockout);
        if (lockout.isBlocked || lockout.lockFor > Duration.zero) {
          await _notifyPinLocked(member.id);
        }
        if (lockout.isBlocked) throw const PinBlocked();
        throw WrongPin(
          retryAfter: lockout.lockFor == Duration.zero ? null : lockout.lockFor,
        );
    }
  }

  @override
  Future<bool> canCreateFirstPin() async =>
      await tokenStorage.getFirstPinToken() != null;

  @override
  Future<Member> setNewPin(String pin, {String? stepUpToken}) async {
    final firstPinToken = await tokenStorage.getFirstPinToken();
    if (stepUpToken == null && firstPinToken == null) {
      throw StepUpRequiredException(detail: 'Step-up authentication required.');
    }
    await tokenStorage.clearOperatorToken();
    // L'autorisation n'est donnée qu'à un propriétaire sans PIN, et effacée
    // dès qu'un PIN est connu ([_remember]).
    final replaces =
        firstPinToken == null && ((await cachedMember())?.pinSet ?? false);
    final OperatorTokenDto response;
    try {
      response = replaces
          ? await dataSource.changePin(
              PinChangeRequestDto(newPin: pin),
              stepUpToken!,
            )
          : await dataSource.initializePin(
              PinInitializeRequestDto(pin: pin),
              firstPinToken: firstPinToken,
              stepUpToken: stepUpToken,
            );
    } on DioException catch (e) {
      final error = _networkError(e);
      // Expirée, refusée, ou PIN déjà choisi ailleurs : plus d'usage.
      if (error is StepUpRequiredException || error is ConflictException) {
        await tokenStorage.clearFirstPinToken();
      }
      throw switch (error) {
        PinTooWeakException(:final reason) => PinTooWeak(
          PinWeakness.fromReason(reason),
        ),
        final other => other,
      };
    }
    return _openedOnline(response, pin);
  }

  @override
  Future<Member> changePin(String pin, {required String stepUpToken}) async {
    // Le jeton d'opérateur reste en place : c'est lui que le mot de passe a
    // confirmé, et un échec ne doit pas fermer la session en cours.
    final OperatorTokenDto response;
    try {
      response = await dataSource.changePin(
        PinChangeRequestDto(newPin: pin),
        stepUpToken,
      );
    } on DioException catch (e) {
      throw switch (_networkError(e)) {
        PinTooWeakException(:final reason) => PinTooWeak(
          PinWeakness.fromReason(reason),
        ),
        final other => other,
      };
    }
    return _openedOnline(response, pin);
  }

  @override
  Future<void> endOperatorSession() => tokenStorage.clearOperatorToken();

  @override
  Future<Member> activate(String memberId, String code, String pin) async {
    await tokenStorage.clearOperatorToken();
    final OperatorTokenDto response;
    try {
      response = await dataSource.activate(
        ActivateRequestDto(memberId: memberId, activationCode: code, pin: pin),
      );
    } on DioException catch (e) {
      throw switch (_networkError(e)) {
        ApiException(code: 'ACTIVATION_INVALID') => const ActivationInvalid(),
        PinTooWeakException(:final reason) => PinTooWeak(
          PinWeakness.fromReason(reason),
        ),
        final other => other,
      };
    }
    return _openedOnline(response, pin);
  }

  @override
  Future<bool> canOpenOffline(String memberId, int credentialVersion) =>
      verifiers.has(memberId, credentialVersion: credentialVersion);

  @override
  Future<bool> offlineTooLong() => isOfflineTooLong();

  Future<void> _notifyPinLocked(String memberId) async {
    try {
      await onPinLocked?.call(memberId);
    } on Object {
      // Journal non bloquant : l'échec du PIN est rapporté quand même.
    }
  }

  @override
  Future<bool> hasOperatorSession() async =>
      await tokenStorage.getOperatorToken() != null;

  /// PIN accepté par le serveur : jeton d'opérateur, vérificateur recalculé
  /// avec le PIN tapé, barème local remis à zéro, membre en cache, ancien
  /// PIN à 4 chiffres effacé (refusé désormais).
  Future<Member> _openedOnline(OperatorTokenDto response, String pin) async {
    await tokenStorage.saveOperatorToken(response.accessToken);
    final member = await _remember(response.member);
    await verifiers.save(
      member.id,
      pin,
      credentialVersion: member.credentialVersion,
    );
    await verifiers.writeLockout(member.id, const PinLockoutState.initial());
    return member;
  }

  /// Met le membre en cache. Un PIN serveur rend l'ancien PIN à 4 chiffres
  /// caduc : il est effacé.
  Future<Member> _remember(MemberDto dto) async {
    final json = jsonEncode(dto.toJson());
    await verifiers.writeDeviceMember(json);
    await verifiers.writeProfile(dto.id, json);
    if (dto.pinSet) {
      await pinStorage.clearPin();
      await tokenStorage.clearFirstPinToken();
    }
    return _toMember(dto);
  }

  Member _toMember(MemberDto dto) => Member(
    id: dto.id,
    displayName: dto.displayName,
    role: dto.role,
    credentialVersion: dto.credentialVersion,
    pinSet: dto.pinSet,
    permissions: AppPermission.fromKeys(dto.permissions),
  );

  /// L'exception du projet : déjà convertie par un intercepteur, sinon
  /// convertie ici.
  NetworkException _networkError(DioException e) => switch (e.error) {
    final NetworkException converted => converted,
    _ => parseException(e),
  };

  @override
  Future<SupportContact> getSupportContact() async {
    try {
      final dto = await dataSource.getSupportContact();
      return SupportContact(
        contact: dto.supportContact,
        whatsApp: dto.supportWhatsApp,
      );
    } on DioException catch (_) {
      // Best-effort : sans réponse, l'écran reste utilisable sans boutons.
      return const SupportContact();
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await dataSource.forgotPassword(ForgotPasswordRequestDto(email: email));
    } on DioException catch (e) {
      throw _parseException(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      await dataSource.resetPassword(
        ResetPasswordRequestDto(token: token, newPassword: newPassword),
      );
    } on DioException catch (e) {
      throw _parseException(e);
    }
  }

  @override
  Future<void> logout() async {
    await tokenStorage.clearTokens();
    await pinStorage.clearPin();
    await verifiers.clearAll();
  }

  @override
  Future<void> endSession() => tokenStorage.clearTokens();

  @override
  Future<void> deleteAccount(String password) async {
    try {
      await dataSource.deleteMe(DeleteAccountRequestDto(password: password));
    } on DioException catch (e) {
      throw _parseException(e);
    }
    await tokenStorage.clearStoreSetupPending();
    await logout();
  }

  @override
  Future<User?> getCurrentUser() async {
    final userId = await tokenStorage.getUserId();
    if (userId == null) return null;

    return User(
      id: userId,
      phoneNumber: await tokenStorage.getPhone() ?? '',
      storeId: await tokenStorage.getStoreId(),
    );
  }

  @override
  Future<bool> hasPinSetup() => pinStorage.hasPinConfigured();

  @override
  Future<bool> isStoreSetupPending() async {
    final pendingUserId = await tokenStorage.getStoreSetupPendingUserId();
    if (pendingUserId == null) return false;
    return pendingUserId == await tokenStorage.getUserId();
  }

  @override
  Future<void> completeStoreSetup() => tokenStorage.clearStoreSetupPending();

  @override
  Future<bool> isWelcomePending() async {
    final pendingUserId = await tokenStorage.getWelcomePendingUserId();
    if (pendingUserId == null) return false;
    return pendingUserId == await tokenStorage.getUserId();
  }

  @override
  Future<void> completeWelcome() => tokenStorage.clearWelcomePending();

  @override
  Future<void> refreshTokens() => sessionRefresher.refresh();

  @override
  Future<void> upgradeLegacySession() =>
      sessionRefresher.upgradeLegacySession();

  /// Convertit une [DioException] en [NetworkException].
  NetworkException _parseException(DioException e) {
    return parseException(e);
  }
}
