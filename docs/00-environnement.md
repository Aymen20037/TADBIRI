# TADBIRI — Rapport d'environnement (Phase 1, étape 1)

Date de l'analyse : 5 novembre 2026
Machine : Windows 11 (build `10.0.26200`)
Dossier de travail : `C:\Users\DELL\Downloads\TADBIRI`
Utilisateur Windows : `DELL`

---

## 1. Contenu du dossier de travail avant démarrage

Le dossier `TADBIRI` était **entièrement vide** (aucun fichier, aucun fichier caché, aucun dépôt Git).

Conséquence : **aucun risque d'écrasement**. Aucun projet Flutter antérieur n'existe sur cette machine
(aucun `~/.pub-cache`, aucun `~/.gradle`, aucun `~/.android`).

---

## 2. Outils présents

| Outil | État | Version |
|---|---|---|
| Python | Présent | 3.13.14 (`%LOCALAPPDATA%\Programs\Python\Python313`) |
| .NET SDK | Présent | 10.0.401 |
| VS Code | Présent | binaire dans le `PATH`, **aucune extension Flutter/Dart** |
| WinRAR | Présent | extraction d'archives |
| `winget` | Présent | sources non interrogeables (voir §4) |
| `tar` (bsdtar) | Présent | 3.8.8 — utilisé pour extraire les ZIP |

## 3. Outils **absents** (bloquants pour Flutter)

| Outil | État | Impact |
|---|---|---|
| **Flutter SDK** | Absent | impossible de créer/compiler le projet |
| **Dart SDK** | Absent | idem |
| **Git** | Absent | pas de versionnement, pas de `flutter upgrade` |
| **JDK (Java)** | Absent | indispensable pour Gradle → APK Android |
| **Android SDK** | Absent | indispensable pour compiler Android |
| Android Studio | Absent | ni SDK manager, ni émulateur |
| Node.js | Absent | non requis pour ce projet |

Aucune trace d'installation partielle : `C:\flutter`, `C:\src\flutter`, `%LOCALAPPDATA%\Android\Sdk`
sont inexistants, et `JAVA_HOME` / `ANDROID_HOME` / `FLUTTER_ROOT` sont vides.

## 4. Réseau et téléchargements

Situation inhabituelle mais contournée :

- Les requêtes HTTPS via **PowerShell** (`Invoke-WebRequest`) et **curl.exe** échouent
  (`SEC_E_NO_CREDENTIALS` / connexion fermée). C'est une limite de la pile TLS Schannel
  dans cet environnement, **pas** une absence d'Internet.
- La pile TLS de **Python fonctionne parfaitement** (HTTP 200 sur `pub.dev`).
- DNS et TCP/443 fonctionnent (`pub.dev` → `34.36.0.14`, port ouvert).
- Aucun proxy configuré (`netsh winhttp show proxy` : accès direct).

Points de téléchargement vérifiés (HTTP 206, `Content-Range` valide) :

| Ressource | Taille |
|---|---|
| `flutter_windows_3.47.9-stable.zip` | 1 939 451 626 octets (~1,85 Go) |
| `commandlinetools-win-13114758_latest.zip` | 143 Mo |
| Temurin JDK 21 (Windows x64) | 205 Mo |
| MinGit 2.56.0.4 (64-bit) | ~50 Mo |

Débit mesuré : **1,4 Mo/s** ⇒ Flutter seul ≈ 20–22 min.
Espace disque : **239 Go libres** sur 476 Go ⇒ largement suffisant (toolchain ≈ 8–9 Go).

> Conséquence technique importante : `flutter pub get` utilise la pile TLS **de Dart** (BoringSSL
> embarqué), pas Schannel. Les téléchargements de packages devraient donc fonctionner normalement.
> À confirmer dès la première exécution de `flutter pub get`.

## 5. Contrainte iOS — à connaître avant de s'engager

Compiler et signer une application **iOS nécessite macOS + Xcode**. C'est une contrainte d'Apple,
pas un choix technique : elle ne peut pas être contournée sur cette machine Windows.

Stratégie retenue :

1. Développer Android et iOS dans **la même base de code** Flutter (c'est le cas).
2. Générer dès maintenant le dossier `ios/` (possible sous Windows) pour garder le projet complet.
3. Tester iOS plus tard, soit sur un Mac, soit via une CI macOS (Codemagic, GitHub Actions `macos-latest`).
4. Ne jamais introduire de dépendance incompatible iOS ; le code Dart reste 100 % commun.

## 6. Décision d'installation retenue

Option validée : **toolchain isolée dans le dossier projet**, sous `.toolchain/`, **ignorée par Git**.

Avantages : aucune permission administrateur, réversible par simple suppression du dossier, ne pollue
pas `C:\Program Files`, et reste compatible avec les restrictions d'écriture de l'environnement.

```
TADBIRI/
  .toolchain/
    flutter/            <- SDK Flutter 3.47.9 (Dart 3.13.7 inclus)
    git/                <- MinGit (git.exe)
    jdk/                <- Temurin JDK 21 (Gradle)
    android-sdk/        <- cmdline-tools + platform-tools + platform + build-tools
    downloads/          <- archives téléchargées (supprimables après installation)
  tools/
    download_toolchain.py
    setup_toolchain.ps1    <- extraction + configuration + env
    env.ps1                <- active la toolchain dans un terminal
```

## 7. Risques identifiés

| Risque | Gravité | Mitigation |
|---|---|---|
| Kaspersky installé — peut bloquer/ralentir la compilation Gradle | Moyenne | Ajouter des exclusions sur `.toolchain`, `.gradle`, `build/` si erreurs |
| Débit réseau ~1,4 Mo/s | Faible | Téléchargements en arrière-plan, extraction locale |
| Pas de Mac → iOS non testable localement | Élevée (produit) | Base commune + CI macOS au moment de la mise en vente |
| Emulateur Android absent et lourd (~8 Go) | Moyenne | Tester sur téléphone réel via USB (`adb`), émulateur en option |
| SQLite natif en tests Windows | Moyenne | `sqlite3` 3.x (native assets) ; à valider au premier test Drift |

## 8. Ce qui n'a **pas** été fait volontairement

- Aucun fichier du projet n'a été créé puis supprimé ; le dossier reste vierge de code métier.
- Aucun réglage système (variables d'environnement globales) n'a été modifié : la toolchain
  s'active par script local (`tools/env.ps1`).
- Aucune dépendance n'a été ajoutée avant validation de l'architecture.

---

## 9. Installation effectivement réalisée

| Composant | Version installée | Emplacement | Taille |
|---|---|---|---|
| Flutter SDK | **3.47.9** stable (Dart **3.13.7**, DevTools 2.60.0) | `.toolchain/flutter` | ~3,4 Go |
| JDK | **Temurin 21.0.13+9** LTS | `.toolchain/jdk` | 340 Mo |
| Git | **MinGit 2.56.0.windows.4** | `.toolchain/git` | 60 Mo |
| Android SDK | platform-tools, **Platform 36**, **Build-Tools 36.0.0**, cmdline-tools | `.toolchain/android-sdk` | 412 Mo |
| Cache pub | — | `.toolchain/pub-cache` | ~200 Mo |
| Cache Gradle | — | `.toolchain/gradle` | ~1 Go |
| Archives | — | `.toolchain/downloads` | 2,2 Go (supprimables) |

Total `.toolchain` : environ **6,5 Go** (dont 2,2 Go d'archives réutilisables pour une réinstallation).

Tous les caches (`PUB_CACHE`, `GRADLE_USER_HOME`, `ANDROID_USER_HOME`, `TMP`, `APPDATA`, `LOCALAPPDATA`,
`HOME`) sont redirigés dans `.toolchain/` par `tools/env.ps1` : **rien n'est écrit dans le profil Windows**.

---

## 10. Contraintes d'environnement découvertes (et solutions appliquées)

Ces points ont coûté du temps ; ils sont documentés pour ne pas les redécouvrir.

1. **Le bac à sable DSH bloque les sous-processus Dart.**
   Toute commande `flutter` ou `dart` échoue avec
   `ProcessException: Accès refusé (process_win.cc:744)` : l'outillage Flutter lance `git`, `pub`,
   Gradle via des pipes, interdits par le bac à sable. **Solution** : exécuter les commandes Flutter hors
   bac à sable (approbation ponctuelle). Ce n'est pas une limite de Flutter : dans un terminal Windows
   normal, tout fonctionne.
2. **`pwsh` n'existe pas** sur cette machine : c'est **Windows PowerShell 5.1**.
   Utiliser `powershell -NoProfile -ExecutionPolicy Bypass -File ...` (la politique d'exécution bloque
   sinon les scripts `.ps1`).
3. **Mode développeur Windows absent** → Flutter ne peut pas créer les symlinks de plugins Windows
   (`Building with plugins requires symlink support`). La cible `windows/` a donc été retirée :
   TADBIRI cible Android et iOS. Pour tester l'interface sur PC, il faudrait activer le mode développeur
   Windows (paramètres → « Mode développeur »), opération nécessitant les droits administrateur.
4. **`TEMP` non inscriptible pour pub** (`Creation of temporary directory failed`) : `env.ps1` redirige
   `TMP`/`TEMP` vers `.toolchain/tmp`.
5. **TLS Schannel cassé** (PowerShell/curl) mais **Python OK** : tous les téléchargements passent par
   `tools/download_toolchain.py`.
6. **Coupures réseau/DNS périodiques** (toutes les ~10-12 min) : le téléchargeur reprend via HTTP Range
   et réessaie jusqu'à 80 fois. Flutter a dû être repris 3 fois.
7. **Pas de macOS** → compilation iOS impossible localement (voir §5).

---

## 11. Commandes validées sur cette machine

| Commande | Résultat |
|---|---|
| `flutter --version` | Flutter 3.47.9 / Dart 3.13.7 |
| `flutter pub get` | 103 dépendances résolues |
| `flutter gen-l10n` | génération fr/ar OK |
| `dart run build_runner build` | 35 sorties générées (Drift + DAO) |
| `flutter analyze` | **0 problème** |
| `flutter test` | **35 tests réussis** |
| `flutter test --update-goldens` | 4 captures de référence générées |
| `flutter build apk --debug` | voir §12 |

---

## 12. Build Android de bout en bout

**Résultat : `build/app/outputs/flutter-apk/app-debug.apk` produit avec succès** (164,7 Mo, APK debug
multi-ABI) en **1709 s** lors du tout premier build.

Ce premier build a téléchargé automatiquement, via le SDK manager piloté par Gradle :

| Composant | Version | Raison |
|---|---|---|
| Android Platform 35 | revision 2 | `compileSdk` du projet Flutter |
| NDK | 28.2.13676358 | compilation native de SQLite (`sqlite3` 3.x, native assets) |
| CMake | 3.22.1 | idem |

Conséquence : `.toolchain` est passé de 6,5 Go à **12,2 Go** après le premier build.

Les builds suivants sont beaucoup plus rapides (plus rien à télécharger). Si le disque devient juste,
`.toolchain/downloads` (2,2 Go d'archives) peut être supprimé sans impact.
