import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import 'auth_layout.dart';
import 'pin_numpad.dart';
import 'profile_avatar.dart';

/// « Bonjour » avant 18 h, « Bonsoir » ensuite, suivi du prénom s'il est
/// connu : « Bonsoir, Koffi ».
String unlockGreeting(DateTime now, [String? name]) {
  final word = now.hour < 18 ? 'Bonjour' : 'Bonsoir';
  return name == null ? word : '$word, $name';
}

/// Téléphone en paysage : l'accueil et les points passent à gauche, le clavier
/// à droite. Empilés, ils ne tiennent pas sans défilement.
bool isLandscapePin(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= 600 && size.height < 560;
}

/// Écran d'un code à taper : accueil, points (ou bandeau), clavier.
///
/// Partagé par la saisie du PIN, sa création, l'activation d'un employé et les
/// profils indisponibles. L'état et les règles restent dans l'écran appelant.
class CodeEntryView extends StatelessWidget {
  /// Crée l'écran.
  const CodeEntryView({
    required this.header,
    required this.onDigit,
    required this.onBackspace,
    this.code,
    this.message,
    this.messageTone = PinTone.error,
    this.shakeTrigger = 0,
    this.notice,
    this.keypadEnabled = true,
    this.replacement,
    this.footer,
    this.headerOnTop = false,
    this.backLabel,
    this.onBack,
    super.key,
  });

  /// Accueil (« Bonsoir, Koffi ») ou titre de l'étape.
  final Widget header;

  /// Avancement de la saisie : [PinDots] ou [CodeCells].
  final Widget? code;

  /// Phrase sous [code].
  final String? message;

  /// Couleur de [message].
  final PinTone messageTone;

  /// Compteur des refus : chaque nouvelle valeur secoue [code].
  final int shakeTrigger;

  /// Bandeau à la place de [code], quand il n'y a rien à taper pour l'instant.
  final Widget? notice;

  /// Touche de chiffre.
  final ValueChanged<String> onDigit;

  /// Touche « Effacer ».
  final VoidCallback onBackspace;

  /// False : clavier sans relief et inactif (blocage, profil indisponible).
  final bool keypadEnabled;

  /// Remplace le clavier quand il n'y a plus rien à taper (code bloqué).
  final Widget? replacement;

  /// Lien ou explication sous le clavier.
  final Widget? footer;

  /// Téléphone en portrait : [header] est un titre de page et reste en haut ;
  /// false = un accueil, centré avec les points au-dessus du clavier.
  final bool headerOnTop;

  /// Voir [AuthScaffold.backLabel].
  final String? backLabel;

  /// Voir [AuthScaffold.onBack].
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final landscape = isLandscapePin(context);
    final short = isShortPinScreen(context);
    final code = this.code;
    final message = this.message;
    final footer = this.footer;
    final status = ConstrainedBox(
      // Hauteur réservée : un message ne déplace pas le clavier.
      constraints: BoxConstraints(minHeight: short ? 60 : 76),
      child: Center(
        heightFactor: 1,
        child:
            notice ??
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (code != null) PinShake(trigger: shakeTrigger, child: code),
                if (message != null) ...[
                  const SizedBox(height: 10),
                  PinMessage(message, tone: messageTone),
                ],
              ],
            ),
      ),
    );
    final keypad =
        replacement ??
        PinNumpad(
          onDigit: onDigit,
          onBackspace: onBackspace,
          enabled: keypadEnabled,
          keyHeight: landscape ? 52 : null,
        );
    final gap = SizedBox(height: short ? AppSpacing.s12 : AppSpacing.s20);
    final wide = MediaQuery.sizeOf(context).width >= 600;

    return AuthScaffold(
      resizeToAvoidBottomInset: false,
      backLabel: backLabel,
      onBack: onBack,
      maxWidth: landscape ? 780 : 480,
      // Tablette : au milieu. Téléphone : clavier en bas, sous le pouce, et la
      // hauteur libre répartie au-dessus.
      centered: wide,
      fillHeight: !wide,
      child: landscape
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      header,
                      gap,
                      status,
                      if (footer != null) ...[gap, footer],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(child: keypad),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (headerOnTop) ...[
                  header,
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: gap.height!),
                    child: status,
                  ),
                ] else ...[
                  const SizedBox.shrink(),
                  Column(children: [header, gap, status, gap]),
                ],
                Column(
                  children: [
                    keypad,
                    if (footer != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      footer,
                    ],
                  ],
                ),
              ],
            ),
    );
  }
}

/// Accueil d'un profil : avatar et « Bonjour, Awa », centrés.
class ProfileGreeting extends StatelessWidget {
  /// Crée l'accueil ; [name] nul (ancien PIN sans profil) : pas d'avatar.
  const ProfileGreeting({required this.name, super.key});

  /// Prénom du membre.
  final String? name;

  @override
  Widget build(BuildContext context) {
    final name = this.name;
    final compact = isShortPinScreen(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (name != null) ...[
          ExcludeSemantics(
            child: ProfileAvatar(name: name, size: compact ? 48 : 64),
          ),
          SizedBox(height: compact ? AppSpacing.sm : 10),
        ],
        Semantics(
          header: true,
          child: Text(
            unlockGreeting(clock.now(), name),
            textAlign: TextAlign.center,
            style: AppTypography.tabTitle.copyWith(
              color: AppColors.of(context).textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
