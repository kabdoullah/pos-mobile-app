import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/onboarding/domain/entities/tour.dart';
import 'package:mobile/features/onboarding/domain/repositories/tour_repository.dart';
import 'package:mobile/features/onboarding/presentation/providers/seen_tours_provider.dart';
import 'package:mobile/features/onboarding/presentation/widgets/tour_overlay.dart';
import 'package:mobile/features/onboarding/providers/onboarding_di_providers.dart';

/// Visites vues, en mémoire.
class FakeTours implements TourRepository {
  FakeTours({this.isAllSeen = false});

  /// Une personne qui a tout vu : rien ne s'ouvre.
  final bool isAllSeen;
  final seen = <String, Set<Tour>>{};
  bool isBroken = false;

  @override
  Future<Set<Tour>> seenBy(String personId) async => isBroken
      ? throw StateError('illisible')
      : seen[personId] ?? (isAllSeen ? Tour.values.toSet() : {});

  @override
  Future<void> saveSeen(String personId, Set<Tour> tours) async =>
      isBroken ? throw StateError('illisible') : seen[personId] = tours;
}

/// Session déverrouillée, puis verrouillée ou passée à un autre à la demande.
class TourAuth extends Auth {
  @override
  Future<AuthStatus> build() async => unlocked('awa');

  static AuthStatus unlocked(String memberId) => AuthAuthenticated(
    const User(id: 'compte', phoneNumber: '+2250700000000'),
    member: Member(
      id: memberId,
      displayName: memberId,
      role: 'owner',
      credentialVersion: 1,
      pinSet: true,
    ),
  );

  void become(AuthStatus status) => state = AsyncData(status);
}

/// Première visite d'Awa : la visite de l'écran s'ouvre.
List<Override> firstVisit([FakeTours? tours]) => [
  tourRepositoryProvider.overrideWithValue(tours ?? FakeTours()),
  tourPersonProvider.overrideWithValue('awa'),
];

final Finder bubble = find.byKey(tourBubbleKey);

/// Ouverture dessinée dans le voile, à cette image.
Rect? paintedHole(WidgetTester tester) {
  final paint = tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<TourScrimPainter>()
      .singleOrNull;
  return paint?.hole;
}

/// « Suivant » et « Terminer » attendent un peu : le temps de lire.
Future<void> waitForBubble(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 700));
}

/// Suit la visite jusqu'au bout ; renvoie les étapes montrées.
Future<List<TourStop>> followTour(WidgetTester tester) async {
  final shown = <TourStop>[];
  while (true) {
    await waitForBubble(tester);
    if (bubble.evaluate().isEmpty) return shown;
    shown.add(
      TourStop.values.singleWhere(
        (stop) => find.text(stop.text).evaluate().isNotEmpty,
      ),
    );
    await tester.tap(
      find.descendant(
        of: bubble,
        matching: find.textContaining(RegExp('Suivant|Terminer|J’ai compris')),
      ),
    );
  }
}
