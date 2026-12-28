import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/features/app_update/presentation/providers/update_required_provider.dart';
import 'package:mobile/features/app_update/presentation/widgets/update_required_gate.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/pin_failure.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/support_contact.dart';
import 'package:mobile/features/auth/presentation/pages/operator_unlock_page.dart';
import 'package:mobile/features/auth/presentation/pages/phone_login_page.dart';
import 'package:mobile/features/auth/presentation/pages/pin_setup_page.dart';
import 'package:mobile/features/auth/presentation/pages/register_page.dart';
import 'package:mobile/features/auth/presentation/pages/reset_password_page.dart';
import 'package:mobile/features/auth/presentation/pages/store_setup_page.dart';
import 'package:mobile/features/auth/presentation/pages/store_suspended_page.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/providers/profile_providers.dart';
import 'package:mobile/features/auth/presentation/providers/support_contact_provider.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';

import 'golden_harness.dart';

/// Auth figée sur un état ; chaque PIN complet reçoit le refus suivant.
class _FakeAuth extends Auth {
  _FakeAuth(this.initial, this.failure);

  final AuthStatus initial;
  final Object? failure;

  @override
  Future<AuthStatus> build() async => initial;

  @override
  void clearError() {}

  @override
  Future<DateTime?> pinLockedUntil() async => null;

  @override
  Future<void> login(String phoneNumber, String password) async {
    state = const AsyncError(InvalidCredentials(), StackTrace.empty);
  }

  @override
  Future<void> verifyPin(String pin) async {
    state = AsyncError(failure!, StackTrace.empty);
  }
}

class _Store extends StoreConfig {
  @override
  Future<Store?> build() async =>
      const Store(name: 'Boutique Chez Awa', isSubjectToVat: false);
}

class _UpdateRequired extends UpdateRequired {
  @override
  bool build() => true;
}

StoreMember _member(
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

final _choices = <ProfileChoice>[
  for (final member in [
    _member('a', 'Awa', MemberRole.owner),
    _member('k', 'Koffi', MemberRole.cashier),
    _member('m', 'Mariam', MemberRole.manager, pinSet: false),
  ])
    (member: member, available: true, offlineTooLong: false),
];

const _awa = Member(
  id: 'a',
  displayName: 'Awa',
  role: 'owner',
  credentialVersion: 1,
  pinSet: true,
);
const _mariam = Member(
  id: 'm',
  displayName: 'Mariam',
  role: 'manager',
  credentialVersion: 1,
  pinSet: false,
);

typedef _Act = Future<void> Function(WidgetTester tester);

_Act _type(String digits) => (tester) async {
  for (final digit in digits.split('')) {
    await tester.tap(find.bySemanticsLabel(digit).last);
    await tester.pump();
  }
};

_Act _fill(List<String> values) => (tester) async {
  for (final (index, value) in values.indexed) {
    await tester.enterText(find.byType(TextField).at(index), value);
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
};

_Act _open(String label) => (tester) async {
  await tester.tap(find.text(label));
};

/// Les écrans d'entrée face à leur maquette, à 390 × 844.
void main() {
  setUpAll(loadAppFonts);

  Future<void> check(
    WidgetTester tester,
    String name,
    Widget page,
    AuthStatus status, {
    Object? failure,
    _Act? act,
    bool online = true,
    bool dark = false,
    bool updateRequired = false,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    // Barre d'état et bord inférieur d'un téléphone récent.
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 16);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 16);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(() => _FakeAuth(status, failure)),
          storeConfigProvider.overrideWith(_Store.new),
          isOnlineProvider.overrideWith((ref) => Stream.value(online)),
          hasSeveralProfilesProvider.overrideWithValue(true),
          profileChoicesProvider.overrideWith((ref) async => _choices),
          supportContactProvider.overrideWith(
            (ref) async => const SupportContact(whatsApp: '+2250700000000'),
          ),
          if (updateRequired)
            updateRequiredProvider.overrideWith(_UpdateRequired.new),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: page,
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/images/app_icon.png'),
        tester.element(find.byType(MaterialApp)),
      ),
    );
    await tester.pumpAndSettle();
    if (act != null) {
      await act(tester);
      await tester.pumpAndSettle();
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/entry_$name.png'),
    );
  }

  const unlock = OperatorUnlockPage();
  const login = PhoneLoginPage();
  const signedOut = AuthUnauthenticated();
  const pin = AuthPinRequired(member: _awa);

  final cases = <String, _Act>{
    'profiles': (t) =>
        check(t, 'profiles', unlock, const AuthProfileSelection()),
    'profiles_tablet': (t) => check(
      t,
      'profiles_tablet',
      unlock,
      const AuthProfileSelection(),
      size: const Size(1180, 820),
    ),
    'activation': (t) => check(
      t,
      'activation',
      unlock,
      const AuthActivationRequired(member: _mariam),
      act: _type('4827'),
    ),
    'pin': (t) => check(t, 'pin', unlock, pin, act: _type('4827')),
    'pin_dark': (t) =>
        check(t, 'pin_dark', unlock, pin, act: _type('4827'), dark: true),
    'pin_landscape': (t) => check(
      t,
      'pin_landscape',
      unlock,
      pin,
      act: _type('4827'),
      size: const Size(844, 390),
    ),
    'pin_wrong': (t) => check(
      t,
      'pin_wrong',
      unlock,
      pin,
      failure: const WrongPin(remainingAttempts: 2),
      act: _type('111111'),
    ),
    'pin_blocked': (t) => check(
      t,
      'pin_blocked',
      unlock,
      pin,
      failure: const PinBlocked(),
      act: _type('111111'),
    ),
    'pin_forgotten': (t) =>
        check(t, 'pin_forgotten', unlock, pin, act: _open('Code PIN oublié ?')),
    'login': (t) => check(
      t,
      'login',
      login,
      signedOut,
      act: _fill(['0700000000', 'secret123456']),
    ),
    'login_refused': (t) => check(
      t,
      'login_refused',
      login,
      signedOut,
      act: (tester) async {
        await _fill(['0700000000', 'secret123456'])(tester);
        await _open('Se connecter')(tester);
      },
    ),
    'login_offline': (t) =>
        check(t, 'login_offline', login, signedOut, online: false),
    'password_forgotten': (t) => check(
      t,
      'password_forgotten',
      login,
      signedOut,
      act: _open('Mot de passe oublié ?'),
    ),
    'password_new': (t) => check(
      t,
      'password_new',
      const ResetPasswordPage(token: 't'),
      signedOut,
      act: _fill(['secret123456', 'secret123456']),
    ),
    'register': (t) => check(
      t,
      'register',
      const RegisterPage(),
      signedOut,
      act: _fill([
        '0700000000',
        'boutique@gmail.com',
        'secret123456',
        'secret000000',
      ]),
    ),
    'store': (t) => check(
      t,
      'store',
      const StoreSetupPage(),
      const AuthStoreSetupRequired(),
      act: _fill(['Boutique Chez Awa']),
    ),
    'store_exit': (t) => check(
      t,
      'store_exit',
      const StoreSetupPage(),
      const AuthStoreSetupRequired(),
      act: (tester) => tester.tap(find.byTooltip('Quitter l’inscription')),
    ),
    'pin_create': (t) => check(
      t,
      'pin_create',
      const PinSetupPage(),
      const AuthPinSetupRequired(canReturnToStoreSetup: true),
      act: _type('482'),
    ),
    'suspended': (t) => check(
      t,
      'suspended',
      const StoreSuspendedPage(),
      const AuthStoreSuspended(supportWhatsApp: '+2250700000000'),
    ),
    'update': (t) => check(
      t,
      'update',
      const UpdateRequiredGate(child: SizedBox()),
      signedOut,
      updateRequired: true,
    ),
  };

  for (final MapEntry(key: name, value: run) in cases.entries) {
    // Heure fixe : l'accueil dit « Bonjour » le matin, « Bonsoir » le soir.
    testWidgets(
      'écran d’entrée : $name',
      (tester) =>
          withClock(Clock.fixed(DateTime(2026, 1, 5, 10)), () => run(tester)),
      skip: skipGoldens,
    );
  }
}
