import 'dart:math';

import 'package:flutter/material.dart';

/// Libellé d'une petite touche : sur une ligne, sinon deux ; un mot ou un
/// montant plus large que la touche rétrécit au lieu d'être coupé.
class KeyLabel extends StatelessWidget {
  /// Crée un libellé.
  const KeyLabel(this.text, {required this.style, super.key});

  /// Texte.
  final String text;

  /// Style, couleur comprise.
  final TextStyle style;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final word = longestWordWidth(
        [text],
        style,
        MediaQuery.textScalerOf(context),
      );
      final label = Text(
        text,
        maxLines: word <= constraints.maxWidth ? 2 : 1,
        textAlign: TextAlign.center,
        style: style,
      );
      return word <= constraints.maxWidth
          ? label
          : FittedBox(fit: BoxFit.scaleDown, child: label);
    },
  );
}

/// Largeur du mot le plus long de [labels], à la taille de texte [scaler].
double longestWordWidth(
  Iterable<String> labels,
  TextStyle style,
  TextScaler scaler,
) => labels
    .expand((label) => label.split(' '))
    .fold(0, (longest, word) => max(longest, lineWidth(word, style, scaler)));

/// Largeur de [text] sur une seule ligne, à la taille de texte [scaler].
double lineWidth(String text, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
