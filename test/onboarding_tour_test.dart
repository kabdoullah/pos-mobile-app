import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/router/main_shell.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/cash_register/presentation/providers/cash_handover_provider.dart';
import 'package:mobile/features/onboarding/data/repositories/tour_repository_impl.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/onboarding/presentation/providers/seen_tours_provider.dart';
import 'package:mobile/features/onboarding/presentation/widgets/tour_launcher.dart';
import 'package:mobile/features/onboarding/providers/onboarding_di_providers.dart';
import 'package:mobile/features/sales/presentation/providers/cart_provider.dart';

import 'golden_harness.dart' show loadAppFonts;
import 'home_harness.dart' show openSession, product;
import 'onboarding_tour_harness.dart';

class _Handover extends CashHandover {
  _Handover(this.proposal);

  final HandoverProposal? proposal;

  @override
  HandoverProposal? build() => proposal;

  void settle() => state = null;
}

/// Écran d'essai : les trois éléments de « Vendre », à des places réglables.
class _Screen extends StatelessWidget {
  const _Screen({
    super.key,
    required this.onTap,
    this.hidden = const {},
    this.isReady = true,
    this.branch,
    this.top = 0,
  });

  final VoidCallback onTap;
  final Set<TourStop> hidden;
  final bool isReady;
  final ShellBranch? branch;
  final double top;

  Widget _target(TourStop stop, double width) => hidden.contains(stop)
      ? const SizedBox(height: 60)
      : Align(
          alignment: Alignment.centerLeft,
          child: TourTarget(
            stop: stop,
            child: SizedBox(
              width: width,
              height: 60,
              child: TextButton(onPressed: onTap, child: Text(stop.name)),
            ),
          ),
        );

  @override
  Widget build(BuildContext context) => TourLauncher(
    tour: Tour.sale,
    isReady: isReady,
    branch: branch,
    child: Scaffold(
      body: ListView(
        children: [
          SizedBox(height: top),
          _target(TourStop.product, 120),
          const SizedBox(height: 40),
          _target(TourStop.catalogLayout, 200),
          const SizedBox(height: 300),
          _target(TourStop.cartBar, 300),
          const SizedBox(height: 900),
        ],
      ),
    ),
  );
}

void main() {
  // Les vraies lettres : avec la police des tests, les bulles sont trop hautes.
  setUpAll(loadAppFonts);

  late FakeTours tours;
  late TourAuth auth;
  late int taps;

  setUp(() {
    tours = FakeTours();
    taps = 0;
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Widget? home,
    Size size = const Size(390, 844),
    double textScale = 1,
    bool reduceMotion = false,
    HandoverProposal? handover,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        tourRepositoryProvider.overrideWithValue(tours),
        authProvider.overrideWith(() => auth = TourAuth()),
        cashHandoverProvider.overrideWith(() => _Handover(handover)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
          home: home ?? _Screen(onTap: () => taps++),
        ),
      ),
    );
    if (settle) await waitForBubble(tester);
    return container;
  }

  Finder inBubble(String text) =>
      find.descendant(of: bubble, matching: find.text(text));

  group('la bulle', () {
    testWidgets('suit les étapes, puis ne revient plus', (tester) async {
      await pump(tester);
      expect(inBubble('1 sur 3'), findsOneWidget);
      expect(inBubble(TourStop.product.title), findsOneWidget);
      expect(
        paintedHole(tester),
        const Rect.fromLTWH(0, 0, 120, 60).inflate(6),
      );
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      expect(inBubble('2 sur 3'), findsOneWidget);
      expect(
        paintedHole(tester),
        const Rect.fromLTWH(0, 100, 200, 60).inflate(6),
      );
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      expect(inBubble('3 sur 3'), findsOneWidget);
      expect(inBubble('Suivant'), findsNothing);
      await tester.tap(inBubble('Terminer'));
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      expect(tours.seen['awa'], {Tour.sale});
      expect(taps, 0);
    });

    testWidgets('« Passer » arrête tout de suite et pour de bon', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(inBubble('Passer'));
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      expect(tours.seen['awa'], {Tour.sale});
    });

    testWidgets('« Passer » puis « Suivant » : elle se ferme, sans avancer', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(inBubble('Passer'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(inBubble('Suivant'), warnIfMissed: false);
      await tester.pump();
      expect(inBubble('1 sur 3'), findsOneWidget);
      await waitForBubble(tester);
      expect(bubble, findsNothing);
    });

    testWidgets('Retour d’Android : comme « Passer », l’écran reste', (
      tester,
    ) async {
      await pump(tester);
      await tester.binding.handlePopRoute();
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      expect(find.text('product'), findsOneWidget);
      expect(tours.seen['awa'], {Tour.sale});
    });

    testWidgets('toucher l’écran dessous ne fait rien', (tester) async {
      await pump(tester);
      await tester.tapAt(const Offset(60, 30));
      await tester.tapAt(const Offset(60, 130));
      await waitForBubble(tester);
      expect(taps, 0);
      expect(inBubble('1 sur 3'), findsOneWidget);
    });

    testWidgets('double appui : ni étape sautée, ni appui dessous', (
      tester,
    ) async {
      await pump(tester, home: _Screen(onTap: () => taps++, top: 300));
      Future<void> doubleTap(String label) async {
        final at = tester.getCenter(inBubble(label));
        await tester.tapAt(at);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tapAt(at);
        await waitForBubble(tester);
      }

      await doubleTap('Suivant');
      expect(inBubble('2 sur 3'), findsOneWidget);
      await doubleTap('Suivant');
      expect(inBubble('3 sur 3'), findsOneWidget);
      // Un élément de l'écran juste sous « Terminer ».
      await doubleTap('Terminer');
      expect(bubble, findsNothing);
      expect(taps, 0);
    });

    testWidgets('une seule étape : « J’ai compris », sans compteur', (
      tester,
    ) async {
      await pump(
        tester,
        home: _Screen(
          onTap: () => taps++,
          hidden: const {TourStop.catalogLayout, TourStop.cartBar},
        ),
      );
      expect(inBubble('J’ai compris'), findsOneWidget);
      expect(inBubble('Passer'), findsNothing);
      expect(find.textContaining(' sur '), findsNothing);
      await tester.tap(inBubble('J’ai compris'));
      await waitForBubble(tester);
      expect(tours.seen['awa'], {Tour.sale});
    });

    testWidgets('élément absent : étape sautée, compte juste', (tester) async {
      await pump(
        tester,
        home: _Screen(
          onTap: () => taps++,
          hidden: const {TourStop.catalogLayout},
        ),
      );
      expect(inBubble('1 sur 2'), findsOneWidget);
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      expect(inBubble(TourStop.cartBar.text), findsOneWidget);
    });

    testWidgets('étape du milieu disparue entre-temps : sautée', (
      tester,
    ) async {
      final hidden = ValueNotifier(const <TourStop>{});
      addTearDown(hidden.dispose);
      await pump(
        tester,
        home: ValueListenableBuilder(
          valueListenable: hidden,
          builder: (_, hidden, _) =>
              _Screen(onTap: () => taps++, hidden: hidden),
        ),
      );
      hidden.value = const {TourStop.catalogLayout};
      await tester.pump();
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      expect(inBubble(TourStop.cartBar.title), findsOneWidget);
    });

    testWidgets('élément qui disparaît pendant la visite : étape suivante', (
      tester,
    ) async {
      final hidden = ValueNotifier(const <TourStop>{});
      addTearDown(hidden.dispose);
      await pump(
        tester,
        home: ValueListenableBuilder(
          valueListenable: hidden,
          builder: (_, hidden, _) =>
              _Screen(onTap: () => taps++, hidden: hidden),
        ),
      );
      hidden.value = const {TourStop.product};
      await waitForBubble(tester);
      expect(inBubble(TourStop.catalogLayout.title), findsOneWidget);
      hidden.value = Tour.sale.stops.toSet();
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('le cadre suit l’élément quand l’écran tourne', (tester) async {
      await pump(tester);
      tester.view.physicalSize = const Size(844, 390);
      await waitForBubble(tester);
      expect(
        paintedHole(tester),
        const Rect.fromLTWH(0, 0, 120, 60).inflate(6),
      );
      expect(
        const Rect.fromLTWH(
          0,
          0,
          844,
          390,
        ).contains(tester.getBottomRight(bubble)),
        isTrue,
      );
    });

    testWidgets('élément hors de l’écran : la liste défile jusqu’à lui', (
      tester,
    ) async {
      await pump(tester, size: const Size(390, 500));
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      final target = tester.getRect(find.text('cartBar'));
      expect(target.bottom, lessThan(500));
      expect(paintedHole(tester)!.contains(target.center), isTrue);
      expect(tester.getRect(bubble).overlaps(target), isFalse);
    });

    testWidgets('le cadre glisse en 240 ms', (tester) async {
      await pump(tester);
      await tester.tap(inBubble('Suivant'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final top = paintedHole(tester)!.top;
      expect(top, greaterThan(-6));
      expect(top, lessThan(94));
      await tester.pump(const Duration(milliseconds: 190));
      expect(paintedHole(tester)!.top, 94);
    });

    testWidgets('« Réduire les animations » : le cadre est déjà en place', (
      tester,
    ) async {
      await pump(tester, reduceMotion: true);
      await tester.tap(inBubble('Suivant'));
      await tester.pump();
      expect(paintedHole(tester)!.top, 94);
      await waitForBubble(tester);
      await tester.tap(inBubble('Passer'));
      await waitForBubble(tester);
      expect(bubble, findsNothing);
    });

    testWidgets('lecteur d’écran : la bulle seule, annoncée par son titre', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      final labels = <String>[];
      final routes = <String>[];
      void visit(SemanticsNode node) {
        final data = node.getSemanticsData();
        if (data.label.isNotEmpty) labels.add(data.label);
        if (data.flagsCollection.namesRoute) routes.add(data.label);
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      void read() {
        labels.clear();
        routes.clear();
        visit(
          tester
              .binding
              .renderViews
              .single
              .owner!
              .semanticsOwner!
              .rootSemanticsNode!,
        );
      }

      read();
      expect(labels, [
        'Étape 1 sur 3',
        TourStop.product.title,
        TourStop.product.text,
        'Passer',
        'Suivant',
      ]);
      expect(routes, [TourStop.product.title]);
      final first = tester.getSemantics(bubble).id;
      await tester.tap(inBubble('Suivant'));
      await waitForBubble(tester);
      read();
      expect(routes, [TourStop.catalogLayout.title]);
      // Un nœud neuf : c'est ce qui fait annoncer la nouvelle étape.
      expect(tester.getSemantics(bubble).id, isNot(first));
      handle.dispose();
    });

    // Chaque étape à chaque place possible de l'élément.
    for (final size in const [
      Size(320, 568),
      Size(360, 640),
      Size(390, 844),
      Size(844, 390),
      Size(768, 1024),
      Size(1280, 800),
    ]) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()}, texte à '
            '${(scale * 100).round()} % : bulle entière, élément visible', (
          tester,
        ) async {
          final screen = Offset.zero & size;
          for (final top in [0.0, size.height / 2 - 30, size.height - 60]) {
            tours.seen.clear();
            await pump(
              tester,
              size: size,
              textScale: scale,
              home: _Screen(
                key: UniqueKey(),
                onTap: () => taps++,
                top: top,
                hidden: const {TourStop.catalogLayout},
              ),
            );
            final box = tester.getRect(bubble);
            expect(
              screen.intersect(box),
              box,
              reason: 'bulle coupée, élément à $top',
            );
            final hole = paintedHole(tester)!;
            if (scale < 2 && size.height > 500) {
              expect(
                box.overlaps(hole),
                isFalse,
                reason: 'élément caché par la bulle à $top',
              );
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox());
          }
        });
      }
    }
  });

  group('quand', () {
    testWidgets('déjà vue : rien ne s’ouvre', (tester) async {
      tours.seen['awa'] = {Tour.sale};
      await pump(tester);
      expect(bubble, findsNothing);
    });

    testWidgets('écran pas encore prêt : elle attend', (tester) async {
      final isReady = ValueNotifier(false);
      addTearDown(isReady.dispose);
      await pump(
        tester,
        home: ValueListenableBuilder(
          valueListenable: isReady,
          builder: (_, isReady, _) =>
              _Screen(onTap: () => taps++, isReady: isReady),
        ),
      );
      expect(bubble, findsNothing);
      isReady.value = true;
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
    });

    testWidgets('jamais pendant une vente', (tester) async {
      final container = await pump(tester, settle: false);
      final cart = container.read(cartProvider.notifier)
        ..addItem(product('Riz', 10));
      await waitForBubble(tester);
      expect(container.read(cartProvider).isEmpty, isFalse);
      expect(bubble, findsNothing);
      cart.clear();
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
    });

    testWidgets('jamais par-dessus une feuille : elle attend sa fermeture', (
      tester,
    ) async {
      final isReady = ValueNotifier(false);
      addTearDown(isReady.dispose);
      await pump(
        tester,
        home: ValueListenableBuilder(
          valueListenable: isReady,
          builder: (_, isReady, _) =>
              _Screen(onTap: () => taps++, isReady: isReady),
        ),
      );
      unawaited(
        showModalBottomSheet<void>(
          context: tester.element(find.byType(Scaffold)),
          builder: (_) => const SizedBox(height: 200, child: Text('feuille')),
        ),
      );
      await tester.pumpAndSettle();
      isReady.value = true;
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      Navigator.of(tester.element(find.text('feuille'))).pop();
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
    });

    testWidgets('jamais par-dessus le clavier', (tester) async {
      await pump(tester, settle: false);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
    });

    testWidgets('onglet caché : elle attend qu’on y vienne', (tester) async {
      final branch = ValueNotifier(ShellBranch.home);
      addTearDown(branch.dispose);
      await pump(
        tester,
        home: ValueListenableBuilder(
          valueListenable: branch,
          builder: (_, branch, child) =>
              ActiveShellBranch(branch: branch, child: child!),
          child: _Screen(onTap: () => taps++, branch: ShellBranch.sale),
        ),
      );
      expect(bubble, findsNothing);
      branch.value = ShellBranch.sale;
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
    });

    testWidgets('la passation de caisse passe d’abord', (tester) async {
      final container = await pump(
        tester,
        handover: (session: openSession, memberId: 'awa'),
      );
      expect(bubble, findsNothing);
      (container.read(cashHandoverProvider.notifier) as _Handover).settle();
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
    });

    testWidgets('chaque personne la voit, une fois chacune', (tester) async {
      tours.seen['awa'] = {Tour.sale};
      await pump(tester);
      expect(bubble, findsNothing);
      auth.become(TourAuth.unlocked('koffi'));
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
      await tester.tap(inBubble('Passer'));
      await waitForBubble(tester);
      expect(tours.seen, {
        'awa': {Tour.sale},
        'koffi': {Tour.sale},
      });
      auth.become(TourAuth.unlocked('awa'));
      await waitForBubble(tester);
      expect(bubble, findsNothing);
    });

    testWidgets('« Revoir les visites guidées » la rouvre', (tester) async {
      tours.seen['awa'] = {...Tour.values};
      final container = await pump(tester);
      expect(bubble, findsNothing);
      await container.read(seenToursProvider.notifier).replayAll();
      await waitForBubble(tester);
      expect(bubble, findsOneWidget);
      expect(tours.seen['awa'], isEmpty);
    });

    testWidgets('préférences illisibles : l’écran marche, sans visite', (
      tester,
    ) async {
      tours.isBroken = true;
      final container = await pump(tester);
      expect(bubble, findsNothing);
      expect(container.read(seenToursProvider).value, Tour.values.toSet());
    });

    testWidgets('écriture impossible : elle ne revient pas dans la foulée', (
      tester,
    ) async {
      await pump(tester);
      tours.isBroken = true;
      await tester.tap(inBubble('Passer'));
      await waitForBubble(tester);
      expect(bubble, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('écran fermé pendant la visite : elle reviendra', (
      tester,
    ) async {
      await pump(tester);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const Text('verrouillé')),
          (_) => false,
        ),
      );
      await waitForBubble(tester);
      expect(find.text('verrouillé'), findsOneWidget);
      expect(bubble, findsNothing);
      expect(tours.seen, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  test('chaque visite : trois étapes au plus à l’écran', () {
    for (final tour in Tour.values) {
      // La barre et le panneau du panier ne sont jamais là ensemble.
      final shown = tour.stops.where((stop) => stop != TourStop.cartPanel);
      expect(shown.length, inInclusiveRange(1, 3), reason: tour.name);
    }
    expect(
      Tour.values.expand((tour) => tour.stops).toSet(),
      TourStop.values.toSet(),
    );
  });

  test('sur l’appareil : gardé par personne', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final repository = TourRepositoryImpl(prefs: SharedPreferencesAsync());
    expect(await repository.seenBy('awa'), isEmpty);
    await repository.saveSeen('awa', {Tour.home, Tour.stock});
    expect(await repository.seenBy('awa'), {Tour.home, Tour.stock});
    expect(await repository.seenBy('koffi'), isEmpty);
    await repository.saveSeen('awa', {});
    expect(await repository.seenBy('awa'), isEmpty);
  });
}
