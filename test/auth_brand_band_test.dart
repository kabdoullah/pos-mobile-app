import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/auth/presentation/widgets/auth_layout.dart';

void main() {
  for (final (name, theme) in [
    ('clair', AppTheme.light()),
    ('sombre', AppTheme.dark()),
  ]) {
    testWidgets('l’icône de l’app est affichée, thème $name (UX-04)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: AuthBrandBand()),
        ),
      );
      expect(find.text('Ma Caisse'), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      final asset = (image.image as AssetImage).assetName;
      expect(asset, 'assets/images/app_icon.png');
      expect(tester.getSize(find.byType(Image)), const Size.square(28));

      // L'image est bien livrée avec l'app.
      await tester.runAsync(() async {
        expect((await rootBundle.load(asset)).lengthInBytes, greaterThan(0));
      });
      expect(tester.takeException(), isNull);
    });
  }
}
