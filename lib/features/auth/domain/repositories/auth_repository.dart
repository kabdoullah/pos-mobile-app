import '../entities/member.dart';
import '../entities/support_contact.dart';
import '../entities/user.dart';

/// Interface du repository auth. Implémenté dans la couche `data`.
abstract class AuthRepository {
  /// Crée un compte utilisateur. L'email est obligatoire : c'est le seul canal
  /// de réinitialisation du mot de passe.
  ///
  /// Marque aussi la configuration de la boutique comme en attente pour ce
  /// compte (voir [isStoreSetupPending]), ainsi que l'accueil qui suit le PIN
  /// (voir [isWelcomePending]).
  Future<User> register({
    required String phoneNumber,
    required String password,
    required String email,
  });

  /// Authentifie via numéro de téléphone + mot de passe.
  /// Stocke les tokens en secure storage.
  Future<User> login({required String phoneNumber, required String password});

  /// Définit le PIN local après la première connexion.
  Future<void> setupPin(String pin);

  /// Efface jetons et secret de l'appareil (appareil révoqué), sans toucher
  /// au PIN, à la base locale ni à la file de synchronisation.
  Future<void> endSession();

  /// Vérifie le PIN saisi par l'utilisateur.
  ///
  /// Se termine normalement si le PIN est correct. Lève `WrongPin` (avec les
  /// tentatives restantes) ou `PinLocked` (avec la fin du blocage) sinon.
  Future<void> verifyPin(String pin);

  /// Fin du blocage du PIN en cours, ou null si le PIN n'est pas bloqué.
  Future<DateTime?> pinLockedUntil();

  /// Membre de cet appareil connu localement (dernier `GET /members/me`),
  /// ou null.
  Future<Member?> cachedMember();

  /// Relit le membre de cet appareil sur le serveur et le met en cache.
  ///
  /// Lève `ConnectionException` hors ligne.
  Future<Member> fetchMember();

  /// Ouvre une session d'opérateur avec le PIN à 6 chiffres de [member].
  ///
  /// En ligne, le serveur vérifie le PIN et donne un jeton d'opérateur ; le
  /// vérificateur local est recalculé. Hors ligne, le vérificateur local et
  /// son barème décident (la session est locale : pas de jeton d'opérateur).
  /// Retourne le membre à jour. Lève un `PinFailure` : `WrongPin`,
  /// `PinLocked`, `PinBlocked`, `PinNeedsNetwork` ; `PinNotSetException` si
  /// le serveur n'a pas de PIN pour ce membre.
  Future<Member> openOperatorSession(Member member, String pin);

  /// True si la dernière connexion a donné l'autorisation de créer le
  /// premier PIN sans retaper le mot de passe (24 h, gardée après une
  /// fermeture de l'app). Le serveur peut encore la refuser.
  Future<bool> canCreateFirstPin();

  /// Nouveau PIN à 6 chiffres du propriétaire : premier PIN (inscription,
  /// migration de l'ancien PIN à 4 chiffres), autorisé par la connexion
  /// ([canCreateFirstPin]) ou par [stepUpToken] (mot de passe revérifié) ;
  /// ou remplacement d'un PIN oublié ou bloqué, par [stepUpToken] seulement.
  /// Ouvre la session d'opérateur, crée le vérificateur local et efface
  /// l'ancien PIN.
  ///
  /// Lève `PinTooWeak`, `StepUpRequiredException` (aucune preuve valable),
  /// `ConflictException` `PIN_ALREADY_SET` (PIN déjà choisi ailleurs) ou
  /// `ConnectionException`.
  Future<Member> setNewPin(String pin, {String? stepUpToken});

  /// Remplace le PIN du propriétaire connecté, mot de passe revérifié
  /// ([stepUpToken]). Contrairement à [setNewPin], un échec laisse la session
  /// d'opérateur et l'ancien PIN intacts.
  ///
  /// Lève `PinTooWeak`, `StepUpRequiredException` ou `ConnectionException`.
  Future<Member> changePin(String pin, {required String stepUpToken});

  /// Oublie le jeton d'opérateur (fin de session locale) : les requêtes
  /// repartent avec le jeton de l'appareil.
  Future<void> endOperatorSession();

  /// Active l'employé [memberId] (en ligne) : code du propriétaire, puis PIN
  /// choisi. Ouvre sa session d'opérateur. Lève [ActivationInvalid] ou
  /// [PinTooWeak].
  Future<Member> activate(String memberId, String code, String pin);

  /// True si [memberId] peut ouvrir sa session hors ligne : vérificateur
  /// local valable pour [credentialVersion].
  Future<bool> canOpenOffline(String memberId, int credentialVersion);

  /// True si l'appareil est hors ligne depuis plus de 7 jours (TD-9) : un
  /// employé ne peut alors plus ouvrir de session hors ligne.
  Future<bool> offlineTooLong();

  /// True si une session d'opérateur ouverte par le serveur est en cours
  /// (jeton d'opérateur présent).
  Future<bool> hasOperatorSession();

  /// Demande un email de réinitialisation de mot de passe.
  Future<void> sendPasswordReset(String email);

  /// Choisit un nouveau mot de passe avec le [token] du lien reçu par email.
  ///
  /// Lève une `ApiException` (422) si le lien est invalide, expiré ou déjà
  /// utilisé. Ne connecte pas l'utilisateur.
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });

  /// Coordonnées du support, lisibles sans être connecté.
  ///
  /// Ne lève jamais : hors ligne ou en cas d'erreur serveur, retourne des
  /// coordonnées vides (l'UI masque alors les boutons de contact).
  Future<SupportContact> getSupportContact();

  /// Déconnecte l'utilisateur (efface tokens et PIN).
  Future<void> logout();

  /// Supprime définitivement le compte côté serveur (mot de passe revérifié),
  /// puis efface tokens, PIN et inscription en attente sur cet appareil.
  ///
  /// En cas d'échec (mot de passe faux, réseau), rien n'est effacé.
  Future<void> deleteAccount(String password);

  /// Récupère l'utilisateur courant si authentifié.
  Future<User?> getCurrentUser();

  /// True si l'ancien PIN local à 4 chiffres est défini sur cet appareil
  /// (accepté tant que le propriétaire n'a pas de PIN serveur).
  Future<bool> hasPinSetup();

  /// True si le compte connecté s'est inscrit sur cet appareil sans avoir
  /// encore configuré sa boutique (app fermée pendant cette étape).
  Future<bool> isStoreSetupPending();

  /// Marque la configuration de la boutique comme terminée.
  Future<void> completeStoreSetup();

  /// True si le compte connecté vient de s'inscrire sur cet appareil et n'a
  /// pas encore vu l'accueil « boutique prête » (puis le tutoriel).
  Future<bool> isWelcomePending();

  /// Marque l'accueil « boutique prête » comme vu.
  Future<void> completeWelcome();

  /// Renouvelle l'access token (secret d'appareil ou ancien refresh token).
  /// Nécessaire après création de boutique pour obtenir un token avec store_id.
  ///
  /// Lève `DeviceRevokedException`, `UnauthorizedException` (session
  /// refusée), `StoreSuspendedException` ou `ConnectionException`.
  Future<void> refreshTokens();

  /// Session ouverte avant l'enregistrement des appareils : enregistre cette
  /// installation avec l'ancien refresh token. Sans effet si l'appareil est
  /// déjà enregistré ou si le compte n'est pas propriétaire.
  ///
  /// Lève `UnauthorizedException` si l'ancien refresh est refusé,
  /// `ConnectionException` hors ligne (à retenter au prochain lancement).
  Future<void> upgradeLegacySession();
}
