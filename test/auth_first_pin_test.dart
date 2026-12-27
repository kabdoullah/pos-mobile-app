import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mobile/features/auth/data/models/auth_models.dart';
import 'package:mobile/features/auth/presentation/pages/pin_setup_page.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/devices/presentation/widgets/step_up_sheet.dart';

class _FakeAuth extends Auth {
  _FakeAuth({required this.authorized});

  /// L'app a de quoi créer le PIN sans mot de passe.
  final bool authorized;
  final pins = <String>[];

  @override
  Future<AuthStatus> build() async =>
      const AuthPinSetupRequired(isFirstPin: true);

  @override
  Future<void> setupPin(String pin) async {
    if (!authorized) throw StepUpRequiredException(detail: 'step-up');
    pins.add(pin);
  }
}

Future<void> _choosePin(WidgetTester tester, _FakeAuth auth) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(() => auth)],
      child: MaterialApp(theme: AppTheme.light(), home: const PinSetupPage()),
    ),
  );
  await tester.pumpAndSettle();
  // Saisie, puis confirmation.
  for (final digit in '482915482915'.split('')) {
    await tester.tap(find.bySemanticsLabel(digit).last);
    await tester.pump(const Duration(milliseconds: 250));
  }
  await tester.pumpAndSettle();
}

/// Répond toujours par un jeton d'opérateur et garde les en-têtes reçus.
class _Adapter implements HttpClientAdapter {
  Map<String, dynamic> headers = const {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers = options.headers;
    return ResponseBody.fromString(
      '{"access_token":"op","member":{"id":"m1","display_name":"Awa",'
      '"role":"owner","credential_version":2,"pin_set":true}}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('autorisation reçue à la connexion : PIN enregistré sans '
      'demander le mot de passe (UX-01)', (tester) async {
    final auth = _FakeAuth(authorized: true);
    await _choosePin(tester, auth);
    expect(find.byType(StepUpSheet), findsNothing);
    expect(auth.pins, ['482915']);
  });

  testWidgets('sans autorisation valable : le mot de passe est demandé', (
    tester,
  ) async {
    await _choosePin(tester, _FakeAuth(authorized: false));
    expect(find.byType(StepUpSheet), findsOneWidget);
  });

  test('en-têtes du premier PIN : seulement la preuve disponible', () async {
    final adapter = _Adapter();
    final api = AuthRemoteDataSource(
      Dio(BaseOptions(baseUrl: 'https://test.invalid'))
        ..httpClientAdapter = adapter,
    );
    const request = PinInitializeRequestDto(pin: '482915');

    await api.initializePin(request, firstPinToken: 'premier-pin');
    expect(adapter.headers['X-First-Pin-Token'], 'premier-pin');
    expect(adapter.headers.containsKey('X-Step-Up-Token'), isFalse);

    await api.initializePin(request, stepUpToken: 'step-up');
    expect(adapter.headers['X-Step-Up-Token'], 'step-up');
    expect(adapter.headers.containsKey('X-First-Pin-Token'), isFalse);
  });

  test('connexion : autorisation lue, absente avec un ancien serveur', () {
    final json = {'access_token': 'a', 'token_type': 'bearer', 'expires_in': 1};
    expect(TokenResponseDto.fromJson(json).firstPinToken, isNull);
    expect(
      TokenResponseDto.fromJson({
        ...json,
        'first_pin_token': 'premier-pin',
      }).firstPinToken,
      'premier-pin',
    );
  });
}
