import 'package:flutter/material.dart';

/// Ignore les appuis juste après l'affichage de [child].
///
/// Les boutons du bas se suivent à la même place d'une étape à l'autre :
/// « Encaisser », « Valider la vente », « Nouvelle vente ». Sans ce délai, le
/// second appui d'un double appui validerait une vente non demandée, ou
/// fermerait la confirmation avant qu'on lise la monnaie à rendre.
class LateTapGuard extends StatefulWidget {
  /// Crée la garde.
  const LateTapGuard({required this.child, super.key});

  /// Bouton protégé ; son apparence ne change pas.
  final Widget child;

  /// Plus long que l'écart d'un double appui, trop court pour gêner.
  static const Duration delay = Duration(milliseconds: 600);

  @override
  State<LateTapGuard> createState() => _LateTapGuardState();
}

class _LateTapGuardState extends State<LateTapGuard>
    with SingleTickerProviderStateMixin {
  late final _elapsed = AnimationController(
    vsync: this,
    duration: LateTapGuard.delay,
    // « Réduire les animations » ne raccourcit pas la protection.
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _elapsed,
    builder: (context, child) =>
        AbsorbPointer(absorbing: !_elapsed.isCompleted, child: child),
    child: widget.child,
  );
}
