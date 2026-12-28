import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import 'app_navigation.dart';

/// Vue iOS déclarée dans `ios/Runner/NativeTabBar.swift`.
const String nativeTabBarViewType = 'ci.pos.macaisse/tab_bar';

/// La vraie barre d'onglets d'iOS (`UITabBar`), pas une imitation : iOS lui
/// donne son aspect du moment (verre depuis iOS 26, barre standard avant) et
/// la rend flottante en paysage.
class NativeTabBar extends StatefulWidget {
  /// Crée la barre.
  const NativeTabBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  /// Hauteur d'une barre d'onglets iOS, sans la marge du bas.
  static const double _barHeight = 49;

  /// Place au-dessus de la barre pour le reflet et l'ombre du verre. S'ils
  /// sortaient de la vue, ils passeraient devant les feuilles de Flutter.
  static const double _glassMargin = 16;

  /// Hauteur à réserver en bas de l'écran.
  static double heightOf(BuildContext context) =>
      _barHeight + _glassMargin + MediaQuery.viewPaddingOf(context).bottom;

  /// Onglets, dans l'ordre. iOS affiche toujours l'icône pleine.
  final List<NavigationDestinationData> destinations;

  /// Onglet ouvert.
  final int selectedIndex;

  /// Appui sur un onglet, y compris celui déjà ouvert.
  final ValueChanged<int> onSelected;

  @override
  State<NativeTabBar> createState() => _NativeTabBarState();
}

class _NativeTabBarState extends State<NativeTabBar> {
  MethodChannel? _channel;

  /// Ce que la barre iOS affiche déjà.
  Map<String, Object>? _sent;

  Map<String, Object> _state() => {
    'selected': widget.selectedIndex,
    'isDark': Theme.of(context).brightness == Brightness.dark,
    'tint': AppColors.of(context).selectedBorder.toARGB32(),
  };

  void _sync() {
    final channel = _channel;
    final state = _state();
    if (channel == null || mapEquals(state, _sent)) return;
    _sent = state;
    unawaited(channel.invokeMethod<void>('update', state));
  }

  void _onCreated(int id) {
    if (!mounted) return;
    _channel = MethodChannel('$nativeTabBarViewType/$id')
      ..setMethodCallHandler((call) async {
        if (!mounted || call.method != 'select') return;
        final index = call.arguments as int;
        // iOS a déjà changé d'onglet à l'écran : si l'app refuse, la prochaine
        // synchronisation remet l'onglet réellement ouvert.
        _sent = {..._state(), 'selected': index};
        widget.onSelected(index);
        WidgetsBinding.instance
          ..addPostFrameCallback((_) {
            if (mounted) _sync();
          })
          ..ensureVisualUpdate();
      });
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(NativeTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: NativeTabBar.heightOf(context),
    child: UiKitView(
      viewType: nativeTabBarViewType,
      creationParamsCodec: const StandardMessageCodec(),
      creationParams: {
        ..._sent ??= _state(),
        'iconFont': 'assets/fonts/Phosphor-Fill.ttf',
        'labelFont': 'assets/fonts/Archivo-Variable.ttf',
        'items': [
          for (final destination in widget.destinations)
            {
              'label': destination.label,
              'icon': destination.selectedIcon.codePoint,
            },
        ],
      },
      onPlatformViewCreated: _onCreated,
    ),
  );
}
