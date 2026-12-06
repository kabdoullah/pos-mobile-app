import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mobile/features/auth/data/datasources/member_pin_verifier_storage.dart';
import 'package:mobile/core/time/monotonic_clock.dart';
import 'pin_storage_test.dart' show InMemorySecureStorage;
import 'package:mobile/core/device/device_descriptor.dart';
import 'package:mobile/core/network/session_refresher.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/error_mapper.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/storage/pin_storage.dart';
import 'package:mobile/core/storage/secure_token_storage.dart';
import 'package:mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:mobile/features/auth/data/models/auth_models.dart';
import 'package:mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:mobile/features/auth/domain/entities/support_contact.dart';
import 'package:mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:mobile/features/auth/presentation/pages/reset_password_page.dart';
import 'package:mobile/features/auth/providers/auth_di_providers.dart';

class _MockRemote extends Mock implements AuthRemoteDataSource {}

class _MockRepo extends Mock implements AuthRepository {}

class _MockTokenStorage extends Mock implements SecureTokenStorage {}

class _MockPinStorage extends Mock implements PinStorage {}

const _token = 'tok-123';
const _newPassword = 'nouveau123';

DioException _http(int status, Map<String, Object?> body) => DioException(
  requestOptions: RequestOptions(path: '/api/v1/auth/reset-password'),
  response: Response(
    requestOptions: RequestOptions(path: '/api/v1/auth/reset-password'),
    statusCode: status,
    data: body,
  ),
);

ApiException _invalidToken() => ApiException(
  statusCode: 422,
  code: 'VALIDATION_ERROR',
  detail: 'Invalid or expired token.',
);

/// Monte la page via go_router, comme à l'ouverture du lien de l'email.
Future<_MockRepo> _pump(
  WidgetTester tester, {
  String? token = _token,
  SupportContact support = const SupportContact(),
}) async {
  final repo = _MockRepo();
  when(repo.getSupportContact).thenAnswer((_) async => support);
  final router = GoRouter(
    initialLocation: token == null
        ? Routes.resetPassword
        // Format du lien de l'email : token dans le fragment.
        : '${Routes.resetPassword}#token=$token',
    routes: [
      GoRoute(
        path: Routes.resetPassword,
        builder: (context, state) =>
            ResetPasswordPage(token: resetTokenFrom(state.uri)),
      ),
      GoRoute(
        path: Routes.emailLogin,
        builder: (context, state) => const Scaffold(body: Text('LOGIN')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> _fill(WidgetTester tester, String password, String confirm) async {
  await tester.enterText(find.byType(TextField).at(0), password);
  await tester.enterText(find.byType(TextField).at(1), confirm);
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) => _tapVisible(tester, 'Enregistrer');

/// Fait défiler jusqu'au bouton (formulaire plus haut que l'écran de test).
Future<void> _tapVisible(WidgetTester tester, String label) async {
  final button = find.text(label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const ResetPasswordRequestDto(token: '', newPassword: ''),
    );
  });

  group('AuthRepositoryImpl.resetPassword', () {
    late _MockRemote remote;
    late AuthRepositoryImpl repo;

    setUp(() {
      remote = _MockRemote();
      repo = AuthRepositoryImpl(
        dataSource: remote,
        tokenStorage: _MockTokenStorage(),
        pinStorage: _MockPinStorage(),
        sessionRefresher: _refresher(),
        verifiers: MemberPinVerifierStorage(
          secureStorage: InMemorySecureStorage(),
        ),
        monotonicClock: monotonic,
        deviceDescriptor: () async => _descriptor,
      );
    });

    test('envoie le token et le nouveau mot de passe', () async {
      when(() => remote.resetPassword(any())).thenAnswer((_) async {});

      await repo.resetPassword(token: _token, newPassword: _newPassword);

      final sent =
          verify(() => remote.resetPassword(captureAny())).captured.single
              as ResetPasswordRequestDto;
      expect(sent.toJson(), {'token': _token, 'new_password': _newPassword});
    });

    test('token refusé → ApiException 422 sans champ', () async {
      when(() => remote.resetPassword(any())).thenThrow(
        _http(422, {
          'detail': 'Invalid or expired token.',
          'code': 'VALIDATION_ERROR',
        }),
      );

      await expectLater(
        repo.resetPassword(token: _token, newPassword: _newPassword),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.field, 'field', isNull),
        ),
      );
    });

    test(
      'rate limiting (429) → message français, pas « lien invalide »',
      () async {
        when(() => remote.resetPassword(any())).thenThrow(
          _http(429, {
            'detail': 'Too many requests. Try again later.',
            'code': 'RATE_LIMITED',
            'field': null,
          }),
        );

        Object? error;
        try {
          await repo.resetPassword(token: _token, newPassword: _newPassword);
        } on Object catch (e) {
          error = e;
        }
        expect(
          error,
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 429),
        );
        expect(
          errorToFrench(error!),
          'Trop de tentatives. Réessayez dans quelques minutes.',
        );
      },
    );
  });

  group('AuthRepositoryImpl.getSupportContact', () {
    late _MockRemote remote;
    late AuthRepositoryImpl repo;

    setUp(() {
      remote = _MockRemote();
      repo = AuthRepositoryImpl(
        dataSource: remote,
        tokenStorage: _MockTokenStorage(),
        pinStorage: _MockPinStorage(),
        sessionRefresher: _refresher(),
        verifiers: MemberPinVerifierStorage(
          secureStorage: InMemorySecureStorage(),
        ),
        monotonicClock: monotonic,
        deviceDescriptor: () async => _descriptor,
      );
    });

    test('mappe la réponse du serveur', () async {
      when(remote.getSupportContact).thenAnswer(
        (_) async => const SupportContactDto(
          supportContact: 'support@pos.ci',
          supportWhatsApp: '+2250700000000',
        ),
      );

      final support = await repo.getSupportContact();

      expect(support.contact, 'support@pos.ci');
      expect(support.whatsApp, '+2250700000000');
    });

    test('hors ligne : coordonnées vides, sans erreur', () async {
      when(remote.getSupportContact).thenThrow(
        DioException(requestOptions: RequestOptions(path: '/api/v1/support')),
      );

      final support = await repo.getSupportContact();

      expect(support.contact, isNull);
      expect(support.whatsApp, isNull);
    });
  });

  group('resetTokenFrom', () {
    test('lit le token dans le fragment', () {
      expect(
        resetTokenFrom(Uri.parse('https://x.ci/auth/reset-password#token=abc')),
        'abc',
      );
    });

    test('accepte encore un token en query (anciens liens)', () {
      expect(
        resetTokenFrom(Uri.parse('https://x.ci/auth/reset-password?token=abc')),
        'abc',
      );
    });

    test('null sans token', () {
      expect(
        resetTokenFrom(Uri.parse('https://x.ci/auth/reset-password')),
        isNull,
      );
    });
  });

  group('ResetPasswordPage', () {
    testWidgets('mots de passe différents : rien n\'est envoyé', (
      tester,
    ) async {
      final repo = await _pump(tester);

      await _fill(tester, _newPassword, 'autre1234');
      await _submit(tester);

      expect(find.text('Les deux mots de passe sont différents.'), findsOne);
      verifyNever(
        () => repo.resetPassword(
          token: any(named: 'token'),
          newPassword: any(named: 'newPassword'),
        ),
      );
    });

    testWidgets('mot de passe trop court : rien n\'est envoyé', (tester) async {
      final repo = await _pump(tester);

      await _fill(tester, 'court', 'court');
      await _submit(tester);

      expect(find.text('Trop court : au moins 8 caractères.'), findsOne);
      verifyNever(
        () => repo.resetPassword(
          token: any(named: 'token'),
          newPassword: any(named: 'newPassword'),
        ),
      );
    });

    testWidgets('succès : enregistre puis renvoie à la connexion', (
      tester,
    ) async {
      final repo = await _pump(tester);
      when(
        () => repo.resetPassword(token: _token, newPassword: _newPassword),
      ).thenAnswer((_) async {});

      await _fill(tester, _newPassword, _newPassword);
      await _submit(tester);

      verify(
        () => repo.resetPassword(token: _token, newPassword: _newPassword),
      ).called(1);
      expect(find.text('LOGIN'), findsOne);
      expect(find.text('Mot de passe modifié. Connectez-vous.'), findsOne);
    });

    testWidgets('token refusé : affiche « lien invalide »', (tester) async {
      final repo = await _pump(tester);
      when(
        () => repo.resetPassword(
          token: any(named: 'token'),
          newPassword: any(named: 'newPassword'),
        ),
      ).thenThrow(_invalidToken());

      await _fill(tester, _newPassword, _newPassword);
      await _submit(tester);

      expect(find.text('Lien invalide ou expiré'), findsOne);
      await _tapVisible(tester, 'Retour à la connexion');
      expect(find.text('LOGIN'), findsOne);
    });

    testWidgets('erreur réseau : reste sur le formulaire avec un bandeau', (
      tester,
    ) async {
      final repo = await _pump(tester);
      when(
        () => repo.resetPassword(
          token: any(named: 'token'),
          newPassword: any(named: 'newPassword'),
        ),
      ).thenThrow(ConnectionException());

      await _fill(tester, _newPassword, _newPassword);
      await _submit(tester);

      expect(find.text('Modification impossible'), findsOne);
      expect(find.text(ConnectionException.offlineMessage), findsOne);
      expect(find.text('Enregistrer'), findsOne);
    });

    testWidgets('lien sans token : affiche « lien invalide »', (tester) async {
      await _pump(tester, token: null);

      expect(find.text('Lien invalide ou expiré'), findsOne);
      expect(find.text('Enregistrer'), findsNothing);
      // Support non configuré : aucun bouton de contact.
      expect(find.text('WhatsApp'), findsNothing);
    });

    testWidgets('lien invalide : propose de contacter le support', (
      tester,
    ) async {
      await _pump(
        tester,
        token: null,
        support: const SupportContact(
          contact: 'support@pos.ci',
          whatsApp: '+2250700000000',
        ),
      );

      expect(find.textContaining('remplacé par un lien plus récent'), findsOne);
      expect(find.text('support@pos.ci'), findsOne);
      expect(find.text('WhatsApp'), findsOne);
    });
  });
}

class _MockRefresher extends Mock implements SessionRefresher {}

/// Renouvellement sans effet : ces tests ne l'exercent pas.
SessionRefresher _refresher() {
  final refresher = _MockRefresher();
  when(refresher.refresh).thenAnswer((_) async {});
  when(refresher.upgradeLegacySession).thenAnswer((_) async {});
  return refresher;
}

const _descriptor = DeviceDescriptor(
  installationId: 'install-1',
  name: 'Samsung SM-A125F',
  platform: 'android',
  appBuild: 16,
);

/// Horloge monotone pilotée par le test.
class FakeMonotonicClock implements MonotonicClock {
  /// Valeur renvoyée.
  Duration now = const Duration(hours: 1);

  @override
  Future<Duration> elapsed() async => now;
}

/// Horloge monotone partagée par les dépôts de ce fichier.
final monotonic = FakeMonotonicClock();
