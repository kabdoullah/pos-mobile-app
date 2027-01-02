import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/widgets/key_surface.dart';

/// Ton d'un état de la saisie du code : couleur des points et du message.
enum PinTone {
  /// Saisie normale (cacao).
  normal,

  /// Refus (PIN incorrect, code bloqué).
  error,

  /// Mise en garde (dernière tentative, compte à rebours).
  warning,

  /// Code vérifié.
  success,
}

/// Hauteur d'écran en dessous de laquelle le clavier se resserre : l'accueil,
/// les points et le clavier doivent tenir sans défiler.
const double shortPinHeight = 720;

/// True sur un écran court : touches et avatar resserrés.
bool isShortPinScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).height < shortPinHeight;

/// Indicateur de progression du code PIN.
///
/// Chaque point se remplit au fil de la saisie, avec un léger rebond sur le
/// dernier chiffre. Refus ([PinTone.error] sans chiffre saisi) : tous pleins,
/// en rouge. [pulsing] : les points pulsent ensemble pendant l'appel
/// au serveur. Le nombre de chiffres saisis est annoncé aux lecteurs d'écran.
class PinDots extends StatefulWidget {
  /// Crée un indicateur de points.
  const PinDots({
    super.key,
    required this.filledCount,
    this.length = 4,
    this.tone = PinTone.normal,
    this.pulsing = false,
  });

  /// Nombre de points remplis (chiffres saisis).
  final int filledCount;

  /// Nombre total de points (longueur du code).
  final int length;

  /// Couleur des points : refus, mise en garde ou succès.
  final PinTone tone;

  /// Vérification en cours : les points pulsent (900 ms en boucle).
  final bool pulsing;

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    duration: const Duration(milliseconds: 900),
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    _syncPulse();
  }

  @override
  void didUpdateWidget(PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pulsing != widget.pulsing) _syncPulse();
  }

  void _syncPulse() {
    if (widget.pulsing) {
      unawaited(_pulse.repeat(reverse: true));
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final filledColor = switch (widget.tone) {
      PinTone.normal => colors.selectedBorder,
      PinTone.error => colors.error,
      PinTone.warning => colors.warning,
      PinTone.success => colors.success,
    };
    final filledCount = widget.filledCount;
    // Code refusé : tous les points restent pleins, en rouge, jusqu'au
    // prochain chiffre. La saisie est déjà vidée, l'annonce le dit.
    final isRejected = widget.tone == PinTone.error && filledCount == 0;
    return Semantics(
      label: pinProgressLabel(filledCount, widget.length),
      excludeSemantics: true,
      child: FadeTransition(
        // Pulsation : opacité 1 → 0,4 → 1.
        opacity: reduceMotion
            ? const AlwaysStoppedAnimation(1)
            : Tween<double>(begin: 1, end: 0.4).animate(
                CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
              ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.length, (i) {
            final filled = isRejected || i < filledCount;
            final dot = AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? filledColor : Colors.transparent,
                border: Border.all(
                  color: filled || widget.tone != PinTone.normal
                      ? filledColor
                      : colors.borderStrong,
                  width: 2,
                ),
              ),
            );
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              // Rebond du dernier chiffre saisi : 1 → 1,15 → 1.
              child: filled && i == filledCount - 1 && !reduceMotion
                  ? TweenAnimationBuilder<double>(
                      key: ValueKey('bounce-$i'),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 140),
                      builder: (context, t, child) => Transform.scale(
                        scale: 1 + 0.15 * math.sin(t * math.pi),
                        child: child,
                      ),
                      child: dot,
                    )
                  : dot,
            );
          }),
        ),
      ),
    );
  }
}

/// Secousse horizontale d'un code refusé : 3 allers-retours de 8 px en
/// 320 ms. Rejouée à chaque changement de [trigger] ; sans effet quand le
/// téléphone réduit les animations.
class PinShake extends StatefulWidget {
  /// Crée la secousse autour de [child].
  const PinShake({required this.trigger, required this.child, super.key});

  /// Compteur des refus : une nouvelle valeur déclenche la secousse.
  final int trigger;

  /// Contenu secoué (en général les points).
  final Widget child;

  @override
  State<PinShake> createState() => _PinShakeState();
}

class _PinShakeState extends State<PinShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 320),
    vsync: this,
  );

  @override
  void didUpdateWidget(PinShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger &&
        !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        // 3 allers-retours, amplitude amortie jusqu'à 0.
        final dx = 8 * math.sin(t * 3 * 2 * math.pi) * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}

/// Pavé numérique de l'app — grille 3×4 de touches, pas de clavier système.
///
/// Disposition :
/// ```
/// 1  2  3
/// 4  5  6
/// 7  8  9
/// _  0  ⌫
/// ```
///
/// Les chiffres du clavier physique (tablette, émulateur) sont aussi acceptés.
class PinNumpad extends StatelessWidget {
  /// Crée un pavé numérique PIN.
  const PinNumpad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
    this.keyHeight,
  });

  /// Appelé avec le chiffre (en chaîne) quand une touche numérique est tapée.
  final void Function(String digit) onDigit;

  /// Appelé quand la touche retour arrière est tapée.
  final VoidCallback onBackspace;

  /// Indique si les touches sont actives (désactivées pendant la vérification
  /// et le blocage). Le pavé reste affiché pour éviter un saut de mise en page.
  final bool enabled;

  /// Hauteur des touches ; par défaut 64, 52 sur un écran court (toujours
  /// au-dessus des 44 du minimum tactile).
  final double? keyHeight;

  static const List<List<String?>> _layout = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [null, '0', 'backspace'],
  ];

  KeyEventResult _onKeyEvent(FocusNode _, KeyEvent event) {
    if (!enabled || event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      onBackspace();
      return KeyEventResult.handled;
    }
    final char = event.character;
    if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      onDigit(char);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final height = keyHeight ?? (isShortPinScreen(context) ? 52.0 : 64.0);
    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (rowIndex, row) in _layout.indexed) ...[
            if (rowIndex > 0) const SizedBox(height: _gap),
            Row(
              children: [
                for (final (index, key) in row.indexed) ...[
                  if (index > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: SizedBox(
                      height: height,
                      child: switch (key) {
                        null => null,
                        'backspace' => _BackspaceKey(
                          onTap: enabled ? onBackspace : null,
                        ),
                        final digit => _DigitKey(
                          digit: digit,
                          height: height,
                          onTap: enabled ? () => onDigit(digit) : null,
                        ),
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Une touche de chiffre, avec le relief et la vibration légère de l'app.
class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.height,
    required this.onTap,
  });

  final String digit;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final handleTap = _withHaptics(onTap);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: digit,
      // L'action vit sur ce nœud : `excludeSemantics` masque celle de la
      // touche, et TalkBack ne pourrait sinon pas l'activer.
      onTap: handleTap,
      excludeSemantics: true,
      child: KeySurface(
        onTap: handleTap,
        minHeight: height,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            digit,
            style: AppTypography.figureInput.copyWith(
              color: onTap == null ? colors.textSecondary : colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// « Effacer » : une icône sans relief, pour ne pas la confondre avec un
/// chiffre.
class _BackspaceKey extends StatelessWidget {
  const _BackspaceKey({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final handleTap = _withHaptics(onTap);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'Effacer',
      onTap: handleTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: handleTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusKey),
        ),
        child: Center(
          child: Icon(
            AppIcons.backspace,
            size: 26,
            color: onTap == null ? colors.textSecondary : colors.textPrimary,
          ),
        ),
      ),
    );
  }
}

VoidCallback? _withHaptics(VoidCallback? onTap) => onTap == null
    ? null
    : () {
        unawaited(HapticFeedback.selectionClick());
        onTap();
      };

/// Cases d'un code donné par quelqu'un d'autre (code d'activation à
/// 8 chiffres) : les chiffres restent visibles, pour les relire. Un code
/// secret, lui, s'affiche en [PinDots].
class CodeCells extends StatelessWidget {
  /// Crée les cases.
  const CodeCells({
    required this.value,
    required this.length,
    this.hasError = false,
    super.key,
  });

  /// Chiffres saisis.
  final String value;

  /// Nombre de cases, coupées en deux groupes égaux.
  final int length;

  /// Code refusé : cases cerclées de rouge.
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final count = value.length;
    return Semantics(
      label: pinProgressLabel(count, length),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            for (var i = 0; i < length; i++) ...[
              if (i > 0) SizedBox(width: i == length ~/ 2 ? 14 : 6),
              Container(
                width: 36,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusFilter),
                  border: Border.all(
                    color: hasError
                        ? colors.error
                        : i == count
                        ? colors.textPrimary
                        : colors.borderStrong,
                    width: hasError || i == count ? 2 : 1.5,
                  ),
                ),
                child: Text(
                  i < count ? value[i] : '',
                  // La case ne grandit pas : le texte non plus.
                  textScaler: TextScaler.noScaling,
                  style: AppTypography.figureLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// « 3 chiffres saisis sur 6 », pour les lecteurs d'écran.
String pinProgressLabel(int count, int length) {
  final plural = count > 1 ? 's' : '';
  return '$count chiffre$plural saisi$plural sur $length';
}

/// Message sous les points du code (PIN incorrect, vérification) : une phrase
/// dans la couleur de l'état, annoncée par les lecteurs d'écran.
class PinMessage extends StatelessWidget {
  /// Crée le message.
  const PinMessage(this.text, {this.tone = PinTone.error, super.key});

  /// Texte.
  final String text;

  /// Couleur ; [PinTone.normal] : couleur neutre.
  final PinTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.label.copyWith(
          color: switch (tone) {
            PinTone.normal => colors.textSecondary,
            PinTone.error => colors.error,
            PinTone.warning => colors.warning,
            PinTone.success => colors.success,
          },
        ),
      ),
    );
  }
}
