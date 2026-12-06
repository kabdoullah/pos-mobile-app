import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/error_mapper.dart';
import 'package:mobile/core/network/member_access_interceptor.dart';
import 'package:mobile/core/network/refresh_interceptor.dart';

class _RecordingHandler extends ErrorInterceptorHandler {
  DioException? passed;

  @override
  void next(DioException err) => passed = err;
}

DioException _forbidden(String code, {String path = '/api/v1/sales'}) {
  final options = RequestOptions(path: path);
  return DioException(
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: 403,
      data: {
        'detail': code == 'PERMISSION_DENIED'
            ? 'You do not have permission to do this.'
            : 'Sign in with your PIN to do this.',
        'code': code,
        'details': {'permission': 'sales.view_all'},
      },
    ),
  );
}

void main() {
  late List<SessionEndReason> reasons;
  late MemberAccessInterceptor interceptor;

  setUp(() {
    reasons = [];
    interceptor = MemberAccessInterceptor(onSessionEnded: reasons.add);
  });

  test('parseException : codes et messages français', () {
    final denied = parseException(_forbidden('PERMISSION_DENIED'));
    final required = parseException(_forbidden('OPERATOR_SESSION_REQUIRED'));

    expect(denied, isA<PermissionDeniedException>());
    expect(required, isA<OperatorSessionRequiredException>());
    expect(errorToFrench(denied), "Vous n'avez pas accès à cette action.");
    expect(
      errorToFrench(required),
      'Saisissez votre PIN pour faire cette action.',
    );
  });

  test('PERMISSION_DENIED : profil relu, erreur transmise', () {
    final handler = _RecordingHandler();
    final error = _forbidden('PERMISSION_DENIED');

    interceptor.onError(error, handler);

    expect(reasons, [SessionEndReason.permissionsChanged]);
    expect(handler.passed, same(error));
  });

  test('OPERATOR_SESSION_REQUIRED sur un écran : PIN redemandé', () {
    final handler = _RecordingHandler();

    interceptor.onError(_forbidden('OPERATOR_SESSION_REQUIRED'), handler);

    expect(reasons, [SessionEndReason.operatorEnded]);
    expect(handler.passed, isNotNull);
  });

  test('OPERATOR_SESSION_REQUIRED pendant la synchro : aucun écran PIN', () {
    final handler = _RecordingHandler();

    interceptor.onError(
      _forbidden('OPERATOR_SESSION_REQUIRED', path: '/api/v1/sync/products'),
      handler,
    );

    expect(reasons, isEmpty);
    expect(handler.passed, isNotNull);
  });

  test('un autre 403 ne déclenche rien', () {
    interceptor.onError(_forbidden('STEP_UP_REQUIRED'), _RecordingHandler());

    expect(reasons, isEmpty);
  });
}
