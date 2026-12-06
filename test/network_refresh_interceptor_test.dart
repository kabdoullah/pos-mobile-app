import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/refresh_interceptor.dart';
import 'package:mobile/core/network/session_refresher.dart';
import 'package:mocktail/mocktail.dart';

import 'network_fake_token_storage.dart';

class MockDio extends Mock implements Dio {}

void main() {
  setUpAll(() {
    registerFallbackValue(RequestOptions(path: ''));
  });

  late FakeTokenStorage tokens;
  late MockDio dio;
  late List<SessionEndReason> ended;
  late int legacyRefreshes;

  RefreshInterceptor build({
    Future<LegacySession> Function(String)? refreshLegacy,
    Future<DeviceSession> Function(String)? refreshDevice,
  }) => RefreshInterceptor(
    refresher: SessionRefresher(
      tokenStorage: tokens,
      refreshLegacy:
          refreshLegacy ??
          (_) async {
            legacyRefreshes++;
            return (accessToken: 'a2', refreshToken: 'r2');
          },
      refreshDevice: (secret, _) async => (
        device:
            await (refreshDevice ??
                (_) async => throw StateError('no device refresh'))(secret),
        operatorToken: null,
        operatorSessionEndReason: null,
      ),
      enrollLegacy: (_) async => throw StateError('no enroll'),
      onOperatorSessionEnded: () => ended.add(SessionEndReason.operatorEnded),
    ),
    onSessionEnded: ended.add,
    dio: dio,
  );

  setUp(() {
    tokens = FakeTokenStorage(accessToken: 'a1', refreshToken: 'r1');
    dio = MockDio();
    ended = [];
    legacyRefreshes = 0;
    when(() => dio.fetch<dynamic>(any())).thenAnswer(
      (invocation) async => Response(
        statusCode: 200,
        requestOptions: invocation.positionalArguments.first as RequestOptions,
      ),
    );
  });

  DioException unauthorized(
    RequestOptions options, {
    String code = 'UNAUTHORIZED',
  }) => DioException(
    requestOptions: options,
    response: Response(
      statusCode: 401,
      data: {'code': code, 'detail': 'Not authenticated'},
      requestOptions: options,
    ),
    type: DioExceptionType.badResponse,
  );

  RequestOptions products() => RequestOptions(path: '/api/v1/products');

  test(
    '401 → un renouvellement, jetons enregistrés, requête rejouée',
    () async {
      final handler = _TestErrorInterceptorHandler();

      await build().onError(unauthorized(products()), handler);

      expect(legacyRefreshes, 1);
      expect(tokens.accessToken, 'a2');
      expect(tokens.refreshToken, 'r2');
      expect(handler.resolvedResponse, isNotNull);
      expect(ended, isEmpty);
    },
  );

  test('renouvellement refusé → session expirée, erreur transmise', () async {
    final handler = _TestErrorInterceptorHandler();
    final interceptor = build(
      refreshLegacy: (_) async => throw UnauthorizedException(
        code: 'UNAUTHORIZED',
        detail: 'Invalid or expired refresh token.',
      ),
    );

    await interceptor.onError(unauthorized(products()), handler);

    expect(ended, [SessionEndReason.expired]);
    expect(handler.erroredError, isNotNull);
    expect(handler.resolvedResponse, isNull);
  });

  test('aucune session → session expirée', () async {
    tokens = FakeTokenStorage();
    final handler = _TestErrorInterceptorHandler();

    await build().onError(unauthorized(products()), handler);

    expect(legacyRefreshes, 0);
    expect(ended, [SessionEndReason.expired]);
    expect(handler.erroredError, isNotNull);
  });

  test(
    'renouvellement sans réponse → session gardée, erreur transmise',
    () async {
      tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
      final handler = _TestErrorInterceptorHandler();
      final interceptor = build(
        refreshDevice: (_) async => throw ConnectionException(),
      );

      await interceptor.onError(unauthorized(products()), handler);

      expect(ended, isEmpty);
      expect(tokens.deviceRefresh, 's1');
      expect(handler.erroredError?.error, isA<ConnectionException>());
    },
  );

  test('401 DEVICE_REVOKED → aucun renouvellement, appareil révoqué', () async {
    final handler = _TestErrorInterceptorHandler();

    await build().onError(
      unauthorized(products(), code: 'DEVICE_REVOKED'),
      handler,
    );

    expect(legacyRefreshes, 0);
    expect(ended, [SessionEndReason.deviceRevoked]);
    expect(handler.erroredError?.response?.statusCode, 401);
    verifyNever(() => dio.fetch<dynamic>(any()));
  });

  test('401 OPERATOR_SESSION_EXPIRED → aucun renouvellement, jeton '
      'd’opérateur oublié, fin de session signalée', () async {
    tokens = FakeTokenStorage(
      accessToken: 'a1',
      refreshToken: 'r1',
      operatorToken: 'op1',
    );
    final handler = _TestErrorInterceptorHandler();

    await build().onError(
      unauthorized(products(), code: 'OPERATOR_SESSION_EXPIRED'),
      handler,
    );

    expect(legacyRefreshes, 0);
    expect(tokens.operatorToken, isNull);
    expect(tokens.accessToken, 'a1');
    expect(ended, [SessionEndReason.operatorEnded]);
    expect(handler.erroredError, isNotNull);
  });

  test('renouvellement refusé DEVICE_REVOKED → appareil révoqué', () async {
    tokens = FakeTokenStorage(accessToken: 'a1', deviceRefresh: 's1');
    final handler = _TestErrorInterceptorHandler();
    final interceptor = build(
      refreshDevice: (_) async =>
          throw DeviceRevokedException(detail: 'Device is revoked.'),
    );

    await interceptor.onError(unauthorized(products()), handler);

    expect(ended, [SessionEndReason.deviceRevoked]);
    expect(handler.resolvedResponse, isNull);
  });

  test('401 concurrents → un seul renouvellement', () async {
    final gate = Completer<void>();
    final interceptor = build(
      refreshLegacy: (_) async {
        legacyRefreshes++;
        await gate.future;
        return (accessToken: 'a2', refreshToken: 'r2');
      },
    );
    final handlers = List.generate(3, (_) => _TestErrorInterceptorHandler());

    final futures = [
      for (final h in handlers)
        interceptor.onError(unauthorized(products()), h),
    ];
    await Future<void>.delayed(Duration.zero);
    gate.complete();
    await Future.wait(futures);

    expect(legacyRefreshes, 1);
    expect(ended, isEmpty);
    for (final h in handlers) {
      expect(h.resolvedResponse, isNotNull);
    }
  });

  test('401 sur une requête déjà rejouée : pas de renouvellement', () async {
    final options = RequestOptions(
      path: '/api/v1/categories',
      extra: {'refresh_replayed': true},
    );
    final handler = _TestErrorInterceptorHandler();

    await build().onError(unauthorized(options), handler);

    expect(legacyRefreshes, 0);
    verifyNever(() => dio.fetch<dynamic>(any()));
    expect(handler.erroredError?.response?.statusCode, 401);
  });

  test('401 sur une route publique : pas de renouvellement', () async {
    final handler = _TestErrorInterceptorHandler();

    await build().onError(
      unauthorized(RequestOptions(path: '/api/v1/auth/login')),
      handler,
    );

    expect(legacyRefreshes, 0);
    expect(ended, isEmpty);
  });

  test('rejeu refusé par le serveur : erreur transmise', () async {
    final options = products();
    final refused = DioException(
      requestOptions: options,
      response: Response(statusCode: 422, requestOptions: options),
      type: DioExceptionType.badResponse,
    );
    when(() => dio.fetch<dynamic>(any())).thenThrow(refused);
    final handler = _TestErrorInterceptorHandler();

    await build().onError(unauthorized(options), handler);

    expect(handler.erroredError, same(refused));
    expect(handler.resolvedResponse, isNull);
  });

  test('401 sur un envoi de photo : rejoué avec un FormData neuf', () async {
    final form = FormData.fromMap({'name': 'photo'});
    // Premier envoi : Dio finalise le FormData, qui ne peut plus repartir.
    await form.finalize().drain<void>();
    final options = RequestOptions(
      path: '/api/v1/products/p1/image',
      method: 'PUT',
      data: form,
    );

    await build().onError(
      unauthorized(options),
      _TestErrorInterceptorHandler(),
    );

    final replayed =
        verify(() => dio.fetch<dynamic>(captureAny())).captured.single
            as RequestOptions;
    final data = replayed.data as FormData;
    expect(identical(data, form), isFalse);
    expect(data.isFinalized, isFalse);
    expect(data.fields.single.value, 'photo');
  });

  test('erreur autre que 401 : transmise telle quelle', () async {
    final options = products();
    final error = DioException(
      requestOptions: options,
      response: Response(statusCode: 422, requestOptions: options),
      type: DioExceptionType.badResponse,
    );
    final handler = _TestErrorInterceptorHandler();

    await build().onError(error, handler);

    expect(legacyRefreshes, 0);
    expect(ended, isEmpty);
    expect(handler.erroredError, same(error));
  });
}

/// Double de test pour ErrorInterceptorHandler qui suit les appels
/// resolve/error.
class _TestErrorInterceptorHandler extends ErrorInterceptorHandler {
  Response<dynamic>? resolvedResponse;
  DioException? erroredError;

  @override
  void resolve(Response<dynamic> response) => resolvedResponse = response;

  @override
  void next(DioException err) => erroredError = err;
}
