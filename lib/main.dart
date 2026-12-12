import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logger/logger.dart';

import 'app/app.dart';
import 'app/theme/theme_mode_provider.dart';
import 'core/storage/theme_mode_storage.dart';
import 'core/config.dart';
import 'core/network/network_providers.dart';
import 'core/session/roster.dart';
import 'features/auth/providers/auth_di_providers.dart';
import 'core/storage/image_file_cache.dart';
import 'core/storage/secure_token_storage.dart';

/// Point d'entrée dev — flavor "dev", API staging.
///
/// Pour la prod, utiliser main_prod.dart avec `--flavor prod`.
void main() {
  final logger = Logger();
  // Erreurs non gérées de la zone de l'app (futures non attendues).
  unawaited(
    runZonedGuarded(
      () async {
        final binding = WidgetsFlutterBinding.ensureInitialized();
        FlutterNativeSplash.preserve(widgetsBinding: binding);
        // Erreurs du framework (build, layout, paint) : affichage habituel en
        // console, plus journal en release.
        FlutterError.onError = (details) {
          FlutterError.presentError(details);
          if (kReleaseMode) {
            logger.e(
              '[FlutterError] ${details.exceptionAsString()}',
              error: details.exception,
              stackTrace: details.stack,
            );
          }
        };
        // Erreurs asynchrones hors framework : journalisées, marquées traitées.
        PlatformDispatcher.instance.onError = (error, stack) {
          logger.e(
            '[PlatformDispatcher] $error',
            error: error,
            stackTrace: stack,
          );
          return true;
        };
        // Bord à bord aussi avant Android 15 (où il est imposé) : même rendu
        // partout, les encarts système sont gérés par SafeArea.
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        AppConfig.setup(
          flavor: AppFlavor.dev,
          // Staging (VPS, projet pos-staging) : jamais les données de production.
          apiUrl: 'https://macaisse-staging.duckdns.org',
        );
        await initializeDateFormatting('fr_FR');
        // Avant toute lecture de session : le Keychain iOS survit à la
        // désinstallation, ses jetons ne doivent pas être réutilisés.
        // Un échec ne bloque pas le lancement : retenté au suivant.
        try {
          await SecureTokenStorage().forgetPreviousInstallSecrets();
        } on Object catch (e) {
          logger.w('[main] Purge du Keychain reportée : ${e.runtimeType}');
        }
        // Nettoyage en tâche de fond, non bloquant : un échec sera retenté au
        // prochain démarrage.
        unawaited(
          ImageFileCache().purgeLegacyProductImages().catchError((Object _) {}),
        );
        // Lu avant runApp : la première frame suit le thème choisi par
        // l'utilisateur, pas celui du système.
        final themeMode = await ThemeModeStorage().read();
        runApp(
          ProviderScope(
            overrides: [
              themeModeProvider.overrideWith(
                () => ThemeModeNotifier(themeMode),
              ),
              tokenStorageProvider.overrideWith(
                (ref) => ref.watch(secureTokenStorageProvider),
              ),
              rosterStoreProvider.overrideWith(
                (ref) => ref.watch(rosterStoreImplProvider),
              ),
            ],
            child: const PosMobileApp(),
          ),
        );
      },
      (error, stack) =>
          logger.e('[main] Erreur non gérée', error: error, stackTrace: stack),
    ),
  );
}
