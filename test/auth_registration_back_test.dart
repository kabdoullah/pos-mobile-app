import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/presentation/pages/pin_setup_page.dart';
import 'package:mobile/features/auth/presentation/pages/store_setup_page.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';

class _FakeAuth extends Auth {
  _FakeAuth(this.initial);

  final AuthStatus initial;

  @override
  Future<AuthStatus> build() async => initial;
}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique Awa', isSubjectToVat: false);
}

const _title = 'Quitter l’inscription ?';

/// Fermetures de l'app demandées à Android (`SystemNavigator.pop`).
int _exits = 0;

/// Dernière annonce à Android : false = le système ferme l'app sans prévenir.
bool? _handlesBack;

Future<_FakeAuth> _pump(
  WidgetTester tester,
  Widget page,
  AuthStatus status,
) async {
  _exits = 0;
  _handlesBack = null;
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Sans cela, Flutter n'annonce rien à Android.
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'SystemNavigator.pop') _exits++;
    if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
      _handlesBack = call.arguments as bool;
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );

  final auth = _FakeAuth(status);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => auth),
        storeConfigProvider.overrideWith(_Store.new),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: page),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

/// Bouton Retour d'Android.
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Finder _inDialog(String label) =>
    find.descendant(of: find.byType(Dialog), matching: find.text(label));

void main() {
  final steps = <String, (Widget, AuthStatus)>{
    'étape boutique': (const StoreSetupPage(), const AuthStoreSetupRequired()),
    'étape PIN après un redémarrage': (
      const PinSetupPage(),
      const AuthPinSetupRequired(isFirstPin: true),
    ),
  };

  for (final MapEntry(key: name, value: (page, status)) in steps.entries) {
    group(name, () {
      testWidgets('Retour demande confirmation, « Continuer » reste', (
        tester,
      ) async {
        await _pump(tester, page, status);
        expect(_handlesBack, isTrue);

        await _back(tester);
        expect(find.text(_title), findsOneWidget);
        expect(
          find.text(
            'Votre compte est déjà créé. Vous reprendrez à cette étape.',
          ),
          findsOneWidget,
        );

        await tester.tap(_inDialog('Continuer l’inscription'));
        await tester.pumpAndSettle();
        expect(find.text(_title), findsNothing);
        expect(_exits, 0);
      });

      testWidgets('« Quitter » ferme l\'app', (tester) async {
        await _pump(tester, page, status);
        await _back(tester);
        await tester.tap(_inDialog('Quitter'));
        await tester.pumpAndSettle();
        expect(_exits, 1);
      });

      testWidgets('un second Retour ferme la question, pas l\'app', (
        tester,
      ) async {
        await _pump(tester, page, status);
        await _back(tester);
        await _back(tester);
        expect(find.text(_title), findsNothing);
        expect(_exits, 0);
      });
    });
  }

  testWidgets('étape PIN atteinte depuis la boutique : Retour y revient, sans '
      'question', (tester) async {
    final auth = await _pump(
      tester,
      const PinSetupPage(),
      const AuthPinSetupRequired(canReturnToStoreSetup: true),
    );
    await _back(tester);
    expect(find.text(_title), findsNothing);
    expect(auth.state.value, isA<AuthStoreSetupRequired>());
  });

  testWidgets('nouveau PIN hors inscription : pas de question', (tester) async {
    await _pump(tester, const PinSetupPage(), const AuthPinSetupRequired());
    await _back(tester);
    expect(find.text(_title), findsNothing);
  });

  testWidgets('modifier ma boutique (Paramètres) : Retour ferme la page', (
    tester,
  ) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const StoreSetupPage(isEditMode: true),
            ),
          ),
          child: const Text('Modifier'),
        ),
      ),
      const AuthStoreSetupRequired(),
    );
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier ma boutique'), findsOneWidget);

    await _back(tester);
    expect(find.text(_title), findsNothing);
    expect(find.text('Modifier'), findsOneWidget);
    expect(_exits, 0);
  });
}
