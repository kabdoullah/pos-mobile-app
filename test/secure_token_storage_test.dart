import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mobile/core/storage/secure_token_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'pin_storage_test.dart' show InMemorySecureStorage;

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  group('SecureTokenStorage', () {
    late MockSecureStorage mockStorage;
    late SecureTokenStorage tokenStorage;

    setUp(() {
      mockStorage = MockSecureStorage();
      tokenStorage = SecureTokenStorage(secureStorage: mockStorage);
    });

    String createJwt({String? userId, String? storeId}) {
      const header = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9';
      final payload = {
        'sub': userId ?? '550e8400-e29b-41d4-a716-446655440000',
        'exp':
            DateTime.now()
                .add(const Duration(hours: 1))
                .millisecondsSinceEpoch ~/
            1000,
        'type': 'access',
        'store_id': ?storeId,
      };
      final payloadEncoded = base64Url
          .encode(utf8.encode(jsonEncode(payload)))
          .replaceAll('=', '');
      const signature = 'dummy_signature';
      return '$header.$payloadEncoded.$signature';
    }

    test('saveTokens stores access and refresh tokens', () async {
      const accessToken = 'access_token_test';
      const refreshToken = 'refresh_token_test';

      when(
        () => mockStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});

      await tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      verify(
        () => mockStorage.write(key: 'access_token', value: accessToken),
      ).called(1);
      verify(
        () => mockStorage.write(key: 'refresh_token', value: refreshToken),
      ).called(1);
    });

    test('saveTokens extracts and stores user_id from JWT', () async {
      const userId = '550e8400-e29b-41d4-a716-446655440000';
      const refreshToken = 'refresh_token_test';
      final accessToken = createJwt(userId: userId);

      when(
        () => mockStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});

      await tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      verify(() => mockStorage.write(key: 'user_id', value: userId)).called(1);
    });

    test('saveTokens extracts and stores store_id from JWT', () async {
      const storeId = '660e8400-e29b-41d4-a716-446655440000';
      const refreshToken = 'refresh_token_test';
      final accessToken = createJwt(storeId: storeId);

      when(
        () => mockStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});

      await tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      verify(
        () => mockStorage.write(key: 'store_id', value: storeId),
      ).called(1);
    });

    test('getAccessToken returns stored token', () async {
      const token = 'access_token_test';
      when(
        () => mockStorage.read(key: 'operator_token'),
      ).thenAnswer((_) async => null);
      when(
        () => mockStorage.read(key: 'access_token'),
      ).thenAnswer((_) async => token);

      final result = await tokenStorage.getAccessToken();

      expect(result, token);
    });

    test('getAccessToken : le jeton d’opérateur passe avant celui de '
        'l’appareil', () async {
      when(
        () => mockStorage.read(key: 'operator_token'),
      ).thenAnswer((_) async => 'operator');
      when(
        () => mockStorage.read(key: 'access_token'),
      ).thenAnswer((_) async => 'device');

      expect(await tokenStorage.getAccessToken(), 'operator');
    });

    test('getRefreshToken returns stored token', () async {
      const token = 'refresh_token_test';
      when(
        () => mockStorage.read(key: 'refresh_token'),
      ).thenAnswer((_) async => token);

      final result = await tokenStorage.getRefreshToken();

      expect(result, token);
    });

    test('getUserId returns stored user ID', () async {
      const userId = '550e8400-e29b-41d4-a716-446655440000';
      when(
        () => mockStorage.read(key: 'user_id'),
      ).thenAnswer((_) async => userId);

      final result = await tokenStorage.getUserId();

      expect(result, userId);
    });

    test('getStoreId returns stored store ID', () async {
      const storeId = '660e8400-e29b-41d4-a716-446655440000';
      when(
        () => mockStorage.read(key: 'store_id'),
      ).thenAnswer((_) async => storeId);

      final result = await tokenStorage.getStoreId();

      expect(result, storeId);
    });

    test('clearTokens deletes all stored tokens and IDs', () async {
      when(
        () => mockStorage.delete(key: any(named: 'key')),
      ).thenAnswer((_) async {});

      await tokenStorage.clearTokens();

      verify(() => mockStorage.delete(key: 'access_token')).called(1);
      verify(() => mockStorage.delete(key: 'refresh_token')).called(1);
      verify(() => mockStorage.delete(key: 'user_id')).called(1);
      verify(() => mockStorage.delete(key: 'store_id')).called(1);
    });
  });

  group('SecureTokenStorage — appareil enregistré', () {
    late _RecordingSecureStorage storage;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      storage = _RecordingSecureStorage();
    });

    SecureTokenStorage build({bool isIOS = false}) =>
        SecureTokenStorage(secureStorage: storage, isIOS: isIOS);

    test('saveDeviceSession : secret écrit en premier, ancien refresh '
        'oublié', () async {
      await storage.write(key: 'refresh_token', value: 'legacy');
      storage.writes.clear();

      await build().saveDeviceSession(
        accessToken: 'header.e30.sig',
        deviceId: 'd1',
        deviceRefresh: 'store.d1.secret',
      );

      expect(storage.writes.first, 'device_refresh');
      expect(await build().getDeviceRefresh(), 'store.d1.secret');
      expect(await build().getAccessToken(), 'header.e30.sig');
      expect(await build().getRefreshToken(), isNull);
    });

    test('clearTokens efface aussi le secret d’appareil', () async {
      await build().saveDeviceSession(
        accessToken: 'header.e30.sig',
        deviceId: 'd1',
        deviceRefresh: 'secret',
      );

      await build().clearTokens();

      expect(await build().getDeviceRefresh(), isNull);
      expect(await storage.read(key: 'device_id'), isNull);
    });

    test('iOS, installation neuve : secrets de l’installation précédente '
        'effacés', () async {
      await storage.write(key: 'device_refresh', value: 'old-secret');
      await storage.write(key: 'access_token', value: 'old-access');

      await build(isIOS: true).forgetPreviousInstallSecrets();

      expect(await storage.read(key: 'device_refresh'), isNull);
      expect(await storage.read(key: 'access_token'), isNull);
    });

    test('iOS, mise à jour depuis une version sans marqueur : session '
        'gardée', () async {
      await SharedPreferencesAsync().setInt('min_app_build', 14);
      await storage.write(key: 'refresh_token', value: 'legacy');

      await build(isIOS: true).forgetPreviousInstallSecrets();

      expect(await storage.read(key: 'refresh_token'), 'legacy');
    });

    test('marqueur posé : plus jamais d’effacement', () async {
      await build(isIOS: true).forgetPreviousInstallSecrets();
      await storage.write(key: 'device_refresh', value: 'secret');

      await build(isIOS: true).forgetPreviousInstallSecrets();

      expect(await storage.read(key: 'device_refresh'), 'secret');
    });

    test('Android : le Keystore ne survit pas, rien à effacer', () async {
      await storage.write(key: 'device_refresh', value: 'secret');

      await build().forgetPreviousInstallSecrets();

      expect(await storage.read(key: 'device_refresh'), 'secret');
    });
  });
}

/// Stockage en mémoire qui retient l'ordre des écritures.
class _RecordingSecureStorage extends InMemorySecureStorage {
  final List<String> writes = [];

  @override
  Future<void> write({
    required String key,
    required String? value,
    // ignore: avoid_annotating_with_dynamic
    iOptions,
    aOptions,
    lOptions,
    webOptions,
    mOptions,
    wOptions,
  }) {
    writes.add(key);
    return super.write(key: key, value: value);
  }
}
