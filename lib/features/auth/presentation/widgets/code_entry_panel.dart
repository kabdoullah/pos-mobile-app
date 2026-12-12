import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import 'pin_numpad.dart';

/// « Bonjour » avant 18 h, « Bonsoir » ensuite, suivi du prénom s'il est
/// connu : « Bonsoir, Koffi ».
String unlockGreeting(DateTime now, [String? name]) {
  final word = now.hour < 18 ? 'Bonjour' : 'Bonsoir';
  return name == null ? word : '$word, $name';
}

/// Zone du code de l'écran de connexion : accueil et consigne, points,
/// message, puis clavier, groupés en bas pour garder le pouce sur le
/// clavier. Partagée par la saisie du PIN, l'activation et les profils
/// indisponibles.
class CodeEntryPanel extends StatelessWidget {
  /// Crée la zone du code.
  const CodeEntryPanel({
    required this.title,
    required this.length,
    required this.filledCount,
    required this.onDigit,
    required this.onBackspace,
    this.subtitle,
    this.tone = PinTone.normal,
    this.pulsing = false,
    this.shakeTrigger = 0,
    this.messageTitle,
    this.messageDetail,
    this.messageTone = PinTone.error,
    this.keypadEnabled = true,
    this.replacement,
    this.links = const [],
    this.wide = false,
    super.key,
  });

  /// Accueil (« Bonsoir, Koffi ») ; change par fondu croisé (160 ms).
  final String title;

  /// Consigne (« Saisissez votre code PIN à 6 chiffres »).
  final String? subtitle;

  /// Nombre de chiffres attendus.
  final int length;

  /// Chiffres saisis.
  final int filledCount;

  /// Couleur des points.
  final PinTone tone;

  /// Vérification en cours.
  final bool pulsing;

  /// Compteur des refus : chaque nouvelle valeur secoue les points.
  final int shakeTrigger;

  /// Message sous les points (titre en gras).
  final String? messageTitle;

  /// Message sous les points (détail).
  final String? messageDetail;

  /// Couleur du message.
  final PinTone messageTone;

  /// Touche de chiffre.
  final ValueChanged<String> onDigit;

  /// Touche « Effacer ».
  final VoidCallback onBackspace;

  /// False : clavier atténué et inactif (vérification, blocage, profil
  /// indisponible).
  final bool keypadEnabled;

  /// Remplace le clavier quand il n'y a plus rien à taper (code bloqué).
  final Widget? replacement;

  /// Liens sous le clavier (« Code PIN oublié ? »).
  final List<Widget> links;

  /// Tablette : clavier de largeur fixe, touches plus hautes.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final subtitle = this.subtitle;
    final replacement = this.replacement;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: duration,
          child: Column(
            key: ValueKey('$title|$subtitle'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style:
                      (wide ? AppTypography.screenTitle : AppTypography.heading)
                          .copyWith(color: colors.textPrimary),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PinShake(
          trigger: shakeTrigger,
          child: PinDots(
            filledCount: filledCount,
            length: length,
            tone: tone,
            pulsing: pulsing,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PinMessage(
          title: messageTitle,
          detail: messageDetail,
          tone: messageTone,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (replacement != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: replacement,
          )
        else
          ConstrainedBox(
            // Tablette : 3 touches de 96 px et leurs espacements.
            constraints: BoxConstraints(
              maxWidth: wide ? 3 * 96 + 6 * AppSpacing.xs : double.infinity,
            ),
            child: PinNumpad(
              onDigit: onDigit,
              onBackspace: onBackspace,
              enabled: keypadEnabled,
              keyHeight: wide ? 64 : null,
            ),
          ),
        if (links.isNotEmpty)
          // Grande police : les liens passent à la ligne au lieu de déborder.
          Wrap(alignment: WrapAlignment.center, children: links),
      ],
    );
  }
}
