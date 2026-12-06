---
description: Conventions et patterns spécifiques au mobile Flutter
globs:
  - "mobile/**/*.dart"
  - "mobile/pubspec.yaml"
  - "mobile/analysis_options.yaml"
---

# Conventions mobile (Flutter / Dart)

## Architecture feature-first + Clean Architecture allégée

Voir `mobile/lib/features/README.md` pour les détails. **4 couches par feature :**

```
feature_name/
├── domain/       Entités, interfaces repository, usecases (Dart pur, ZÉRO Riverpod/Flutter)
├── data/         Implémentations concrètes (datasources, models, repository impl)
├── providers/    Couche DI : instancie les repos et usecases (exposé au domain)
└── presentation/ UI (pages, widgets, state notifiers consomment providers/)
```

**Règles strictes :**
- `domain` n'importe RIEN (Dart pur)
- `data` importe `domain` uniquement
- `providers/` importe `data` ET `domain` — c'est le SEUL endroit hors data autorisé à connaître data/
- `presentation` importe `domain` et `providers/` — JAMAIS `data` directement
- Une feature peut importer le `domain` (et `providers/`) d'une autre feature, jamais sa `data`

## Conventions Dart

- Single quotes pour les strings (`'hello'`, pas `"hello"`)
- Trailing commas obligatoires (formatage automatique cohérent)
- Pas de `dynamic` (le linter est en `strict-casts` et `strict-raw-types`)
- Pas de `print` : utiliser le package `logger`
- Toute API publique (classe, méthode, getter) doit être documentée (`public_member_api_docs`)

## State management : Riverpod

- Tous les états globaux passent par Riverpod 3+
- Préférer les providers générés via `riverpod_generator` quand c'est possible
- **Deux types de providers, deux emplacements :**
  - **DI providers** (repository, usecase, datasource) → `<feature>/providers/<feature>_di_providers.dart`
  - **UI state providers** (notifiers, asyncValue) → `<feature>/presentation/providers/`
- Pas de `StatefulWidget` avec state local quand un provider serait plus propre

## Persistance locale : drift

- Tables définies dans `mobile/lib/database/app_database.dart`
- Le code généré (`app_database.g.dart`) ne doit JAMAIS être édité à la main
- Après chaque modif des tables, lancer `make gen` (ou avoir `make gen-watch` qui tourne)
- Les montants en FCFA sont stockés en `TextColumn` (préservation précision décimale)

## Montants monétaires (FCFA)

**Règle fondamentale : le type `Decimal` (package `decimal: ^3.0.0`) est le seul type autorisé pour les montants dans la couche domain.**

| Couche | Type | Raison |
|--------|------|--------|
| API DTO (`core/network/api_models/`) | `String` | Sérialisation JSON exacte |
| Drift DB (`database/`) | `TextColumn` → `String` | Pas de type NUMERIC en SQLite, précision décimale |
| Domain entities | `Decimal` | Arithmétique exacte, pas de perte de précision |
| Presentation | `Decimal` (passé au widget) | Reçoit le type domain directement |

**Conversions :**
- API → domain : `Decimal.parse(stringValue)` — dans les mappers uniquement, throw si malformé (fail-fast à la frontière)
- domain → Drift : `decimalValue.toString()` — dans les mappers uniquement
- Drift → domain : `Decimal.parse(stringValue)` — dans les mappers uniquement
- Saisie utilisateur → validation : `Decimal.tryParse(text)` — retourne `null` si invalide (NE PAS utiliser `int.parse`)

**Interdit :**
- `int.parse(montant)` sur un champ monétaire — silencieusement faux sur les prix décimaux
- `double` pour les montants — perte de précision sur les grands entiers FCFA
- `num` comme type de paramètre pour les widgets monétaires

**Calculs :**
- Ligne de panier : `unitPrice * Decimal.fromInt(quantity)` (pas `Decimal.parse(quantity.toString())`)
- Total panier : `items.fold(Decimal.zero, (sum, item) => sum + item.lineTotal)`
- Rendu monnaie : `received - cartTotal` (les deux `Decimal`)

**Affichage (`AmountDisplay`) :**
- Accepte `Decimal amount`
- Formatte via `NumberFormat('#,##0', 'fr_FR').format(amount.toDouble())`
- `toDouble()` est sans perte pour les montants FCFA (entiers < 2^53)

## Sync offline-online

Voir `docs/adr/0003-sync-hybride.md`. Règles :

- **Ventes** : événementiel append-only via `sync_queue`. UUID v4 généré côté client (idempotence).
- **Catalogue** : flag `dirty=true` sur les produits modifiés. Push état complet au backend.
- Pull au démarrage et au retour de connectivité via `GET /sync/changes?since=...`.

## Auth et stockage sécurisé

- JWT (appareil, opérateur) et secret de l'appareil stockés dans `flutter_secure_storage`
- PIN à 6 chiffres par membre (ADR-0012) : vérifié par le serveur en ligne (`POST /auth/operator`, envoyé par TLS, jamais journalisé ni gardé en mémoire), hors ligne par un vérificateur local PBKDF2-HMAC-SHA256 salé (`MemberPinVerifierStorage`, valable pour une `credential_version`)
- Barème : 30 s, 1 min, 5 min, 15 min, 1 h à partir du 5e échec, blocage au 10e ; hors ligne, décompté avec l'horloge monotone (`core/time/monotonic_clock.dart`), jamais avec `DateTime.now()`
- Règles de robustesse : `pin_policy.dart`, copie exacte du serveur ; à modifier ensemble
- Ancien PIN local à 4 chiffres (5 essais puis 5 min) accepté tant que le propriétaire n'a pas de PIN serveur, effacé ensuite

## Impression Bluetooth

- Transport : package `print_bluetooth_thermal` (PAS flutter_blue_plus). Pas d'ADR dédié (l'ADR-0007 porte sur les mouvements de stock).
- Génération des commandes : `esc_pos_utils_plus`
- L'imprimante cible MVP est la Goojprt PT-210 (thermique 58mm ESC/POS, 32 caractères par ligne en monospace)
- Toujours gérer les 3 cas d'échec : imprimante non appairée, connexion perdue, échec d'envoi → proposer à l'utilisateur Réessayer / Plus tard / Pas de reçu

## Reçus : impression, PDF, WhatsApp

- **Action principale selon l'imprimante** : imprimante mémorisée (`PrinterDisconnected(savedMac != null)` ou connectée) → « Imprimer le reçu » ; aucune → « Envoyer par WhatsApp ». Même règle sur la confirmation de vente et le détail d'une vente.
- **PDF** : généré par le serveur → réseau + vente synchronisée (`receiptNumber > 0`).
- **WhatsApp** : reçu en texte (`sales/presentation/receipt_text.dart`), une info par ligne (pas de colonnes : police proportionnelle), `*…*` = gras. Même contenu que le ticket imprimé (`ReceiptFormatter`) : modifier les deux ensemble.
- Ouverture : `whatsapp://send` d'abord (sinon Android demande « Ouvrir avec » navigateur ou WhatsApp), `wa.me` en secours (`core/utils/whatsapp_link.dart`). Encoder le texte avec `Uri.encodeComponent` (espaces en `%20`, pas `+`).
- Numéro du client facultatif ; seuls les mobiles CI (01, 05, 07) sont acceptés. **Hors connexion, WhatsApp ne peut pas ouvrir un numéro** (il le vérifie en ligne) : seul le choix d'un contact enregistré marche, la feuille le signale.
- Vente non synchronisée : reçu « provisoire », sans numéro.


## Génération de code (build_runner)

Packages qui génèrent du code : `drift_dev`, `freezed`, `json_serializable`, `riverpod_generator`, `retrofit_generator`.

Commande : `make gen` (ou `make gen-watch` pour le mode watch).

Les fichiers générés (`*.g.dart`, `*.freezed.dart`) sont exclus de l'analyzer dans `analysis_options.yaml`.

## Tests

- Tests dans `test/` à plat, pas dans une arbo qui mime `lib/`
- Convention de nommage : `<feature>_<chose>_test.dart` (ex: `auth_service_test.dart`)
- Mocker via `mocktail` (pas `mockito` qui demande de la génération de code)

## Performance

- `const` constructors partout où possible (économise le rebuild)
- `ListView.builder` pour les listes longues
- `StreamProvider` pour observer les changements drift en temps réel
