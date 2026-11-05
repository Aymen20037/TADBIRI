# TADBIRI — تدبيري

Application mobile de **gestion commerciale** pour commerces et PME (épiceries, vêtements, quincailleries,
électronique, parfumerie, gros et demi-gros). Flutter + SQLite/Drift, **100 % hors ligne**, français et
arabe (LTR/RTL), Android et iOS.

> Le nom du produit est **TADBIRI**. Aucun autre nom ne doit apparaître dans l'application.

---

## État du projet

| Phase | Contenu | État |
|---|---|---|
| 0 — Environnement & architecture | analyse machine, toolchain locale, architecture, modèle de données, 18 ADR | ✅ terminé |
| 1 — Socle applicatif | projet Flutter, thème, localisation fr/ar, navigation, base Drift v1, value objects, tests | ✅ terminé |
| 2 — Onboarding | démarrage, licence, configuration commerce, PIN, tableau de bord | ⏳ à valider |
| 3 — Catalogue & stock | produits, variantes, catégories, unités, mouvements, alertes, inventaire | ⏳ |
| 4 — Opérations | POS, ventes, paiements, achats, clients, fournisseurs, créances | ⏳ |
| 5 — Finance | caisse, dépenses, factures/devis/reçus PDF, rapports | ⏳ |
| 6 — Sécurité & commercialisation | utilisateurs/permissions, audit, sauvegarde, licence, builds | ⏳ |

### Ce qui fonctionne réellement aujourd'hui

- **Démarrage** : ouverture et vérification de la base SQLite avant affichage ; écran d'erreur explicite
  si la base ne s'ouvre pas (aucun démarrage « silencieux » sur des données vides).
- **Langue** : français ⇄ arabe, persisté en base, avec **RTL complet** (mise en page, icônes
  directionnelles) et polices embarquées (Inter / Noto Sans Arabic).
- **Navigation** : 5 onglets (Accueil, Ventes, Produits, Stock, Plus) + menu secondaire.
- **Base de données v1** : 10 tables (unités, catégories, TVA, modes de paiement, catégories de dépenses,
  numérotation, paramètres du commerce, clé/valeur, produits, variantes), contraintes FK actives,
  index uniques partiels sur codes-barres, données de référence (unités, TVA 20 %, modes de paiement).
- **Montants et quantités exacts** : `Money` (centimes) et `Quantity` (milli-unités), saisie tolérante
  (virgule, chiffres arabo-indiens), arrondis centralisés.
- **39 tests** : 35 tests de valeurs, de base de données (intégrité référentielle, cascade) et de
  localisation (parité FR/AR, RTL) + 4 captures de référence.
- **Build Android** : APK debug produit avec succès par la toolchain locale.

Les modules non développés affichent un état vide **explicite** avec leur phase. Aucun faux chiffre,
aucun bouton inactif présenté comme fonctionnel.

### Captures de référence

Rendues par les tests (polices réelles, sans émulateur) :

| Français | Arabe (RTL) |
|---|---|
| ![Accueil FR](test/goldens/dashboard_fr.png) | ![Accueil AR](test/goldens/dashboard_ar.png) |
| ![Plus FR](test/goldens/more_fr.png) | ![Plus AR](test/goldens/more_ar.png) |

Régénérer après un changement volontaire de l'interface :
`flutter test --update-goldens test/goldens`

---

## Documentation

- [Environnement](docs/00-environnement.md) — machine, toolchain installée, contraintes réseau/sandbox.
- [Architecture](docs/01-architecture.md) — couches, arborescence, navigation, i18n, transactions.
- [Modèle de données](docs/02-modele-de-donnees.md) — tables, contraintes, index, CUMP, immuabilité.
- [Décisions techniques](docs/03-decisions.md) — 18 ADR motivées.
- [Plan de développement](docs/04-plan.md) — phases et critères de sortie.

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
`sqlite3` 3.9.0 · `intl` 0.20.3 · `uuid` 4.6.0 · `logging` 1.3.0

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
