import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:decimal/decimal.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/icons/app_icons.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/activity/presentation/providers/activity_providers.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/cash_register/presentation/cash_session_labels.dart';
import 'package:mobile/features/home/presentation/widgets/hourly_bars.dart';

import 'home_harness.dart';
import 'permission_fixtures.dart';
import 'under_bar_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('caisse ouverte avec données, thème $name, petit écran', (
      tester,
    ) async {
      await pumpHome(tester, theme: theme, withData: true);
      expect(tester.takeException(), isNull);
      // Tout envoyé et en ligne : aucun signe de synchro.
      expect(find.byType(NoticeBanner), findsNothing);
      expect(find.byIcon(AppIcons.arrowsClockwise), findsNothing);
      // Le chiffre d'affaires mène, la date passe sous le nom de la boutique.
      expect(find.text('Chiffre d’affaires'), findsOneWidget);
      expect(find.textContaining('novembre'), findsOneWidget);
      expect(find.text(formatFcfa(d('12245000'))), findsOneWidget);
      expect(
        find.text('net de ${formatFcfa(d('15000'))} remboursés'),
        findsOneWidget,
      );
      // Brut du jour 12 260 000 contre 11 000 000 hier à la même heure.
      expect(find.text('11 % de plus qu’hier à 19:42'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Ventes par heure, pic entre 19 h et 20 h'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(PrimaryButton, 'Nouvelle vente'),
        findsOneWidget,
      );

      // La caisse, en deux lignes, sous les chiffres du jour.
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Gérer'),
        100,
        scrollable: list,
      );
      expect(
        find.text('${formatFcfa(d('50175'))} dans le tiroir'),
        findsOneWidget,
      );
      expect(find.text('Caisse ouverte depuis 07:45'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Panier moyen'),
        100,
        scrollable: list,
      );
      expect(find.text(formatAmount(d('2300000'))), findsOneWidget);
      expect(find.text('45'), findsOneWidget);
      expect(find.text(formatAmount(d('272444'))), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('3 restants'),
        100,
        scrollable: list,
      );
      expect(find.text('Rupture'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('1 restant'),
        100,
        scrollable: list,
      );
      // Aperçu limité à 3 produits.
      expect(find.text('Sucre'), findsNothing);
      // Informations retirées de l'accueil du propriétaire (décision P5).
      expect(find.text('Dernières ventes'), findsNothing);
      expect(find.textContaining('Marge'), findsNothing);
      expect(find.textContaining('Mobile money'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('caisse fermée, journée vide, thème $name', (tester) async {
      await pumpHome(
        tester,
        theme: theme,
        withData: false,
        registerOpen: false,
      );
      expect(find.text('Pas encore de vente'), findsOneWidget);
      expect(
        find.text('Hier à la même heure : ${formatFcfa(d('4200'))}'),
        findsOneWidget,
      );
      expect(find.text('Caisse fermée'), findsOneWidget);
      expect(find.textContaining('Clôturée hier à'), findsOneWidget);
      expect(
        find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'),
        findsOneWidget,
      );
      // On ne vend pas caisse fermée, et trois zéros n'apprennent rien.
      expect(find.text('Nouvelle vente'), findsNothing);
      expect(find.text('Panier moyen'), findsNothing);
      expect(find.text('Alertes de stock'), findsNothing);
      await tester.scrollUntilVisible(
        find.textContaining('Comptez l’argent du tiroir'),
        100,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('envoi en échec : alerte et réessai', (tester) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      sync: const SyncStatusError(message: 'serveur'),
      pending: 3,
    );
    expect(find.text('3 envois en échec'), findsOneWidget);
    expect(
      find.text('Ils sont gardés sur ce téléphone. Rien n’est perdu.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('hors ligne : bandeau et nombre d’opérations gardées', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      online: false,
      pending: 3,
    );
    expect(find.text('Pas de réseau'), findsOneWidget);
    expect(find.textContaining('3 en attente.'), findsOneWidget);
    // Hors ligne, on vend quand même.
    expect(find.text('Nouvelle vente'), findsOneWidget);
  });

  testWidgets('en ligne, envois restants : icône discrète et son nombre', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light(), withData: true, pending: 2);
    expect(find.byType(NoticeBanner), findsNothing);
    expect(
      find.bySemanticsLabel('Synchronisation : 2 en attente'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(AppIcons.arrowsClockwise));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('2 en attente'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('résumé illisible : message local, la vente reste possible', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      stats: AsyncError(StateError('drift'), StackTrace.empty),
    );
    expect(find.text('Résumé du jour indisponible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Nouvelle vente'), findsOneWidget);
    expect(find.text('Gérer'), findsOneWidget);
  });

  testWidgets('chargement : squelettes, la vente reste possible', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      stats: const AsyncLoading(),
    );
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('Nouvelle vente'), findsOneWidget);
  });

  testWidgets('produits sans prix d’achat : le bénéfice est dit partiel', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      hasUnknownCost: true,
    );
    await tester.scrollUntilVisible(
      find.textContaining('Bénéfice partiel'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
  });

  for (final (name, size) in const [
    ('petit téléphone', Size(320, 568)),
    ('téléphone en paysage', Size(740, 360)),
    ('tablette en portrait', Size(768, 1024)),
    ('grande tablette', Size(1280, 800)),
  ]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('$name, texte à ${(scale * 100).round()} %', (tester) async {
        await pumpHome(
          tester,
          theme: AppTheme.light(),
          withData: true,
          size: size,
          textScale: scale,
          pending: 2,
          auth: () => Unlocked(cashierMember),
        );
        expect(tester.takeException(), isNull);
        for (final list in find.byType(ListView).evaluate().toList()) {
          await tester.drag(find.byWidget(list.widget), const Offset(0, -3000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('tablette : deux colonnes, les dernières ventes à droite', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: true,
      size: const Size(1024, 768),
    );
    expect(find.byType(ListView), findsNWidgets(2));
    await tester.scrollUntilVisible(
      find.text('Vente n° 10452'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('19:42, Espèces'), findsWidgets);
    expect(find.text('Vente en attente'), findsOneWidget);
    expect(find.text('En attente de synchro'), findsOneWidget);
  });

  test('libellé de la dernière clôture', () {
    final now = DateTime(2026, 11, 12, 8);
    expect(
      closureLabel(DateTime(2026, 11, 12, 7), now: now),
      'aujourd’hui à 07:00',
    );
    expect(
      closureLabel(DateTime(2026, 11, 11, 19, 30), now: now),
      'hier à 19:30',
    );
    expect(
      closureLabel(DateTime(2026, 11, 3, 19, 30), now: now),
      'le 3 novembre à 19:30',
    );
  });

  test('pic de ventes : heure la plus forte, null sans vente', () {
    expect(peakHour(null), isNull);
    expect(peakHour(List.filled(24, Decimal.zero)), isNull);
    final hourly = List.filled(24, Decimal.zero)
      ..[10] = d('500')
      ..[15] = d('900');
    expect(peakHour(hourly), 15);
  });

  testWidgets('boutique neuve : une seule chose à faire, la remplir', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      catalog: const [],
      hasSale: false,
      withClosedSession: false,
    );
    expect(find.text('Remplissez votre boutique'), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, 'Ajouter un produit'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(SecondaryButton, 'Importer un fichier Excel'),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
    expect(find.text('Ouvrir la caisse'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('boutique neuve, caissier : pas d’invitation à la remplir', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      catalog: const [],
      hasSale: false,
      withClosedSession: false,
      permissions: cashierPermissions,
      auth: () => Unlocked(cashierMember),
    );
    expect(find.text('Remplissez votre boutique'), findsNothing);
    expect(find.text('Ouvrir la caisse'), findsOneWidget);
  });

  testWidgets('premiers pas : 1 sur 3, l’étape en cours ouvre la caisse', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      hasSale: false,
      withClosedSession: false,
    );
    expect(find.text('1 sur 3'), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
  });

  testWidgets('premiers pas : 2 sur 3, étape suivante la vente', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      hasSale: false,
    );
    expect(find.text('2 sur 3'), findsOneWidget);
    expect(find.text('Fait'), findsNWidgets(2));
    expect(find.text('Faire une première vente'), findsOneWidget);
    expect(
      find.widgetWithText(PrimaryButton, 'Nouvelle vente'),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
  });

  testWidgets('premiers pas : caisse refermée avant la première vente', (
    tester,
  ) async {
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      registerOpen: false,
      hasSale: false,
    );
    expect(find.text('2 sur 3'), findsOneWidget);
    // On ne vend pas caisse fermée : le bouton la rouvre d'abord.
    expect(
      find.widgetWithText(PrimaryButton, 'Ouvrir la caisse'),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
  });

  testWidgets('premiers pas : « Masquer » les cache et le retient', (
    tester,
  ) async {
    final profile = visibleSteps();
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      hasSale: false,
      profile: profile,
    );
    final hide = find.text('Masquer les premiers pas');
    await tester.ensureVisible(hide);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(hide);
    await tester.pumpAndSettle();
    expect(find.text('Premiers pas'), findsNothing);
    verify(profile.hideFirstSteps).called(1);
  });

  testWidgets('premiers pas déjà masqués : section absente', (tester) async {
    final profile = MockProfile();
    when(profile.firstStepsHidden).thenAnswer((_) async => true);
    await pumpHome(
      tester,
      theme: AppTheme.light(),
      withData: false,
      hasSale: false,
      profile: profile,
    );
    expect(find.text('Premiers pas'), findsNothing);
  });

  testWidgets('premiers pas masqués après la première vente', (tester) async {
    await pumpHome(tester, theme: AppTheme.light(), withData: true);
    expect(find.text('Premiers pas'), findsNothing);
  });

  testWidgets(
    'reconnexion : sessions passées absentes, ventes présentes → pas de '
    'premiers pas',
    (tester) async {
      // Après une reconnexion, l'historique des caisses n'est pas rechargé ;
      // une vente prouve pourtant que la caisse a déjà été ouverte.
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        registerOpen: false,
        withClosedSession: false,
      );
      expect(find.text('Premiers pas'), findsNothing);
    },
  );

  group('opérateur (Business V2)', () {
    testWidgets('chip de l’opérateur, menu « Verrouiller »', (tester) async {
      late Unlocked auth;
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        auth: () => auth = Unlocked(cashierMember),
      );

      expect(
        find.bySemanticsLabel('Connecté : Koffi, caissier. Ouvrir le menu'),
        findsOneWidget,
      );
      await tester.tap(find.text('Koffi'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(RegExp(r'^Caissier, depuis \d')),
        findsOneWidget,
      );
      // Un seul profil actif : pas de « Changer d'utilisateur ».
      expect(find.text('Changer d’utilisateur'), findsNothing);

      await tester.tap(find.text('Verrouiller'));
      await tester.pumpAndSettle();
      expect(auth.locks, 1);
    });

    testWidgets('caissier, caisse ouverte par un autre : « Session d’Awa », '
        'dernière vente et « Nouvelle vente »', (tester) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        permissions: cashierPermissions,
        auth: () => Unlocked(cashierMember),
        session: openSession.copyWith(openedByMemberId: 'm1'),
        extra: [
          memberDisplayNameProvider('m1').overrideWith((ref) async => 'Awa'),
        ],
      );

      expect(find.text('Session d’Awa, ouverte depuis 07:45'), findsOneWidget);
      expect(find.text('45 ventes, dernière vente à 19:42'), findsOneWidget);
      expect(find.text('Nouvelle vente'), findsOneWidget);
      // TD-6 : ni bénéfice, ni panier moyen, ni comparaison.
      expect(find.text('Mes ventes du jour'), findsOneWidget);
      expect(find.text('Bénéfice estimé'), findsNothing);
      expect(find.text('Panier moyen'), findsNothing);
      expect(find.textContaining('hier'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Mes dernières ventes'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
    });

    testWidgets('caissier, sa propre caisse : pas de ligne « Session de »', (
      tester,
    ) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        permissions: cashierPermissions,
        auth: () => Unlocked(cashierMember),
        session: openSession.copyWith(openedByMemberId: 'c1'),
      );
      expect(find.textContaining('Session d'), findsNothing);
    });

    testWidgets('caissier, caisse fermée : pas de « Nouvelle vente »', (
      tester,
    ) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        registerOpen: false,
        permissions: cashierPermissions,
        auth: () => Unlocked(cashierMember),
      );
      expect(find.text('Nouvelle vente'), findsNothing);
    });

    testWidgets('opérateur sans droit de vendre : pas de « Nouvelle vente »', (
      tester,
    ) async {
      await pumpHome(
        tester,
        theme: AppTheme.light(),
        withData: true,
        permissions: onlyPermissionsOverride({AppPermission.salesViewAll}),
      );
      expect(find.text('Nouvelle vente'), findsNothing);
    });
  });

  testWidgets('sous la barre d’iPhone : la fin de l’accueil reste visible', (
    tester,
  ) async {
    await pumpHome(tester, theme: AppTheme.light(), withData: true);
    await expectEndsAboveTabBar(tester, find.byType(ListView).first);
  });
}
