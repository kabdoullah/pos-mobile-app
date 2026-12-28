import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/utils/measure_label.dart';

void main() {
  test('la mesure reste avec son nombre', () {
    expect(keepMeasureTogether('Riz 5 kg'), 'Riz 5\u00A0kg');
    expect(
      keepMeasureTogether('Huile 1,5 L, bidon'),
      'Huile 1,5\u00A0L, bidon',
    );
    expect(keepMeasureTogether('Lait 400 g x 6'), 'Lait 400\u00A0g x 6');
  });

  test('un autre mot peut passer à la ligne', () {
    for (final name in [
      'Thé 25 sachets',
      '3 gâteaux',
      'Lot 2 grands',
      'Pain',
    ]) {
      expect(keepMeasureTogether(name), name);
    }
  });
}
