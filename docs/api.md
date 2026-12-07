# API

> Conventions et lien vers la doc auto-générée. Dernière mise à jour : 29 avril 2026.

## Documentation interactive auto-générée

FastAPI génère automatiquement une documentation interactive (Swagger UI) qui liste tous les endpoints avec leurs schémas de requête et réponse.

| Environnement | URL Swagger | URL ReDoc |
|---|---|---|
| Local | http://localhost:8000/docs | http://localhost:8000/redoc |
| Production | https://api.pos-mobile-ci.com/docs | https://api.pos-mobile-ci.com/redoc |

**Cette documentation auto-générée est la référence exhaustive.** Le document que tu lis ici contient uniquement les conventions transverses, pas la liste détaillée des endpoints.

## Conventions générales

### Préfixe d'API et versioning

Tous les endpoints sont préfixés par `/api/v1/`. Exemple : `POST /api/v1/auth/login`.

Le versioning par numéro entier dans l'URL permet de faire évoluer l'API en cassant la compatibilité sans casser les clients existants. Quand on aura un `v2`, les deux versions cohabiteront pendant la migration.

### Format de données

- Toujours JSON (`Content-Type: application/json`)
- UTF-8
- Dates au format ISO 8601 avec timezone : `2026-04-29T14:30:00+00:00`
- Montants en string décimal pour préserver la précision : `"1500.00"` (pas `1500.00` en number JSON)

### Authentification

Toutes les routes sauf `/auth/register`, `/auth/login`, `/auth/forgot-password`, `/auth/reset-password`, `/auth/device/refresh`, `/devices/enroll` et `/health` requièrent un header :

```
Authorization: Bearer <jwt_token>
```

Le token est obtenu via `POST /api/v1/auth/login`. L'app envoie l'objet `device` : l'installation devient un **appareil enregistré** de la boutique (phase 3 de Business, ADR-0019 du backend) et reçoit un secret rotatif `device_refresh` au lieu d'un refresh token. L'access token dure alors 15 minutes et se renouvelle par `POST /api/v1/auth/device/refresh` (nouveau secret à chaque fois, écrit avant tout autre usage). `401 DEVICE_REVOKED` : l'appareil a été retiré, l'app efface jetons et secret et garde sa file de synchronisation. Une session ouverte avant cette version (refresh token historique, `POST /api/v1/auth/refresh`) est convertie au lancement par `POST /api/v1/devices/enroll`. Tous ces appels passent par `SessionRefresher` (`core/network/session_refresher.dart`), un seul à la fois.

### Codes de retour

| Code | Signification | Quand |
|---|---|---|
| 200 | OK | GET réussi, action réussie |
| 201 | Created | POST qui crée une ressource |
| 204 | No Content | DELETE réussi |
| 400 | Bad Request | Payload invalide (validation Pydantic) |
| 401 | Unauthorized | JWT manquant, invalide ou expiré |
| 403 | Forbidden | JWT valide mais pas les droits |
| 404 | Not Found | Ressource inexistante ou hors tenant |
| 409 | Conflict | Conflit de sync (état serveur plus récent) |
| 422 | Unprocessable Entity | Payload syntaxiquement valide mais sémantiquement faux |
| 429 | Too Many Requests | Rate limit dépassé |
| 500 | Internal Server Error | Bug serveur |

### Format des erreurs

Toutes les erreurs suivent un format unifié :

```json
{
  "detail": "Message lisible par un humain",
  "code": "PRODUCT_NOT_FOUND",
  "field": "product_id"
}
```

Le champ `code` est un identifiant stable côté client pour i18n et logique conditionnelle. Le champ `field` est présent uniquement pour les erreurs de validation.

### Pagination

Les endpoints qui retournent des listes utilisent une pagination par cursor :

```
GET /api/v1/sales?limit=50&cursor=<opaque_token>
```

Réponse :

```json
{
  "items": [...],
  "next_cursor": "<opaque_token_or_null>",
  "has_more": true
}
```

Pourquoi cursor plutôt qu'offset/limit : les ventes sont insérées en flux continu, l'offset deviendrait incorrect si une vente est insérée pendant la pagination. Le cursor garantit la cohérence.

### Idempotence

Tous les endpoints `POST` qui créent des ressources synchronisées (notamment `/sync/sales`) acceptent un UUID v4 généré par le client comme identifiant. Le serveur fait un `INSERT ON CONFLICT DO NOTHING` côté DB.

Conséquence : un retry après timeout réseau ne crée pas de doublon.

## Endpoints clés (vue d'ensemble)

Liste non exhaustive des endpoints principaux. Voir Swagger pour les schémas complets.

### Authentification

```
POST   /api/v1/auth/register             Créer un compte (phone_number + password, email optionnel)
POST   /api/v1/auth/login                Obtenir un JWT (phone_number + password)
POST   /api/v1/auth/refresh              Renouveler une session historique (avant l'enregistrement de l'appareil)
POST   /api/v1/auth/device/refresh       Renouveler la session d'un appareil enregistré (secret rotatif)
POST   /api/v1/auth/step-up              Mot de passe revérifié → jeton X-Step-Up-Token de 5 min
POST   /api/v1/auth/operator             PIN d'un membre → jeton d'opérateur (12 h ; 403 PIN_INVALID, 429 PIN_LOCKED, 403 PIN_BLOCKED, 403 PIN_NOT_SET)
POST   /api/v1/auth/forgot-password      Demander un email de reset (comptes avec email uniquement)
POST   /api/v1/auth/reset-password       Confirmer le reset avec token
```

### Membres

```
GET    /api/v1/members/me                Membre de cet appareil (pin_set, credential_version, permissions)
POST   /api/v1/members/me/pin/initialize Premier PIN du propriétaire (X-Step-Up-Token ; 422 PIN_TOO_WEAK, 409 PIN_ALREADY_SET)
PUT    /api/v1/members/me/pin            Changer son PIN (PIN actuel, ou X-Step-Up-Token si oublié/bloqué)
GET    /api/v1/members                   Tous les membres, désactivés compris (members.manage)
POST   /api/v1/members                   Ajouter un gérant ou un caissier → {member, activation_code, expires_at} (X-Step-Up-Token, formule Business)
POST   /api/v1/members/{id}/pin/reset    Nouveau code d'activation, PIN effacé (X-Step-Up-Token)
PATCH  /api/v1/members/{id}              Renommer, rôle, is_active (X-Step-Up-Token)
POST   /api/v1/auth/activate             Activation d'un employé {member_id, activation_code, pin} → session d'opérateur
```

**Employés (phase 7a)** : le code d'activation (8 chiffres, 24 h, usage
unique) n'est montré qu'une fois et n'est jamais gardé. Erreurs propres :
`OWNER_PIN_MIGRATION_REQUIRED` (le propriétaire doit d'abord passer au PIN à
6 chiffres), `DEVICES_OUTDATED` (un appareil de la boutique a une app trop
ancienne), `MEMBER_NAME_TAKEN`, `OWNER_NOT_EDITABLE`, `ACTIVATION_INVALID`
(code faux, expiré ou déjà utilisé) ; messages par code dans
`error_mapper.dart` (`_codeMap`).

**Permissions (phase 5)** : chaque route métier exige une permission accordée
par le rôle (`owner`, `manager`, `cashier`). `member.permissions` (liste de
clés : `catalog.edit`, `sales.view_all`…) arrive avec `/members/me` et avec
chaque session d'opérateur ouverte. L'app n'a aucune matrice rôle →
permissions : elle masque ce que la liste n'accorde pas (`permissionsProvider`,
`RequirePermission`, `permissionRedirect`). Le propriétaire et un ancien jeton
sans membre ont tout.

- `403 PERMISSION_DENIED` (`details.permission`) : « Vous n'avez pas accès à
  cette action. » ; le profil est relu, ni déconnexion ni refresh.
- `403 OPERATOR_SESSION_REQUIRED` (boutique avec employés, jeton d'appareil
  seul) : PIN redemandé, jamais de déconnexion ; ignoré pour `/sync/*` (les
  éléments restent en file).

### Appareils (propriétaire)

```
GET    /api/v1/devices                   Appareils de la boutique, actifs d'abord (is_current = cet appareil)
POST   /api/v1/devices/{id}/revoke       Révoquer un appareil (en-tête X-Step-Up-Token)
POST   /api/v1/devices/me/unenroll       Retirer cet appareil (file vide ; 409 CASH_SESSION_OPEN)
POST   /api/v1/devices/enroll            Transition d'une session historique (ancien refresh token + device)
```

### Événements de l'appareil (phase 9)

```
POST   /api/v1/sync/activity             50 événements au plus, jeton d'appareil (store.view)
```

Corps `{events: [{id, event_type, occurred_at, details, author}]}`, tel que mis en file par `SyncQueueRepository.enqueueActivityEvent` (`device_seq` alloué à la mise en file, comme une opération) :
- `operator_switched` : auteur = l'entrant, `details.from_member_id` absent au premier choix ;
- `pin_locked` : auteur = le membre bloqué hors ligne, sans `details` ;
- `cash_handover_skipped` : auteur = le sortant, `details` = `{to_member_id, cash_session_id}`.

`details` n'accepte que ces champs (422 sinon). Envoyé après les ventes, retours et opérations de caisse. Résultats par événement :
- `created` et `already_exists` : retiré de la file ;
- `rejected`, avec `error_code` (refus d'auteur, `member_not_in_store`, `cash_session_not_found`) : rangé dans « Opérations refusées » ;
- `failed` : réessayé.

### Opérations à vérifier (propriétaire, gérant)

```
GET    /api/v1/operations/to-review?limit=50&cursor=…   Opérations hors ligne classées offline_window (activity.view)
GET    /api/v1/activity?from=…&to=…&member_id=…&kind=…&cursor=…&limit=50   Activité de la boutique (activity.view, formule employee_activity) ; kind répétable, to exclu
```

Réponse `{items, next_cursor, has_more}` ; chaque élément porte `kind` (`sale`, `return`, `cash_movement`, `cash_open`, `cash_close` — pour les deux derniers, `id` est la session), `member_id`, `device_seq`, `created_at` (heure du téléphone, informative), `received_at` (ordre de la liste) et `amount` (chaîne décimale). Une nature inconnue est ignorée par l'app. Toute réponse du serveur, quelle que soit la route, remet à zéro la durée hors ligne de l'appareil (TD-9, `OfflineDurationGuard`).

Identifiant : numéro de téléphone au format E.164 (ADR-0006). L'email ne sert qu'à la récupération du compte ; sans email, la récupération passe par le support. Le PIN à 6 chiffres d'un membre est vérifié par le serveur en ligne, et hors ligne par un vérificateur local (ADR-0012) ; `401 OPERATOR_SESSION_EXPIRED` ne déclenche aucun renouvellement.

### Profil

```
GET    /api/v1/users/me                   Mon profil (téléphone, email, display_name)
PATCH  /api/v1/users/me                   Nom affiché « Vendeur : … » sur les reçus (vide = retiré)
DELETE /api/v1/users/me                   Supprimer le compte et toutes les données de la boutique (body {password}, 403 si faux, ADR-0011)
```

### Boutique

```
GET    /api/v1/stores/me                  Récupérer ma boutique
PATCH  /api/v1/stores/me                  Mettre à jour ma boutique
PUT    /api/v1/stores/me/logo             Définir le logo (multipart, champ `file`)
GET    /api/v1/stores/me/logo             Logo WebP (ETag, 304 si If-None-Match)
DELETE /api/v1/stores/me/logo             Retirer le logo
```

`phone` (E.164, ex. `+2250700000000`) est imprimé sur les reçus. Le reçu PDF
(`GET /api/v1/sales/{id}/receipt`) affiche aussi le logo et « Vendeur : … »
(nom affiché de l'utilisateur qui a synchronisé la vente, `sales.created_by` ;
absent pour les ventes antérieures).

### Catalogue

```
GET    /api/v1/products                  Lister les produits (paginé)
POST   /api/v1/products                  Créer un produit
GET    /api/v1/products/{id}             Récupérer un produit
PATCH  /api/v1/products/{id}             Mettre à jour un produit
DELETE /api/v1/products/{id}             Soft delete un produit
GET    /api/v1/products/by-barcode/{ean} Recherche par code-barres
PUT    /api/v1/products/{id}/image       Définir l'image (multipart, champ `file`)
GET    /api/v1/products/{id}/image       Image WebP (ETag, 304 si If-None-Match)
DELETE /api/v1/products/{id}/image       Retirer l'image
GET    /api/v1/categories                Lister les catégories actives (par nom)
POST   /api/v1/categories                Créer une catégorie (409 si nom déjà pris)
PATCH  /api/v1/categories/{id}           Renommer une catégorie
DELETE /api/v1/categories/{id}           Soft delete (détache ses produits)
```

Un produit porte au plus une catégorie (`category_id`, nullable). En PATCH et en
synchro, `category_id` absent = inchangé, `null` = retiré ; une catégorie
inconnue de la boutique donne 422 (ADR-0008).

Images (produit, logo) : JPEG, PNG ou WebP, 5 Mo max (413 au-delà, 422 si ce
n'est pas une image). Ré-encodées en WebP sans métadonnées EXIF : 512 px max
pour un produit, 384 px de large pour le logo (imprimante 58 mm). Le binaire ne
passe jamais par la synchro : `image_version` / `logo_version` (SHA-256, null
sans image) servent de clé de cache, et changer d'image bumpe `updated_at`.

### Ventes

```
GET    /api/v1/sales                     Lister les ventes (paginé)
GET    /api/v1/sales/{id}                Détail d'une vente
GET    /api/v1/sales/today/summary       Résumé des ventes du jour
```

Note : `POST /api/v1/sales` existe (idempotent sur l'id de la vente), mais l'app crée ses ventes hors ligne et les envoie uniquement via `/sync/sales`.

### Synchronisation

```
POST   /api/v1/sync/sales                Push événements ventes (batch)
POST   /api/v1/sync/returns              Push retours clients (lots de 50, après les ventes)
PUT    /api/v1/sync/categories           Push état catégorie (à envoyer avant les produits)
PUT    /api/v1/sync/products             Push état produit
GET    /api/v1/sync/changes              Pull des changements depuis un timestamp
```

Ordre de push côté app : ventes, retours et opérations de caisse **dans l'ordre de leur création** (`device_seq`), puis catégories → produits. La caisse s'arrête à sa première entrée non envoyée (pas de 2e ouverture avant la 1re clôture) ; ventes et retours continuent.

**Attribution (Business phase 6a).** Chaque vente, retour et opération de caisse porte, figée à sa création (même hors ligne), une enveloppe `author` : `member_id`, `device_id` (`store_devices.id`), `device_seq` (compteur de l'appareil, table drift `DeviceState`, jamais remis à zéro) et `auth_level` (`server` si le PIN a été vérifié par `POST /auth/operator`, `device` s'il l'a été hors ligne). Absente tant qu'aucun opérateur ni appareil enregistré n'est connu (ancien PIN sans profil). La file part avec le **jeton de l'appareil** (`@Extra(deviceTokenExtra)`), jamais celui de l'opérateur. Un résultat `rejected` (`error_code` : `member_disabled`, `member_not_in_store`, `permission_denied`, `device_mismatch`, `author_device_revoked`, `author_not_seen_on_device`…) n'est jamais renvoyé : l'entrée reste en file au statut `rejected` et le propriétaire la voit dans Réglages › « Opérations refusées ».

**En-têtes de contact (phases 6a, 6b).** Sur `/sync/*`, `/cash-sessions*`, `POST /sales` et `POST /auth/device/refresh` : `X-Device-Seq-Head` (dernière séquence allouée) et `X-Roster-Version` (version des membres appliquée). En réponse, `X-Min-Next-Seq` relève le compteur local (`DeviceContactInterceptor`). Le refresh envoie aussi `app_build` et applique `min_next_seq` et `roster`.

**Membres (phase 7a).** Le delta `roster` (refresh, première page de `/sync/changes`) met à jour le miroir drift `Members` (effacé au changement de compte) : vérificateur de PIN effacé pour un membre désactivé ou dont le PIN a changé ailleurs ; membre de l'appareil désactivé ou PIN changé → session d'opérateur terminée ; rôle changé → permissions relues. La version n'est enregistrée qu'après.

`POST /sync/returns` (ADR-0010) renvoie un résultat par retour : `created`, `already_exists` (renvoi du même UUID), `rejected` avec un `error_code` définitif (`sale_not_found`, `item_not_in_sale`, `quantity_exceeded`, `amount_mismatch`) — à ne pas renvoyer — ou `failed` (erreur inattendue, à renvoyer). Le serveur verrouille la vente, recalcule le montant remboursé et refuse tout écart avec celui de l'app.

`GET /sync/changes` renvoie les phases dans l'ordre catégories → produits →
ventes → retours : une catégorie arrive toujours avant ses produits, une vente
avant ses retours.

### Système

```
GET    /health                           Health check (pas de /api/v1)
GET    /                                 Bienvenue + version
```

## Rate limiting

**Pas encore implémenté** : `fastapi-limiter` est déclaré dans les dépendances du backend mais n'est branché sur aucune route. Limites prévues :

| Endpoint | Limite |
|---|---|
| `/auth/login` | 5 tentatives par minute par IP |
| `/auth/forgot-password` | 3 par heure par IP |
| Autres endpoints authentifiés | 100 par minute par utilisateur |

En cas de dépassement, le serveur renverra `429 Too Many Requests` avec un header `Retry-After` indiquant le nombre de secondes à attendre.

## Client Flutter

Le client HTTP n'est pas généré depuis OpenAPI. Les interfaces Retrofit (`@GET`, `@POST`…) et les DTO (`freezed` + `json_serializable`) sont écrits à la main, puis leur implémentation est générée par `make gen` :

- interfaces : `lib/features/<feature>/data/datasources/*_remote_datasource.dart` et `lib/core/sync/sync_remote_datasource.dart`
- DTO : `lib/core/network/api_models/`

Tout changement de schéma côté API doit être reporté à la main dans le DTO correspondant (montants en `String`).

## Versioning et compatibilité

Pendant le MVP, l'API évolue rapidement. **Chaque déploiement peut casser la compatibilité avec les anciennes versions de l'app Flutter en bêta.** Cette tolérance disparaît après le passage en GA.

Conventions :

- Une minor version Flutter (ex: 1.2.0 → 1.3.0) peut nécessiter un déploiement backend
- Les changements cassants côté API impliquent une migration côté Flutter à pousser via Play Store
- Pour les changements non cassants (nouveau champ optionnel par exemple), pas de problème

## Outils de test manuel

### Avec curl

```bash
# Login
curl -X POST https://api.pos-mobile-ci.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"phone_number":"+2250700000000","password":"TestPassword123"}'

# Lister les produits avec un token
curl https://api.pos-mobile-ci.com/api/v1/products \
  -H "Authorization: Bearer <TOKEN>"
```

### Avec httpie (plus lisible)

```bash
http POST https://api.pos-mobile-ci.com/api/v1/auth/login \
  phone_number=+2250700000000 password=TestPassword123

http GET https://api.pos-mobile-ci.com/api/v1/products \
  Authorization:"Bearer <TOKEN>"
```

### Avec Insomnia / Bruno

Une collection Bruno est fournie dans `tools/bruno/` avec tous les endpoints pré-configurés et les variables d'environnement (local, staging, prod).
