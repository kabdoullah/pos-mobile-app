import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/responsive/keyboard_builder.dart';

void main() {
  testWidgets('suit le clavier même si la place de la page ne change pas', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: KeyboardBuilder(
            builder: (_, isOpen) => Text(isOpen ? 'ouvert' : 'fermé'),
          ),
        ),
      ),
    );
    expect(find.text('fermé'), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pump();
    expect(find.text('ouvert'), findsOneWidget);

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(find.text('fermé'), findsOneWidget);
  });
}
