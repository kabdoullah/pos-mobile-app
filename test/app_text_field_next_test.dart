import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_text_field.dart';

/// « Suivant » passe au champ suivant, jamais au bouton posé dans le champ
/// (œil du mot de passe, scanner) : sinon le clavier se ferme.
void main() {
  Future<void> pumpForm(WidgetTester tester, Widget first) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Column(
          children: [
            first,
            const AppTextField(label: 'Confirmer', obscureText: true),
          ],
        ),
      ),
    ),
  );

  bool focused(WidgetTester tester, int field) => tester
      .widget<EditableText>(find.byType(EditableText).at(field))
      .focusNode
      .hasFocus;

  testWidgets('mot de passe : « Suivant » saute le bouton œil', (tester) async {
    await pumpForm(
      tester,
      const AppTextField(
        label: 'Mot de passe',
        obscureText: true,
        textInputAction: TextInputAction.next,
      ),
    );
    await tester.tap(find.byType(EditableText).first);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(focused(tester, 1), isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('action du champ : « Suivant » la saute, l’appui marche', (
    tester,
  ) async {
    var taps = 0;
    await pumpForm(
      tester,
      AppTextField(
        label: 'Code-barres',
        textInputAction: TextInputAction.next,
        suffixAction: IconButton(
          onPressed: () => taps++,
          icon: const Icon(Icons.qr_code),
        ),
      ),
    );
    await tester.tap(find.byType(EditableText).first);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(focused(tester, 1), isTrue);
    await tester.tap(find.byIcon(Icons.qr_code));
    expect(taps, 1);
  });
}
