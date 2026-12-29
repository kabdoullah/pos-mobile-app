import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../icons/app_icons.dart';

/// Champ de saisie accessible avec libellé permanent.
///
/// Le libellé reste toujours visible au-dessus du champ pour ne pas perdre les
/// utilisateurs peu à l'aise avec la lecture. Bordures épaisses et grande zone
/// tactile (56 dp minimum).
class AppTextField extends StatefulWidget {
  /// Crée un champ de saisie.
  const AppTextField({
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.suffixAction,
    this.inputFormatters,
    this.onChanged,
    this.maxLines = 1,
    this.minLines,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.helper,
    this.autofocus = false,
    this.maxLength,
    this.counterFrom = 0,
    this.textCapitalization = TextCapitalization.none,
    this.suffixText,
    this.large = false,
    this.readOnly = false,
    this.focusNode,
    this.visibleBelow = 0,
    super.key,
  });

  /// Hauteur à garder visible sous le champ pendant la saisie : un résultat qui
  /// dépend du texte ne doit pas rester caché derrière le clavier.
  final double visibleBelow;

  /// Nombre de caractères à partir duquel « 412/500 » s'affiche, si
  /// [maxLength] est fixé : avant, il n'apprend rien.
  final int counterFrom;

  /// Nœud de focus fourni par l'appelant (enchaîner les champs avec
  /// « Suivant ») ; sinon le champ crée et libère le sien.
  final FocusNode? focusNode;

  /// Libellé affiché au-dessus du champ (toujours visible).
  final String label;

  /// Texte d'indice affiché dans le champ quand il est vide.
  final String? hint;

  /// Contrôleur d'édition du texte.
  final TextEditingController? controller;

  /// Type de clavier pour la saisie.
  final TextInputType keyboardType;

  /// Masque ou non le texte (pour les mots de passe).
  final bool obscureText;

  /// Message d'erreur affiché sous le champ. Si null, pas d'état d'erreur.
  final String? errorText;

  /// Icône affichée au début du champ.
  final IconData? prefixIcon;

  /// Icône affichée à la fin du champ.
  final IconData? suffixIcon;

  /// Bouton à la fin du champ (scanner) ; prime sur [suffixIcon] et
  /// [suffixText].
  final Widget? suffixAction;

  /// Formateurs de saisie appliqués au champ (ex.
  /// [FilteringTextInputFormatter.digitsOnly]).
  final List<TextInputFormatter>? inputFormatters;

  /// Callback quand le texte change.
  final ValueChanged<String>? onChanged;

  /// Nombre de lignes (1 par défaut pour une saisie sur une ligne).
  final int maxLines;

  /// Nombre minimal de lignes pour une saisie multiligne.
  final int? minLines;

  /// Action du bouton de validation du clavier (suivant, terminé…).
  final TextInputAction? textInputAction;

  /// Callback à la validation depuis le clavier.
  final ValueChanged<String>? onSubmitted;

  /// Indices de saisie automatique (gestionnaire de mots de passe).
  final Iterable<String>? autofillHints;

  /// Aide affichée sous le champ quand il n'y a pas d'erreur (règles de
  /// saisie, confirmation de validité).
  final Widget? helper;

  /// Donne le focus au champ dès son affichage (ouvre le clavier).
  final bool autofocus;

  /// Nombre maximal de caractères, avec compteur sous le champ.
  final int? maxLength;

  /// Mise en majuscule automatique du clavier (mots, phrases…).
  final TextCapitalization textCapitalization;

  /// Texte fixe affiché à la fin du champ (ex. unité : « FCFA », « % »).
  final String? suffixText;

  /// Champ montant mis en avant (montant reçu) : 60 de haut, grands chiffres
  /// tabulaires.
  final bool large;

  /// Valeur affichée mais non modifiable ici (fond en creux).
  final bool readOnly;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late FocusNode _focusNode;
  late bool _isObscured;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_onFocusChanged);
    _isObscured = widget.obscureText;
  }

  void _onFocusChanged() => setState(() {});

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    // Un nœud fourni appartient à l'appelant, qui le libère.
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final errorText = widget.errorText;
    final hasError = errorText != null && errorText.isNotEmpty;
    final suffixText = widget.suffixText;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
      borderSide: BorderSide(color: color, width: width),
    );
    final resting = hasError
        ? border(colors.error, 2)
        : border(colors.borderStrong, 1.5);
    final focused = border(hasError ? colors.error : colors.textPrimary, 2);
    final style = widget.large
        ? AppTypography.figureInput
        : AppTypography.weight(AppTypography.body, 600).copyWith(fontSize: 18);

    // mainAxisSize.min : sans lui, le champ s'étire sur toute la hauteur
    // d'une boîte de dialogue.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: AppTypography.weight(
            AppTypography.meta,
            700,
          ).copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 6),
        TextField(
          // Toucher ailleurs ferme le clavier.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          autofocus: widget.autofocus,
          readOnly: widget.readOnly,
          maxLength: widget.maxLength,
          buildCounter: widget.counterFrom == 0
              ? null
              : (
                  context, {
                  required currentLength,
                  required isFocused,
                  required maxLength,
                }) => currentLength < widget.counterFrom
                    ? null
                    : Text('$currentLength/$maxLength'),
          textCapitalization: widget.textCapitalization,
          controller: widget.controller,
          focusNode: _focusNode,
          scrollPadding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            math.max(20, widget.visibleBelow),
          ),
          obscureText: _isObscured,
          keyboardType: widget.keyboardType,
          maxLines: widget.maxLines,
          minLines: widget.minLines,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          textInputAction: widget.textInputAction,
          onSubmitted: widget.onSubmitted,
          autofillHints: widget.autofillHints,
          style: style.copyWith(
            color: colors.textPrimary,
            fontFeatures: widget.large ? AppTypography.tabularFigures : null,
          ),
          decoration: InputDecoration(
            isDense: true,
            // Hauteur minimale, pas fixe : le texte agrandi n'est pas coupé.
            constraints: BoxConstraints(
              minHeight: widget.large
                  ? AppSpacing.amountFieldHeight
                  : AppSpacing.inputHeight,
            ),
            hintText: widget.hint,
            hintStyle: style.copyWith(color: colors.textSecondary),
            prefixIcon: widget.prefixIcon != null
                ? Icon(widget.prefixIcon, color: colors.textSecondary)
                : null,
            suffixIcon:
                widget.suffixAction ??
                (widget.obscureText
                    ? IconButton(
                        tooltip: _isObscured
                            ? 'Afficher le mot de passe'
                            : 'Masquer le mot de passe',
                        icon: Icon(
                          _isObscured ? AppIcons.eye : AppIcons.eyeSlash,
                          size: 24,
                          color: colors.textPrimary,
                        ),
                        onPressed: () =>
                            setState(() => _isObscured = !_isObscured),
                      )
                    : widget.suffixIcon != null
                    ? Icon(widget.suffixIcon, color: colors.textSecondary)
                    : suffixText == null
                    ? null
                    // En icône plutôt qu'en `suffixText` : Material cache ce
                    // dernier tant que le champ est vide.
                    : Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.sm,
                          right: 14,
                        ),
                        child: Text(
                          suffixText,
                          style: AppTypography.weight(
                            AppTypography.meta,
                            700,
                          ).copyWith(color: colors.textPrimary),
                        ),
                      )),
            suffixIconConstraints:
                suffixText != null &&
                    widget.suffixIcon == null &&
                    !widget.obscureText
                ? const BoxConstraints()
                : null,
            filled: true,
            fillColor: widget.readOnly ? colors.surfaceSunken : colors.surface,
            border: resting,
            enabledBorder: resting,
            focusedBorder: focused,
            contentPadding: widget.large
                // 60 de haut ; la bordure ajoute 4 sur les côtés.
                ? const EdgeInsets.symmetric(horizontal: 10, vertical: 14.4)
                : const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: AppSpacing.s12,
                  ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          // Icône + texte : l'erreur ne repose pas que sur la couleur.
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(AppIcons.warning, size: 18, color: colors.error),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    errorText,
                    style: AppTypography.meta.copyWith(color: colors.error),
                  ),
                ),
              ],
            ),
          ),
        ] else if (widget.helper != null) ...[
          const SizedBox(height: 6),
          widget.helper!,
        ],
      ],
    );
  }
}
