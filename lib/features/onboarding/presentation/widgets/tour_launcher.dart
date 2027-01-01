import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/router/main_shell.dart';
import '../../../cash_register/presentation/providers/cash_handover_provider.dart';
import '../../../sales/presentation/providers/cart_provider.dart';
import '../../domain/entities/tour.dart';
import '../providers/seen_tours_provider.dart';
import 'tour_overlay.dart';

/// Ouvre la visite de l'écran [child], une fois par personne, quand l'écran
/// est prêt et que rien n'est posé dessus. Jamais pendant une vente.
///
/// Les éléments montrés sont entourés d'un [TourTarget] ; une étape dont
/// l'élément n'est pas affiché (droit absent, autre mise en page) est sautée.
class TourLauncher extends ConsumerStatefulWidget {
  /// Crée le lanceur.
  const TourLauncher({
    required this.tour,
    required this.child,
    this.isReady = true,
    this.branch,
    super.key,
  });

  /// Visite de cet écran.
  final Tour tour;

  /// L'écran montre ce que la visite explique : produits lus, caisse ouverte…
  final bool isReady;

  /// Onglet de l'écran : il reste construit quand on en change.
  final ShellBranch? branch;

  /// Écran.
  final Widget child;

  @override
  ConsumerState<TourLauncher> createState() => _TourLauncherState();
}

class _TourLauncherState extends ConsumerState<TourLauncher> {
  final _targets = <TourStop, BuildContext>{};

  /// Place des éléments à l'image précédente : la visite attend que l'écran ne
  /// bouge plus.
  Map<TourStop, Rect> _lastHoles = const {};
  bool _isWanted = false;
  bool _isWatching = false;
  bool _isShowing = false;

  /// Vérifie après chaque image tant que la visite est attendue : une feuille
  /// fermée ou un clavier rentré ne reconstruit pas forcément cet écran.
  void _watch() {
    if (_isWatching) return;
    _isWatching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isWatching = false;
      if (!mounted || !_isWanted || _isShowing) return;
      if (_isStill()) {
        unawaited(_show());
      } else {
        _watch();
      }
    });
  }

  bool _isStill() {
    final holes = <TourStop, Rect>{};
    if (_isOnTop()) {
      for (final stop in widget.tour.stops) {
        final hole = tourHoleOf(_targets[stop]);
        if (hole != null) holes[stop] = hole;
      }
    }
    final isStill = holes.isNotEmpty && mapEquals(holes, _lastHoles);
    if (!isStill && holes.isNotEmpty) WidgetsBinding.instance.scheduleFrame();
    _lastHoles = holes;
    return isStill;
  }

  /// Ni page, ni feuille, ni dialogue, ni clavier par-dessus l'écran.
  bool _isOnTop() {
    if (View.of(context).viewInsets.bottom > 0) return false;
    final route = ModalRoute.of(context);
    final navigator = route?.navigator;
    final shell = navigator == null ? null : ModalRoute.of(navigator.context);
    return [?route, ?shell].every(
      (route) => route.isCurrent && (route.animation?.isCompleted ?? true),
    );
  }

  Future<void> _show() async {
    _isShowing = true;
    final tours = ref.read(seenToursProvider.notifier);
    final isSeen = await showTour(
      context,
      stops: [
        for (final stop in widget.tour.stops)
          if (_lastHoles.containsKey(stop)) stop,
      ],
      targetOf: (stop) => _targets[stop],
    );
    _isShowing = false;
    _lastHoles = const {};
    if (isSeen ?? false) await tours.markSeen(widget.tour);
  }

  @override
  Widget build(BuildContext context) {
    final branch = ActiveShellBranch.maybeOf(context);
    _isWanted =
        widget.isReady &&
        (widget.branch == null || branch == null || branch == widget.branch) &&
        !(ref.watch(seenToursProvider).value?.contains(widget.tour) ?? true) &&
        ref.watch(cartProvider.select((cart) => cart.isEmpty)) &&
        // La passation de caisse se règle d'abord.
        ref.watch(cashHandoverProvider) == null;
    if (_isWanted) _watch();
    return _TourScope(targets: _targets, child: widget.child);
  }
}

/// Élément que la visite de l'écran peut montrer. Sans [TourLauncher]
/// au-dessus, il ne fait rien.
class TourTarget extends StatefulWidget {
  /// Désigne [child] comme l'élément de l'étape [stop].
  const TourTarget({required this.stop, required this.child, super.key});

  /// Étape.
  final TourStop stop;

  /// Élément.
  final Widget child;

  @override
  State<TourTarget> createState() => _TourTargetState();
}

class _TourTargetState extends State<TourTarget> {
  Map<TourStop, BuildContext>? _targets;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final targets = context
        .dependOnInheritedWidgetOfExactType<_TourScope>()
        ?.targets;
    if (!identical(targets, _targets)) _forget();
    _targets = targets;
    _targets?[widget.stop] = context;
  }

  void _forget() {
    if (identical(_targets?[widget.stop], context)) {
      _targets?.remove(widget.stop);
    }
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _TourScope extends InheritedWidget {
  const _TourScope({required this.targets, required super.child});

  final Map<TourStop, BuildContext> targets;

  @override
  bool updateShouldNotify(_TourScope oldWidget) =>
      !identical(targets, oldWidget.targets);
}
