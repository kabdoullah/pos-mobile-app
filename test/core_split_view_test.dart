import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/split_view.dart';

Future<void> _pump(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: SplitView(
          list: (_, {required isSplit}) => ListView(
            children: [
              Text(isSplit ? 'liste à côté' : 'liste seule'),
              for (var i = 0; i < 60; i++)
                SizedBox(height: 50, child: Text('$i')),
            ],
          ),
          detail: (_) => const Text('détail'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('599 : la liste seule ; 600 : liste de 400 et détail', (
    tester,
  ) async {
    await _pump(tester, 599);
    expect(find.text('liste seule'), findsOneWidget);
    expect(find.text('détail'), findsNothing);
    expect(tester.getSize(find.byType(ListView)).width, 599);

    await _pump(tester, 600);
    expect(find.text('liste à côté'), findsOneWidget);
    expect(tester.getSize(find.byType(ListView)).width, 400);
    expect(tester.getTopLeft(find.text('détail')).dx, 401);
  });

  testWidgets('le défilement de la liste survit à une rotation', (
    tester,
  ) async {
    await _pump(tester, 390);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    double offset() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;
    final before = offset();
    expect(before, greaterThan(300));
    await _pump(tester, 844);
    expect(offset(), before);
  });
}
