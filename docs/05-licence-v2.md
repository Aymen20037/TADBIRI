# TADBIRI — Format de licence v2 (commercial)

**Date :** 2026-12-03 — **Décision :** ADR-25 (`docs/03-decisions.md`)
**Statut :** implémenté dans le clone, non vérifié par `flutter test` ici
(Flutter absent de cette machine — validation sur le PC Windows d'Aymen).

## 1. Règles commerciales

- Offre unique : produit `TADBIRI`, pays `MA`, 1 appareil, 1 commerce.
- Prix de lancement 400 DH configurable : **pas un champ de la licence**.
  Le prix vit dans le License Manager (table `PRICING_HISTORY`, incrément
  suivant) ; la licence ne porte que le droit d'utilisation.
- Licence permanente, mises à jour 12 mois, assistance initiale 7 jours.
  Ces trois durées sont séparées (voir §3).

## 2. Format du jeton (inchangé dans son principe)

```
TDB1.<payload base64url sans padding>.<signature Ed25519 base64url sans padding>
```

La signature porte toujours sur le **texte** du segment payload. La clé
privée reste hors application ; seule la clé publique est embarquée.

### Champs v1 -> v2

| Champ v2 (camelCase) | v1 | Rôle |
|---|---|---|
| `v` | `v` (= 1) | Version du format, conservée pour compatibilité |
| `schemaVersion` | absent | Nom explicite de la version du format (= `v` en v2) |
| `licenseId` | `licenseId` | Identifiant unique de la licence |
| `edition` | `edition` | `standard` (défaut) |
| `product` | absent (supposé `TADBIRI`) | Produit unique |
| `country` | absent (supposé `MA`) | Pays de la licence |
| `licenseType` | absent (déduit de `expiresAt`) | `permanent` ou `limited` |
| `maxDevices` | absent (supposé 1) | Nombre maximal d'appareils |
| `productVersion` | `productVersion` | Version achetée (`0.1.x` par défaut) |
| `issuedAt` | `issuedAt` | Date d'émission (ms UTC) |
| `purchasedAt` | absent (= `issuedAt`) | Date d'achat, fait courir les 12 mois |
| `updatesUntil` | absent | Fin des mises à jour (`purchasedAt` + 12 mois) |
| `appVersionMin` / `appVersionMax` | absent | Plage de versions compatibles (`x` = joker) |
| `keyId` | absent | Identifiant de la clé de signature |
| `expiresAt` | `expiresAt` | Null = perpétuelle ; sinon licence limitée |
| `customer` | `customer` | Nom libre du client |
| `installationId` | `installationId` | Appareil lié (si fourni) |

### Compatibilité

- Le vérificateur (`LicenseVerifier`) accepte `v` / `schemaVersion` 1 **et** 2.
- Une licence v1 est lue avec les valeurs dérivées : produit `TADBIRI`,
  pays `MA`, type `permanent` si `expiresAt` est nul sinon `limited`,
  1 appareil, `purchasedAt` = `issuedAt`, pas de `updatesUntil`, pas de
  `keyId`, `appVersionMax` = `productVersion`.
- L'outil `tools/license_tool.dart` n'émet plus que du v2.
- Une licence v2 signée avec une autre clé, ou modifiée après signature,
  est rejetée (`badSignature`), comme en v1.

### Identifiant de clé

`keyId` = `key-20261203` pour la clé en service depuis la rotation d'urgence
du 2026-12-03. Il permet, lors d'une future rotation, de distinguer les
licences signées par l'ancienne clé de celles signées par la nouvelle, au
lieu d'invalider toutes les licences d'un coup (limite du format v1).

## 3. Séparation des trois droits

| Droit | Source | Effet à l'expiration |
|---|---|---|
| Utilisation | `licenseType` = `permanent`, `expiresAt` nul | — (jamais de blocage) |
| Mises à jour | `updatesUntil` | L'application installée continue de fonctionner normalement ; l'état de licence signale `updatesExpired` et Réglages > Licence l'affiche |
| Assistance (7 jours) | **Hors licence** : suivi commercial dans le License Manager | Aucune promesse automatique ensuite, aucune fonctionnalité bloquée |

Seul un `expiresAt` explicite d'une licence **limitée** (`licenseType`
`limited`, émise avec `--days N > 0`) rend la licence inutilisable
(`LicenseFailureReason.expired`). L'outil émet par défaut une licence
perpétuelle (`--days 0`) : le défaut précédent (3650 jours, qui bloquait
l'application au bout de ~10 ans) est corrigé.

Le contrôle de compatibilité de version (`appVersionMin` / `appVersionMax`)
ne s'applique que quand la version de l'application en cours est fournie
au vérificateur (`LicenseVerifier(appVersion: ...)` ou
`license_tool.dart verify --app-version ...`). Sans version fournie, aucun
contrôle n'est fait.

## 4. Base locale (schéma v8)

Migration additive v7 -> v8 (`_migrateV7ToV8`) : 10 nouvelles colonnes sur
`licenses` (`schema_version`, `product`, `country`, `license_type`,
`max_devices`, `purchased_at`, `updates_until`, `app_version_min`,
`app_version_max`, `key_id`), toutes avec valeur par défaut ou NULL.
Aucune colonne existante n'est modifiée ni supprimée ; une licence v1
enregistrée est conservée telle quelle. Voir
`test/database/migration_test.dart` (migration v7 -> v8 avec une licence
v1 conservée).

## 5. Outil `tools/license_tool.dart`

```
dart run tools/license_tool.dart issue
  # v2 perpetuelle, mises a jour 12 mois, keyId key-20261203

dart run tools/license_tool.dart issue --installation <id> --customer "Nom"
dart run tools/license_tool.dart issue --days 365        # licence limitee explicite
dart run tools/license_tool.dart issue --updates-months 0  # sans date de fin de mises a jour
dart run tools/license_tool.dart issue --purchased-at 2026-12-03
dart run tools/license_tool.dart verify --key <jeton> [--app-version 0.1.0]
```

`verify` affiche le format, le type, la date d'achat, la fin des mises à
jour (en cours / terminées), la plage de versions et le `keyId`.

## 6. Ce qui n'est PAS dans ce format

- **Le prix** (400 DH configurable) : il appartient au License Manager.
- **L'assistance 7 jours** : suivi commercial uniquement, jamais un champ
  de validation de licence.
- **Le transfert d'appareil** : procédure administrative (incrément
  suivant, avec le License Manager) ; la licence v2 ne change rien au
  mécanisme de liaison à un appareil.
- **L'import de fichier `.tdbl` et le QR code** : implémentés (ADR-27,
  `docs/07-activation-client.md`).
