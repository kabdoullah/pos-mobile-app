import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../devices/presentation/providers/devices_providers.dart';
import '../../devices/presentation/widgets/step_up_sheet.dart';

/// Lance [call] avec le jeton d'authentification renforcée ; le mot de
/// passe est demandé s'il n'y a pas de jeton valable, et une seule fois de
/// plus si le serveur refuse le jeton. Null si l'utilisateur renonce.
Future<T?> withStepUp<T>(
  BuildContext context,
  Future<T> Function() call,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final stepUp = container.read(stepUpSessionProvider.notifier);
  if (stepUp.validToken == null && !await showStepUpSheet(context)) {
    return null;
  }
  try {
    return await call();
  } on StepUpRequiredException {
    if (!context.mounted || !await showStepUpSheet(context)) return null;
    return call();
  }
}
