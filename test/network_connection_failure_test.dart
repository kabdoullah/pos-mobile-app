import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/error_mapper.dart';

DioException _dio(DioExceptionType type, [Object? cause]) => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: type,
  error: cause,
);

void main() {
  // UX-02 : une panne sans réponse n'est pas toujours une absence d'internet.
  final cases = <String, (DioException, String)>{
    'nom du serveur introuvable (DNS)': (
      _dio(
        DioExceptionType.connectionError,
        const SocketException(
          "Failed host lookup: 'macaisse.example'",
          osError: OSError('No address associated with hostname', 7),
        ),
      ),
      'Serveur Ma Caisse introuvable sur ce réseau. Essayez un autre Wi-Fi '
          'ou les données mobiles.',
    ),
    'connexion refusée': (
      _dio(
        DioExceptionType.connectionError,
        const SocketException(
          'Connection refused',
          osError: OSError('Connection refused', 111),
        ),
      ),
      'Le serveur Ma Caisse ne répond pas. Réessayez dans quelques minutes.',
    ),
    // Constaté sur le téléphone : un DNS qui ne connaît pas le serveur peut
    // mettre plus de 12 s à le dire.
    'connexion jamais ouverte (DNS muet ou lent)': (
      _dio(DioExceptionType.connectionTimeout),
      'Serveur Ma Caisse introuvable sur ce réseau. Essayez un autre Wi-Fi '
          'ou les données mobiles.',
    ),
    'réponse trop longue': (
      _dio(DioExceptionType.receiveTimeout),
      'La connexion est trop lente. Réessayez ou changez de réseau.',
    ),
  };

  for (final MapEntry(key: name, value: (error, message)) in cases.entries) {
    test(name, () {
      expect(errorToFrench(error), message);
      // Le PIN hors ligne et le renouvellement de session reposent sur ce
      // type : il doit rester le même pour toutes les pannes.
      expect(parseException(error), isA<ConnectionException>());
    });
  }

  test('la cause trouvée pendant un renouvellement de session est gardée', () {
    // RefreshInterceptor enveloppe l'échec du renouvellement.
    final cause = parseException(
      _dio(
        DioExceptionType.connectionError,
        const SocketException('Failed host lookup: x'),
      ),
    );
    final wrapped = _dio(DioExceptionType.unknown, cause);
    expect(parseException(wrapped).message, cause.message);
  });
}
