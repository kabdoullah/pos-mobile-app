import 'package:flutter/widgets.dart';

/// Construit selon que le clavier est ouvert ou non.
///
/// Écoute la fenêtre elle-même : dans un onglet, `MediaQuery` n'annonce plus le
/// clavier, et la place reçue ne change pas toujours quand il se ferme.
class KeyboardBuilder extends StatefulWidget {
  /// Crée le constructeur.
  const KeyboardBuilder({required this.builder, super.key});

  /// Construit le contenu ; `isOpen` : le clavier est ouvert.
  final Widget Function(BuildContext context, bool isOpen) builder;

  @override
  State<KeyboardBuilder> createState() => _KeyboardBuilderState();
}

class _KeyboardBuilderState extends State<KeyboardBuilder>
    with WidgetsBindingObserver {
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isOpen = _read();
  }

  @override
  void didChangeMetrics() {
    final isOpen = _read();
    if (isOpen != _isOpen) setState(() => _isOpen = isOpen);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool _read() => View.of(context).viewInsets.bottom > 0;

  @override
  Widget build(BuildContext context) => widget.builder(context, _isOpen);
}
