import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';

/// Formate un montant FCFA avec séparateurs de milliers (ex. « 12 500 »).
///
/// fr_FR sépare les milliers par une espace fine (U+202F), absente de la police
/// Archivo.
/// L'espace insécable ordinaire (U+00A0) reste lisible et ne coupe pas le
/// montant en fin de ligne.
String formatAmount(Decimal amount) => NumberFormat(
  '#,##0',
  'fr_FR',
).format(amount.toDouble()).replaceAll(' ', ' ');

/// Formate un montant FCFA en texte, devise comprise (ex. « 12 500 FCFA »).
String formatFcfa(Decimal amount) => '${formatAmount(amount)} FCFA';

/// Garde « FCFA » sur la même ligne que son montant dans un libellé de bouton.
///
/// À part de [formatFcfa], dont le texte part aussi à l'imprimante et sur
/// WhatsApp.
String keepCurrencyWithAmount(String label) =>
    label.replaceAll(' FCFA', '\u00A0FCFA');

/// [amount] dans le style [style], suivi de « FCFA » en plus petit.
TextSpan amountSpan(Decimal amount, TextStyle style) => TextSpan(
  style: style,
  children: [
    TextSpan(text: formatAmount(amount)),
    TextSpan(
      text: '\u00A0FCFA',
      style: AppTypography.weight(
        style,
        700,
      ).copyWith(fontSize: math.max(12, style.fontSize! / 2)),
    ),
  ],
);

/// Variantes de taille de l'affichage de montant.
enum AmountSize {
  /// Petit texte (15), pour les lignes d'articles.
  small,

  /// Texte moyen (16), pour les sous-totaux.
  medium,

  /// Grand texte (22), pour les montants totaux.
  large,

  /// Texte héro (32 sp et plus), pour les totaux mis en avant (panier, reçu).
  hero,
}

/// Affichage formaté d'un montant en FCFA.
///
/// Affiche les montants avec séparateurs de milliers (ex. « 12 500 FCFA »). «
/// FCFA » est affiché plus petit que le nombre pour la hiérarchie visuelle.
class AmountDisplay extends StatelessWidget {
  /// Crée un affichage de montant.
  const AmountDisplay({
    required this.amount,
    this.size = AmountSize.medium,
    this.color,
    super.key,
  });

  /// Montant à afficher (en FCFA).
  final Decimal amount;

  /// Variante de taille de l'affichage.
  final AmountSize size;

  /// Couleur de texte optionnelle (remplace celle par défaut).
  final Color? color;

  TextStyle _getTextStyle() {
    return switch (size) {
      AmountSize.small => AppTypography.metaRegular,
      AmountSize.medium => AppTypography.bodyStrong,
      AmountSize.large => AppTypography.figureLarge,
      AmountSize.hero => AppTypography.figureHero,
    };
  }

  @override
  Widget build(BuildContext context) {
    final style = _getTextStyle().copyWith(
      color: color ?? AppColors.of(context).textPrimary,
      fontFeatures: AppTypography.tabularFigures,
    );
    // Trop étroit : le montant rétrécit, il n'est jamais coupé.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(amountSpan(amount, style), maxLines: 1, softWrap: false),
    );
  }
}
