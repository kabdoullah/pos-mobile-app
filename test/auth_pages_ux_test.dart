import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/features/auth/presentation/providers/profile_providers.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/pin_failure.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/presentation/pages/phone_login_page.dart';
import 'package:mobile/features/auth/presentation/pages/operator_unlock_page.dart';
import 'package:mobile/features/auth/presentation/pages/pin_setup_page.dart';
import 'package:mobile/features/auth/presentation/pages/register_page.dart';
import 'package:mobile/features/auth/presentation/pages/store_setup_page.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/widgets/pin_numpad.dart';
import 'package:mobile/features/auth/presentation/widgets/profile_list.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/domain/entities/cash_session.dart';
import 'package:mobile/features/cash_register/domain/repositories/cash_register_repository.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';

/// Auth pilotable : état initial fixé, erreurs de connexion / PIN simulées.
class _FakeAuth extends Auth {
  _FakeAuth(this.initial, {this.pinFailures = const [], this.registerError});

  final AuthStatus initial;

  /// Erreur renvoyée par [register] (null : inscription acceptée).
  final Object? registerError;

  /// Erreurs renvoyées successivement par [verifyPin].
  final List<PinFailure> pinFailures;
  int _pinCalls = 0;
  bool loggedOut = false;

  @override
  Future<AuthStatus> build() async => initial;

  @override
  Future<void> login(String phoneNumber, String password) async {
    state = const AsyncError(InvalidCredentials(), StackTrace.empty);
  }

  /// Email transmis au dernier appel de [register] (null si jamais appelé).
  String? registeredEmail;

  @override
  Future<void> register(
    String phoneNumber,
    String password, {
    required String email,
  }) async {
    registeredEmail = email;
    if (registerError != null) {
      state = AsyncError(registerError!, StackTrace.empty);
    }
  }

  @override
  Future<void> verifyPin(String pin) async {
    state = AsyncError(pinFailures[_pinCalls++], StackTrace.empty);
  }

  @override
  Future<DateTime?> pinLockedUntil() async => null;

  /// Mots de passe transmis à [recoverPin].
  final recoverAttempts = <String>[];

  @override
  Future<void> recoverPin(String password) async {
    recoverAttempts.add(password);
    if (password != 'secret123') throw const InvalidCredentials();
    state = const AsyncData(AuthPinSetupRequired());
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
    state = const AsyncData(AuthUnauthenticated());
  }

  @override
  void clearError() {}
}

class _MockCashRegister extends Mock implements CashRegisterRepository {}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique Awa', isSubjectToVat: false);
}

Future<_FakeAuth> _pump(
  WidgetTester tester,
  Widget page, {
  AuthStatus status = const AuthUnauthenticated(),
  List<PinFailure> pinFailures = const [],
  Object? registerError,
  Size size = const Size(360, 740),
  bool dark = false,
  double keyboard = 0,
  int pendingSales = 0,
  CashSession? cashSession,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);

  final cash = _MockCashRegister();
  when(cash.getActiveSession).thenAnswer((_) async => cashSession);
  when(cash.hasPendingCashOperations).thenAnswer((_) async => false);
  when(cash.hasCloseAwaitingNote).thenAnswer((_) async => false);
  final auth = _FakeAuth(
    status,
    pinFailures: pinFailures,
    registerError: registerError,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(() => auth),
        storeConfigProvider.overrideWith(_Store.new),
        cashRegisterRepositoryProvider.overrideWithValue(cash),
        pendingSyncCountProvider.overrideWith(
          (ref) => Stream.value(pendingSales),
        ),
        ...overrides,
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _tapDigits(WidgetTester tester, String digits) async {
  for (final d in digits.split('')) {
    await tester.tap(find.bySemanticsLabel(d).last);
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Aucune touche de chiffre ne répond.
void _expectKeypadOff(WidgetTester tester) {
  expect(tester.widget<PinNumpad>(find.byType(PinNumpad)).enabled, isFalse);
}

void main() {
  group('mise en page sans débordement', () {
    final pages = <String, (Widget, AuthStatus)>{
      'connexion': (const PhoneLoginPage(), const AuthUnauthenticated()),
      'inscription': (const RegisterPage(), const AuthUnauthenticated()),
      'boutique': (const StoreSetupPage(), const AuthStoreSetupRequired()),
      'création du PIN': (
        const PinSetupPage(),
        const AuthPinSetupRequired(canReturnToStoreSetup: true),
      ),
      'saisie du PIN': (const OperatorUnlockPage(), const AuthPinRequired()),
      'activation': (
        const OperatorUnlockPage(),
        const AuthActivationRequired(member: _cashier),
      ),
    };

    for (final MapEntry(key: name, value: (page, status)) in pages.entries) {
      testWidgets('$name : petit écran, sombre, clavier ouvert', (
        tester,
      ) async {
        await _pump(
          tester,
          page,
          status: status,
          size: const Size(320, 568),
          dark: true,
          keyboard: 260,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('$name : tablette', (tester) async {
        await _pump(tester, page, status: status, size: const Size(1024, 768));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('connexion', () {
    testWidgets('identifiants refusés : bandeau en tête, '
        'téléphone conservé', (tester) async {
      await _pump(tester, const PhoneLoginPage());

      await tester.enterText(
        find.widgetWithText(TextField, '07 00 00 00 00'),
        '0700000001',
      );
      await tester.enterText(find.byType(TextField).last, 'mauvais');
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Numéro ou mot de passe incorrect. Vérifiez-les, puis réessayez.',
        ),
        findsOneWidget,
      );
      expect(find.text('Connexion impossible'), findsOneWidget);
      expect(find.text('07 00 00 00 01'), findsOneWidget);
    });

    testWidgets('session expirée : bandeau explicatif', (tester) async {
      await _pump(
        tester,
        const PhoneLoginPage(),
        status: const AuthUnauthenticated(sessionExpired: true),
      );
      expect(find.text('Votre session a expiré'), findsOneWidget);
    });

    testWidgets('champs vides : erreurs inline, pas de SnackBar', (
      tester,
    ) async {
      await _pump(tester, const PhoneLoginPage());
      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(find.text('Saisissez votre numéro de téléphone.'), findsOneWidget);
      expect(find.text('Saisissez votre mot de passe.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('inscription', () {
    testWidgets('validation inline des mots de passe', (tester) async {
      await _pump(tester, const RegisterPage());
      final fields = find.byType(TextField);

      await tester.enterText(fields.at(0), '0700000001');
      await tester.pump();
      expect(find.text('Numéro valide'), findsOneWidget);

      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'secret124');
      await tester.pump();
      expect(
        find.text('Les deux mots de passe sont différents.'),
        findsOneWidget,
      );

      await tester.enterText(fields.at(3), 'secret123');
      await tester.pump();
      expect(find.text('Identiques'), findsOneWidget);
    });

    testWidgets('« Continuer » : actif tant que rien n’est signalé, inactif '
        'tant qu’une erreur est affichée', (tester) async {
      final auth = await _pump(tester, const RegisterPage());
      PrimaryButton submit() =>
          tester.widget<PrimaryButton>(find.byType(PrimaryButton));
      expect(submit().onPressed, isNotNull);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '0700000001');
      await tester.enterText(fields.at(1), 'awa@example.com');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'secret124');
      await tester.pump();
      expect(submit().onPressed, isNull);

      await tester.enterText(fields.at(3), 'secret123');
      await tester.pump();
      await tester.tap(find.text('Continuer'));
      await tester.pump();
      expect(auth.registeredEmail, 'awa@example.com');
    });

    testWidgets('email obligatoire : pas d\'inscription sans adresse', (
      tester,
    ) async {
      final auth = await _pump(tester, const RegisterPage());
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '0700000001');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'secret123');

      final submit = find.text('Continuer');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.text('Saisissez votre adresse e-mail.'), findsOneWidget);
      expect(auth.registeredEmail, isNull);

      await tester.enterText(fields.at(1), 'awa@example.com');
      await tester.pump();
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(auth.registeredEmail, 'awa@example.com');
    });

    testWidgets('email refusé par le serveur : message sous le champ email, '
        'pas de bandeau', (tester) async {
      await _pump(
        tester,
        const RegisterPage(),
        registerError: const RegisterFieldError(
          field: RegisterField.email,
          message: 'Cet email est déjà enregistré.',
        ),
      );
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '0700000001');
      await tester.enterText(fields.at(1), 'awa@example.com');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.enterText(fields.at(3), 'secret123');

      final submit = find.text('Continuer');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Cet email est déjà enregistré.'), findsOneWidget);
      expect(find.text('Inscription impossible'), findsNothing);
    });
  });

  group('boutique', () {
    testWidgets('informations fiscales repliées jusqu\'à la demande', (
      tester,
    ) async {
      await _pump(
        tester,
        const StoreSetupPage(),
        status: const AuthStoreSetupRequired(),
      );
      expect(find.text('Assujetti à la TVA'), findsNothing);
      // Première visite : pas de pré-remplissage avec la boutique par défaut.
      expect(find.text('Boutique Awa'), findsNothing);

      final toggle = find.text('Ajouter mes informations fiscales');
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('Assujetti à la TVA'), findsOneWidget);
    });

    testWidgets('retour depuis l\'étape PIN : formulaire pré-rempli', (
      tester,
    ) async {
      await _pump(
        tester,
        const StoreSetupPage(),
        status: const AuthStoreSetupRequired(isRevisit: true),
      );
      expect(find.text('Boutique Awa'), findsOneWidget);
    });
  });

  group('création du PIN', () {
    testWidgets('PIN trop simple refusé', (tester) async {
      await _pump(
        tester,
        const PinSetupPage(),
        status: const AuthPinSetupRequired(),
      );
      await _tapDigits(tester, '123456');
      expect(
        find.text('Une suite (123456…) : choisissez-en un autre.'),
        findsOneWidget,
      );
      expect(find.text('Créez un code PIN'), findsOneWidget);
      expect(find.bySemanticsLabel('0 chiffre saisi sur 6'), findsOneWidget);
    });

    testWidgets('migration de l’ancien PIN : « Plus tard » la reporte', (
      tester,
    ) async {
      final auth = await _pump(
        tester,
        const PinSetupPage(),
        status: const AuthAuthenticated(
          User(id: 'u1', phoneNumber: '+2250700000001'),
          pinMigrationDue: true,
        ),
      );
      expect(find.text('Nouveau code à 6 chiffres'), findsOneWidget);

      await tester.tap(find.text('Plus tard'));
      await tester.pumpAndSettle();

      final status = auth.state.value! as AuthAuthenticated;
      expect(status.pinMigrationDue, isFalse);
    });

    testWidgets('hors inscription : ni étapes ni retour', (tester) async {
      await _pump(
        tester,
        const PinSetupPage(),
        status: const AuthPinSetupRequired(),
      );
      expect(find.byTooltip('Retour à la boutique'), findsNothing);
    });

    testWidgets('inscription : retour vers la boutique', (tester) async {
      await _pump(
        tester,
        const PinSetupPage(),
        status: const AuthPinSetupRequired(canReturnToStoreSetup: true),
      );
      expect(find.byTooltip('Retour à la boutique'), findsOneWidget);
    });
  });

  group('saisie du PIN', () {
    testWidgets('tentatives restantes, dernière tentative, puis blocage', (
      tester,
    ) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(),
        pinFailures: [
          const WrongPin(remainingAttempts: 2),
          const WrongPin(remainingAttempts: 1),
          PinLocked(until: DateTime.now().add(const Duration(minutes: 5))),
        ],
      );
      await _tapDigits(tester, '1111');
      expect(
        find.text('PIN incorrect. Il vous reste 2 tentatives.'),
        findsOneWidget,
      );

      await _tapDigits(tester, '1111');
      expect(
        find.textContaining('Dernière tentative avant un blocage'),
        findsOneWidget,
      );

      await _tapDigits(tester, '1111');
      expect(find.textContaining('réessayez dans 4:'), findsOneWidget);

      // Pavé désactivé pendant le blocage : la saisie est ignorée. Le mot de
      // passe du compte reste proposé.
      _expectKeypadOff(tester);
      expect(find.text('Code PIN oublié ?'), findsOneWidget);
    });

    const member = Member(
      id: 'm1',
      displayName: 'Awa',
      role: 'owner',
      credentialVersion: 2,
      pinSet: true,
    );

    testWidgets('PIN à 6 chiffres : code incorrect, puis compte à rebours', (
      tester,
    ) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: member),
        pinFailures: [
          const WrongPin(),
          const WrongPin(retryAfter: Duration(seconds: 30)),
        ],
      );
      expect(find.bySemanticsLabel('0 chiffre saisi sur 6'), findsOneWidget);

      await _tapDigits(tester, '111111');
      expect(find.text('PIN incorrect.'), findsOneWidget);

      await _tapDigits(tester, '111111');
      expect(find.textContaining('réessayez dans 0:'), findsOneWidget);
    });

    for (final (failure, title) in [
      (const PinBlocked(), 'Code bloqué'),
      (const PinNeedsNetwork(), 'Connexion internet requise pour ce profil'),
    ]) {
      testWidgets('PIN à 6 chiffres : $title', (tester) async {
        await _pump(
          tester,
          const OperatorUnlockPage(),
          status: const AuthPinRequired(member: member),
          pinFailures: [failure],
        );

        await _tapDigits(tester, '111111');

        expect(find.text(title), findsOneWidget);
      });
    }

    testWidgets('code PIN oublié : mot de passe vérifié, sinon refusé', (
      tester,
    ) async {
      final auth = await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(),
      );

      await tester.tap(find.text('Code PIN oublié ?'));
      await tester.pumpAndSettle();
      expect(find.text('Code PIN oublié'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'mauvais');
      await tester.tap(find.text('Vérifier et choisir un nouveau PIN'));
      await tester.pumpAndSettle();
      expect(find.text('Mot de passe incorrect.'), findsOneWidget);
      expect(auth.state.value, isA<AuthPinRequired>());

      await tester.enterText(find.byType(TextField), 'secret123');
      await tester.tap(find.text('Vérifier et choisir un nouveau PIN'));
      await tester.pumpAndSettle();
      expect(auth.recoverAttempts, ['mauvais', 'secret123']);
      expect(auth.state.value, isA<AuthPinSetupRequired>());
      expect(find.text('Code PIN oublié'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('appareil partagé (employés)', () {
    StoreMember storeMember(
      String id,
      String name,
      MemberRole role, {
      bool pinSet = true,
    }) => StoreMember(
      id: id,
      displayName: name,
      role: role,
      isActive: true,
      pinSet: pinSet,
      credentialVersion: 1,
    );

    final owner = storeMember('o1', 'Zoé', MemberRole.owner);
    final koffi = storeMember('c1', 'Koffi', MemberRole.cashier);
    final fatou = storeMember('c2', 'Fatou', MemberRole.cashier, pinSet: false);

    /// Plusieurs profils : la rangée s'affiche avec [choices].
    List<Override> profiles(List<ProfileChoice> choices) => [
      hasSeveralProfilesProvider.overrideWithValue(choices.length >= 2),
      profileChoicesProvider.overrideWith((ref) async => choices),
    ];

    ProfileChoice ready(StoreMember m) =>
        (member: m, available: true, offlineTooLong: false);

    final team = [ready(owner), ready(koffi), ready(fatou)];

    testWidgets('dernier profil connu : l’app s’ouvre sur son code, sans '
        'passer par les profils', (tester) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        overrides: profiles(team),
      );
      expect(find.textContaining(', Koffi'), findsOneWidget);
      expect(find.bySemanticsLabel('0 chiffre saisi sur 6'), findsOneWidget);
      expect(find.text('Qui utilise la caisse ?'), findsNothing);
      expect(find.byType(ProfileList), findsNothing);
    });

    testWidgets('retour aux profils, par la flèche ou par le téléphone, puis '
        'choix d’un autre', (tester) async {
      final auth = await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        overrides: profiles(team),
      );
      await tester.tap(find.byTooltip('Changer de profil'));
      await tester.pumpAndSettle();
      expect(auth.state.value, isA<AuthProfileSelection>());
      expect(find.text('Qui utilise la caisse ?'), findsOneWidget);
      expect(find.byType(PinNumpad), findsNothing);

      await tester.tap(find.bySemanticsLabel('Zoé, Propriétaire'));
      await tester.pumpAndSettle();
      expect((auth.state.value! as AuthPinRequired).member?.id, 'o1');
      expect(find.textContaining(', Zoé'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(auth.state.value, isA<AuthProfileSelection>());

      // Employé sans PIN : code d'activation à 8 chiffres.
      await tester.tap(find.bySemanticsLabel('Fatou, Caissier, à activer'));
      await tester.pumpAndSettle();
      expect(auth.state.value, isA<AuthActivationRequired>());
      expect(find.text('Bienvenue, Fatou'), findsOneWidget);
      expect(find.bySemanticsLabel('0 chiffre saisi sur 8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('changer de profil ne garde rien du code commencé', (
      tester,
    ) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        overrides: profiles(team),
      );
      await _tapDigits(tester, '123');
      expect(find.bySemanticsLabel('3 chiffres saisis sur 6'), findsOneWidget);

      await tester.tap(find.byTooltip('Changer de profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Koffi, Caissier'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('0 chiffre saisi sur 6'), findsOneWidget);
    });

    testWidgets('activation : code visible, puis PIN masqué, retour étape '
        'par étape', (tester) async {
      final auth = await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthActivationRequired(member: _cashier),
        overrides: profiles(team),
      );
      await _tapDigits(tester, '4827');
      final cells = find.byType(CodeCells);
      expect(
        find.descendant(of: cells, matching: find.text('8')),
        findsOneWidget,
      );
      await _tapDigits(tester, '4827');
      expect(find.text('Choisissez votre code PIN'), findsOneWidget);
      expect(cells, findsNothing);

      await tester.tap(find.byTooltip('Étape précédente'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('0 chiffre saisi sur 8'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(auth.state.value, isA<AuthProfileSelection>());
    });

    testWidgets('rôle masqué quand il répète le nom', (tester) async {
      final named = storeMember('o1', 'Propriétaire', MemberRole.owner);
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthProfileSelection(),
        overrides: profiles([ready(named), ready(koffi)]),
      );
      expect(find.text('Propriétaire'), findsOneWidget);
      expect(find.bySemanticsLabel('Propriétaire'), findsOneWidget);
    });

    testWidgets('boutique sans employé : pas de retour vers les profils', (
      tester,
    ) async {
      final auth = await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        overrides: [hasSeveralProfilesProvider.overrideWithValue(false)],
      );
      expect(find.byTooltip('Changer de profil'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(auth.state.value, isA<AuthPinRequired>());
      expect(find.bySemanticsLabel('0 chiffre saisi sur 6'), findsOneWidget);
    });

    testWidgets('employé, « Code PIN oublié ? » : demander un code au '
        'propriétaire, pas de mot de passe', (tester) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        overrides: profiles(team),
      );
      await tester.tap(find.text('Code PIN oublié ?'));
      await tester.pumpAndSettle();
      expect(
        find.text('Demandez un nouveau code au propriétaire.'),
        findsOneWidget,
      );
      expect(find.text('Code PIN oublié'), findsNothing);
    });

    testWidgets('employé bloqué : plus de clavier, « Changer de profil »', (
      tester,
    ) async {
      final auth = await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        pinFailures: [const PinBlocked()],
        overrides: profiles(team),
      );
      await _tapDigits(tester, '111111');

      expect(find.text('Code bloqué'), findsOneWidget);
      expect(find.bySemanticsLabel('5'), findsNothing);
      await tester.tap(find.text('Changer de profil'));
      await tester.pumpAndSettle();
      expect(auth.state.value, isA<AuthProfileSelection>());
    });

    testWidgets('propriétaire bloqué : « Code PIN oublié ? » à la place du '
        'clavier', (tester) async {
      const ownerMember = Member(
        id: 'o1',
        displayName: 'Zoé',
        role: 'owner',
        credentialVersion: 1,
        pinSet: true,
      );
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: ownerMember),
        pinFailures: [const PinBlocked()],
        overrides: profiles(team),
      );
      await _tapDigits(tester, '111111');

      expect(find.text('Code bloqué'), findsOneWidget);
      expect(find.bySemanticsLabel('5'), findsNothing);
      expect(find.text('Code PIN oublié ?'), findsOneWidget);
    });

    testWidgets('hors ligne : membre jamais connecté ici grisé, raison '
        'affichée quand on le choisit', (tester) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthProfileSelection(),
        overrides: profiles([
          ready(owner),
          (member: koffi, available: false, offlineTooLong: false),
        ]),
      );
      await tester.tap(
        find.bySemanticsLabel('Koffi, Caissier, en ligne requis'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Koffi doit se connecter une fois'), findsOneWidget);
      expect(
        find.textContaining('n’a pas encore été vérifié sur ce téléphone'),
        findsOneWidget,
      );
      _expectKeypadOff(tester);

      // La raison n'enferme pas : on revient aux profils.
      await tester.tap(find.byTooltip('Changer de profil'));
      await tester.pumpAndSettle();
      expect(find.text('Qui utilise la caisse ?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hors ligne depuis plus de 7 jours : raison TD-9', (
      tester,
    ) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        overrides: profiles([
          ready(owner),
          (member: koffi, available: false, offlineTooLong: true),
        ]),
      );
      expect(
        find.textContaining(
          'n’a pas été connecté depuis plus de 7 jours. Le propriétaire peut',
        ),
        findsOneWidget,
      );
      _expectKeypadOff(tester);
    });

    testWidgets('tablette : profils en trois colonnes, au milieu', (
      tester,
    ) async {
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthProfileSelection(),
        size: const Size(1180, 820),
        overrides: profiles(team),
      );
      final keys = [
        for (final key in find.byType(KeySurface).evaluate())
          tester.getRect(find.byWidget(key.widget)),
      ];
      expect(keys, hasLength(3));
      expect(keys.map((r) => (r.top, r.height)).toSet(), hasLength(1));
      expect(tester.getSize(find.byType(ProfileList)).width, 860);
      expect(tester.takeException(), isNull);
    });

    testWidgets('téléphone en paysage : clavier à droite des points, tout '
        'à l’écran sans défiler', (tester) async {
      const size = Size(873, 392);
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        size: size,
        overrides: profiles(team),
      );
      expect(tester.takeException(), isNull);
      final zero = tester.getRect(find.bySemanticsLabel('0'));
      expect(zero.bottom, lessThanOrEqualTo(size.height));
      expect(
        tester.getCenter(find.byType(PinDots)).dx,
        lessThan(tester.getRect(find.bySemanticsLabel('1')).left),
      );
    });

    testWidgets('petit téléphone : tout le clavier à l’écran sans défiler', (
      tester,
    ) async {
      const size = Size(320, 568);
      await _pump(
        tester,
        const OperatorUnlockPage(),
        status: const AuthPinRequired(member: _cashier),
        size: size,
        overrides: profiles(team),
      );
      expect(
        tester.getRect(find.bySemanticsLabel('0')).bottom,
        lessThanOrEqualTo(size.height),
      );
    });

    for (final size in [const Size(320, 568), const Size(360, 640)]) {
      testWidgets('petit écran ${size.width.toInt()}×${size.height.toInt()}, '
          'texte à 200 % : rien ne déborde', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(
          tester,
          const OperatorUnlockPage(),
          status: const AuthPinRequired(member: _cashier),
          size: size,
          overrides: profiles(team),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

const _cashier = Member(
  id: 'c1',
  displayName: 'Koffi',
  role: 'cashier',
  credentialVersion: 1,
  pinSet: true,
);
