import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/offline_cause_interceptor.dart';

/// Appareil dont chaque requête échoue faute de résoudre le nom du serveur :
/// c'est ce que renvoie Dio aussi bien sans réseau qu'avec un DNS en panne.
class _HostLookupFails implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException.connectionError(
    requestOptions: options,
    reason: 'Failed host lookup',
    error: const SocketException('Failed host lookup: x'),
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<String> messageWhen({required bool online}) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://macaisse.example'))
      ..httpClientAdapter = _HostLookupFails()
      ..interceptors.add(OfflineCauseInterceptor(isOnline: () => online));
    try {
      await dio.get<void>('/x');
    } on DioException catch (e) {
      return parseException(e).message;
    }
    return 'aucune erreur';
  }

  test('aucun réseau : le message demande d’activer internet', () async {
    expect(
      await messageWhen(online: false),
      'Pas de connexion internet. Activez le Wi-Fi ou les données mobiles.',
    );
  });

  test('réseau actif : le message parle du serveur, pas d’internet', () async {
    expect(
      await messageWhen(online: true),
      'Serveur Ma Caisse introuvable sur ce réseau. Essayez un autre Wi-Fi '
      'ou les données mobiles.',
    );
  });
}
