import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/database/app_database.dart';
import 'package:mobile/features/members/data/datasources/members_remote_datasource.dart';
import 'package:mobile/features/members/data/models/member_dtos.dart';
import 'package:mobile/features/members/data/repositories/members_repository_impl.dart';
import 'package:mobile/features/members/domain/entities/store_member.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mobile/features/members/providers/receipt_seller_provider.dart';
import 'package:mobile/features/auth/providers/seller_profile_provider.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements MembersRemoteDataSource {}

MemberSummaryDto _dto(
  String id,
  String name, {
  String role = 'cashier',
  bool isActive = true,
  bool pinSet = false,
  String? disabledReason,
  int credentialVersion = 1,
}) => MemberSummaryDto(
  id: id,
  displayName: name,
  role: role,
  isActive: isActive,
  disabledReason: disabledReason,
  pinSet: pinSet,
  credentialVersion: credentialVersion,
);

void main() {
  late AppDatabase db;
  late _MockRemote remote;
  late MembersRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(const MemberCreateDto(displayName: '', role: ''));
    registerFallbackValue(const MemberUpdateDto());
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = _MockRemote();
    repo = MembersRepositoryImpl(remote: remote, db: db);
  });

  tearDown(() => db.close());

  test('employé ajouté : appliqué au miroir, code renvoyé, jeton '
      'transmis', () async {
    when(() => remote.createMember(any(), any())).thenAnswer(
      (_) async => MemberCreatedDto(
        member: _dto('c1', 'Koffi'),
        activationCode: '12345678',
        expiresAt: '2026-12-08T10:00:00Z',
      ),
    );

    final (member, code) = await repo.createMember(
      displayName: 'Koffi',
      role: MemberRole.cashier,
      stepUpToken: 'step-up',
    );

    expect(member.pinSet, isFalse);
    expect(code.code, '12345678');
    final sent =
        verify(
              () => remote.createMember(captureAny(), 'step-up'),
            ).captured.single
            as MemberCreateDto;
    expect(sent.role, 'cashier');
    expect((await repo.findLocal('c1'))?.displayName, 'Koffi');
  });

  test(
    'miroir : actifs seulement, propriétaire d’abord puis par nom',
    () async {
      when(() => remote.updateMember(any(), any(), any())).thenAnswer(
        (inv) async => switch (inv.positionalArguments.first as String) {
          'o1' => _dto('o1', 'Zoé', role: 'owner', pinSet: true),
          'c1' => _dto('c1', 'koffi'),
          'c2' => _dto('c2', 'Awa'),
          _ => _dto('c3', 'Bintou', isActive: false),
        },
      );
      for (final id in ['c1', 'c3', 'o1', 'c2']) {
        await repo.updateMember(id, stepUpToken: 't', isActive: true);
      }

      final members = await repo.watchActiveMembers().first;

      expect(members.map((m) => m.displayName), ['Zoé', 'Awa', 'koffi']);
    },
  );

  test(
    'nouveau code : le membre repasse « en attente d’activation »',
    () async {
      when(
        () => remote.updateMember(any(), any(), any()),
      ).thenAnswer((_) async => _dto('c1', 'Koffi', pinSet: true));
      when(() => remote.resetPin(any(), any())).thenAnswer(
        (_) async => const ActivationCodeDto(
          memberId: 'c1',
          activationCode: '87654321',
          expiresAt: '2026-12-08T10:00:00Z',
        ),
      );
      await repo.updateMember('c1', stepUpToken: 't', displayName: 'Koffi');

      final code = await repo.resetPin('c1', stepUpToken: 't');

      expect(code.code, '87654321');
      expect((await repo.findLocal('c1'))?.pinSet, isFalse);
    },
  );

  group('employé activé (R-29)', () {
    setUp(() async {
      when(
        () => remote.updateMember(any(), any(), any()),
      ).thenAnswer((_) async => _dto('c1', 'Koffi'));
      await repo.updateMember('c1', stepUpToken: 't', displayName: 'Koffi');
      expect((await repo.findLocal('c1'))?.pinSet, isFalse);
    });

    test('PIN accepté sur ce téléphone : le choix du vendeur le sait '
        'aussitôt', () async {
      await repo.recordPinSet('c1', credentialVersion: 2);

      final member = (await repo.watchActiveMembers().first).single;
      expect(member.pinSet, isTrue);
      expect(member.credentialVersion, 2);
      expect(member.displayName, 'Koffi');
    });

    test('activé sur un autre téléphone : corrigé quand le propriétaire '
        'ouvre « Équipe »', () async {
      when(remote.listMembers).thenAnswer(
        (_) async => [_dto('c1', 'Koffi', pinSet: true, credentialVersion: 2)],
      );

      await repo.listMembers();

      final member = await repo.findLocal('c1');
      expect(member?.pinSet, isTrue);
      expect(member?.credentialVersion, 2);
    });

    test('« Équipe » ne touche à rien d’autre : rôle, nom et nouveau PIN '
        'passent par la synchronisation, qui oublie l’ancien PIN', () async {
      await repo.recordPinSet('c1', credentialVersion: 2);
      when(remote.listMembers).thenAnswer(
        (_) async => [
          _dto(
            'c1',
            'Koffi K.',
            role: 'manager',
            pinSet: true,
            credentialVersion: 3,
          ),
          _dto('c2', 'Awa', pinSet: true),
        ],
      );

      await repo.listMembers();

      final member = await repo.findLocal('c1');
      expect(member?.credentialVersion, 2);
      expect(member?.role, MemberRole.cashier);
      expect(member?.displayName, 'Koffi');
      expect(await repo.findLocal('c2'), isNull);
    });
  });

  group('nom « Vendeur » du reçu', () {
    Future<String?> sellerFor(String? memberId) async {
      final container = ProviderContainer(
        overrides: [
          membersRepositoryProvider.overrideWithValue(repo),
          sellerProfileProvider.overrideWith(() => _Seller('Awa (gérante)')),
        ],
      );
      addTearDown(container.dispose);
      return container.read(receiptSellerNameProvider(memberId).future);
    }

    setUp(() async {
      when(() => remote.updateMember(any(), any(), any())).thenAnswer(
        (inv) async => switch (inv.positionalArguments.first as String) {
          'o1' => _dto('o1', 'Zoé', role: 'owner', pinSet: true),
          _ => _dto('c1', 'Koffi', pinSet: true),
        },
      );
      await repo.updateMember('o1', stepUpToken: 't', isActive: true);
      await repo.updateMember('c1', stepUpToken: 't', isActive: true);
    });

    test('vente d’un employé : son nom', () async {
      expect(await sellerFor('c1'), 'Koffi');
    });

    test('vente du propriétaire, sans auteur ou auteur inconnu : le nom '
        'des réglages', () async {
      expect(await sellerFor('o1'), 'Awa (gérante)');
      expect(await sellerFor(null), 'Awa (gérante)');
      expect(await sellerFor('inconnu'), 'Awa (gérante)');
    });
  });
}

class _Seller extends SellerProfile {
  _Seller(this._name);

  final String _name;

  @override
  Future<String?> build() async => _name;
}
