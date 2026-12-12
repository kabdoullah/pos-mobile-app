import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/presentation/providers/operator_since_provider.dart';

const _user = User(id: 'u1', phoneNumber: '+2250700000000');

const _member = Member(
  id: 'c1',
  displayName: 'Koffi',
  role: 'cashier',
  credentialVersion: 1,
  pinSet: true,
);

/// Authentification pilotée par le test.
class _Auth extends Auth {
  @override
  Future<AuthStatus> build() async => const AuthPinRequired(member: _member);

  void set(AuthStatus status) => state = AsyncData(status);
}

void main() {
  test('heure notée au déverrouillage, effacée au verrouillage, '
      'remise à l’heure au déverrouillage suivant', () async {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_Auth.new)],
    );
    addTearDown(container.dispose);
    container.listen(operatorSinceProvider, (_, _) {});
    await container.read(authProvider.future);
    final auth = container.read(authProvider.notifier) as _Auth;

    expect(container.read(operatorSinceProvider), isNull);

    final first = DateTime(2026, 12, 12, 13, 40);
    withClock(Clock.fixed(first), () {
      auth.set(const AuthAuthenticated(_user, member: _member));
    });
    expect(container.read(operatorSinceProvider), first);

    auth.set(const AuthPinRequired(member: _member));
    expect(container.read(operatorSinceProvider), isNull);

    final second = DateTime(2026, 12, 12, 15, 5);
    withClock(Clock.fixed(second), () {
      auth.set(const AuthAuthenticated(_user, member: _member));
    });
    expect(container.read(operatorSinceProvider), second);
  });
}
