import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/fcfa_amount_input.dart';
import '../../../../core/widgets/index.dart';

/// Champ de saisie d'un montant FCFA (entier, clavier numérique), affiché avec
/// ses séparateurs de milliers : « 10 000 ».
///
/// La valeur fait foi côté appelant ([value]) : un raccourci qui la modifie
/// met le texte à jour.
class AmountInput extends StatefulWidget {
  /// Crée un champ de montant.
  const AmountInput({
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
    this.errorText,
    this.large = false,
    this.visibleBelow = 0,
    super.key,
  });

  /// Libellé du champ.
  final String label;

  /// Montant courant (`null` = champ vide).
  final Decimal? value;

  /// Nouveau montant saisi (`null` si le champ est vidé).
  final ValueChanged<Decimal?> onChanged;

  /// Texte indicatif affiché quand le champ est vide.
  final String? hint;

  /// Erreur affichée sous le champ.
  final String? errorText;

  /// Champ mis en avant (montant reçu) : 60 de haut, grands chiffres.
  final bool large;

  /// Hauteur à garder visible sous le champ pendant la saisie.
  final double visibleBelow;

  @override
  State<AmountInput> createState() => _AmountInputState();
}

class _AmountInputState extends State<AmountInput> {
  late final _controller = TextEditingController(text: _textOf(widget.value));

  /// Vrai si la saisie contient une virgule ou un point (montant refusé).
  bool _hasSeparator = false;

  static String _textOf(Decimal? value) => _group(value?.toString() ?? '');

  static Decimal? _parse(String text) => parseFcfaAmount(_ungroup(text));

  @override
  void didUpdateWidget(AmountInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Une saisie refusée (virgule) vaut `null` chez l'appelant : ne pas
    // l'effacer, sinon le commerçant ne voit plus ce qu'il a tapé.
    final keepRefused = _hasSeparator && widget.value == null;
    if (!keepRefused && _parse(_controller.text) != widget.value) {
      final text = _textOf(widget.value);
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      _hasSeparator = false;
    }
  }

  void _onTextChanged(String text) {
    final hasSeparator = hasDecimalSeparator(text);
    if (hasSeparator != _hasSeparator) {
      setState(() => _hasSeparator = hasSeparator);
    }
    widget.onChanged(_parse(text));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = AppTextField(
      label: widget.label,
      hint: widget.hint,
      // Le refus de la virgule prime : c'est la cause de la saisie invalide.
      errorText: _hasSeparator ? fcfaWholeAmountError : widget.errorText,
      suffixText: 'FCFA',
      controller: _controller,
      keyboardType: TextInputType.number,
      inputFormatters: const [_GroupedAmountFormatter()],
      textInputAction: TextInputAction.done,
      onChanged: _onTextChanged,
      large: widget.large,
      visibleBelow: widget.visibleBelow,
    );
    if (!widget.large) return field;
    // Les grands chiffres grandissent moins que le texte : sur un petit
    // écran, « 100 000 » se lit en entier.
    return MediaQuery.withClampedTextScaling(maxScaleFactor: 1.6, child: field);
  }
}

/// Espace insécable entre les milliers, comme `formatAmount`.
const _groupSeparator = '\u00A0';

final _digitsOnly = RegExp(r'^\d+$');

String _ungroup(String text) => text.replaceAll(_groupSeparator, '');

/// « 10000 » devient « 10 000 ». Un texte avec une virgule ou un point reste
/// tel quel : il est refusé, et doit se lire comme il a été tapé.
String _group(String text) {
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
class _GroupedAmountFormatter extends TextInputFormatter {
  const _GroupedAmountFormatter();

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
    final text = _group(value.text);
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
    int move(int offset) =>
        offset <= 0 ? offset : _ungroup(value.text.substring(0, offset)).length;
    return TextEditingValue(
      text: _ungroup(value.text),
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
