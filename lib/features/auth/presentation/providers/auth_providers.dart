import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:logger/logger.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/network/refresh_interceptor.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../domain/entities/pin_failure.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../auth/providers/auth_di_providers.dart';
import '../../../devices/presentation/providers/devices_providers.dart';
import '../../../devices/providers/devices_di_providers.dart';
import '../../../sales/presentation/providers/cart_provider.dart';
import '../../providers/store_provider.dart';
import '../../providers/seller_profile_provider.dart';
import '../../../subscription/providers/subscription_di_providers.dart';

part 'auth_providers.g.dart';

/// Statut d'authentification — position de l'utilisateur dans le parcours
/// d'auth.
///
/// Cycle de vie : `Unauthenticated` → (après connexion) →
/// `StoreSetupRequired`/`PinSetupRequired`/`PinRequired` → `Authenticated`.
/// Ou : n'importe quel état + expiration du token → `Unauthenticated`.
sealed class AuthStatus {
  /// Constructeur.
  const AuthStatus();
}

/// Aucun token valide dans le secure storage. L'utilisateur doit se connecter
/// ou s'inscrire.
class AuthUnauthenticated extends AuthStatus {
  /// Constructeur.
  const AuthUnauthenticated({
    this.sessionExpired = false,
    this.deviceRevoked = false,
  });

  /// True si la session a expiré (rafraîchissement du token refusé) : l'écran
  /// de connexion l'explique. Le PIN local est conservé.
  final bool sessionExpired;

  /// True si cet appareil a été retiré de la boutique (`DEVICE_REVOKED`) :
  /// l'écran de connexion l'explique. Jetons et secret sont effacés ; la base
  /// locale et la file de synchronisation repartent après la reconnexion.
  final bool deviceRevoked;
}

/// Token valide + utilisateur authentifié, mais boutique pas encore configurée
/// (inscription faite sur cet appareil, y compris après une fermeture de l'app
/// pendant cette étape).
/// Après la configuration de la boutique → `PinSetupRequired`.
class AuthStoreSetupRequired extends AuthStatus {
  /// Constructeur.
  const AuthStoreSetupRequired({this.isRevisit = false});

  /// True si l'utilisateur revient depuis l'étape PIN : la boutique est déjà
  /// enregistrée, le formulaire est pré-rempli.
  final bool isRevisit;
}

/// Token valide + utilisateur authentifié, mais PIN pas encore créé sur cet
/// appareil (première connexion uniquement).
/// Après la création du PIN → `Authenticated`.
class AuthPinSetupRequired extends AuthStatus {
  /// Constructeur.
  const AuthPinSetupRequired({this.canReturnToStoreSetup = false});

  /// True dans le parcours d'inscription : l'utilisateur peut revenir à
  /// l'étape boutique (voir [Auth.returnToStoreSetup]).
  final bool canReturnToStoreSetup;
}

/// Token valide + utilisateur authentifié, PIN présent localement mais pas
/// encore vérifié dans cette session.
/// L'utilisateur doit déverrouiller par vérification du PIN → `Authenticated`.
class AuthPinRequired extends AuthStatus {
  /// Constructeur.
  const AuthPinRequired();
}

/// Token valide + utilisateur authentifié + PIN vérifié dans cette session.
/// L'utilisateur a accès à toute l'app.
class AuthAuthenticated extends AuthStatus {
  /// Crée un statut authentifié.
  const AuthAuthenticated(this.user);

  /// L'utilisateur authentifié (extrait des claims JWT).
  final User user;
}

/// La plateforme a suspendu la boutique : l'app est bloquée sur l'écran de
/// suspension jusqu'à ce que le serveur confirme la réactivation (voir
/// [Auth.retryAfterSuspension]). Mémorisé entre deux lancements. Les données
/// locales (ventes non synchronisées comprises) sont conservées.
class AuthStoreSuspended extends AuthStatus {
  /// Crée un statut « boutique suspendue ».
  const AuthStoreSuspended({this.supportContact, this.supportWhatsApp});

  /// Statut construit depuis la réponse du serveur.
  AuthStoreSuspended.from(StoreSuspendedException e)
    : this(
        supportContact: e.supportContact,
        supportWhatsApp: e.supportWhatsApp,
      );

  /// Contact du support (téléphone ou email), null s'il n'est pas configuré.
  final String? supportContact;

  /// Numéro WhatsApp du support, null s'il n'est pas configuré.
  final String? supportWhatsApp;
}

/// Échec de connexion : numéro ou mot de passe refusé par le serveur.
///
/// Typé pour que l'écran de connexion rattache l'erreur au champ mot de passe.
class InvalidCredentials implements Exception {
  /// Constructeur.
  const InvalidCredentials();

  @override
  String toString() => 'Vérifiez le numéro et le mot de passe, puis réessayez.';
}

/// Connexion acceptée mais le compte n'a aucune boutique (le token ne porte
/// pas de `store_id`) : toutes les routes boutique seraient refusées. La
/// session locale est effacée plutôt que d'ouvrir une app inutilisable.
class AccountWithoutStore implements Exception {
  /// Constructeur.
  const AccountWithoutStore();

  @override
  String toString() =>
      'Aucune boutique n’est rattachée à ce compte. '
      'Contactez le support pour la rétablir.';
}

/// Champ du formulaire d'inscription auquel le serveur rattache un refus.
enum RegisterField {
  /// Numéro de téléphone.
  phone,

  /// Adresse email.
  email,
}

/// Refus de l'inscription par le serveur, lié à un champ précis (email déjà
/// utilisé, numéro inexistant…).
///
/// Typé pour que l'écran d'inscription affiche l'erreur sous le champ concerné
/// plutôt que dans le bandeau du haut, souvent hors de vue clavier ouvert.
class RegisterFieldError implements Exception {
  /// Constructeur.
  const RegisterFieldError({required this.field, required this.message});

  /// Champ concerné.
  final RegisterField field;

  /// Message en français.
  final String message;

  @override
  String toString() => message;
}

/// Gère l'état et les actions d'authentification (connexion, inscription,
/// création/vérification du PIN, déconnexion).
///
/// L'état est un `AsyncValue<AuthStatus>` :
/// - `AsyncLoading` : opération en cours (init, connexion, inscription,
///   vérification du PIN, etc.)
/// - `AsyncData(status)` : opération réussie, l'utilisateur est dans `status`
/// - `AsyncError(exception)` : opération échouée. L'erreur est un message en
///   français, ou un type dédié ([InvalidCredentials], [PinFailure]) que
///   l'écran présente lui-même.
///
/// Initialisation : au lancement de l'app, `build()` vérifie les tokens et la
/// config du PIN dans le secure storage, puis route en conséquence.
/// L'expiration du token est gérée via le flux [authExpiredControllerProvider]
/// — quand le serveur invalide le token, ce notifier passe à `Unauthenticated`,
/// le routeur détecte le changement et redirige vers la connexion.
@riverpod
class Auth extends _$Auth {
  static final _logger = Logger();

  @override
  Future<AuthStatus> build() async {
    _logger.i('[Auth.build] Initializing auth state');

    // Écoute les événements d'expiration du token émis par l'intercepteur de
    // rafraîchissement Dio.
    // Quand l'intercepteur détecte un 401 + un rafraîchissement échoué, il émet
    // sur ce flux.
    // ignore: close_sinks — cycle de vie géré par authExpiredControllerProvider
    final expiredController = ref.read(authExpiredControllerProvider);
    final sub = expiredController.stream.listen(_onSessionEnded);
    ref.onDispose(sub.cancel);

    // Réponse « boutique suspendue » sur n'importe quelle requête : mémorisée,
    // puis écran de suspension.
    // ignore: close_sinks — cycle de vie géré par storeSuspendedControllerProvider
    final suspendedController = ref.read(storeSuspendedControllerProvider);
    final suspendedSub = suspendedController.stream.listen(_onStoreSuspended);
    ref.onDispose(suspendedSub.cancel);

    // Init asynchrone (directe — pas besoin d'astuce fire-and-forget dans un
    // AsyncNotifier).
    return _resolveInitialStatus();
  }

  Future<void> _onSessionEnded(SessionEndReason reason) async {
    switch (reason) {
      case SessionEndReason.deviceRevoked:
        await _endForRevokedDevice();
      case SessionEndReason.expired:
        if (state.value is AuthUnauthenticated) return;
        _logger.w('[Auth] Session expired, resetting to Unauthenticated');
        state = const AsyncData(AuthUnauthenticated(sessionExpired: true));
    }
  }

  /// Appareil retiré de la boutique : jetons et secret effacés (ils ne
  /// serviront plus), PIN, base locale et file de synchronisation conservés.
  /// Plus aucune vente tant que le propriétaire ne s'est pas reconnecté.
  Future<void> _endForRevokedDevice() async {
    final current = state.value;
    if (current is AuthUnauthenticated && current.deviceRevoked) return;
    _logger.w('[Auth] Device revoked, session cleared');
    try {
      await ref.read(authRepositoryProvider).endSession();
    } finally {
      state = const AsyncData(AuthUnauthenticated(deviceRevoked: true));
    }
  }

  /// Transition d'une session ouverte avant l'enregistrement des appareils,
  /// en arrière-plan : le lancement n'attend pas le réseau. Hors ligne, elle
  /// est retentée au prochain lancement (l'ancien refresh reste valable
  /// jusque-là) ; un ancien refresh refusé demande la reconnexion.
  Future<void> _upgradeLegacySession(AuthRepository repo) async {
    try {
      await repo.upgradeLegacySession();
    } on UnauthorizedException {
      _logger.w('[Auth] Legacy session refused, sign-in required');
      await _onSessionEnded(SessionEndReason.expired);
    } catch (e) {
      _logger.i('[Auth] Device enrollment postponed: ${e.runtimeType}');
    }
  }

  Future<void> _onStoreSuspended(StoreSuspendedException suspension) async {
    _logger.w('[Auth] Store suspended by the platform');
    await _rememberSuspension(suspension);
    state = AsyncData(AuthStoreSuspended.from(suspension));
  }

  Future<void> _rememberSuspension(StoreSuspendedException suspension) => ref
      .read(storeSuspensionStorageProvider)
      .save(
        supportContact: suspension.supportContact,
        supportWhatsApp: suspension.supportWhatsApp,
      );

  /// Bouton « Réessayer » de l'écran de suspension : demande au serveur si la
  /// boutique a été réactivée (le rafraîchissement de session est refusé tant
  /// qu'elle est suspendue).
  ///
  /// Réactivée → reprise du parcours (PIN demandé). Sans session (suspension
  /// constatée à la connexion) → écran de connexion. Sinon l'écran reste
  /// affiché et le message à montrer est retourné.
  Future<String?> retryAfterSuspension() async {
    final repo = ref.read(authRepositoryProvider);
    final suspension = ref.read(storeSuspensionStorageProvider);
    if (await repo.getCurrentUser() == null) {
      await suspension.clear();
      state = const AsyncData(AuthUnauthenticated());
      return null;
    }
    try {
      await repo.refreshTokens();
    } on StoreSuspendedException catch (e) {
      await _onStoreSuspended(e);
      return 'Votre boutique est toujours suspendue.';
    } on DeviceRevokedException {
      await suspension.clear();
      await _endForRevokedDevice();
      return null;
    } on UnauthorizedException {
      await suspension.clear();
      state = const AsyncData(AuthUnauthenticated(sessionExpired: true));
      return null;
    } catch (e) {
      return errorToFrench(e);
    }
    await suspension.clear();
    _logger.i('[Auth] Store reactivated');
    state = AsyncData(await _nextStepAfterSignIn(repo));
    return null;
  }

  /// Vérifie les tokens enregistrés et la config du PIN pour déterminer l'état
  /// initial au lancement.
  Future<AuthStatus> _resolveInitialStatus() async {
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.getCurrentUser();

      if (user == null) {
        _logger.i(
          '[Auth._resolveInitialStatus] No stored token, returning Unauthenticated',
        );
        return const AuthUnauthenticated();
      }

      final suspension = await ref.read(storeSuspensionStorageProvider).read();
      if (suspension != null) {
        return AuthStoreSuspended(
          supportContact: suspension.supportContact,
          supportWhatsApp: suspension.supportWhatsApp,
        );
      }

      unawaited(_upgradeLegacySession(repo));
      final status = await _nextStepAfterSignIn(repo);
      _logger.i('[Auth._resolveInitialStatus] Token found, returning $status');
      return status;
    } catch (e) {
      _logger.e(
        '[Auth._resolveInitialStatus] Init failed: $e, returning Unauthenticated',
      );
      return const AuthUnauthenticated();
    }
  }

  /// Étape suivante d'un compte connecté : boutique à configurer (inscription
  /// inachevée sur cet appareil), sinon création ou saisie du PIN.
  Future<AuthStatus> _nextStepAfterSignIn(AuthRepository repo) async {
    if (await repo.isStoreSetupPending()) return const AuthStoreSetupRequired();
    return await repo.hasPinSetup()
        ? const AuthPinRequired()
        : const AuthPinSetupRequired();
  }

  /// Authentifie l'utilisateur par numéro de téléphone + mot de passe.
  ///
  /// Appelle l'endpoint de connexion du backend, enregistre les tokens JWT dans
  /// le secure storage.
  /// Puis : boutique à configurer si l'inscription est restée inachevée sur cet
  /// appareil, sinon PinRequired (PIN présent) ou PinSetupRequired.
  /// Les erreurs sont capturées automatiquement dans `AsyncError` via
  /// [AsyncValue.guard].
  Future<void> login(String phoneNumber, String password) async {
    _logger.i('[Auth.login] Starting for $phoneNumber');
    state = const AsyncLoading<AuthStatus>();

    state = await AsyncValue.guard(() async {
      try {
        final repo = ref.read(authRepositoryProvider);
        final user = await repo.login(
          phoneNumber: phoneNumber,
          password: password,
        );
        _logger.i('[Auth.login] Backend login succeeded');
        if (user.storeId == null) {
          _logger.e('[Auth.login] Refused: no store in token');
          await repo.logout();
          throw const AccountWithoutStore();
        }
        // Connexion acceptée : la boutique n'est pas (ou plus) suspendue.
        await ref.read(storeSuspensionStorageProvider).clear();
        await _resetStoreCache();

        final status = await _nextStepAfterSignIn(repo);
        _logger.i('[Auth.login] Transitioning to $status');
        return status;
      } on StoreSuspendedException catch (e) {
        _logger.w('[Auth.login] Refused: store suspended');
        await _rememberSuspension(e);
        return AuthStoreSuspended.from(e);
      } on UnauthorizedException {
        _logger.e('[Auth.login] Failed: invalid credentials');
        throw const InvalidCredentials();
      } on AccountWithoutStore {
        rethrow;
      } catch (e, stack) {
        final msg = errorToFrench(e);
        _logger.e('[Auth.login] Failed: $msg', error: e, stackTrace: stack);
        throw msg;
      }
    });
  }

  /// Crée un compte utilisateur (téléphone, mot de passe et email).
  ///
  /// Crée le compte sur le backend, enregistre les tokens dans le secure
  /// storage.
  /// Passe à `StoreSetupRequired` (l'utilisateur doit configurer le nom,
  /// l'adresse et le statut TVA de la boutique).
  /// Après la configuration de la boutique → `PinSetupRequired`.
  Future<void> register(
    String phoneNumber,
    String password, {
    required String email,
  }) async {
    _logger.i('[Auth.register] Starting for $phoneNumber');
    state = const AsyncLoading<AuthStatus>();

    state = await AsyncValue.guard(() async {
      try {
        final repo = ref.read(authRepositoryProvider);
        await repo.register(
          phoneNumber: phoneNumber,
          password: password,
          email: email,
        );
        _logger.i('[Auth.register] Backend registration succeeded');
        await _resetStoreCache();
        return const AuthStoreSetupRequired();
      } catch (e) {
        final msg = errorToFrench(e);
        _logger.e('[Auth.register] Failed: $msg');
        final field = switch (e) {
          ApiException(field: 'email') => RegisterField.email,
          ApiException(field: 'phone_number') => RegisterField.phone,
          _ => null,
        };
        if (field != null) {
          throw RegisterFieldError(field: field, message: msg);
        }
        throw msg;
      }
    });
  }

  /// Vérifie le PIN à 4 chiffres de l'utilisateur pour déverrouiller la session
  /// du jour.
  ///
  /// Compare le PIN au hash PBKDF2-HMAC-SHA256 du secure storage local.
  /// En cas de succès : récupère l'utilisateur courant depuis le token →
  /// `Authenticated`.
  /// En cas d'échec : `AsyncError` avec un [PinFailure] — [WrongPin] (avec les
  /// tentatives restantes) tant que moins de `AppConfig.maxPinAttempts` échecs
  /// consécutifs, puis [PinLocked] : l'échec qui atteint ce nombre bloque le
  /// PIN pendant `AppConfig.pinLockoutMinutes` minutes.
  Future<void> verifyPin(String pin) async {
    _logger.i('[Auth.verifyPin] Attempt with PIN length=${pin.length}');
    state = const AsyncLoading<AuthStatus>();

    state = await AsyncValue.guard(() async {
      try {
        final repo = ref.read(authRepositoryProvider);
        await repo.verifyPin(pin);

        _logger.i('[Auth.verifyPin] PIN verified, fetching user');
        final user = await repo.getCurrentUser();
        if (user != null) {
          _logger.i(
            '[Auth.verifyPin] User found, transitioning to Authenticated',
          );
          return AuthAuthenticated(user);
        } else {
          _logger.w(
            '[Auth.verifyPin] User not found despite valid PIN, returning Unauthenticated',
          );
          return const AuthUnauthenticated();
        }
      } on PinFailure catch (e) {
        _logger.w('[Auth.verifyPin] Rejected: $e');
        rethrow;
      } catch (e) {
        final msg = errorToFrench(e);
        _logger.e('[Auth.verifyPin] Failed: $msg');
        throw msg;
      }
    });
    // La synchro part d'elle-même au passage en Authenticated (écouteur de
    // SyncOrchestrator) : la lire ici créerait une dépendance circulaire.
  }

  /// Verrouille la session : redemande le PIN sans déconnecter (inactivité,
  /// voir `SessionLock`). Sans effet hors de `Authenticated`.
  void lock() {
    if (state.value is AuthAuthenticated) {
      _logger.i('[Auth.lock] Session locked, PIN required');
      state = const AsyncData(AuthPinRequired());
    }
  }

  /// Fin du blocage du PIN en cours, ou null — pour afficher le compte à
  /// rebours dès l'ouverture de l'écran PIN.
  Future<DateTime?> pinLockedUntil() =>
      ref.read(authRepositoryProvider).pinLockedUntil();

  /// La boutique vient d'être enregistrée (depuis store_setup_page.dart).
  /// Rafraîchit le JWT pour que le nouvel access token porte le store_id,
  /// marque la configuration comme terminée, puis passe à la création du PIN.
  Future<void> proceedToPinSetup() async {
    _logger.i('[Auth.proceedToPinSetup] Refreshing token with store_id');
    try {
      await ref.read(authRepositoryProvider).refreshTokens();
    } catch (e) {
      _logger.w(
        '[Auth.proceedToPinSetup] Token refresh failed (non-fatal): $e',
      );
    }
    await ref.read(authRepositoryProvider).completeStoreSetup();
    _logger.i('[Auth.proceedToPinSetup] Transitioning to PinSetupRequired');
    state = const AsyncData(AuthPinSetupRequired(canReturnToStoreSetup: true));
  }

  /// Retour de l'étape PIN à l'étape boutique, pendant l'inscription
  /// uniquement. Sans effet hors de ce cas (le compte est déjà créé : aucun
  /// retour vers l'étape « Compte »).
  void returnToStoreSetup() {
    final current = state.value;
    if (current is AuthPinSetupRequired && current.canReturnToStoreSetup) {
      state = const AsyncData(AuthStoreSetupRequired(isRevisit: true));
    }
  }

  /// Crée un nouveau PIN à 4 chiffres (après la première connexion).
  ///
  /// Enregistre le hash et le sel du PIN dans le secure storage local.
  /// Remet à zéro le compteur de tentatives de PIN.
  /// Puis passe à `Authenticated`.
  Future<void> setupPin(String pin) async {
    _logger.i('[Auth.setupPin] Setting PIN with length=${pin.length}');
    state = const AsyncLoading<AuthStatus>();

    state = await AsyncValue.guard(() async {
      try {
        final repo = ref.read(authRepositoryProvider);
        // Remet aussi à zéro les tentatives et le blocage.
        await repo.setupPin(pin);
        _logger.i('[Auth.setupPin] PIN saved, fetching user');

        final user = await repo.getCurrentUser();
        if (user != null) {
          _logger.i(
            '[Auth.setupPin] User found, transitioning to Authenticated',
          );
          return AuthAuthenticated(user);
        } else {
          _logger.w(
            '[Auth.setupPin] User not found despite valid token, returning Unauthenticated',
          );
          return const AuthUnauthenticated();
        }
      } catch (e) {
        final msg = errorToFrench(e);
        _logger.e('[Auth.setupPin] Failed: $msg');
        throw msg;
      }
    });
    // La synchro part d'elle-même au passage en Authenticated (écouteur de
    // SyncOrchestrator) : la lire ici créerait une dépendance circulaire.
  }

  /// « Code PIN oublié » : le mot de passe du compte, revérifié par le
  /// serveur (connexion requise), remplace le PIN. Le PIN de l'appareil est
  /// oublié et l'app passe à la création d'un nouveau PIN.
  ///
  /// Même compte : boutique, panier et données locales sont conservés. Le PIN
  /// n'est jamais envoyé au serveur. Lève [InvalidCredentials] si le mot de
  /// passe est faux, sinon le message de l'erreur (réseau…) : rien ne change
  /// alors et l'écran PIN reste affiché.
  Future<void> recoverPin(String password) async {
    final repo = ref.read(authRepositoryProvider);
    final phone = (await repo.getCurrentUser())?.phoneNumber ?? '';
    if (phone.isEmpty) {
      throw 'Compte introuvable sur ce téléphone. Utilisez « Changer de '
          'compte ».';
    }
    try {
      await repo.login(phoneNumber: phone, password: password);
    } on StoreSuspendedException catch (e) {
      _logger.w('[Auth.recoverPin] Refused: store suspended');
      await _rememberSuspension(e);
      state = AsyncData(AuthStoreSuspended.from(e));
      return;
    } on UnauthorizedException {
      throw const InvalidCredentials();
    } catch (e) {
      throw errorToFrench(e);
    }
    await repo.forgetPin();
    _logger.i('[Auth.recoverPin] Password verified, new PIN required');
    state = const AsyncData(AuthPinSetupRequired());
  }

  /// Déconnecte l'utilisateur courant.
  ///
  /// Efface les tokens du secure storage et le PIN du stockage local.
  /// Passe toujours à `Unauthenticated`, même si l'effacement échoue.
  Future<void> logout() async {
    _logger.i('[Auth.logout] Logging out');
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.logout();
      await _resetStoreCache();
      _logger.i('[Auth.logout] Storage cleared');
    } finally {
      state = const AsyncData(AuthUnauthenticated());
    }
  }

  /// « Retirer cet appareil » : l'enregistrement est révoqué côté serveur,
  /// puis tout est effacé comme à une déconnexion. À appeler caisse fermée
  /// et file de synchronisation vide (l'écran le vérifie avant).
  ///
  /// Lève l'erreur du serveur (caisse ouverte sur l'appareil) ou du réseau
  /// sans rien effacer : l'appareil reste connecté.
  Future<void> removeThisDevice() async {
    _logger.i('[Auth.removeThisDevice] Unenrolling this device');
    await ref.read(deviceRepositoryProvider).unenrollThisDevice();
    await logout();
  }

  /// Supprime définitivement le compte (ADR-0011), puis efface toutes les
  /// données locales : tokens, PIN, boutique en cache, base locale (ventes non
  /// synchronisées comprises), file de sync et cache d'images.
  ///
  /// Lève l'erreur du serveur ou du réseau sans rien effacer ni changer l'état :
  /// l'écran l'affiche et l'utilisateur reste connecté. Passe à
  /// `Unauthenticated` une fois le compte supprimé, même si l'effacement local
  /// échoue (le compte n'existe plus).
  Future<void> deleteAccount(String password) async {
    _logger.i('[Auth.deleteAccount] Deleting account');
    await ref.read(authRepositoryProvider).deleteAccount(password);
    try {
      await _resetStoreCache();
      await ref.read(localDataResetServiceProvider).wipeBusinessData();
      _logger.i('[Auth.deleteAccount] Local data wiped');
    } finally {
      state = const AsyncData(AuthUnauthenticated());
    }
  }

  /// Efface la boutique en cache du compte précédent, pour qu'un autre compte
  /// sur cet appareil ne l'affiche ni ne l'imprime jamais (nom, NCC, TVA,
  /// pied de reçu). La lecture suivante recharge la boutique du compte connecté.
  /// Vide aussi le panier, conservé pendant un verrouillage de session.
  Future<void> _resetStoreCache() async {
    ref.invalidate(cartProvider);
    await ref.read(storeRepositoryProvider).clearLocal();
    ref.invalidate(storeConfigProvider);
    // Le nom du vendeur appartient au compte : même traitement.
    await ref.read(profileRepositoryProvider).clearLocal();
    ref.invalidate(sellerProfileProvider);
    // L'abonnement (et ses droits) appartient à la boutique (ADR-0017).
    // CurrentSubscription écoute authProvider : l'invalider d'ici serait un
    // cycle. Il revient lui-même à la formule gratuite à la déconnexion.
    await ref.read(subscriptionRepositoryProvider).clearLocal();
    // Lié au compte et à l'appareil : jamais réutilisé par un autre compte.
    ref.invalidate(stepUpSessionProvider);
  }

  /// Efface tout état d'erreur en revenant à Unauthenticated.
  /// Appelé par les pages de connexion/inscription à l'affichage pour éviter
  /// des erreurs obsolètes.
  void clearError() {
    if (state is AsyncError) {
      state = const AsyncData(AuthUnauthenticated());
    }
  }
}
