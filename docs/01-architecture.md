# TADBIRI — Architecture technique (Phase 1, étape 2)

> Cible : application de gestion commerciale **offline-first**, Android + iOS, français + arabe.
> Ce document est la référence de structure. Toute déviation doit être justifiée dans `03-decisions.md`.

---

## 1. Principes directeurs

1. **La base SQLite locale est la source de vérité.** Aucun module du quotidien ne dépend du réseau.
2. **Séparation stricte des couches.** Un widget n'accède jamais directement à la base : il lit un
   provider qui appelle un service/repository, qui passe par un DAO Drift.
3. **Une transaction = une opération métier complète.** Une vente validée écrit vente + lignes +
   mouvements de stock + paiement + mouvement de caisse dans **une seule** transaction SQLite.
4. **L'historique est immuable.** On annule/compense, on ne supprime pas une transaction validée.
5. **Aucun nombre flottant pour l'argent.** Montants en centimes (`int`), quantités en milli-unités (`int`).
6. **Tout est localisé dès le départ** (fr/ar) et doit fonctionner en RTL.
7. **Testabilité** : base de données en mémoire pour les tests, services injectés par Riverpod.

---

## 2. Couches et sens des dépendances

```
presentation (screens, widgets)
      │ lit
      ▼
application (providers Riverpod : état, actions)
      │ appelle
      ▼
domain (services métier, entités, règles, value objects)
      │ utilise
      ▼
data (repositories, DAOs Drift, mappers)
      │
      ▼
database (SQLite / Drift)
```

Règles concrètes :

- `presentation` → **uniquement** `application` + `shared/widgets` + `core/theme`.
- `application` → `domain` (+ providers d'infrastructure).
- `domain` → **interfaces** (repositories abstraits) + value objects. Pas d'import Drift/Flutter UI.
- `data` → implémente les interfaces du domain, seul endroit qui connaît `AppDatabase`.
- `core` → rien de métier ; utilitaires transverses (thème, money, localization, navigation, errors).
- `shared` → widgets réutilisables et services transverses (PDF, backup, licence…).

Règle d'or : **aucun `import 'package:drift/drift.dart'` dans `features/*/presentation`**.

---

## 3. Structure des dossiers

```
lib/
  main.dart                     # point d'entrée : runApp après bootstrap
  bootstrap.dart                # init robuste : erreurs, DB, settings, locale, licence
  app.dart                      # MaterialApp.router, thème, localisations, RTL

  core/
    config/
      app_config.dart           # constantes build-time (version DB, nom produit)
      feature_flags.dart        # options activables (ex. blocage stock)
    database/
      app_database.dart         # @DriftDatabase, migrations, PRAGMA
      tables/                   # une table par fichier (products.dart, sales.dart, …)
      daos/                     # un DAO par agrégat (products_dao.dart, sales_dao.dart, …)
      converters/               # MoneyConverter, QuantityConverter, enums
      migrations/
        schema_migrations.dart  # onUpgrade pas-à-pas (v1 → v2 → …)
    localization/
      l10n/
        app_fr.arb
        app_ar.arb
      app_localizations.dart    # wrapper (delegate généré) + helpers
      locale_controller.dart    # Notifier de langue, persisté en base
      direction.dart            # helpers icônes directionnelles / alignements
    navigation/
      app_router.dart           # GoRouter + redirections (onboarding, licence, verrou)
      routes.dart               # constantes de chemins
      app_shell.dart            # ShellRoute : bottom nav + menu "Plus"
    theme/
      app_colors.dart           # palette officielle (contrat d'identité visuelle)
      app_typography.dart       # Inter (fr) / Noto Sans Arabic (ar)
      app_spacing.dart          # échelle d'espacement + rayons
      app_theme.dart            # ThemeData light (+ dark plus tard)
    values/
      money.dart                # Money : centimes, parsing, formatage, arrondis
      quantity.dart             # Quantity : milli-unités, unités, formats
      date_range.dart           # période (jour, semaine, mois, année, custom)
    errors/
      app_failure.dart          # hiérarchie typée (Validation, NotFound, Conflict, …)
      failure_messages.dart     # mapping code → clé de traduction
      guard.dart                # runGuarded() : capture + log + remontée
    security/
      pin_hasher.dart           # PBKDF2-HMAC-SHA256, sel par utilisateur
      auth_session.dart         # utilisateur courant, permissions effectives
      permissions.dart          # enum Permission + rôles par défaut
      device_id.dart            # empreinte appareil pour la licence
    logging/
      app_logger.dart           # logs structurés + rotation fichier (local)
    utils/
      validators.dart
      formatters.dart
      result.dart               # Result<T> si besoin ponctuel

  shared/
    widgets/
      app_scaffold.dart
      app_card.dart
      section_header.dart
      app_button.dart           # primaire / secondaire / danger + loading
      app_text_field.dart       # label, validateur, suffixe, RTL-safe
      amount_text.dart          # affichage monétaire cohérent (couleur +/−)
      quantity_text.dart
      empty_state.dart
      error_view.dart
      loading_view.dart
      confirm_dialog.dart
      search_field.dart
      filter_chip_bar.dart
      stat_tile.dart
      data_table_scroll.dart
    models/
      paged_result.dart
      sort_order.dart
    services/
      settings_service.dart     # shop_settings (lecture/écriture, cache)
      numbering_service.dart    # numéros de documents (V-2026-000123)
      audit_service.dart        # journal d'audit (qui, quoi, avant/après)
      pdf_service.dart          # modèles de documents PDF
      export_service.dart       # XLSX / CSV
      backup_service.dart       # ZIP + manifeste + checksum
      licensing_service.dart    # activation, vérification, appareil
      barcode_service.dart     # scanning + génération (optionnel)

  features/
    onboarding/     data/ domain/ presentation/
    dashboard/      data/ domain/ presentation/
    products/       data/ domain/ presentation/
    inventory/      data/ domain/ presentation/
    sales/          data/ domain/ presentation/   # dont POS (sales/presentation/pos/)
    purchases/      data/ domain/ presentation/
    customers/      data/ domain/ presentation/
    suppliers/      data/ domain/ presentation/
    payments/       data/ domain/ presentation/
    cash/           data/ domain/ presentation/
    expenses/       data/ domain/ presentation/
    invoices/       data/ domain/ presentation/
    reports/        data/ domain/ presentation/
    users/          data/ domain/ presentation/
    settings/       data/ domain/ presentation/
    licensing/      data/ domain/ presentation/

assets/
  images/  icons/  fonts/  (aucune traduction ici : les ARB vivent avec le code)

test/
  core/  values/  features/  database/  helpers/
docs/
  (ces documents)
tools/
  download_toolchain.py, setup_toolchain.ps1, env.ps1
```

Chaque `feature` suit le même trio :

```
feature/
  data/
    <feature>_repository_impl.dart
    <feature>_mapper.dart
  domain/
    <feature>_repository.dart      # interface
    <entity>.dart                  # entité métier (pas la ligne Drift)
    services/<règle métier>.dart
  presentation/
    <feature>_providers.dart
    screens/
    widgets/
```

---

## 4. État applicatif (Riverpod)

- `flutter_riverpod` 3.x, **sans génération de code** (choix documenté en ADR-02 : build_runner est déjà
  requis par Drift, on évite une seconde chaîne de génération à maintenir).
- Providers d'infrastructure (singletons créés une fois) :
  `appDatabaseProvider`, `settingsRepositoryProvider`, `localeControllerProvider`,
  `authSessionProvider`, `licensingServiceProvider`, `auditServiceProvider`.
- Providers par feature : `productsListProvider` (AsyncNotifier), `posCartProvider` (Notifier),
  `dashboardSummaryProvider` (Stream/AsyncNotifier, params période).
- Les écrans observent `AsyncValue` et rendent `loading / error / data` avec les widgets partagés.
- Aucune logique métier dans un `build()` de widget : au pire une mise en forme d'affichage.

---

## 5. Navigation

`GoRouter` + `StatefulShellRoute.indexedStack` (préserve l'état de chaque onglet).

- Onglets inférieurs : **Accueil**, **Ventes**, **Produits**, **Stock**, **Plus**.
- Menu « Plus » (route secondaire) : Achats, Clients, Fournisseurs, Dépenses, Caisse, Factures, Rapports,
  Paramètres, Sauvegarde.
- Redirections dans l'ordre : `onboarding → licence → verrou PIN → shell`.
- Chemins versionnés (`/products/:id`) et constantes centralisées dans `routes.dart`.
- `context.pop()` renvoie `false` si la pile est vide → toujours prévoir un `go()` de repli.

Écrans plein écran hors shell (sans barre inférieure) : POS, formulaire de vente, aperçu PDF,
saisie PIN, assistant d'activation de licence.

---

## 6. Localisation et RTL

- `flutter_localizations` + `gen-l10n` : ARB `app_fr.arb` / `app_ar.arb`, `generate: true` dans `pubspec.yaml`.
- Aucune chaîne visible codée en dur : règle vérifiée par revue + `flutter analyze` (lint personnalisé
  simple : grep des `Text('…')` suspects en CI, plus tard).
- Formatage : `intl` avec locale explicite. Les **montants** utilisent une seule fonction de formatage
  (`Money.format(locale)`), jamais `toStringAsFixed` dispersé.
- RTL : Flutter inverse la mise en page via `Directionality`. Points d'attention traités par des helpers :
  - icônes directionnelles (`chevron_right` → `chevron_left` en AR),
  - `EdgeInsets.only(left:)` interdit → `EdgeInsetsDirectional`,
  - `Alignment.centerLeft` → `AlignmentDirectional.centerStart`,
  - graphiques `fl_chart` et tableaux : ordre des colonnes inversé en AR,
  - textes numériques : chiffres latins pour les deux langues (usage courant au Maroc), paramétrable.
- Changement de langue **sans perte de données** : la langue est un réglage persisté ; la base n'est pas
  recréée, les montants/dates sont stockés de façon neutre (entiers UTC).

---

## 7. Valeurs métier : argent, quantités, arrondis

- `Money` = `int` **centimes** (santim). 12,50 DH ⇒ `1250`. Jamais de `double` en base.
- `Quantity` = `int` **milli-unités**. 0,250 kg ⇒ `250` ; 3 pièces ⇒ `3000`.
- Arrondis centralisés : `Money.divideRound(a, b)` (demi vers le haut, déterministe), jamais `~/.round()`
  dispersés.
- Calcul d'une ligne : `total = round(qtyMilli * unitPriceCentimes / 1000)` en arithmétique entière.
  Débordement int64 impossible aux échelles d'un commerce de détail.
- Remise : stockée en type (`percent`/`amount`) + valeur entière (points de base ou centimes) **et**
  montant résolu en centimes ; le total enregistré reste la référence d'audit.
- TVA : taux en points de base par produit (`2000` = 20 %), `priceIncludesTax` booléen.
  V1 : prix saisis TTC, HT dérivé pour les rapports.

---

## 8. Base de données et transactions

- **Un seul** `AppDatabase` Drift, `schemaVersion` géré, migrations pas-à-pas.
- Connexion via `drift_flutter` (`driftDatabase(name: 'tadbiri')`) ; wrapper de test
  `NativeDatabase.memory()` pour les tests.
- PRAGMA à l'ouverture : `foreign_keys = ON`, `journal_mode = WAL`, `busy_timeout = 5000`,
  `synchronous = NORMAL`.
- Une opération commerciale = `database.transaction(() async { … })` ; si une étape lève, **tout** est
  annulé. Exemple de vente (§10).
- DAO par agrégat ; pas de SQL brut hors DAO. Les vues complexes (tableau de bord, rapports) utilisent
  des requêtes typées Drift avec `sum/count/groupBy`.

---

## 9. Gestion des erreurs

- Hiérarchie typée dans `core/errors` : `ValidationFailure` (champ + règle), `NotFoundFailure`,
  `ConflictFailure` (unicité, stock, caisse fermée), `PermissionFailure`, `InfrastructureFailure`.
- Les services convertissent les erreurs techniques (`SqliteException`, `FormatException`) en `AppFailure`.
- L'UI affiche `failureMessages.resolve(context, failure)` → clé ARB.
- `runGuarded()` : capture, log local, et remontée à l'UI ; aucune exception silencieuse.

---

## 10. Exemple de flux : validation d'une vente (POS)

```
PosScreen (présentation)
  └─ ref.read(posControllerProvider).validate(payment)
       └─ PosController (application) : contrôle stock, remises, client
            └─ SalesRepository.createSale(...)  (domain: interface)
                 └─ SalesRepositoryImpl (data)
                      └─ database.transaction(() {
                           numberingService.next('sale')     -> V-2026-000123
                           salesDao.insert(sale)
                           saleItemsDao.insertAll(items)
                           inventoryService.applySaleMovements(...)  -> stock_movements + stock cache
                           paymentsDao.insert(payment)  (ou none si crédit total)
                           if (paiement cash) cashService.registerIn(...)
                           auditService.log('sale.created')
                         })
```

Si la moindre étape échoue → aucune écriture. Le reçu/PDF est généré **après** commit.

---

## 11. Préparation à une future synchronisation (sans l'implémenter)

Décisions prises dès maintenant pour ne pas se peindre dans un coin :

- clés primaires **TEXT UUID v7** (ordonnées dans le temps, générables hors ligne, sans collision),
- colonnes `created_at` / `updated_at` (UTC ms) et `deleted_at` (suppression logique) sur les entités
  synchronisables,
- horodatages serveur-jamais-utilisés : tout est horodaté localement, la synchro future gérera les conflits,
- numérotation documentaire **déterministe par appareil** (préfixe appareil) pour éviter les collisions,
- **aucun appel réseau** dans le chemin critique.

---

## 12. Qualité, tests, outillage

- `flutter analyze` + `flutter_lints` (règles renforcées : `always_declare_return_types`,
  `prefer_const_constructors`, `avoid_print`, `require_trailing_commas`).
- Tests :
  - `test/core/values/` : Money, Quantity, arrondis, remises (cas limites),
  - `test/database/` : migrations, contraintes, transactions annulées, CUMP,
  - `test/features/` : services métier (vente, achat, caisse, créances) sur base mémoire,
  - `integration_test/` : parcours réels (vente → stock → paiement → créance) sur appareil.
- CI (plus tard) : `flutter analyze`, `flutter test`, `flutter build apk --debug` ; job macOS pour iOS.

---

## 13. Ce qui n'est volontairement pas en V1

- Synchronisation multi-appareils et compte serveur.
- Cloud, notifications push, multi-devises.
- Gestion RH/paie, comptabilité générale formalisée.
- Mode sombre (l'architecture du thème le prévoit, l'implémentation viendra après la V1).
