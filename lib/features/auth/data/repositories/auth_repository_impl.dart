import 'package:dio/dio.dart';

import '../../../../core/device/device_descriptor.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/session_refresher.dart';
import '../../../../core/storage/pin_storage.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/entities/support_contact.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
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
  });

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
  }

  @override
  Future<void> forgetPin() => pinStorage.clearPin();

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
