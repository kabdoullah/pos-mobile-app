import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/error_mapper.dart';

DioException _dio(DioExceptionType type, {int? status, Object? data}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response<Object?>(
            requestOptions: options,
            statusCode: status,
            data: data,
          ),
  );
}

void main() {
  test('une connexion impossible donne le message « serveur injoignable »', () {
    expect(
      errorToFrench(_dio(DioExceptionType.connectionError)),
      ConnectionException.unreachableMessage,
    );
  });

  test('un délai dépassé donne le message « connexion trop lente »', () {
    expect(
      errorToFrench(_dio(DioExceptionType.receiveTimeout)),
      ConnectionException.timeoutMessage,
    );
  });

  test('un 502 en HTML donne le message serveur', () {
    expect(
      errorToFrench(
        _dio(DioExceptionType.badResponse, status: 502, data: '<html>'),
      ),
      contains('serveur'),
    );
  });

  test('un détail connu reste traduit', () {
    expect(
      errorToFrench(
        _dio(
          DioExceptionType.badResponse,
          status: 404,
          data: {'detail': 'Product not found.'},
        ),
      ),
      'Produit introuvable',
    );
  });

  test('un 404 au détail inconnu donne un message par statut', () {
    expect(
      errorToFrench(
        ApiException(statusCode: 404, code: 'X', detail: 'Movement missing'),
      ),
      contains('introuvable'),
    );
  });

  test('erreur interne de Dio (sans réseau en cause) : pas « hors ligne »', () {
    final e = DioException(
      requestOptions: RequestOptions(path: '/x'),
      error: StateError('The FormData has already been finalized'),
    );
    expect(errorToFrench(e), 'Une erreur est survenue.');
  });

  test('une exception non réseau garde le message générique', () {
    expect(errorToFrench(StateError('x')), 'Une erreur est survenue.');
  });
}
