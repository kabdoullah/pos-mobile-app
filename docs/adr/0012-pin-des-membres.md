# ADR-0012 : PIN à 6 chiffres par membre et sessions d'opérateur

## Statut

Accepté — 6 décembre 2026. Remplace la partie PIN d'ADR-0004 et d'ADR-0006 (« PIN local à 4 chiffres, jamais envoyé au serveur, 5 essais puis 5 minutes »). Applique l'ADR-0020 du backend (phase 4 du plan Business).

## Contexte

L'offre Business fait travailler plusieurs membres (propriétaire, employés) sur les appareils de la boutique. Le PIN doit identifier **qui** vend, y compris hors ligne, et pouvoir être retiré à distance. Un PIN purement local, propre à l'appareil, ne le permet pas.

Contraintes : la caisse doit continuer à marcher sans réseau ; une boutique sans employé ne doit rien perdre ; les commerçants déjà installés ont un PIN à 4 chiffres qu'on ne peut pas leur retirer d'un coup.

## Décision

- **PIN à 6 chiffres par membre**, connu du serveur. En ligne, l'app le fait vérifier (`POST /auth/operator`) et reçoit un **jeton d'opérateur** (session de 12 h) qui remplace le jeton de l'appareil dans les requêtes (`TokenStorage.getAccessToken()`).
- **Hors ligne**, l'app vérifie elle-même contre un **vérificateur local** par membre (`MemberPinVerifierStorage`, clé `pin:<member_id>` → PBKDF2-HMAC-SHA256 salé + `credential_version`), créé seulement après une vérification en ligne réussie. Une `credential_version` différente le rend inutilisable : « Connexion internet requise pour ce profil ». La session hors ligne n'a pas de jeton d'opérateur.
- **Barème** identique au serveur, reproduit hors ligne : 30 s, 1 min, 5 min, 15 min, 1 h à partir du 5e échec, blocage au 10e (`PinLockoutSchedule`). Le temps est mesuré avec une **horloge monotone native** (`SystemClock.elapsedRealtime()` / `CLOCK_MONOTONIC`, canal `ci.pos.macaisse/monotonic`) : changer l'heure ne raccourcit rien, un redémarrage réarme l'attente en entier.
- **Fin de session** : 12 h après le déverrouillage (horloge monotone, `SessionLock`), `401 OPERATOR_SESSION_EXPIRED` (aucun renouvellement) ou `operator: null` au renouvellement de l'appareil (le jeton d'appareil et le nouveau secret sont enregistrés quand même). Le PIN du même membre est redemandé, le panier gardé.
- **Règles de robustesse** copiées du serveur (`pin_policy.dart`, mêmes motifs que `details.reason`), vérifiées avant l'envoi ; le serveur fait autorité.
- **Migration** : tant que le propriétaire n'a pas de PIN serveur (`pin_set == false`), l'ancien PIN à 4 chiffres reste accepté, en ligne comme hors ligne. Après un déverrouillage en ligne avec l'ancien PIN, l'écran du nouveau PIN est proposé (`AuthAuthenticated.pinMigrationDue`), avec « Plus tard ». Le nouveau PIN demande le mot de passe (step-up) ; l'ancien est effacé dès que le serveur connaît un PIN.
- **PIN oublié ou bloqué** (propriétaire) : mot de passe (step-up) puis nouveau PIN (`PUT /members/me/pin` sans le PIN actuel). L'ancien PIN reste valable tant que le nouveau n'est pas enregistré.
- Les noms d'états (`AuthPinRequired`, `AuthPinSetupRequired`, `AuthAuthenticated`) sont gardés ; `AuthPinRequired.member` dit quel PIN est demandé. Le sélecteur de profil (employés) arrivera avec la gestion de l'équipe.

## Alternatives considérées

### Garder un PIN purement local par membre

Impossible de retirer l'accès d'un employé à distance, ni de savoir qui a vendu de façon fiable côté serveur.

### Horloge murale (`DateTime.now()`) pour le barème et les 12 h

Il suffirait de reculer l'heure du téléphone pour lever une attente. Le `Stopwatch` de Dart, lui, s'arrête pendant la veille profonde sur Android.

### Migration forcée du PIN à 4 chiffres

Bloquerait des commerçants hors ligne au moment de la mise à jour. Écarté : l'ancien PIN reste valable jusqu'à la migration, reportable.

## Conséquences

### Positives

- Un PIN par personne, valable sur tous les appareils de la boutique, révocable à distance.
- Hors ligne préservé, avec le même barème qu'en ligne.

### Négatives

- Le PIN est envoyé au serveur (TLS) : la règle « jamais envoyé » est abandonnée.
- Sur un nouvel appareil, le PIN demande une première vérification en ligne avant de marcher hors ligne.
- Un canal natif de plus (Android et iOS).

### Neutres

- Le step-up (`StepUpSession`, `showStepUpSheet`) reste dans `features/devices`, importé par `auth`.

## Critères qui justifieraient de revisiter cette décision

- Biométrie demandée à la place du PIN.
- Besoin de sessions d'opérateur plus longues (ouverture continue de la boutique) ou d'un barème différent côté serveur.
