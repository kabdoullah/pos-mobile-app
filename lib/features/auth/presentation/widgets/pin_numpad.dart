import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';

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

/// Largeur en dessous de laquelle le clavier et les avatars se resserrent
/// (« Petit téléphone » de la maquette).
const double compactPinWidth = 380;

/// Hauteur d'écran en dessous de laquelle le clavier se resserre : la
/// rangée de profils, l'accueil et le clavier doivent tenir sans défiler.
const double shortPinHeight = 760;

/// True sur un écran étroit ou court : touches et avatars resserrés.
bool isCompactPinScreen(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width < compactPinWidth || size.height < shortPinHeight;
}

/// Indicateur de progression du code (PIN, code d'activation).
///
/// Chaque point se remplit au fil de la saisie, avec un léger rebond sur le
/// dernier chiffre. [pulsing] : les points pulsent ensemble pendant l'appel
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
      PinTone.normal => colors.action,
      PinTone.error => colors.error,
      PinTone.warning => colors.warning,
      PinTone.success => colors.success,
    };
    final filledCount = widget.filledCount;
    // 8 points (code d'activation) : un peu plus serrés (12 px au lieu de 16).
    final gap = widget.length > 6 ? 6.0 : 8.0;
    return Semantics(
      label:
          '$filledCount chiffre${filledCount > 1 ? 's' : ''} saisi'
          '${filledCount > 1 ? 's' : ''} sur ${widget.length}',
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
            final filled = i < filledCount;
            final dot = AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              width: 14,
              height: 14,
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
              padding: EdgeInsets.symmetric(horizontal: gap),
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

/// Pavé numérique personnalisé — grille 3×4, pas de clavier système.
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

  /// Hauteur des touches ; par défaut 60, 56 sur un téléphone étroit, 52
  /// sur un écran court (toujours au-dessus des 44 px du minimum tactile).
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final height =
        keyHeight ??
        (size.height < shortPinHeight
            ? 52.0
            : size.width < compactPinWidth
            ? 56.0
            : 60.0);
    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: enabled ? 1 : 0.4,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _layout.map((row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: row.map((key) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: _buildKey(context, key, height),
                    ),
                  );
                }).toList(),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildKey(BuildContext context, String? key, double height) {
    if (key == null) return const SizedBox.shrink();
    final colors = AppColors.of(context);

    if (key == 'backspace') {
      return _NumpadKey(
        semanticLabel: 'Effacer',
        plain: true,
        height: height,
        onTap: enabled ? onBackspace : null,
        // Grande police : l'icône et le libellé se réduisent au lieu de
        // déborder de la touche.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.backspace_outlined,
                color: colors.textSecondary,
                size: 22,
              ),
              Text(
                'Effacer',
                style: AppTypography.metaRegular.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _NumpadKey(
      semanticLabel: key,
      height: height,
      onTap: enabled ? () => onDigit(key) : null,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          key,
          style: AppTypography.figureLarge.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Touche du pavé : se resserre (échelle 0,96, 90 ms) sous le doigt, sans
/// ripple, avec une vibration légère.
class _NumpadKey extends StatefulWidget {
  const _NumpadKey({
    required this.child,
    required this.semanticLabel,
    required this.height,
    this.onTap,
    this.plain = false,
  });

  final Widget child;
  final String semanticLabel;
  final double height;
  final VoidCallback? onTap;

  /// Touche de fonction : sans fond ni filet.
  final bool plain;

  @override
  State<_NumpadKey> createState() => _NumpadKeyState();
}

class _NumpadKeyState extends State<_NumpadKey> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final onTap = widget.onTap;
    final radius = BorderRadius.circular(AppSpacing.radiusSurface);
    final handleTap = onTap == null
        ? null
        : () {
            unawaited(HapticFeedback.selectionClick());
            onTap();
          };
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: widget.semanticLabel,
      // L'action vit sur ce nœud : `excludeSemantics` masque celle du
      // détecteur, et TalkBack ne pourrait sinon pas activer la touche.
      onTap: handleTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: handleTap == null ? null : (_) => _setPressed(true),
        onTapUp: handleTap == null ? null : (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: handleTap,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            height: widget.height,
            decoration: BoxDecoration(
              color: widget.plain
                  ? Colors.transparent
                  : _pressed
                  ? colors.surfaceSunken
                  : colors.surface,
              borderRadius: radius,
              border: widget.plain ? null : Border.all(color: colors.border),
            ),
            child: Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Ligne de message sous les points du code (erreur, tentatives restantes,
/// blocage). Hauteur réservée pour éviter un saut de mise en page ; annoncée
/// par les lecteurs d'écran.
class PinMessage extends StatelessWidget {
  /// Crée une ligne de message.
  const PinMessage({
    this.title,
    this.detail,
    this.tone = PinTone.error,
    super.key,
  });

  /// Titre en gras (« PIN incorrect »), ou null.
  final String? title;

  /// Détail (« Il vous reste 3 tentatives. »), ou null.
  final String? detail;

  /// Couleur du message ; [PinTone.normal] : couleur neutre.
  final PinTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = switch (tone) {
      PinTone.normal => colors.textSecondary,
      PinTone.error => colors.error,
      PinTone.warning => colors.warning,
      PinTone.success => colors.success,
    };
    final title = this.title;
    final detail = this.detail;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: title == null && detail == null
            ? const SizedBox(key: ValueKey('empty'))
            : Semantics(
                key: ValueKey('$title|$detail'),
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppTypography.meta.copyWith(color: color),
                      ),
                    if (detail != null)
                      Text(
                        detail,
                        textAlign: TextAlign.center,
                        style: AppTypography.metaRegular.copyWith(
                          // Sous un titre coloré, le détail reste neutre :
                          // le titre porte l'état.
                          color: title == null ? color : colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
