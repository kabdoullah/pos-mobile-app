import 'package:flutter/services.dart';

import 'fcfa_amount_input.dart';

/// Espace insécable entre les milliers, comme `formatAmount`.
const _groupSeparator = '\u00A0';

final _digitsOnly = RegExp(r'^\d+$');

/// Texte d'un montant sans ses séparateurs de milliers.
String ungroupAmount(String text) => text.replaceAll(_groupSeparator, '');

/// « 10000 » devient « 10 000 ». Un texte avec une virgule ou un point reste
/// tel quel : il est refusé, et doit se lire comme il a été tapé.
String groupAmount(String text) {
  if (!_digitsOnly.hasMatch(text)) return text;
  final out = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) out.write(_groupSeparator);
    out.write(text[i]);
  }
  return out.toString();
}

/// Applique les filtres d'un montant ([fcfaAmountInputFormatters]) au texte
/// sans séparateurs, puis remet les séparateurs en gardant le curseur derrière
/// le même chiffre.
class GroupedAmountFormatter extends TextInputFormatter {
  /// Crée le formateur.
  const GroupedAmountFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldPlain = _plain(oldValue);
    var value = _plain(_eraseThroughSeparator(oldValue, newValue));
    for (final formatter in fcfaAmountInputFormatters) {
      value = formatter.formatEditUpdate(oldPlain, value);
    }
    final text = groupAmount(value.text);
    if (text == value.text) return value;
    int move(int offset) =>
        offset <= 0 ? offset : _offsetAfterDigits(text, offset);
    return TextEditingValue(
      text: text,
      selection: value.selection.copyWith(
        baseOffset: move(value.selection.baseOffset),
        extentOffset: move(value.selection.extentOffset),
      ),
    );
  }

  /// Effacer un séparateur efface le chiffre voisin : sinon il reviendrait
  /// aussitôt et la touche semblerait sans effet.
  static TextEditingValue _eraseThroughSeparator(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final at = newValue.selection.baseOffset;
    final old = oldValue.text;
    final erasedSeparator =
        oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        at >= 0 &&
        at < old.length &&
        old[at] == _groupSeparator &&
        newValue.text == old.replaceRange(at, at + 1, '');
    if (!erasedSeparator) return newValue;
    // Curseur derrière le séparateur : retour arrière. Devant : suppression.
    final digit = oldValue.selection.baseOffset > at ? at - 1 : at;
    return TextEditingValue(
      text: newValue.text.replaceRange(digit, digit + 1, ''),
      selection: TextSelection.collapsed(offset: digit),
    );
  }

  /// [value] sans séparateurs, curseur ajusté.
  static TextEditingValue _plain(TextEditingValue value) {
    if (!value.text.contains(_groupSeparator)) return value;
    int move(int offset) => offset <= 0
        ? offset
        : ungroupAmount(value.text.substring(0, offset)).length;
    return TextEditingValue(
      text: ungroupAmount(value.text),
      selection: value.selection.copyWith(
        baseOffset: move(value.selection.baseOffset),
        extentOffset: move(value.selection.extentOffset),
      ),
    );
  }

  /// Place du curseur dans [text] après [digits] chiffres.
  static int _offsetAfterDigits(String text, int digits) {
    var seen = 0;
    for (var i = 0; i < text.length; i++) {
      if (text[i] != _groupSeparator && ++seen == digits) return i + 1;
    }
    return text.length;
  }
}
