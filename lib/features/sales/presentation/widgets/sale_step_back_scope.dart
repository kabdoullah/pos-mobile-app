import 'package:flutter/material.dart';

/// Donne le bouton Retour d'Android à l'étape en cours, au lieu de quitter
/// l'app.
///
/// L'écran Vendre est dans un onglet : son navigateur est posé sur une page du
/// navigateur racine, et c'est la dernière annonce faite à Android qui compte.
/// Quand une feuille ou une page de la racine se ferme, la racine annoncerait
/// « rien à fermer » si elle ignorait l'étape. L'étape est donc déclarée aux
/// deux navigateurs, ce que `PopScope` ne fait pas.
class SaleStepBackScope extends StatefulWidget {
  /// Crée la garde.
  const SaleStepBackScope({
    required this.isActive,
    required this.onBack,
    required this.child,
    super.key,
  });

  /// Une étape est affichée : Retour appelle [onBack]. Sinon, Retour garde son
  /// effet habituel.
  final bool isActive;

  /// Retour demandé pendant l'étape.
  final VoidCallback onBack;

  /// Contenu de l'écran.
  final Widget child;

  @override
  State<SaleStepBackScope> createState() => _SaleStepBackScopeState();
}

class _SaleStepBackScopeState extends State<SaleStepBackScope>
    implements PopEntry<Object?> {
  /// Page de l'onglet, puis page de la racine qui porte les onglets.
  List<ModalRoute<Object?>> _routes = const [];

  @override
  late final ValueNotifier<bool> canPopNotifier = ValueNotifier(
    !widget.isActive,
  );

  @override
  void onPopInvoked(bool didPop) => throw UnimplementedError();

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop) widget.onBack();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final navigator = route?.navigator;
    final routes = [
      ?route,
      if (navigator != null) ?ModalRoute.of(navigator.context),
    ];
    for (final old in _routes) {
      if (!routes.contains(old)) old.unregisterPopEntry(this);
    }
    for (final added in routes) {
      if (!_routes.contains(added)) added.registerPopEntry(this);
    }
    _routes = routes;
  }

  @override
  void didUpdateWidget(SaleStepBackScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    canPopNotifier.value = !widget.isActive;
  }

  @override
  void dispose() {
    for (final route in _routes) {
      route.unregisterPopEntry(this);
    }
    canPopNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
