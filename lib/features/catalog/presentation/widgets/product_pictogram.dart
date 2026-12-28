import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';

/// Dessin d'un produit sans photo : sa marchandise si son nom contient un mot
/// connu, sinon ses deux premières lettres. Décoratif : le nom est à côté.
class ProductPictogram extends StatelessWidget {
  /// Dessine le produit nommé [name] pour une vignette de [size] points.
  const ProductPictogram(this.name, {required this.size, super.key});

  /// Nom du produit.
  final String name;

  /// Côté de la vignette.
  final double size;

  @override
  Widget build(BuildContext context) {
    final goods = goodsForProductName(name);
    if (goods != null) return GoodsPictogram(goods, size: size * 0.8);
    return ExcludeSemantics(
      child: SizedBox(
        height: size * 0.5,
        child: FittedBox(
          child: Text(
            productInitials(name),
            textScaler: TextScaler.noScaling,
            style: AppTypography.weight(
              AppTypography.label,
              800,
            ).copyWith(color: AppColors.of(context).textSecondary),
          ),
        ),
      ),
    );
  }
}

/// Mots connus, sans accent ni pluriel. Les catégories sont écrites librement
/// par les commerçants : seul le nom du produit est sûr.
const _goodsByWord = <String, Goods>{
  'riz': Goods.sack,
  'huile': Goods.bottle,
  'savon': Goods.soap,
  'savonnette': Goods.soap,
  'lait': Goods.milk,
  'eau': Goods.water,
  'sucre': Goods.sugar,
  'tomate': Goods.tomato,
  'bougie': Goods.candle,
};

/// Devant un mot connu, ces mots en font un ingrédient ou un parfum : « café
/// au lait », « jus sans sucre », « sardines à l'huile ».
const _ingredientMarks = {
  'au',
  'aux',
  'a',
  'la',
  'l',
  'sans',
  'gout',
  'parfum',
};

/// Dans un nom, ces mots changent le sens de « eau » ou de « lait » : « eau de
/// Javel », « lait de corps ».
const _otherMeanings = {
  'javel',
  'toilette',
  'cologne',
  'oxygenee',
  'corps',
  'corporel',
};

/// Marchandise à dessiner pour un produit nommé [name] ; `null` si aucun mot
/// n'est connu.
Goods? goodsForProductName(String name) {
  final words = _wordsOf(name);
  for (final (index, word) in words.indexed) {
    final goods = _goodsByWord[word] ?? _goodsByWord[_singular(word)];
    if (goods == null) continue;
    if (index > 0 && _ingredientMarks.contains(words[index - 1])) continue;
    if ((goods == Goods.water || goods == Goods.milk) &&
        words.any(_otherMeanings.contains)) {
      continue;
    }
    return goods;
  }
  return null;
}

/// Deux premières lettres (ou chiffres) de [name], la première en majuscule ;
/// « ? » si le nom n'en contient pas.
String productInitials(String name) {
  final letters = name.replaceAll(_notLetterOrDigit, '');
  if (letters.isEmpty) return '?';
  final head = letters.characters.take(2).toList();
  return [head.first.toUpperCase(), ...head.skip(1)].join().trim();
}

final _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]', unicode: true);

String _singular(String word) => word.length > 3 && word.endsWith('s')
    ? word.substring(0, word.length - 1)
    : word;

List<String> _wordsOf(String name) {
  final plain = StringBuffer();
  for (final char in name.toLowerCase().characters) {
    plain.write(_unaccented[char] ?? char);
  }
  return plain
      .toString()
      .split(_notLetterOrDigit)
      .where((word) => word.isNotEmpty)
      .toList();
}

const _unaccented = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'û': 'u',
  'ù': 'u',
  'ü': 'u',
  'ç': 'c',
};
