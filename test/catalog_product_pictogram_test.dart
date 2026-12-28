import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/widgets/index.dart';
import 'package:mobile/features/catalog/presentation/widgets/product_pictogram.dart';

void main() {
  test('dessin : un mot connu dans le nom, accents et pluriels compris', () {
    expect(goodsForProductName('Riz 5 kg'), Goods.sack);
    expect(goodsForProductName('RIZ parfumé'), Goods.sack);
    expect(goodsForProductName('Huile Dinor 1L'), Goods.bottle);
    expect(goodsForProductName('Savons'), Goods.soap);
    expect(goodsForProductName('Lait en poudre'), Goods.milk);
    expect(goodsForProductName('Eau minérale 1,5 L'), Goods.water);
    expect(goodsForProductName('Sucre en morceaux'), Goods.sugar);
    expect(goodsForProductName('Tomates pelées'), Goods.tomato);
    expect(goodsForProductName('Bougies x6'), Goods.candle);
  });

  test('pas de dessin trompeur', () {
    for (final name in [
      'Coca-Cola 33cl',
      'Eau de Javel',
      'Lait corporel',
      'Biscuit au lait',
      'Biscuits sans sucre',
      'Sucrerie',
      'Rizière',
    ]) {
      expect(goodsForProductName(name), isNull, reason: name);
    }
  });

  test('initiales : une ou deux lettres, jamais vide', () {
    expect(productInitials('Coca-Cola 33cl'), hasLength(lessThanOrEqualTo(2)));
    expect(productInitials('Pain'), isNotEmpty);
    expect(productInitials('  '), isNotNull);
    expect(productInitials('Éponge'), startsWith('É'));
  });
}
