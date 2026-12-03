# TADBIRI — تدبيري

Application mobile de **gestion commerciale** pour commerces et PME (épiceries, vêtements, quincailleries,
électronique, parfumerie, gros et demi-gros). Flutter + SQLite/Drift, **100 % hors ligne**, français et
arabe (LTR/RTL), Android et iOS.

> Le nom du produit est **TADBIRI**. Aucun autre nom ne doit apparaître dans l'application.

---

## État du projet

| Phase | Contenu | État |
|---|---|---|
| 0 — Environnement & architecture | analyse machine, toolchain locale, architecture, modèle de données, ADR | ✅ terminé |
| 1 — Socle applicatif | projet Flutter, thème, localisation fr/ar, navigation, base Drift v1, value objects, tests | ✅ terminé |
| 2 — Onboarding | identité visuelle, licence, configuration commerce, PIN, tableau de bord réel, réglages | ✅ terminé |
| 3 — Catalogue & stock | produits, variantes, catégories, unités, mouvements, alertes, inventaire | ✅ terminé |
| 4 — Opérations | POS, ventes, paiements, achats, clients, fournisseurs, créances | ✅ terminé |
| 5 — Finance | caisse, dépenses, factures/devis/reçus PDF, rapports | ✅ |
| 6 — Sécurité & commercialisation | utilisateurs/permissions, audit, sauvegarde, builds | ✅ fonctionnel |

### Ce qui fonctionne réellement aujourd'hui

- **Démarrage** : ouverture et vérification de la base SQLite avant affichage ; écran d'erreur explicite
  si la base ne s'ouvre pas (aucun démarrage « silencieux » sur des données vides).
- **Parcours de première ouverture** : langue → informations du commerce → création du PIN → activation
  de la licence → tableau de bord. Chaque étape est enregistrée en base dès sa validation.
- **Licence** : jetons signés **Ed25519**, vérifiés hors ligne, avec liaison possible à l'installation et
  date d'expiration. L'identifiant d'installation est affichable et copiable, et le parcours de récupération
  après changement d'appareil est documenté. La clé privée n'est jamais dans l'application
  (`tools/license_tool.dart`).
- **Sécurité locale** : PIN **PBKDF2-HMAC-SHA256** (100 000 itérations, sel par compte), verrouillage
  progressif après 5 échecs (30 s → 15 min), écran de verrouillage au démarrage, changement de PIN,
  comptes administrateur/gérant/caissier/employé et permissions effectives sur la navigation.
- **Administration et traçabilité** : création, modification, désactivation et réinitialisation du PIN
  des utilisateurs, protection du dernier administrateur et journal d'audit consultable/recherchable.
- **Sauvegarde/restauration** : archive `.tdbk` cohérente et vérifiable (manifest, SHA-256, contrôle
  d'intégrité SQLite), copie de sécurité automatique et test réel sauvegarder → modifier → restaurer.
- **Catalogue** : produits avec 4 niveaux de prix, photo, code-barres (avec scan caméra), carton,
  variantes taille/couleur, catégories, unités personnalisées, recherche et filtres rupture/stock faible.
- **Stock** : grand livre de mouvements (entrée, sortie, ajustement, perte) écrit **dans la même
  transaction** que le cache de stock ; inventaire avec clôture générant un mouvement par écart ;
  import CSV avec détection des colonnes par en-tête et aperçu avant import.
- **Noyau des opérations commerciales** : ventes atomiques avec lignes, stock et paiements ; ventes à
  crédit et encaissements ultérieurs ; annulations compensatoires ; commandes, réceptions partielles,
  avances/paiements fournisseurs et CUMP. L'onglet Ventes affiche un historique réel et ouvre un POS
  fonctionnel (recherche nom/code-barres, variantes, panier, quantités, tarifs, client, remise et
  paiement). Les écrans clients, fournisseurs et achats donnent accès aux soldes, historiques,
  commandes, réceptions et règlements réels.
- **Tableau de bord réel** : catalogue, valeur du stock au **CUMP**, chiffre d'affaires, encaissements
  nets, créances, marge brute et dettes fournisseurs — calculés par SQL sur vos données.
- **Langue** : français ⇄ arabe persisté, **RTL complet** (mise en page, icônes directionnelles) et
  polices embarquées (Inter / Noto Sans Arabic). Un nom de produit arabe s'affiche correctement même
  dans une interface française.
- **Base de données v7** : 28 tables, contraintes FK et métier, garde-fou d'immutabilité des ventes,
  index Phase 6 et **migrations v1/v2/v3/v4/v5/v6 → v7 testées** avec conservation des données.
- **Réglages** : commerce (nom, adresse, ICE/RC/IF/patente), langue, sécurité, licence, à propos.
- **Montants et quantités exacts** : `Money` (centimes) et `Quantity` (milli-unités), saisie tolérante
  (virgule, chiffres arabo-indiens), arrondis centralisés.
- **196 tests** : valeurs, base de données, migrations v1/v2/v3/v4/v5/v6→v7, licence (signature falsifiée, contenu
  modifié, expirée, autre appareil), PIN (verrouillage), parcours d'onboarding piloté, catalogue et
  stock, ventes/achats transactionnels et concurrents, CUMP, paiements, historique réel des ventes,
  permissions, administration des comptes, sauvegarde/restauration, localisation (parité FR/AR, RTL)
  et 8 captures de référence.
- **Build Android** : APK debug produit avec succès par la toolchain locale, plugins natifs compris
  (caméra, galerie, sélecteur de fichiers). La signature AAB de production lit des secrets externes
  via `android/key.properties` ; les CI Android et iOS sont préparées dans `.github/workflows/`.

Les modules non développés affichent un état vide **explicite** avec leur phase. Aucun faux chiffre,
aucun bouton inactif présenté comme fonctionnel.

### Captures de référence

Rendues par les tests (polices réelles, sans émulateur) :

| Français | Arabe (RTL) |
|---|---|
| ![Accueil FR](test/goldens/dashboard_fr.png) | ![Accueil AR](test/goldens/dashboard_ar.png) |
| ![Catalogue FR](test/goldens/products_fr.png) | ![Catalogue AR](test/goldens/products_ar.png) |
| ![Plus FR](test/goldens/more_fr.png) | ![Plus AR](test/goldens/more_ar.png) |

| Premier démarrage | Écran de verrouillage |
|---|---|
| ![Assistant](test/goldens/onboarding_fr.png) | ![Verrou](test/goldens/lock_fr.png) |

Régénérer après un changement volontaire de l'interface :
`flutter test --update-goldens test/goldens`


---

## Documentation

- [Environnement](docs/00-environnement.md) — machine, toolchain installée, contraintes réseau/sandbox.
- [Architecture](docs/01-architecture.md) — couches, arborescence, navigation, i18n, transactions.
- [Modèle de données](docs/02-modele-de-donnees.md) — tables, contraintes, index, CUMP, immuabilité.
- [Décisions techniques](docs/03-decisions.md) — 22 ADR motivées.
- [Plan de développement](docs/04-plan.md) — phases et critères de sortie.

---

## Licence (émission d'une clé)

L'application **exige une licence valide** pour être utilisée (aucune période d'essai pour l'instant).
La clé privée qui signe les licences vit dans `.keys/` (ignorée par Git) et **ne doit jamais** être
embarquée dans l'application.

```powershell
# Première fois : générer la paire de clés (puis reporter la clé publique dans
# lib/core/security/license_keys.dart)
dart run tools/license_tool.dart init

# Licence perpétuelle, utilisable sur n'importe quel appareil
dart run tools/license_tool.dart issue --days 0

# Licence liée à une installation précise (identifiant affiché dans
# Réglages > Licence), valable 365 jours
dart run tools/license_tool.dart issue --installation <id> --days 365 --customer "Nom du client"
```

> ⚠️ Régénérer la paire de clés invalide **toutes** les licences déjà émises. Sauvegardez
> `.keys/license_private.key` hors du dépôt (gestionnaire de secrets, sauvegarde chiffrée).

---

## Toolchain locale (sans installation système)

Le SDK n'est **pas** installé dans Windows : tout vit dans `.toolchain/` (ignoré par Git, ~12 Go après
le premier build Android).

```powershell
# 1. Récupérer les archives (Flutter, JDK 21, MinGit, cmdline-tools Android)
python .\tools\download_toolchain.py

# 2. Extraire et configurer
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\setup_toolchain.ps1

# 3. Activer l'environnement dans le terminal courant
. .\tools\env.ps1
```

> Sur cette machine, `pwsh` (PowerShell 7) n'est pas installé : utiliser **Windows PowerShell 5.1**
> (`powershell`), avec `-ExecutionPolicy Bypass` car les scripts `.ps1` ne sont pas signés.

`tools/env.ps1` positionne `FLUTTER_ROOT`, `JAVA_HOME`, `ANDROID_SDK_ROOT`, `PUB_CACHE`,
`GRADLE_USER_HOME`, `TMP` et les dossiers de configuration utilisateur dans `.toolchain/` : rien n'est
écrit dans le profil Windows, et la désinstallation consiste à supprimer le dossier.

### Versions épinglées

| Composant | Version |
|---|---|
| Flutter | 3.47.9 (stable) — Dart 3.13.7 |
| JDK | Temurin 21.0.13 LTS |
| Android SDK | Platform 35 + 36, Build-Tools 36.0.0, Platform-Tools, NDK 28.2, CMake 3.22.1 |
| Git | MinGit 2.56.0 |

### Dépendances applicatives (vérifiées sur pub.dev le 05/11/2026)

`flutter_riverpod` 3.4.3 · `go_router` 18.1.3 · `drift` 2.35.3 · `drift_flutter` 0.3.1 ·
`sqlite3` 3.9.0 · `intl` 0.20.3 · `uuid` 4.6.0 · `logging` 1.3.0 · `cryptography` 2.9.0 ·
`image_picker` 1.2.4 · `mobile_scanner` 7.5.0 · `file_picker` 13.3.2 · `csv` 8.0.0

> Les API de `csv` 8 et `file_picker` 13 ont changé (`Csv().decode`, `FilePicker.pickFiles` statique,
> `PlatformFile.readAsBytes`) : le code est aligné sur ces versions, pas sur les anciennes.


> `sqlite3_flutter_libs` n'est **pas** ajouté : le paquet est en fin de vie (`0.6.0+eol`) et
> `sqlite3` 3.x embarque désormais les bibliothèques natives (ADR-03). Le build Android télécharge
> automatiquement le NDK et CMake pour compiler SQLite.

### Identité des applications

| Plateforme | Valeur |
|---|---|
| Android | `applicationId` **ma.tadbiri.app** · label **TADBIRI** · minSdk 24 (Android 7.0) · targetSdk 36 |
| iOS | bundle **ma.tadbiri.app** · `CFBundleDisplayName` **TADBIRI** |

> L'identifiant d'application ne doit plus changer après la première publication sur les stores :
> un changement crée une nouvelle application aux yeux de Google/Apple.

---

## Commandes utiles

```powershell
. .\tools\env.ps1        # à faire dans chaque nouveau terminal

flutter analyze
flutter test
flutter test --update-goldens test/goldens     # régénérer les captures
dart run build_runner build                    # régénérer le code Drift
flutter run -d <device>                        # appareil Android connecté en USB
flutter build apk --debug

# Après une migration de schéma
dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/generated_migrations/

# Marque (icônes + splash) depuis tools/brand/logo_source.png
python tools/generate_brand_assets.py
```

---

## Structure du code

Voir [docs/01-architecture.md](docs/01-architecture.md). Résumé :

```
lib/core        thème, base de données (Drift), localisation, navigation, valeurs (Money/Quantity), erreurs
lib/shared      widgets réutilisables, services transverses (PDF, export, sauvegarde, licence)
lib/features    un dossier par module métier (data / domain / presentation)
assets/fonts    Inter (latin) + Noto Sans Arabic, embarquées — licences OFL jointes
docs/           architecture, modèle de données, décisions, plan
tools/          scripts de toolchain
test/           tests unitaires, base de données, localisation, captures de référence
```

---

## Contraintes connues

1. **iOS** : compiler/signer exige macOS + Xcode. Le code reste 100 % commun ; les builds iOS se feront
   sur un Mac ou en CI macOS (Codemagic, GitHub Actions `macos-latest`).
2. **Cible Windows retirée** : les symlinks de plugins Windows nécessitent le « mode développeur »
   Windows (droits admin). L'interface se vérifie aujourd'hui par les captures de référence et les tests.
3. **Réseau local** : le TLS de PowerShell/curl est cassé sur cette machine (Schannel) ; les
   téléchargements passent par Python. Flutter utilise son propre TLS et n'est pas affecté.
