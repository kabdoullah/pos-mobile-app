import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/features/auth/data/datasources/member_pin_verifier_storage.dart';
import 'package:mobile/core/time/monotonic_clock.dart';
import 'package:mobile/core/config.dart';
import 'package:mobile/core/device/device_descriptor.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/network_providers.dart';
import 'package:mobile/core/network/refresh_interceptor.dart';
import 'package:mobile/core/network/session_refresher.dart';
import 'package:mobile/core/storage/pin_storage.dart';
import 'package:mobile/core/storage/secure_token_storage.dart';
import 'package:mobile/core/storage/store_suspension_storage.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mobile/features/auth/data/models/auth_models.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/domain/entities/pin_failure.dart';
import 'package:mobile/features/auth/domain/repositories/profile_repository.dart';
import 'package:mobile/features/auth/domain/repositories/store_repository.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';
import 'package:mobile/features/catalog/domain/entities/product.dart';
import 'package:mobile/features/devices/domain/entities/device.dart';
import 'package:mobile/features/devices/domain/repositories/device_repository.dart';
import 'package:mobile/features/devices/providers/devices_di_providers.dart';
import 'package:mobile/features/devices/presentation/providers/devices_providers.dart';
import 'package:mobile/features/auth/domain/usecases/pin_policy.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';
import 'package:mobile/features/subscription/domain/entities/subscription.dart';
import 'package:mobile/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:mobile/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:mobile/features/subscription/providers/subscription_di_providers.dart';

import 'pin_storage_test.dart' show InMemorySecureStorage;
import 'sync_store_suspended_test.dart' show suspendedError;
import 'package:mobile/core/session/operation_author.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/auth/presentation/providers/permissions_provider.dart';
import 'package:drift/native.dart';
import 'package:mobile/database/app_database.dart' hide Member, Product;
import 'package:mobile/database/database_provider.dart';

class _MockRemote extends Mock implements AuthRemoteDataSource {}

class _MockStoreRepo extends Mock implements StoreRepository {}

class _MockProfileRepo extends Mock implements ProfileRepository {}

class _MockSubscriptionRepo extends Mock implements SubscriptionRepository {}

/// Step-up du serveur : le bon mot de passe donne un jeton de 5 minutes.
class _FakeDevices extends Fake implements DeviceRepository {
  _FakeDevices(this._device);

  final _Device _device;

  @override
  Future<StepUpToken> stepUp(String password) async {
    _device.passwordChecks++;
    if (_device.offline) throw ConnectionException();
    if (password != 'secret123') {
      throw ApiException(
        statusCode: 403,
        code: 'FORBIDDEN',
        detail: 'Invalid password.',
      );
    }
    return StepUpToken(
      value: 'step-up',
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );
  }
}

/// Réponse d'erreur du serveur.
DioException _apiError(
  int status,
  String code, {
  Map<String, String>? details,
}) => DioException(
  requestOptions: RequestOptions(path: '/api/v1'),
  response: Response(
    requestOptions: RequestOptions(path: '/api/v1'),
    statusCode: status,
    data: {'detail': code, 'code': code, 'details': ?details},
  ),
);

class _FakeSync extends SyncOrchestrator {
  @override
  SyncStatus build() => const SyncStatusIdle();

  @override
  Future<void> syncNow({bool forceFullPull = false}) async {}
}

/// Access token minimal : seuls les claims `sub` et `store_id` sont lus côté
/// app. Sans [storeId], le compte n'a pas de boutique.
String _jwt(String userId, {String? storeId = 'store-1'}) {
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'sub': userId, 'store_id': ?storeId})))
      .replaceAll('=', '');
  return 'header.$payload.signature';
}

TokenResponseDto _tokens(
  String userId, {
  String? storeId = 'store-1',
  String? firstPinToken,
}) => TokenResponseDto(
  accessToken: _jwt(userId, storeId: storeId),
  refreshToken: 'refresh-$userId',
  tokenType: 'bearer',
  expiresIn: 900,
  firstPinToken: firstPinToken,
);

/// Un « appareil » : le secure storage survit aux redémarrages de l'app,
/// chaque [launch] recrée un conteneur Riverpod (= relance de l'app).
class _Device {
  _Device() {
    when(() => remote.login(any())).thenAnswer((inv) async {
      final dto = inv.positionalArguments.first as LoginRequestDto;
      if (dto.password != 'secret123') {
        throw DioException(
          requestOptions: RequestOptions(path: '/api/v1/auth/login'),
          response: Response(
            requestOptions: RequestOptions(path: '/api/v1/auth/login'),
            statusCode: 401,
            data: {'detail': 'Invalid phone number or password.'},
          ),
        );
      }
      return _tokens(
        _userIds[dto.phoneNumber]!,
        firstPinToken: memberPinSet ? null : firstPinToken,
      );
    });
    when(() => remote.register(any())).thenAnswer((inv) async {
      final dto = inv.positionalArguments.first as RegisterRequestDto;
      return RegisterResponseDto(
        userId: _userIds[dto.phoneNumber]!,
        phoneNumber: dto.phoneNumber,
        message: 'ok',
      );
    });
    when(storeRepo.clearLocal).thenAnswer((_) async {});
    when(profileRepo.clearLocal).thenAnswer((_) async {});

    // Serveur des membres (phase 4) : le propriétaire, son PIN et son
    // barème (simplifié : attente annoncée dès le 5e échec, blocage au 10e).
    when(remote.getMyMember).thenAnswer((_) async {
      _requireNetwork();
      return member;
    });
    when(() => remote.openOperatorSession(any())).thenAnswer((inv) async {
      _requireNetwork();
      final dto = inv.positionalArguments.first as OperatorLoginRequestDto;
      if (otherMembers[dto.memberId] case (final pin, final token)) {
        if (dto.pin != pin) throw _apiError(403, 'PIN_INVALID');
        return token;
      }
      if (!memberPinSet) throw _apiError(403, 'PIN_NOT_SET');
      if (pinFailures >= 10) throw _apiError(403, 'PIN_BLOCKED');
      if (dto.pin != serverPin) {
        pinFailures++;
        if (pinFailures >= 10) throw _apiError(403, 'PIN_BLOCKED');
        throw _apiError(
          403,
          'PIN_INVALID',
          details: pinFailures >= 5 ? {'retry_after_seconds': '30'} : null,
        );
      }
      pinFailures = 0;
      return operatorToken;
    });
    when(
      () => remote.initializePin(
        any(),
        firstPinToken: any(named: 'firstPinToken'),
        stepUpToken: any(named: 'stepUpToken'),
      ),
    ).thenAnswer((inv) async {
      _requireNetwork();
      final firstPin = inv.namedArguments[#firstPinToken];
      if (inv.namedArguments[#stepUpToken] != 'step-up' &&
          (firstPin == null || firstPin != acceptedFirstPinToken)) {
        throw _apiError(403, 'STEP_UP_REQUIRED');
      }
      if (memberPinSet) throw _apiError(409, 'PIN_ALREADY_SET');
      _setServerPin(
        (inv.positionalArguments.first as PinInitializeRequestDto).pin,
      );
      return operatorToken;
    });
    when(() => remote.changePin(any(), any())).thenAnswer((inv) async {
      _requireNetwork();
      if (inv.positionalArguments[1] != 'step-up') {
        throw _apiError(403, 'STEP_UP_REQUIRED');
      }
      _setServerPin(
        (inv.positionalArguments.first as PinChangeRequestDto).newPin,
      );
      return operatorToken;
    });
  }

  /// Réseau coupé : toute requête échoue sans réponse.
  bool offline = false;

  /// Autorisation du premier PIN donnée à la connexion ; null = serveur
  /// d'avant l'ADR-0022.
  String? firstPinToken;

  /// Autorisation encore acceptée par le serveur (null : expirée, refusée).
  String? acceptedFirstPinToken;

  /// Mots de passe revérifiés par le serveur (step-up).
  int passwordChecks = 0;

  /// Autres membres (employés) : leur PIN et la réponse du serveur.
  final otherMembers = <String, (String, OperatorTokenDto)>{};

  /// Le propriétaire a un PIN serveur.
  bool memberPinSet = false;

  /// PIN serveur du propriétaire.
  String? serverPin;

  /// Version du PIN serveur.
  int credentialVersion = 1;

  /// Échecs consécutifs comptés par le serveur.
  int pinFailures = 0;

  /// Rôle du membre et ses permissions, changés côté serveur.
  String role = 'owner';
  List<String> permissions = const [];

  MemberDto get member => MemberDto(
    id: 'm1',
    displayName: 'Awa',
    role: role,
    credentialVersion: credentialVersion,
    pinSet: memberPinSet,
    permissions: permissions,
  );

  OperatorTokenDto get operatorToken =>
      OperatorTokenDto(accessToken: 'op-$credentialVersion', member: member);

  void _setServerPin(String pin) {
    serverPin = pin;
    memberPinSet = true;
    credentialVersion++;
    pinFailures = 0;
  }

  void _requireNetwork() {
    if (offline) {
      throw DioException(
        requestOptions: RequestOptions(path: '/api/v1'),
        type: DioExceptionType.connectionError,
      );
    }
  }

  /// Ancien PIN local à 4 chiffres (app d'avant la phase 4).
  Future<void> seedLegacyPin(String pin) =>
      PinStorage(secureStorage: storage).savePinHash(pin);

  static const _userIds = {'+2250700000001': 'u1', '+2250700000002': 'u2'};

  final storage = InMemorySecureStorage();
  final remote = _MockRemote();

  /// `POST /auth/refresh` (session historique).
  Future<LegacySession> Function(String) refreshLegacy = (_) async =>
      (accessToken: _jwt('u1'), refreshToken: 'refresh-u1');

  /// `POST /devices/enroll` au lancement : hors ligne par défaut (transition
  /// reportée, la session historique continue).
  Future<DeviceSession> Function(String) enrollLegacy = (_) async =>
      throw ConnectionException();

  /// `POST /auth/device/refresh`.
  Future<DeviceSession> Function(String) refreshDevice = (_) async =>
      (accessToken: _jwt('u1'), deviceId: 'd1', deviceRefresh: 'secret-2');

  late final tokenStorage = SecureTokenStorage(secureStorage: storage);

  /// Hors ligne depuis plus de 7 jours (TD-9).
  bool offlineTooLong = false;

  /// Membres dont le PIN s'est bloqué hors ligne (`pin_locked`, phase 9).
  final pinLocked = <String>[];

  /// Membres dont le serveur vient d'accepter le PIN, avec sa version.
  final pinAccepted = <(String, int)>[];

  /// Le miroir local refuse l'écriture.
  bool mirrorFails = false;

  final storeRepo = _MockStoreRepo();
  final profileRepo = _MockProfileRepo();

  Future<ProviderContainer> launch({List<Override> extra = const []}) async {
    final container = ProviderContainer(
      overrides: [
        ...extra,
        deviceRepositoryProvider.overrideWithValue(_FakeDevices(this)),
        authRepositoryProvider.overrideWithValue(
          AuthRepositoryImpl(
            dataSource: remote,
            tokenStorage: tokenStorage,
            pinStorage: PinStorage(secureStorage: storage),
            sessionRefresher: SessionRefresher(
              tokenStorage: tokenStorage,
              refreshLegacy: (t) => refreshLegacy(t),
              enrollLegacy: (t) => enrollLegacy(t),
              refreshDevice: (t, _) async => (
                device: await refreshDevice(t),
                operatorToken: null,
                operatorSessionEndReason: null,
              ),
            ),
            verifiers: MemberPinVerifierStorage(secureStorage: storage),
            monotonicClock: monotonic,
            isOfflineTooLong: () async => offlineTooLong,
            onPinLocked: (memberId) async => pinLocked.add(memberId),
            onPinAccepted: (member) async {
              if (mirrorFails) throw StateError('base verrouillée');
              pinAccepted.add((member.id, member.credentialVersion));
            },
            deviceDescriptor: () async => const DeviceDescriptor(
              installationId: 'install-1',
              name: 'Samsung SM-A125F',
              platform: 'android',
              appBuild: 16,
            ),
          ),
        ),
        storeRepositoryProvider.overrideWithValue(storeRepo),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        syncOrchestratorProvider.overrideWith(_FakeSync.new),
        storeSuspensionStorageProvider.overrideWithValue(
          StoreSuspensionStorage(secureStorage: storage),
        ),
      ],
    );
    addTearDown(container.dispose);
    // authProvider est auto-dispose : on le garde en vie comme le ferait le
    // routeur.
    container.listen(authProvider, (_, _) {});
    await container.read(authProvider.future);
    return container;
  }
}

AuthStatus? _status(ProviderContainer c) => c.read(authProvider).value;

Object? _error(ProviderContainer c) => c.read(authProvider).error;

void main() {
  setUpAll(() {
    registerFallbackValue(const LoginRequestDto(phoneNumber: '', password: ''));
    registerFallbackValue(
      const RegisterRequestDto(phoneNumber: '', password: '', email: ''),
    );
    registerFallbackValue(const OperatorLoginRequestDto(memberId: '', pin: ''));
    registerFallbackValue(const PinInitializeRequestDto(pin: ''));
    registerFallbackValue(const PinChangeRequestDto(newPin: ''));
  });

  const phone = '+2250700000001';

  test('sans token → Unauthenticated', () async {
    final app = await _Device().launch();
    expect(_status(app), isA<AuthUnauthenticated>());
  });

  test('inscription → boutique → PIN → Authenticated', () async {
    final app = await _Device().launch();
    final auth = app.read(authProvider.notifier);

    await auth.register(phone, 'secret123', email: 'awa@example.com');
    expect(_status(app), isA<AuthStoreSetupRequired>());

    await auth.proceedToPinSetup();
    final pinSetup = _status(app);
    expect(pinSetup, isA<AuthPinSetupRequired>());
    expect((pinSetup! as AuthPinSetupRequired).canReturnToStoreSetup, isTrue);

    await auth.setupPin('482915');
    expect(_status(app), isA<AuthAuthenticated>());
  });

  test('app fermée pendant la configuration boutique → boutique au '
      'relancement', () async {
    final device = _Device();
    final first = await device.launch();
    await first
        .read(authProvider.notifier)
        .register(phone, 'secret123', email: 'awa@example.com');
    first.dispose();

    final relaunched = await device.launch();
    expect(_status(relaunched), isA<AuthStoreSetupRequired>());
  });

  test('reconnexion du même compte avant la configuration boutique → '
      'boutique', () async {
    final device = _Device();
    final first = await device.launch();
    await first
        .read(authProvider.notifier)
        .register(phone, 'secret123', email: 'awa@example.com');
    first.dispose();

    final relaunched = await device.launch();
    await relaunched.read(authProvider.notifier).login(phone, 'secret123');
    expect(_status(relaunched), isA<AuthStoreSetupRequired>());
  });

  test('un autre compte n\'hérite pas de la boutique en attente', () async {
    final device = _Device();
    final first = await device.launch();
    await first
        .read(authProvider.notifier)
        .register(phone, 'secret123', email: 'awa@example.com');

    await first
        .read(authProvider.notifier)
        .login('+2250700000002', 'secret123');
    expect(_status(first), isA<AuthPinSetupRequired>());
  });

  test('boutique enregistrée puis app fermée → création du PIN', () async {
    final device = _Device();
    final first = await device.launch();
    final auth = first.read(authProvider.notifier);
    await auth.register(phone, 'secret123', email: 'awa@example.com');
    await auth.proceedToPinSetup();
    first.dispose();

    final relaunched = await device.launch();
    final status = _status(relaunched);
    expect(status, isA<AuthPinSetupRequired>());
    // Hors du parcours d'inscription : pas de retour vers la boutique.
    expect((status! as AuthPinSetupRequired).canReturnToStoreSetup, isFalse);
    // L'inscription n'est pas finie : Retour demande confirmation (UX-03).
    expect((status as AuthPinSetupRequired).isFirstPin, isTrue);
  });

  group('premier PIN sans retaper le mot de passe (UX-01)', () {
    /// Serveur qui donne l'autorisation à la connexion (ADR-0022).
    _Device newDevice() => _Device()
      ..firstPinToken = 'premier-pin'
      ..acceptedFirstPinToken = 'premier-pin';

    Future<String?> stored(_Device device) =>
        device.storage.read(key: 'first_pin_token');

    test('inscription interrompue deux fois : le mot de passe n’est jamais '
        'redemandé', () async {
      final device = newDevice();
      final first = await device.launch();
      await first
          .read(authProvider.notifier)
          .register(phone, 'secret123', email: 'awa@example.com');
      first.dispose();

      final second = await device.launch();
      await second.read(authProvider.notifier).proceedToPinSetup();
      second.dispose();

      final third = await device.launch();
      expect(_status(third), isA<AuthPinSetupRequired>());
      await third.read(authProvider.notifier).setupPin('482915');

      expect(_status(third), isA<AuthAuthenticated>());
      expect(device.passwordChecks, 0);
      expect(await stored(device), isNull, reason: 'effacée une fois servie');
    });

    test(
      'autorisation expirée : effacée, puis le mot de passe suffit',
      () async {
        final device = newDevice();
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');
        device.acceptedFirstPinToken = null;

        await expectLater(
          auth.setupPin('482915'),
          throwsA(isA<StepUpRequiredException>()),
        );
        expect(await stored(device), isNull);
        expect(_status(app), isA<AuthPinSetupRequired>());

        await app.read(stepUpSessionProvider.notifier).confirm('secret123');
        await auth.setupPin('482915');
        expect(_status(app), isA<AuthAuthenticated>());
      },
    );

    test(
      'panne de réseau : autorisation gardée pour le nouvel essai',
      () async {
        final device = newDevice();
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');

        device.offline = true;
        await expectLater(auth.setupPin('482915'), throwsA(isA<String>()));
        expect(await stored(device), 'premier-pin');

        device.offline = false;
        await auth.setupPin('482915');
        expect(_status(app), isA<AuthAuthenticated>());
        expect(device.passwordChecks, 0);
      },
    );

    test('PIN choisi entre-temps sur un autre appareil : saisie de ce PIN, '
        'autorisation effacée', () async {
      final device = newDevice();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      device
        ..memberPinSet = true
        ..serverPin = '731604';

      await auth.setupPin('482915');

      expect(_status(app), isA<AuthPinRequired>());
      expect(await stored(device), isNull);
    });

    test('effacée à la déconnexion et au retrait de l’appareil', () async {
      final device = newDevice();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      expect(await stored(device), 'premier-pin');
      await auth.logout();
      expect(await stored(device), isNull);

      await auth.login(phone, 'secret123');
      app
          .read(authExpiredControllerProvider)
          .add(SessionEndReason.deviceRevoked);
      await pumpEventQueue();
      expect(await stored(device), isNull);
    });

    test(
      'nouvelle connexion sans autorisation : l’ancienne est oubliée',
      () async {
        final device = newDevice();
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');

        device.firstPinToken = null;
        await auth.login('+2250700000002', 'secret123');
        expect(await stored(device), isNull);
      },
    );

    test(
      'remplacer un PIN existant demande toujours le mot de passe',
      () async {
        final device = newDevice();
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');
        await auth.setupPin('482915');
        auth.lock();

        await expectLater(
          auth.setupPin('731604'),
          throwsA(isA<StepUpRequiredException>()),
        );
        expect(device.serverPin, '482915');

        await auth.recoverPin('secret123');
        expect(device.passwordChecks, 1);
        await auth.setupPin('731604');
        expect(device.serverPin, '731604');
      },
    );
  });

  test('email déjà utilisé : erreur rattachée au champ email', () async {
    final device = _Device();
    when(() => device.remote.register(any())).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/api/v1/auth/register'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/auth/register'),
          statusCode: 409,
          data: {
            'detail': 'This email is already registered.',
            'code': 'CONFLICT',
            'field': 'email',
          },
        ),
      ),
    );
    final app = await device.launch();

    await app
        .read(authProvider.notifier)
        .register(phone, 'secret123', email: 'awa@example.com');

    final error = _error(app);
    expect(error, isA<RegisterFieldError>());
    expect((error! as RegisterFieldError).field, RegisterField.email);
    expect(error.toString(), 'Cet email est déjà enregistré.');
  });

  test('retour PIN → boutique uniquement pendant l\'inscription', () async {
    final app = await _Device().launch();
    final auth = app.read(authProvider.notifier);
    await auth.register(phone, 'secret123', email: 'awa@example.com');
    await auth.proceedToPinSetup();

    auth.returnToStoreSetup();
    final status = _status(app);
    expect(status, isA<AuthStoreSetupRequired>());
    expect((status! as AuthStoreSetupRequired).isRevisit, isTrue);

    final other = await _Device().launch();
    await other.read(authProvider.notifier).login(phone, 'secret123');
    other.read(authProvider.notifier).returnToStoreSetup();
    expect(_status(other), isA<AuthPinSetupRequired>());
  });

  test('connexion sans PIN → création du PIN → Authenticated', () async {
    final app = await _Device().launch();
    final auth = app.read(authProvider.notifier);

    await auth.login(phone, 'secret123');
    expect(_status(app), isA<AuthPinSetupRequired>());

    await auth.setupPin('482915');
    expect(_status(app), isA<AuthAuthenticated>());
  });

  test('connexion avec PIN existant → saisie du PIN → Authenticated', () async {
    final device = _Device();
    final first = await device.launch();
    await first.read(authProvider.notifier).login(phone, 'secret123');
    await first.read(authProvider.notifier).setupPin('482915');
    first.dispose();

    final relaunched = await device.launch();
    final status = _status(relaunched);
    expect(status, isA<AuthPinRequired>());
    expect((status! as AuthPinRequired).legacyPin, isFalse);

    await relaunched.read(authProvider.notifier).verifyPin('482915');
    expect(_status(relaunched), isA<AuthAuthenticated>());
    expect(await device.tokenStorage.getOperatorToken(), 'op-2');
  });

  test('compte sans boutique → AccountWithoutStore, session effacée', () async {
    final device = _Device();
    when(
      () => device.remote.login(any()),
    ).thenAnswer((_) async => _tokens('u1', storeId: null));
    final app = await device.launch();

    await app.read(authProvider.notifier).login(phone, 'secret123');

    expect(_error(app), isA<AccountWithoutStore>());
    final relaunched = await device.launch();
    expect(_status(relaunched), isA<AuthUnauthenticated>());
  });

  test('identifiants refusés → InvalidCredentials', () async {
    final app = await _Device().launch();
    await app.read(authProvider.notifier).login(phone, 'mauvais');
    expect(_error(app), isA<InvalidCredentials>());
  });

  test('ancien PIN à 4 chiffres erroné → tentatives restantes, puis blocage '
      'au ${AppConfig.maxPinAttempts}e échec', () async {
    final device = _Device();
    await device.seedLegacyPin('2580');
    final app = await device.launch();
    final auth = app.read(authProvider.notifier);
    await auth.login(phone, 'secret123');
    expect((_status(app)! as AuthPinRequired).legacyPin, isTrue);

    for (var i = 1; i < AppConfig.maxPinAttempts; i++) {
      await auth.verifyPin('1111');
      final error = _error(app);
      expect(error, isA<WrongPin>());
      expect(
        (error! as WrongPin).remainingAttempts,
        AppConfig.maxPinAttempts - i,
      );
    }

    await auth.verifyPin('1111');
    expect(_error(app), isA<PinLocked>());
    expect(await auth.pinLockedUntil(), isNotNull);

    // Même le bon PIN est refusé pendant le blocage.
    await auth.verifyPin('2580');
    expect(_error(app), isA<PinLocked>());
  });

  test(
    'session expirée → Unauthenticated(sessionExpired), PIN conservé',
    () async {
      final device = _Device();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');

      app.read(authExpiredControllerProvider).add(SessionEndReason.expired);
      await Future<void>.delayed(Duration.zero);

      final status = _status(app);
      expect(status, isA<AuthUnauthenticated>());
      expect((status! as AuthUnauthenticated).sessionExpired, isTrue);

      await auth.login(phone, 'secret123');
      expect(_status(app), isA<AuthPinRequired>());
    },
  );

  group('appareil enregistré (phase 3)', () {
    TokenResponseDto deviceTokens(String userId) => TokenResponseDto(
      accessToken: _jwt(userId),
      tokenType: 'bearer',
      expiresIn: 900,
      deviceId: 'd1',
      deviceRefresh: 'secret-1',
    );

    test('connexion : objet device envoyé, secret enregistré', () async {
      final device = _Device();
      when(
        () => device.remote.login(any()),
      ).thenAnswer((_) async => deviceTokens('u1'));
      final app = await device.launch();

      await app.read(authProvider.notifier).login(phone, 'secret123');

      final sent =
          verify(() => device.remote.login(captureAny())).captured.single
              as LoginRequestDto;
      expect(sent.device?['installation_id'], 'install-1');
      expect(sent.device?['platform'], 'android');
      expect(await device.tokenStorage.getDeviceRefresh(), 'secret-1');
      expect(await device.tokenStorage.getRefreshToken(), isNull);
      expect(_status(app), isA<AuthPinSetupRequired>());
    });

    test('appareil révoqué → Unauthenticated(deviceRevoked), secret effacé, '
        'PIN conservé', () async {
      final device = _Device();
      when(
        () => device.remote.login(any()),
      ).thenAnswer((_) async => deviceTokens('u1'));
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');

      app
          .read(authExpiredControllerProvider)
          .add(SessionEndReason.deviceRevoked);
      await Future<void>.delayed(Duration.zero);

      final status = _status(app);
      expect(status, isA<AuthUnauthenticated>());
      expect((status! as AuthUnauthenticated).deviceRevoked, isTrue);
      expect(await device.tokenStorage.getDeviceRefresh(), isNull);
      expect(await device.tokenStorage.getAccessToken(), isNull);

      await auth.login(phone, 'secret123');
      expect(_status(app), isA<AuthPinRequired>());
    });

    test('session historique : enregistrée au lancement suivant, sans '
        'ressaisie', () async {
      final device = _Device();
      final app = await device.launch();
      await app.read(authProvider.notifier).login(phone, 'secret123');
      await app.read(authProvider.notifier).setupPin('482915');
      app.dispose();
      device.enrollLegacy = (_) async =>
          (accessToken: _jwt('u1'), deviceId: 'd1', deviceRefresh: 's1');

      final relaunched = await device.launch();
      await Future<void>.delayed(Duration.zero);

      expect(_status(relaunched), isA<AuthPinRequired>());
      expect(await device.tokenStorage.getDeviceRefresh(), 's1');
      expect(await device.tokenStorage.getRefreshToken(), isNull);
    });

    test(
      'session historique refusée au lancement → reconnexion demandée',
      () async {
        final device = _Device();
        final app = await device.launch();
        await app.read(authProvider.notifier).login(phone, 'secret123');
        await app.read(authProvider.notifier).setupPin('482915');
        app.dispose();
        device.enrollLegacy = (_) async => throw UnauthorizedException(
          code: 'LEGACY_REFRESH_EXPIRED',
          detail: 'Legacy refresh expired.',
        );

        final relaunched = await device.launch();
        await Future<void>.delayed(Duration.zero);

        final status = _status(relaunched);
        expect(status, isA<AuthUnauthenticated>());
        expect((status! as AuthUnauthenticated).sessionExpired, isTrue);
      },
    );
  });

  test('déconnexion → Unauthenticated, PIN supprimé', () async {
    final device = _Device();
    final app = await device.launch();
    final auth = app.read(authProvider.notifier);
    await auth.login(phone, 'secret123');
    await auth.setupPin('482915');

    await auth.logout();
    final status = _status(app);
    expect(status, isA<AuthUnauthenticated>());
    expect((status! as AuthUnauthenticated).sessionExpired, isFalse);
    verify(device.storeRepo.clearLocal).called(greaterThan(0));
    // Vérificateur local effacé : hors ligne, le PIN ne peut plus être
    // vérifié.
    await auth.login(phone, 'secret123');
    expect(_status(app), isA<AuthPinRequired>());
    device.offline = true;
    await auth.verifyPin('482915');
    expect(_error(app), isA<PinNeedsNetwork>());
  });

  test('abonnement chargé : déconnexion puis reconnexion sans erreur, '
      'droits du compte précédent oubliés', () async {
    // CurrentSubscription observe le retour au premier plan.
    TestWidgetsFlutterBinding.ensureInitialized();
    final device = _Device();
    final subscriptions = _MockSubscriptionRepo();
    when(subscriptions.clearLocal).thenAnswer((_) async {});
    when(subscriptions.cachedSubscription).thenAnswer((_) async => null);
    when(subscriptions.fetchSubscription).thenAnswer(
      (_) async => const MySubscription(
        plan: PlanId.starter,
        status: SubscriptionStatus.active,
        features: {PlanFeature.returns},
      ),
    );
    final app = await device.launch(
      extra: [subscriptionRepositoryProvider.overrideWithValue(subscriptions)],
    );
    final auth = app.read(authProvider.notifier);
    await auth.login(phone, 'secret123');
    await auth.setupPin('482915');
    // Le provider (keepAlive) écoute authProvider, comme dans l'app.
    await app.read(currentSubscriptionProvider.future);
    await pumpEventQueue();
    expect(app.read(currentSubscriptionProvider).value?.plan, PlanId.starter);

    await auth.logout();
    expect(app.read(currentSubscriptionProvider).value?.plan, PlanId.discovery);

    await auth.login(phone, 'secret123');
    expect(_error(app), isNull);
    expect(_status(app), isA<AuthPinRequired>());
  });

  test('verrouillage → PIN redemandé, panier conservé jusqu\'à la '
      'déconnexion', () async {
    final app = await _Device().launch();
    final auth = app.read(authProvider.notifier);
    await auth.login(phone, 'secret123');
    await auth.setupPin('482915');
    app
        .read(cartProvider.notifier)
        .addItem(
          Product(
            id: 'p1',
            name: 'Coca-Cola',
            sellingPrice: Decimal.parse('2500'),
            updatedAt: DateTime(2026),
          ),
        );

    auth.lock();
    expect(_status(app), isA<AuthPinRequired>());

    await auth.verifyPin('482915');
    expect(_status(app), isA<AuthAuthenticated>());
    expect(app.read(cartProvider).items, hasLength(1));

    await auth.logout();
    expect(app.read(cartProvider).isEmpty, isTrue);
  });

  test('verrouillage sans effet hors session authentifiée', () async {
    final app = await _Device().launch();
    app.read(authProvider.notifier).lock();
    expect(_status(app), isA<AuthUnauthenticated>());
  });

  group('boutique suspendue', () {
    const contact = 'support@pos.ci';
    const whatsApp = '+2250700000000';

    /// Connecté avec un PIN, puis le serveur signale la suspension.
    Future<(ProviderContainer, _Device)> suspendedSession() async {
      final device = _Device();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');
      app
          .read(storeSuspendedControllerProvider)
          .add(
            StoreSuspendedException(
              detail: 'Store is suspended.',
              supportContact: contact,
              supportWhatsApp: whatsApp,
            ),
          );
      await pumpEventQueue();
      return (app, device);
    }

    test('signalée en cours de session → écran de suspension', () async {
      final (app, _) = await suspendedSession();
      final status = _status(app);
      expect(status, isA<AuthStoreSuspended>());
      expect((status! as AuthStoreSuspended).supportContact, contact);
    });

    test('mémorisée : un redémarrage (même hors ligne) reste bloqué', () async {
      final (app, device) = await suspendedSession();
      app.dispose();

      final relaunched = await device.launch();
      final status = _status(relaunched);
      expect(status, isA<AuthStoreSuspended>());
      expect((status! as AuthStoreSuspended).supportContact, contact);
      expect((status as AuthStoreSuspended).supportWhatsApp, whatsApp);
    });

    test('connexion refusée pour suspension → écran de suspension', () async {
      final device = _Device();
      when(() => device.remote.login(any())).thenThrow(suspendedError());
      final app = await device.launch();

      await app.read(authProvider.notifier).login(phone, 'secret123');

      expect(_status(app), isA<AuthStoreSuspended>());
      expect(_error(app), isNull);
    });

    test('réessayer, boutique réactivée → PIN demandé, plus bloquée', () async {
      final (app, device) = await suspendedSession();

      final message = await app
          .read(authProvider.notifier)
          .retryAfterSuspension();

      expect(message, isNull);
      expect(_status(app), isA<AuthPinRequired>());
      app.dispose();
      expect(_status(await device.launch()), isA<AuthPinRequired>());
    });

    test('réessayer, toujours suspendue → reste bloquée, message', () async {
      final (app, device) = await suspendedSession();
      device.refreshLegacy = (_) async =>
          throw parseException(suspendedError());

      final message = await app
          .read(authProvider.notifier)
          .retryAfterSuspension();

      expect(message, isNotNull);
      expect(_status(app), isA<AuthStoreSuspended>());
    });

    test('réessayer sans session → écran de connexion', () async {
      final device = _Device();
      when(() => device.remote.login(any())).thenThrow(suspendedError());
      final app = await device.launch();
      await app.read(authProvider.notifier).login(phone, 'secret123');

      final message = await app
          .read(authProvider.notifier)
          .retryAfterSuspension();

      expect(message, isNull);
      expect(_status(app), isA<AuthUnauthenticated>());
    });

    test('reconnexion réussie : la suspension mémorisée est oubliée', () async {
      final (app, device) = await suspendedSession();
      app.dispose();
      final relaunched = await device.launch();

      await relaunched.read(authProvider.notifier).login(phone, 'secret123');

      expect(_status(relaunched), isA<AuthPinRequired>());
    });
  });

  group('code PIN oublié', () {
    test('mot de passe vérifié → nouveau PIN, l\'ancien est oublié, '
        'boutique conservée', () async {
      final device = _Device();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');
      auth.lock();
      expect(_status(app), isA<AuthPinRequired>());
      clearInteractions(device.storeRepo);

      await auth.recoverPin('secret123');
      final status = _status(app);
      expect(status, isA<AuthPinSetupRequired>());
      // Hors inscription : pas de retour vers la boutique.
      expect((status! as AuthPinSetupRequired).canReturnToStoreSetup, isFalse);
      // Même compte : la boutique en cache n'est pas effacée.
      verifyNever(device.storeRepo.clearLocal);

      await auth.setupPin('731604');
      expect(_status(app), isA<AuthAuthenticated>());

      // L'ancien PIN ne déverrouille plus, le nouveau oui.
      auth.lock();
      await auth.verifyPin('482915');
      expect(_error(app), isA<WrongPin>());
      await auth.verifyPin('731604');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('mot de passe faux → InvalidCredentials, rien ne change', () async {
      final app = await _Device().launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');
      auth.lock();

      await expectLater(
        auth.recoverPin('mauvais'),
        throwsA(isA<InvalidCredentials>()),
      );
      expect(_status(app), isA<AuthPinRequired>());
      await auth.verifyPin('482915');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test(
      'possible quand le PIN est bloqué (10 échecs), qui est levé',
      () async {
        final app = await _Device().launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');
        await auth.setupPin('482915');
        auth.lock();
        for (var i = 0; i < 10; i++) {
          await auth.verifyPin('111111');
        }
        expect(_error(app), isA<PinBlocked>());

        await auth.recoverPin('secret123');
        expect(_status(app), isA<AuthPinSetupRequired>());
        await auth.setupPin('731604');
        expect(_status(app), isA<AuthAuthenticated>());
      },
    );
  });

  group('PIN par membre (phase 4)', () {
    /// Connecté avec un PIN serveur choisi sur cet appareil, puis verrouillé.
    Future<(ProviderContainer, _Device)> lockedWithMemberPin() async {
      final device = _Device();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');
      auth.lock();
      return (app, device);
    }

    test(
      'PIN choisi : jeton d’opérateur enregistré, ancien PIN effacé',
      () async {
        final device = _Device();
        await device.seedLegacyPin('2580');
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');
        await auth.verifyPin('2580');
        await pumpEventQueue();
        // Feuille du mot de passe (step-up), comme l'écran.
        await app.read(stepUpSessionProvider.notifier).confirm('secret123');
        await auth.setupPin('482915');

        expect(await device.tokenStorage.getOperatorToken(), 'op-2');
        expect(await app.read(authRepositoryProvider).hasPinSetup(), isFalse);
      },
    );

    test('PIN faux en ligne : refusé, attente annoncée au 5e échec', () async {
      final (app, _) = await lockedWithMemberPin();
      final auth = app.read(authProvider.notifier);

      for (var i = 1; i <= 4; i++) {
        await auth.verifyPin('111111');
        expect((_error(app)! as WrongPin).retryAfter, isNull);
      }
      await auth.verifyPin('111111');
      expect(
        (_error(app)! as WrongPin).retryAfter,
        const Duration(seconds: 30),
      );
    });

    test('hors ligne avec vérificateur : déverrouillé, sans jeton '
        'd’opérateur', () async {
      final (app, device) = await lockedWithMemberPin();
      device.offline = true;

      await app.read(authProvider.notifier).verifyPin('482915');

      expect(_status(app), isA<AuthAuthenticated>());
      expect(await device.tokenStorage.getOperatorToken(), isNull);
    });

    test('hors ligne : barème local, 30 s après le 5e échec (horloge '
        'monotone)', () async {
      final (app, device) = await lockedWithMemberPin();
      final auth = app.read(authProvider.notifier);
      device.offline = true;

      for (var i = 0; i < 5; i++) {
        await auth.verifyPin('111111');
      }
      expect(
        (_error(app)! as WrongPin).retryAfter,
        const Duration(seconds: 30),
      );
      await auth.verifyPin('482915');
      expect(_error(app), isA<PinLocked>());

      monotonic.now += const Duration(seconds: 31);
      await auth.verifyPin('482915');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('hors ligne sans vérificateur (PIN choisi ailleurs) → connexion '
        'requise', () async {
      final device = _Device()
        ..memberPinSet = true
        ..serverPin = '482915';
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      expect((_status(app)! as AuthPinRequired).legacyPin, isFalse);
      device.offline = true;

      await auth.verifyPin('482915');

      expect(_error(app), isA<PinNeedsNetwork>());
    });

    test('mise à jour hors ligne : l’ancien PIN à 4 chiffres ouvre l’app, '
        'aucune migration proposée', () async {
      final device = _Device();
      await device.seedLegacyPin('2580');
      final first = await device.launch();
      await first.read(authProvider.notifier).login(phone, 'secret123');
      first.dispose();
      device.offline = true;

      final app = await device.launch();
      expect((_status(app)! as AuthPinRequired).legacyPin, isTrue);
      await app.read(authProvider.notifier).verifyPin('2580');
      await pumpEventQueue();

      final status = _status(app);
      expect(status, isA<AuthAuthenticated>());
      expect((status! as AuthAuthenticated).pinMigrationDue, isFalse);
    });

    test('ancien PIN en ligne → migration proposée, « Plus tard » la '
        'reporte, l’ancien PIN reste valable', () async {
      final device = _Device();
      await device.seedLegacyPin('2580');
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');

      await auth.verifyPin('2580');
      await pumpEventQueue();
      expect((_status(app)! as AuthAuthenticated).pinMigrationDue, isTrue);

      auth.postponePinMigration();
      expect((_status(app)! as AuthAuthenticated).pinMigrationDue, isFalse);

      // Reproposée au déverrouillage en ligne suivant.
      auth.lock();
      await auth.verifyPin('2580');
      await pumpEventQueue();
      expect((_status(app)! as AuthAuthenticated).pinMigrationDue, isTrue);
    });

    test('migration faite : l’ancien PIN est refusé, le nouveau ouvre '
        'l’app', () async {
      final device = _Device();
      await device.seedLegacyPin('2580');
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.verifyPin('2580');
      await pumpEventQueue();

      // Feuille du mot de passe (step-up), comme l'écran.
      await app.read(stepUpSessionProvider.notifier).confirm('secret123');
      await auth.setupPin('482915');
      final status = _status(app);
      expect((status! as AuthAuthenticated).pinMigrationDue, isFalse);

      auth.lock();
      expect((_status(app)! as AuthPinRequired).legacyPin, isFalse);
      await auth.verifyPin('482915');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test(
      'PIN déjà choisi sur un autre appareil (409) → saisie de ce PIN',
      () async {
        final device = _Device();
        await device.seedLegacyPin('2580');
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');
        await auth.verifyPin('2580');
        await pumpEventQueue();
        device
          ..memberPinSet = true
          ..serverPin = '731604';

        // Feuille du mot de passe (step-up), comme l'écran.
        await app.read(stepUpSessionProvider.notifier).confirm('secret123');
        await auth.setupPin('482915');

        expect((_status(app)! as AuthPinRequired).legacyPin, isFalse);
        await auth.verifyPin('731604');
        expect(_status(app), isA<AuthAuthenticated>());
      },
    );

    test(
      'sans step-up valable : StepUpRequiredException, rien ne change',
      () async {
        final device = _Device();
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');
        app.read(stepUpSessionProvider.notifier).forget();

        await expectLater(
          auth.setupPin('482915'),
          throwsA(isA<StepUpRequiredException>()),
        );
        expect(_status(app), isA<AuthPinSetupRequired>());
      },
    );

    test(
      'PIN trop simple refusé par le serveur → PinTooWeak avec le motif',
      () async {
        final device = _Device();
        when(
          () => device.remote.initializePin(
            any(),
            firstPinToken: any(named: 'firstPinToken'),
            stepUpToken: any(named: 'stepUpToken'),
          ),
        ).thenThrow(
          _apiError(422, 'PIN_TOO_WEAK', details: {'reason': 'common'}),
        );
        final app = await device.launch();
        final auth = app.read(authProvider.notifier);
        await auth.login(phone, 'secret123');

        await expectLater(
          auth.setupPin('159753'),
          throwsA(
            isA<PinTooWeak>().having(
              (e) => e.weakness,
              'weakness',
              PinWeakness.common,
            ),
          ),
        );
        expect(_status(app), isA<AuthPinSetupRequired>());
      },
    );

    test('fin de la session d’opérateur signalée → PIN du même membre '
        'redemandé', () async {
      final (app, _) = await lockedWithMemberPin();
      final auth = app.read(authProvider.notifier);
      await auth.verifyPin('482915');

      app
          .read(authExpiredControllerProvider)
          .add(SessionEndReason.operatorEnded);
      await pumpEventQueue();

      final status = _status(app);
      expect(status, isA<AuthPinRequired>());
      expect((status! as AuthPinRequired).member?.id, 'm1');
    });

    test('PERMISSION_DENIED : profil relu, permissions mises à jour, '
        'session gardée', () async {
      final (app, device) = await lockedWithMemberPin();
      await app.read(authProvider.notifier).verifyPin('482915');
      expect(
        app.read(permissionsProvider).can(AppPermission.catalogEdit),
        isTrue,
      );

      device
        ..role = 'cashier'
        ..permissions = const ['catalog.view', 'sales.create'];
      app
          .read(authExpiredControllerProvider)
          .add(SessionEndReason.permissionsChanged);
      await pumpEventQueue();

      expect(_status(app), isA<AuthAuthenticated>());
      final permissions = app.read(permissionsProvider);
      expect(permissions.can(AppPermission.salesCreate), isTrue);
      expect(permissions.can(AppPermission.catalogEdit), isFalse);
    });

    test('ancien PIN sans profil connu : toutes les permissions', () async {
      final device = _Device();
      await device.seedLegacyPin('2580');
      final first = await device.launch();
      await first.read(authProvider.notifier).login(phone, 'secret123');
      first.dispose();
      device.offline = true;
      final app = await device.launch();
      await app.read(authProvider.notifier).verifyPin('2580');

      expect(_status(app), isA<AuthAuthenticated>());
      expect(
        app.read(permissionsProvider).can(AppPermission.storeDelete),
        isTrue,
      );
    });
  });

  group('employés : choix du profil et activation (8.5)', () {
    setUpAll(() {
      registerFallbackValue(
        const ActivateRequestDto(memberId: '', activationCode: '', pin: ''),
      );
    });

    const cashierDto = MemberDto(
      id: 'c1',
      displayName: 'Koffi',
      role: 'cashier',
      credentialVersion: 1,
      pinSet: true,
      permissions: ['sales.create', 'sales.view_own'],
    );

    StoreMember cashier({required bool pinSet}) => StoreMember(
      id: 'c1',
      displayName: 'Koffi',
      role: MemberRole.cashier,
      isActive: true,
      pinSet: pinSet,
      credentialVersion: 1,
    );

    /// Propriétaire connecté (PIN serveur), verrouillé, serveur des
    /// activations prêt (code 12345678).
    Future<(ProviderContainer, _Device)> lockedOwner() async {
      final device = _Device();
      when(() => device.remote.activate(any())).thenAnswer((inv) async {
        device._requireNetwork();
        final dto = inv.positionalArguments.first as ActivateRequestDto;
        if (dto.activationCode != '12345678') {
          throw _apiError(403, 'ACTIVATION_INVALID');
        }
        if (dto.pin == '111111') {
          throw _apiError(422, 'PIN_TOO_WEAK', details: {'reason': 'repeated'});
        }
        return const OperatorTokenDto(
          accessToken: 'op-cashier',
          member: cashierDto,
        );
      });
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');
      auth.lock();
      return (app, device);
    }

    test('employé sans PIN choisi → activation', () async {
      final (app, _) = await lockedOwner();
      final auth = app.read(authProvider.notifier)..chooseProfile();
      expect(_status(app), isA<AuthProfileSelection>());

      auth.selectProfile(cashier(pinSet: false));

      final status = _status(app);
      expect(status, isA<AuthActivationRequired>());
      expect((status! as AuthActivationRequired).member.id, 'c1');
    });

    test('profil et code sur un seul écran : un autre profil se choisit '
        'pendant la saisie du PIN, sans repasser par le choix', () async {
      final (app, _) = await lockedOwner();
      final auth = app.read(authProvider.notifier);
      expect(_status(app), isA<AuthPinRequired>());

      auth.selectProfile(cashier(pinSet: true));
      expect((_status(app)! as AuthPinRequired).member?.id, 'c1');

      auth.selectProfile(cashier(pinSet: false));
      expect(_status(app), isA<AuthActivationRequired>());

      auth.selectProfile(cashier(pinSet: true));
      expect(_status(app), isA<AuthPinRequired>());
    });

    test('session ouverte : choisir un profil ne change rien', () async {
      final (app, _) = await lockedOwner();
      final auth = app.read(authProvider.notifier)
        ..selectProfile(cashier(pinSet: false));
      await auth.activate('12345678', '482916');
      expect(_status(app), isA<AuthAuthenticated>());

      auth.selectProfile(cashier(pinSet: true));

      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('employé avec PIN choisi → son PIN demandé', () async {
      final (app, _) = await lockedOwner();
      app.read(authProvider.notifier)
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: true));

      final status = _status(app);
      expect(status, isA<AuthPinRequired>());
      expect((status! as AuthPinRequired).member?.id, 'c1');
      expect((status as AuthPinRequired).legacyPin, isFalse);
    });

    test(
      'activation acceptée → session du caissier, ses permissions',
      () async {
        final (app, device) = await lockedOwner();
        final auth = app.read(authProvider.notifier)
          ..chooseProfile()
          ..selectProfile(cashier(pinSet: false));

        await auth.activate('12345678', '482916');

        final status = _status(app);
        expect(status, isA<AuthAuthenticated>());
        expect((status! as AuthAuthenticated).member?.id, 'c1');
        expect((status as AuthAuthenticated).authLevel, AuthLevel.server);
        expect(await device.tokenStorage.getOperatorToken(), 'op-cashier');
        expect(
          app.read(permissionsProvider).can(AppPermission.salesViewAll),
          isFalse,
        );
      },
    );

    test('activation acceptée → la liste des vendeurs est prévenue, sinon '
        'le code déjà utilisé serait redemandé (R-29)', () async {
      final (app, device) = await lockedOwner();
      device.pinAccepted.clear();
      final auth = app.read(authProvider.notifier)
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: false));

      await auth.activate('12345678', '482916');

      expect(device.pinAccepted, [('c1', cashierDto.credentialVersion)]);
    });

    test('miroir en échec : l’activation reste acceptée', () async {
      final (app, device) = await lockedOwner();
      device.mirrorFails = true;
      final auth = app.read(authProvider.notifier)
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: false));

      await auth.activate('12345678', '482916');

      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('code refusé → ActivationInvalid, reste sur l’activation', () async {
      final (app, device) = await lockedOwner();
      device.pinAccepted.clear();
      final auth = app.read(authProvider.notifier)
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: false));

      await expectLater(
        auth.activate('00000000', '482916'),
        throwsA(isA<ActivationInvalid>()),
      );
      expect(device.pinAccepted, isEmpty);
      expect(_status(app), isA<AuthActivationRequired>());
    });

    test('PIN trop faible refusé par le serveur → PinTooWeak', () async {
      final (app, _) = await lockedOwner();
      final auth = app.read(authProvider.notifier)
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: false));

      await expectLater(
        auth.activate('12345678', '111111'),
        throwsA(isA<PinTooWeak>()),
      );
    });

    test('caissier activé, puis hors ligne : son PIN local ouvre sa '
        'session avec ses permissions', () async {
      final (app, device) = await lockedOwner();
      final auth = app.read(authProvider.notifier)
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: false));
      await auth.activate('12345678', '482916');
      auth.lock();
      device.offline = true;

      auth
        ..chooseProfile()
        ..selectProfile(cashier(pinSet: true));
      await auth.verifyPin('482916');

      final status = _status(app);
      expect(status, isA<AuthAuthenticated>());
      expect((status! as AuthAuthenticated).member?.role, 'cashier');
      expect(
        app.read(permissionsProvider).can(AppPermission.salesViewOwn),
        isTrue,
      );
      expect(
        app.read(permissionsProvider).can(AppPermission.salesViewAll),
        isFalse,
      );
    });
  });

  group('appareil partagé : changement d’opérateur (8.6)', () {
    const cashierDto = MemberDto(
      id: 'c1',
      displayName: 'Koffi',
      role: 'cashier',
      credentialVersion: 1,
      pinSet: true,
      permissions: ['sales.create', 'sales.view_own'],
    );
    const cashier = StoreMember(
      id: 'c1',
      displayName: 'Koffi',
      role: MemberRole.cashier,
      isActive: true,
      pinSet: true,
      credentialVersion: 1,
    );

    /// Propriétaire connecté (PIN serveur), base en mémoire pour le journal
    /// d'activité, PIN du caissier « 482916 » accepté par le serveur.
    /// `operator_switched` en file, dans l'ordre.
    Future<List<Map<String, dynamic>>> switches(AppDatabase db) async => [
      for (final entry in await db.select(db.syncQueue).get())
        if (jsonDecode(entry.payload) case final Map<String, dynamic> event
            when event['event_type'] == 'operator_switched')
          event,
    ];

    Future<(ProviderContainer, _Device, AppDatabase)> ownerSignedIn() async {
      final device = _Device();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      device.otherMembers['c1'] = (
        '482916',
        const OperatorTokenDto(accessToken: 'op-cashier', member: cashierDto),
      );
      // Installation enregistrée : les événements d'appareil ont un auteur.
      when(() => device.remote.login(any())).thenAnswer(
        (_) async => TokenResponseDto(
          accessToken: _jwt('u1'),
          tokenType: 'bearer',
          expiresIn: 900,
          deviceId: 'd1',
          deviceRefresh: 'secret-1',
        ),
      );
      final app = await device.launch(
        extra: [
          databaseProvider.overrideWithValue(db),
          tokenStorageProvider.overrideWithValue(device.tokenStorage),
        ],
      );
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await auth.setupPin('482915');
      return (app, device, db);
    }

    void addToCart(ProviderContainer app) => app
        .read(cartProvider.notifier)
        .addItem(
          Product(
            id: 'p1',
            name: 'Coca-Cola',
            sellingPrice: Decimal.parse('2500'),
            updatedAt: DateTime(2026),
          ),
        );

    test('« Changer d’utilisateur » → choix du profil, jeton d’opérateur '
        'oublié', () async {
      final (app, device, _) = await ownerSignedIn();
      expect(await device.tokenStorage.getOperatorToken(), isNotNull);

      await app.read(authProvider.notifier).switchOperator();

      expect(_status(app), isA<AuthProfileSelection>());
      expect(await device.tokenStorage.getOperatorToken(), isNull);
    });

    test('un autre membre prend la main : panier vidé, changement '
        'journalisé', () async {
      final (app, _, db) = await ownerSignedIn();
      addToCart(app);
      final auth = app.read(authProvider.notifier);

      await auth.switchOperator();
      auth.selectProfile(cashier);
      await auth.verifyPin('482916');
      await pumpEventQueue();

      expect((_status(app)! as AuthAuthenticated).member?.id, 'c1');
      expect(app.read(cartProvider).isEmpty, isTrue);
      // Premier choix (propriétaire) sans `from_member_id`, puis l'entrant.
      final events = await switches(db);
      expect(events, hasLength(2));
      expect(events.first['details'], isNull);
      final first = events.first['author'] as Map<String, dynamic>;
      final last = events.last['author'] as Map<String, dynamic>;
      expect(last['member_id'], 'c1');
      expect(events.last['details'], {'from_member_id': first['member_id']});
      expect(last['device_seq'], (first['device_seq'] as int) + 1);
    });

    test('le même membre revient : panier gardé, rien de journalisé', () async {
      final (app, _, db) = await ownerSignedIn();
      addToCart(app);
      final auth = app.read(authProvider.notifier)..lock();

      await auth.verifyPin('482915');
      await pumpEventQueue();

      expect(app.read(cartProvider).items, hasLength(1));
      // Seul le premier choix est journalisé.
      expect(await switches(db), hasLength(1));
    });

    test('hors ligne depuis plus de 7 jours : le caissier est refusé, pas le '
        'propriétaire (TD-9)', () async {
      final (app, device, _) = await ownerSignedIn();
      final auth = app.read(authProvider.notifier);
      // Le caissier s'est connecté une fois en ligne (vérificateur local).
      await auth.switchOperator();
      auth.selectProfile(cashier);
      await auth.verifyPin('482916');
      await auth.switchOperator();
      device
        ..offline = true
        ..offlineTooLong = true;

      auth.selectProfile(cashier);
      await auth.verifyPin('482916');
      expect(_error(app), isA<OfflineTooLong>());

      auth
        ..chooseProfile()
        ..selectProfile(
          StoreMember(
            id: 'm1',
            displayName: 'Awa',
            role: MemberRole.owner,
            isActive: true,
            pinSet: true,
            credentialVersion: device.credentialVersion,
          ),
        );
      await auth.verifyPin('482915');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('PIN bloqué hors ligne : `pin_locked` à chaque attente, pas '
        'avant (phase 9)', () async {
      final (app, device, _) = await ownerSignedIn();
      final auth = app.read(authProvider.notifier);
      await auth.switchOperator();
      auth.selectProfile(cashier);
      await auth.verifyPin('482916');
      await auth.switchOperator();
      device.offline = true;

      auth.selectProfile(cashier);
      for (var i = 0; i < 4; i++) {
        await auth.verifyPin('000000');
      }
      expect(device.pinLocked, isEmpty);
      // Le 5e échec déclenche la première attente.
      await auth.verifyPin('000000');
      expect(device.pinLocked, ['c1']);
      expect(_error(app), isA<WrongPin>());
    });
  });

  group('Modifier le PIN (session ouverte)', () {
    /// Propriétaire connecté avec le code 482915.
    Future<(_Device, ProviderContainer, Auth)> signedIn() async {
      final device = _Device();
      final app = await device.launch();
      final auth = app.read(authProvider.notifier);
      await auth.login(phone, 'secret123');
      await app.read(stepUpSessionProvider.notifier).confirm('secret123');
      await auth.setupPin('482915');
      expect(_status(app), isA<AuthAuthenticated>());
      return (device, app, auth);
    }

    test('nouveau code accepté : session gardée, l’ancien ne vaut plus, '
        'même hors ligne', () async {
      final (device, app, auth) = await signedIn();
      await auth.changePin('731604');

      expect(_status(app), isA<AuthAuthenticated>());
      expect(device.serverPin, '731604');

      device.offline = true;
      auth.lock();
      await auth.verifyPin('482915');
      expect(_error(app), isA<WrongPin>());
      await auth.verifyPin('731604');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('panne de réseau : message en français, session et ancien code '
        'intacts', () async {
      final (device, app, auth) = await signedIn();
      device.offline = true;
      await expectLater(auth.changePin('731604'), throwsA(isA<String>()));

      expect(_status(app), isA<AuthAuthenticated>());
      expect(device.serverPin, '482915');
      auth.lock();
      await auth.verifyPin('482915');
      expect(_status(app), isA<AuthAuthenticated>());
    });

    test('mot de passe à redemander : StepUpRequiredException, session '
        'gardée', () async {
      final (device, app, auth) = await signedIn();
      app.read(stepUpSessionProvider.notifier).forget();
      await expectLater(
        auth.changePin('731604'),
        throwsA(isA<StepUpRequiredException>()),
      );
      expect(_status(app), isA<AuthAuthenticated>());
      expect(device.serverPin, '482915');

      await app.read(stepUpSessionProvider.notifier).confirm('secret123');
      await auth.changePin('731604');
      expect(device.serverPin, '731604');
    });
  });
}

/// Horloge monotone pilotée par le test.
class FakeMonotonicClock implements MonotonicClock {
  /// Valeur renvoyée.
  Duration now = const Duration(hours: 1);

  @override
  Future<Duration> elapsed() async => now;
}

/// Horloge monotone partagée par les dépôts de ce fichier.
final monotonic = FakeMonotonicClock();
