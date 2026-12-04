# TADBIRI License Manager — guide administrateur (CLI Dart)

**Version :** premier incrément, 2026-12-04 (ADR-26)
**Outil :** `tools/license_manager.dart` — ligne de commande Dart, base
administrative SQLite séparée (`tadbiri-admin.db`, jamais versionnée).

## 1. Principe

Le License Manager est l'outil administratif de TADBIRI. Il ne fait pas
partie de l'application vendue aux commerçants : il tourne sur le PC de
l'administrateur, hors ligne, et détient la clé privée de signature des
licences (`.keys/license_private.key`).

Règles commerciales (offre unique) :

- Prix actuel : **400 DH** (MAD par défaut), configurable, avec historique.
- Le prix réellement payé est **figé dans chaque commande** : changer le
  prix actuel ne modifie jamais les commandes déjà enregistrées.
- Prix exceptionnel possible uniquement au niveau de la commande.
- Licence permanente, 1 appareil / 1 commerce, mises à jour 12 mois,
  assistance initiale 7 jours (dates calculées à la commande).
- Paiements enregistrés manuellement ; aucune donnée bancaire stockée
  (jamais de numéro de carte).

> ⚠️ Ne pas émettre de licence commerciale avant d'avoir resynchronisé le
> dépôt Windows sur l'historique purgé (rotation de clé du 2026-12-03) :
> GitHub héberge toujours l'ancienne clé compromise tant que le force-push
> n'a pas été fait. Les licences émises avant cela sont des licences de test.

## 2. Installation (première utilisation)

```powershell
cd C:\Users\DELL\Downloads\TADBIRI
dart run tools/license_manager.dart init
```

`init` crée la base administrative (prix initial 400 DH) puis demande la
création du premier administrateur (nom d'utilisateur, mot de passe de
8 caractères minimum, confirmé). Le mot de passe est hashé (PBKDF2,
100 000 itérations) : il n'est jamais stocké en clair.

Puis, à chaque session de travail :

```powershell
dart run tools/license_manager.dart login
```

La session est valable 8 h. `logout` la ferme. Après 5 mots de passe
incorrects, le compte est verrouillé 30 s, puis le délai double à chaque
échec supplémentaire (plafonné à 15 min).

Par défaut, la base est `tadbiri-admin.db` dans le répertoire courant.
Utiliser `--db <chemin>` après la commande pour une autre base, par
exemple une base de test.

## 3. Commandes

### Tableau de bord

```powershell
dart run tools/license_manager.dart dashboard
```

Affiche : clients, commandes, licences émises, chiffre d'affaires
enregistré (commandes payées uniquement), commandes payées / en attente,
licences actives / transférées, assistances en cours / terminées.

### Prix

```powershell
# Consulter le prix actuel et l'historique
dart run tools/license_manager.dart price

# Modifier le prix (400 -> 450 DH, à compter d'aujourd'hui)
dart run tools/license_manager.dart price --set 450

# Modifier avec une date d'application future
dart run tools/license_manager.dart price --set 450 --effective-from 2027-01-01
```

### Clients

```powershell
dart run tools/license_manager.dart customer add --name "Fatima Zahra" --business "Epicerie Al Baraka" --city "Casablanca" --phone "0661000000" [--address "..."] [--notes "..."]
dart run tools/license_manager.dart customer list
dart run tools/license_manager.dart customer show <id>
```

### Commandes

```powershell
# Créer une commande au prix actuel (400 DH), en attente de paiement
dart run tools/license_manager.dart order add --customer <id>

# Prix exceptionnel pour cette commande uniquement (le prix actuel ne change pas)
dart run tools/license_manager.dart order add --customer <id> --price 350

# Commande déjà payée, mode de paiement en information seulement
dart run tools/license_manager.dart order add --customer <id> --payment-status paid --payment-method especes

dart run tools/license_manager.dart order list
dart run tools/license_manager.dart order show TDB-2026-0001
dart run tools/license_manager.dart order pay TDB-2026-0001 --payment-method virement
```

Chaque commande calcule : mises à jour = date d'achat + 12 mois,
assistance = date de début + 7 jours.

### Licences

```powershell
# Émettre une licence v2 pour une commande, liée à un appareil
dart run tools/license_manager.dart license issue --order TDB-2026-0001 --installation <identifiant-installation>

# Écrire le jeton dans un fichier .tdbl (texte contenant le jeton) à envoyer au client
dart run tools/license_manager.dart license issue --order TDB-2026-0001 --installation <id> --out licence.tdbl

dart run tools/license_manager.dart license list
dart run tools/license_manager.dart license show <licenseId>
dart run tools/license_manager.dart license verify --key <jeton> [--installation <id>]
```

Une commande ne peut avoir qu'une seule licence active. Le jeton complet
n'est jamais stocké dans la base : seule une version masquée est
conservée, ainsi que les champs de la licence.

### Transfert d'appareil

```powershell
dart run tools/license_manager.dart transfer --license <licenseId> --new-installation <nouvel-id> [--reason "Téléphone remplacé"] [--out licence.tdbl]
```

Vérifie la licence existante, libère l'ancien appareil, génère une
nouvelle licence pour le nouvel appareil et conserve l'historique
(`license show` l'affiche). En mode hors ligne, il n'y a pas de
révocation distante : l'ancienne licence est simplement marquée
`transferred` dans le suivi.

### Export CSV

```powershell
dart run tools/license_manager.dart export --type customers --out clients.csv
dart run tools/license_manager.dart export --type orders --out commandes.csv
dart run tools/license_manager.dart export --type licenses --out licences.csv
```

### Sauvegarde et restauration

```powershell
dart run tools/license_manager.dart backup --out sauvegarde-2026-12-04.db
dart run tools/license_manager.dart restore --from sauvegarde-2026-12-04.db
```

La restauration demande confirmation (ou `--force yes`). Elle contrôle
l'intégrité de la sauvegarde et vérifie que c'est bien une base
administrative avant de remplacer la base actuelle.

### Versions de l'application

```powershell
dart run tools/license_manager.dart release add --version 0.1.0 --build 2 --type release [--apk-path build/app-release.apk]
dart run tools/license_manager.dart release list
```

### Administrateurs

```powershell
dart run tools/license_manager.dart admin create [--username <nom>]
dart run tools/license_manager.dart admin list
```

## 4. Base administrative

Fichier `tadbiri-admin.db` (SQLite), 9 tables :

| Table | Contenu |
|---|---|
| CUSTOMERS | Clients : nom, commerce, ville, téléphone, adresse, notes |
| ORDERS | Commandes : numéro, client, prix payé figé, devise, statut, mode de paiement, dates de mises à jour et d'assistance |
| LICENSES | Licences émises : champs v2, jeton masqué, statut (`active` / `transferred`) |
| DEVICES | Appareils liés aux licences (`current` / `released`) |
| LICENSE_TRANSFERS | Historique des transferts d'appareil |
| LICENSE_EVENTS | Journal des actions (émission, transfert, prix, paiement) — sans jeton complet |
| APP_RELEASES | Versions de l'application suivies |
| ADMIN_USERS | Administrateurs (hash PBKDF2, sel, échecs, verrouillage) |
| PRICING_HISTORY | Historique des prix (prix, devise, date d'application) |

## 5. Sécurité

- La clé privée de signature reste dans `.keys/license_private.key`,
  jamais dans Git, jamais dans un journal, jamais dans un export.
- Les mots de passe administrateurs sont hashés, jamais en clair.
- La base administrative, ses sauvegardes (`.db`), les sessions
  (`.db.session`) et les fichiers `.tdbl` sont ignorés par Git
  (voir `.gitignore`).
- Sauvegarder la base administrative régulièrement (`backup`) et
  conserver la clé privée hors dépôt (gestionnaire de secrets /
  sauvegarde chiffrée), comme le recommande déjà le README.

## 6. Limites connues (premier incrément)

- Interface en ligne de commande uniquement ; une interface Flutter
  Desktop pourra être ajoutée plus tard sur la même base.
- Le mot de passe tapé reste visible à l'écran pendant la saisie sous
  Windows (pas de masquage dans ce terminal).
- L'authentification est mono-rôle (administrateur) ; pas de rôles
  différenciés pour l'instant.
- L'import `.tdbl` et le QR code côté client arrivent dans l'incrément
  suivant (activation hors ligne).
