import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../device/device_descriptor.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';
import 'member_access_interceptor.dart';
import 'refresh_interceptor.dart';
import 'session_refresher.dart';
import 'store_suspended_interceptor.dart';
import 'token_storage.dart';

/// Construit le [SessionRefresher] : ses appels passent par un Dio sans
/// intercepteurs (pas de boucle de renouvellement, pas de jeton ajouté).
SessionRefresher buildSessionRefresher({
  required TokenStorage tokenStorage,
  required Future<DeviceDescriptor> Function() deviceDescriptor,
  void Function()? onOperatorSessionEnded,
}) {
  final refreshDio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiUrl,
      connectTimeout: const Duration(
        seconds: AppConfig.httpConnectTimeoutSeconds,
      ),
      receiveTimeout: const Duration(
        seconds: AppConfig.httpReceiveTimeoutSeconds,
      ),
      contentType: 'application/json',
      validateStatus: null,
    ),
  );

  /// POST [path] ; le corps JSON de la réponse 200, sinon l'exception du
  /// projet (réseau, refus du serveur).
  Future<Map<String, dynamic>> post(String path, Object body) async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await refreshDio.post<Map<String, dynamic>>(path, data: body);
    } on DioException catch (e) {
      throw parseException(e);
    }
    if (response.statusCode != 200) {
      throw parseException(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
        ),
      );
    }
    final data = response.data;
    if (data == null) {
      throw ApiException(
        statusCode: 500,
        code: 'INVALID_REFRESH_RESPONSE',
        detail: 'Réponse serveur invalide.',
      );
    }
    return data;
  }

  DeviceSession deviceSessionOf(Map<String, dynamic> data) => (
    accessToken: data['access_token'] as String,
    deviceId: data['device_id'] as String,
    deviceRefresh: data['device_refresh'] as String,
  );

  return SessionRefresher(
    tokenStorage: tokenStorage,
    onOperatorSessionEnded: onOperatorSessionEnded,
    refreshDevice: (secret, operatorToken) async {
      final data = await post('/api/v1/auth/device/refresh', {
        'device_refresh': secret,
        'operator_token': ?operatorToken,
      });
      final operator = data['operator'];
      return (
        device: deviceSessionOf(data),
        operatorToken: operator is Map<String, dynamic>
            ? operator['access_token'] as String?
            : null,
        operatorSessionEndReason:
            data['operator_session_end_reason'] as String?,
      );
    },
    refreshLegacy: (refreshToken) async {
      final data = await post('/api/v1/auth/refresh', {
        'refresh_token': refreshToken,
      });
      return (
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
    },
    enrollLegacy: (refreshToken) async => deviceSessionOf(
      await post('/api/v1/devices/enroll', {
        'refresh_token': refreshToken,
        'device': (await deviceDescriptor()).toJson(),
      }),
    ),
  );
}

/// Construit et configure une instance Dio avec auth JWT, rafraîchissement et
/// gestion des erreurs.
Dio buildDio({
  required TokenStorage tokenStorage,
  required SessionRefresher refresher,
  required void Function(SessionEndReason reason) onSessionEnded,
  required void Function(StoreSuspendedException suspension) onStoreSuspended,
}) {
  // Instance Dio principale.
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiUrl,
      connectTimeout: const Duration(
        seconds: AppConfig.httpConnectTimeoutSeconds,
      ),
      receiveTimeout: const Duration(
        seconds: AppConfig.httpReceiveTimeoutSeconds,
      ),
      contentType: 'application/json',
      validateStatus: (status) =>
          status != null && status >= 200 && status < 300,
    ),
  );

  // Ajout des intercepteurs.
  dio.interceptors.add(AuthInterceptor(tokenStorage: tokenStorage));
  dio.interceptors.add(
    RefreshInterceptor(
      refresher: refresher,
      onSessionEnded: onSessionEnded,
      dio: dio,
    ),
  );
  // Après le rafraîchissement : voit aussi un refus de refresh pour
  // suspension, que RefreshInterceptor enveloppe sans expirer la session.
  dio.interceptors.add(
    StoreSuspendedInterceptor(onStoreSuspended: onStoreSuspended),
  );
  dio.interceptors.add(MemberAccessInterceptor(onSessionEnded: onSessionEnded));

  // Logs de débogage en dev.
  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        requestBody: false,
        responseBody: true,
        responseHeader: false,
        logPrint: (obj) {
          developer.log(obj.toString(), name: 'Dio');
        },
      ),
    );
  }

  return dio;
}
