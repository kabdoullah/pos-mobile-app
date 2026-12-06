import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/auth_interceptor.dart';
import 'package:mobile/core/network/device_contact_interceptor.dart';

import 'network_fake_token_storage.dart';

/// Répond [status] avec [headers] et note les requêtes reçues.
class _Adapter implements HttpClientAdapter {
  _Adapter({this.status = 200, this.headers = const {}});

  final int status;
  final Map<String, List<String>> headers;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{}',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late List<int> raised;
  DeviceContact? contact;

  DeviceContactInterceptor interceptor() => DeviceContactInterceptor(
    contact: () async => contact,
    onMinNextSeq: (min) async => raised.add(min),
  );

  Dio dio(_Adapter adapter) => Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter
    ..interceptors.add(interceptor());

  setUp(() {
    raised = [];
    contact = (seqHead: 12, rosterVersion: 3);
  });

  test(
    'en-têtes sur la synchro, la caisse, POST /sales et le refresh',
    () async {
      final adapter = _Adapter();
      final client = dio(adapter);
      await client.post<Object?>('/api/v1/sync/sales');
      await client.get<Object?>('/api/v1/cash-sessions/active');
      await client.post<Object?>('/api/v1/sales');
      await client.post<Object?>('/api/v1/auth/device/refresh');

      for (final request in adapter.requests) {
        expect(
          request.headers['X-Device-Seq-Head'],
          '12',
          reason: request.path,
        );
        expect(request.headers['X-Roster-Version'], '3', reason: request.path);
      }
    },
  );

  test('aucun en-tête ailleurs, ni sans appareil enregistré', () async {
    final adapter = _Adapter();
    final client = dio(adapter);
    await client.get<Object?>('/api/v1/sales');
    await client.get<Object?>('/api/v1/products');
    contact = null;
    await client.post<Object?>('/api/v1/sync/sales');

    for (final request in adapter.requests) {
      expect(request.headers.containsKey('X-Device-Seq-Head'), isFalse);
    }
  });

  test('version des membres inconnue : pas de X-Roster-Version', () async {
    contact = (seqHead: 0, rosterVersion: null);
    final adapter = _Adapter();
    await dio(adapter).post<Object?>('/api/v1/sync/sales');

    expect(adapter.requests.single.headers['X-Device-Seq-Head'], '0');
    expect(
      adapter.requests.single.headers.containsKey('X-Roster-Version'),
      isFalse,
    );
  });

  test('X-Min-Next-Seq appliqué, réponse en erreur comprise', () async {
    await dio(
      _Adapter(
        headers: {
          'x-min-next-seq': ['40'],
        },
      ),
    ).post<Object?>('/api/v1/sync/sales');
    await expectLater(
      dio(
        _Adapter(
          status: 401,
          headers: {
            'x-min-next-seq': ['55'],
          },
        ),
      ).post<Object?>('/api/v1/auth/device/refresh'),
      throwsA(isA<DioException>()),
    );

    expect(raised, [40, 55]);
  });

  test('file de synchronisation : jeton de l’appareil, pas celui de '
      'l’opérateur', () async {
    final tokens = FakeTokenStorage(
      accessToken: 'device-jwt',
      operatorToken: 'operator-jwt',
    );
    final adapter = _Adapter();
    final client = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter
      ..interceptors.add(AuthInterceptor(tokenStorage: tokens));

    await client.post<Object?>(
      '/api/v1/sync/sales',
      options: Options(extra: deviceTokenExtra),
    );
    await client.put<Object?>('/api/v1/sync/products');

    expect(adapter.requests[0].headers['Authorization'], 'Bearer device-jwt');
    expect(adapter.requests[1].headers['Authorization'], 'Bearer operator-jwt');
  });
}
