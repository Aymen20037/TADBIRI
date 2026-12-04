# TADBIRI — Modèle de données (Phase 1, étape 3)

> Base : SQLite via Drift. Ce document fixe les noms, types, contraintes et règles **avant** d'écrire
> la moindre table. Toute modification ultérieure passe par une migration documentée.

---

## 1. Conventions générales

| Sujet | Règle |
|---|---|
| Nom de table | `snake_case` au **pluriel** (`sale_items`, `stock_movements`) |
| Nom de colonne | `snake_case` singulier (`created_at`, `customer_id`) |
| Clé primaire | `id TEXT` = **UUID v7** (triable par le temps, généré hors ligne) |
| Horodatage | `INTEGER` = millisecondes **UTC** depuis epoch (`occurred_at`, `created_at`) |
| Date métier (jour) | `INTEGER` = `YYYYMMDD` (`business_date`) pour les rapports par jour, sans piège de fuseau |
| Montant | `INTEGER` en **centimes** (`*_centimes`) — jamais de `REAL` |
| Quantité | `INTEGER` en **milli-unités** (`*_milli`, 1000 = 1) — supporte 0,001 |
| Taux | `INTEGER` en **points de base** (`rate_bp`, 2000 = 20 %) |
| Booléen | `INTEGER` 0/1 (converter Drift `Bool`) |
| Énumération | `TEXT` + `CHECK (col IN (...))` — lisible dans la base |
| Suppression | `deleted_at INTEGER NULL` (logique) pour les entités de référence ; **jamais** pour les transactions |
| Audit | `created_at`, `updated_at`, et `created_by`/`user_id` sur les tables sensibles |

Unités de base : **MAD** (dirham), précision 2 décimales ⇒ centimes. Device : Maroc (`Africa/Casablanca`),
stockage UTC, affichage local.

---

## 2. Tables de référence

### `units` — unités de mesure
`id`, `code` (TEXT UNIQUE : `piece`, `kg`, `g`, `l`, `m`, `carton`, `paquet`), `name_fr`, `name_ar`,
`symbol`, `allows_decimals` (0/1), `is_active`, `position`.

### `categories`
`id`, `parent_id` (FK `categories.id`, NULL = racine), `name`, `name_ar` (NULL), `position`,
`is_active`, `deleted_at`.

### `tax_rates`
`id`, `label` (`TVA 20 %`), `rate_bp` (2000), `is_default` (0/1), `is_active`.
> Décision : TVA activée par défaut à 20 %, entièrement configurable (série de taux possible).

### `payment_methods`
`id`, `code` (`cash`, `card`, `transfer`, `cheque`, `other`), `name`, `name_ar`,
`is_cash_drawer` (0/1 → impacte la caisse), `is_active`, `position`.

### `expense_categories`
`id`, `name`, `name_ar`, `is_system` (0/1 pour empêcher la suppression des catégories de base),
`is_active`.

### `numbering_sequences`
`id`, `doc_type` (`sale`, `purchase`, `invoice`, `quote`, `delivery_note`, `receipt`, `payment`,
`expense`, `cash_session`), `year` (INTEGER), `prefix` (TEXT, ex. `V`), `last_value` (INTEGER),
`UNIQUE(doc_type, year, prefix)`.
> Numéro généré **dans la transaction** : `V-2026-000123`. Le préfixe peut inclure un code appareil
> pour préparer la synchronisation future.

---

## 3. Catalogue

### `products`
| Colonne | Type | Notes |
|---|---|---|
| `id` | TEXT PK | UUID v7 |
| `sku` | TEXT NULL | UNIQUE si renseigné |
| `name` | TEXT NOT NULL | nom principal |
| `name_ar` | TEXT NULL | nom arabe optionnel (fallback = `name`) |
| `description` | TEXT NULL | |
| `category_id` | TEXT FK → `categories` | NULL autorisé |
| `unit_id` | TEXT FK → `units` NOT NULL | unité de vente de base |
| `barcode` | TEXT NULL | UNIQUE partiel (`WHERE barcode IS NOT NULL`) |
| `barcode_carton` | TEXT NULL | UNIQUE partiel |
| `units_per_carton` | INTEGER NULL | quantité par carton (> 0) |
| `price_retail_centimes` | INTEGER NOT NULL | prix détail |
| `price_semi_wholesale_centimes` | INTEGER NULL | demi-gros |
| `price_wholesale_centimes` | INTEGER NULL | gros |
| `price_carton_centimes` | INTEGER NULL | prix du carton |
| `cost_avg_centimes` | INTEGER NOT NULL DEFAULT 0 | **CUMP** (coût moyen pondéré) |
| `tax_rate_id` | TEXT FK → `tax_rates` NULL | |
| `price_includes_tax` | INTEGER NOT NULL DEFAULT 1 | prix TTC par défaut |
| `min_stock_milli` | INTEGER NOT NULL DEFAULT 0 | seuil d'alerte |
| `track_stock` | INTEGER NOT NULL DEFAULT 1 | 0 = service / non stocké |
| `image_path` | TEXT NULL | chemin local (copie dans le dossier app) |
| `is_active` | INTEGER NOT NULL DEFAULT 1 | |
| `created_at`, `updated_at`, `deleted_at` | INTEGER | |

> Tous les prix sont **facultatifs sauf le détail** : un grossiste peut n'utiliser que le gros.
> Le niveau de prix d'une vente est porté par la vente (`price_tier`) et par le client.

### `product_variants`
Le stock est suivi **au niveau de la variante**. Chaque produit possède au minimum une variante
`is_default = 1` (créée automatiquement) : un seul chemin de code pour le stock, avec ou sans variantes.

`id`, `product_id` (FK NOT NULL, ON DELETE CASCADE), `label` (TEXT NULL, ex. « Rouge / 42 »),
`sku` (TEXT NULL), `barcode` (TEXT NULL UNIQUE partiel), `size`, `color`, `reference` (TEXT NULL),
`stock_milli` (INTEGER NOT NULL DEFAULT 0, **cache** dénormalisé), `is_default`, `is_active`,
`position`, `created_at`, `updated_at`.

> Le cache `stock_milli` est mis à jour **dans la même transaction** que le mouvement de stock.
> Une requête de réconciliation (`SUM(qty_delta_milli)`) est exécutée par les tests et par l'écran
> « Diagnostic » des paramètres.

### `product_prices` — *non retenue en V1*
Les quatre niveaux de prix sont des colonnes de `products` : moins de jointures, plus rapide au POS.
Si un jour un niveau de prix supplémentaire devient nécessaire, une table `product_prices` sera
introduite en migration — c'est un point d'extension documenté, pas un oubli.

---

## 4. Tiers

### `customers`
`id`, `code` (TEXT NULL), `name` NOT NULL, `name_ar`, `phone`, `phone_2`, `email`, `address`, `city`,
`price_tier` (`retail`/`semi_wholesale`/`wholesale`/`carton`, défaut `retail`),
`credit_limit_centimes` (INTEGER NOT NULL DEFAULT 0 — 0 = pas de limite),
`notes`, `is_active`, `created_at`, `updated_at`, `deleted_at`.
`UNIQUE(phone) WHERE phone IS NOT NULL AND deleted_at IS NULL` (évite les doublons de saisie).

### `suppliers`
`id`, `code`, `name`, `name_ar`, `company_name`, `phone`, `phone_2`, `email`, `address`, `city`,
`ice`, `notes`, `is_active`, `created_at`, `updated_at`, `deleted_at`.

> **Soldes** : jamais stockés en dur. `customer_balance = SUM(ventes validées dues) − SUM(paiements)`,
> calculé par requête (voir §9). Un solde stocké dérive toujours un jour ; un solde calculé reste juste.

---

## 5. Ventes

### `sales`
| Colonne | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `number` | TEXT NOT NULL UNIQUE | `V-2026-000123` |
| `customer_id` | TEXT FK → `customers` NULL | NULL = client comptant |
| `user_id` | TEXT FK → `users` NOT NULL | caissier |
| `cash_session_id` | TEXT FK → `cash_sessions` NULL | requise si paiement caisse |
| `status` | TEXT CHECK IN (`draft`,`validated`,`cancelled`) | |
| `price_tier` | TEXT CHECK IN (4 niveaux) | niveau appliqué |
| `subtotal_centimes` | INTEGER | somme des lignes avant remise globale |
| `line_discount_centimes` | INTEGER | total des remises de ligne |
| `discount_type` | TEXT NULL (`percent`,`amount`) | remise globale |
| `discount_value` | INTEGER NULL | points de base ou centimes |
| `discount_centimes` | INTEGER NOT NULL DEFAULT 0 | montant résolu |
| `tax_centimes` | INTEGER NOT NULL DEFAULT 0 | TVA contenue |
| `total_centimes` | INTEGER NOT NULL | net à payer |
| `cost_total_centimes` | INTEGER NOT NULL DEFAULT 0 | somme des coûts (CUMP au moment de la vente) |
| `paid_centimes` | INTEGER NOT NULL DEFAULT 0 | **cache** = SUM(payments) |
| `due_centimes` | INTEGER NOT NULL DEFAULT 0 | `total − paid` |
| `note` | TEXT NULL | |
| `sold_at` | INTEGER NOT NULL | instant de validation |
| `business_date` | INTEGER NOT NULL | `YYYYMMDD` local |
| `created_at`, `updated_at` | INTEGER | |
| `cancelled_at`, `cancelled_by`, `cancel_reason` | | renseignés uniquement à l'annulation |

### `sale_items`
`id`, `sale_id` (FK, ON DELETE CASCADE), `product_id`, `variant_id`, `product_name_snapshot`,
`unit_symbol_snapshot`, `qty_milli`, `unit_price_centimes`, `discount_type`, `discount_value`,
`discount_centimes`, `tax_rate_bp`, `line_total_centimes`, `cost_unit_centimes`, `position`.

> **Snapshots obligatoires** : si un produit est renommé ou son prix changé demain, un ticket de 2025
> doit rester fidèle. On fige nom, unité et coût dans la ligne.

### Immutabilité d'une vente validée
- Une vente `validated` n'est **jamais** modifiée dans ses montants ni dans ses lignes.
- Seule évolution permise : `paid_centimes`/`due_centimes` lors d'un **encaissement ultérieur**
  (traçé par `payments` + `audit_logs`).
- Correction = **annulation** (`cancelled`) : la vente d'origine reste visible avec son motif, et des
  mouvements compensatoires sont créés (stock + caisse). Aucune ligne supprimée.
- Garde-fou base de données : trigger `BEFORE UPDATE ON sales` qui refuse la modification de
  `total_centimes`, `subtotal_centimes`, `sold_at` quand `OLD.status = 'validated'`.

---

## 6. Achats

### `purchases`
`id`, `number` UNIQUE (`A-2026-000045`), `supplier_id` FK NULL, `user_id`, `status`
(`draft`,`ordered`,`partially_received`,`received`,`cancelled`), `subtotal_centimes`,
`discount_centimes`, `total_centimes`, `received_total_centimes`, `paid_centimes`, `due_centimes`, `note`,
`ordered_at`, `received_at`, `business_date`, `created_at`, `updated_at`,
`cancelled_at`, `cancelled_by`, `cancel_reason`.

### `purchase_items`
`id`, `purchase_id` FK, `product_id`, `variant_id`, `qty_ordered_milli`, `qty_received_milli`
(défaut 0), `unit_cost_centimes`, `line_total_centimes`, `position`.

> La **réception** est l'événement comptable : c'est elle qui crée les `stock_movements` (type
> `purchase_in`) et recalcule le CUMP. Une commande non reçue ne touche ni le stock ni le coût.
> Réception partielle : `qty_received_milli` < `qty_ordered_milli` ⇒ statut `partially_received`.
> Elle seule fait aussi naître la dette : `received_total_centimes` valorise les quantités reçues et
> `due_centimes = max(received_total_centimes - paid_centimes, 0)`. Un paiement antérieur est une
> avance fournisseur ; le solde fournisseur devient alors négatif jusqu'à réception ou remboursement.

---

## 7. Stock

### `stock_movements` (registre en ajout seul)
| Colonne | Type | Notes |
|---|---|---|
| `id` | TEXT PK | |
| `product_id` | TEXT FK NOT NULL | dénormalisé pour les rapports |
| `variant_id` | TEXT FK NOT NULL | |
| `type` | TEXT CHECK IN (`purchase_in`,`purchase_return_out`,`sale_out`,`sale_return_in`,`adjustment_in`,`adjustment_out`,`inventory_gain`,`inventory_loss`,`damage_out`,`opening`) | |
| `qty_delta_milli` | INTEGER NOT NULL | **signé** (+ entrée, − sortie), jamais 0 |
| `unit_cost_centimes` | INTEGER NULL | coût à l'entrée (pour le CUMP) |
| `reference_type` | TEXT NULL (`sale`,`purchase`,`inventory`,`manual`) | |
| `reference_id` | TEXT NULL | document d'origine |
| `reason` | TEXT NULL | motif obligatoire pour les ajustements |
| `note` | TEXT NULL | |
| `occurred_at` | INTEGER NOT NULL | |
| `business_date` | INTEGER NOT NULL | |
| `user_id` | TEXT FK NOT NULL | |
| `created_at` | INTEGER NOT NULL | |

Aucune mise à jour, aucune suppression : c'est le grand livre du stock.

### `inventory_sessions` / `inventory_entries`
`inventory_sessions`: `id`, `number`, `status` (`open`,`closed`,`cancelled`), `started_at`, `closed_at`,
`user_id`, `note`.
`inventory_entries`: `id`, `session_id` FK, `variant_id` FK, `system_qty_milli`,
`counted_qty_milli`, `movement_id` FK → `stock_movements` NULL, `UNIQUE(session_id, variant_id)`.

> L'inventaire génère des mouvements `inventory_gain`/`inventory_loss` à la clôture : l'écart est
> historisé, jamais « corrigé en silence ».

---

## 8. Caisse et paiements

### `cash_sessions`
`id`, `number` (`C-2026-000012`), `user_id`, `status` (`open`,`closed`), `opened_at`, `closed_at`,
`opening_centimes` (fond de caisse), `counted_closing_centimes`, `expected_closing_centimes`,
`difference_centimes`, `note`.
`UNIQUE INDEX ... WHERE status = 'open'` ⇒ **une seule caisse ouverte** (périmètre V1 : un magasin).

### `cash_movements` (registre en ajout seul)
`id`, `session_id` FK NOT NULL, `type` (`sale_in`,`customer_in`,`purchase_out`,`supplier_out`,
`expense_out`,`deposit_in`,`withdrawal_out`,`adjustment`), `amount_centimes` **signé**,
`payment_id` FK NULL, `reference_type`, `reference_id`, `note`, `occurred_at`, `user_id`, `created_at`.

### `payments` (un seul tableau, tous les sens)
`id`, `number` UNIQUE (`P-2026-000789`), `direction` (`in`/`out`), `method_id` FK NOT NULL,
`amount_centimes` (> 0), `sale_id` FK NULL, `purchase_id` FK NULL, `customer_id` FK NULL,
`supplier_id` FK NULL, `cash_session_id` FK NULL, `reference` (TEXT, n° de chèque/virement),
`occurred_at`, `business_date`, `user_id`, `note`, `created_at`.

Contraintes : `direction='in'` ⇒ `sale_id` ou `customer_id` renseigné ; `direction='out'` ⇒ `purchase_id`
ou `supplier_id`. Un paiement sur vente à crédit ultérieur porte `sale_id` **et** `customer_id`.
`CHECK (amount_centimes > 0)`.

> **Règle d'or** : une vente à crédit n'est **pas** un encaissement. `paid_centimes` ne bouge que
> lorsqu'un `payment` existe effectivement. Le tableau de bord distingue donc toujours
> **CA (facturé)** et **encaissé (cash)**.

---

## 9. Solde client / fournisseur (calculé, jamais stocké)

```sql
-- Créance client
SELECT COALESCE(SUM(s.due_centimes), 0)
FROM sales s
WHERE s.customer_id = ? AND s.status = 'validated';

-- Encaissements
SELECT COALESCE(SUM(p.amount_centimes), 0)
FROM payments p WHERE p.customer_id = ? AND p.direction = 'in';
```

`due_centimes` d'une vente est maintenu = `total − paid` dans la transaction d'encaissement.
Une requête de contrôle (test) vérifie `paid_centimes = SUM(payments.amount)` pour chaque vente.

---

## 10. Dépenses

### `expenses`
`id`, `number` UNIQUE (`D-2026-000034`), `category_id` FK NOT NULL, `supplier_id` FK NULL,
`amount_centimes` (> 0), `tax_centimes` (défaut 0), `method_id` FK NULL, `cash_session_id` FK NULL,
`expense_date` (INTEGER `YYYYMMDD`), `description` TEXT NULL, `attachment_path` TEXT NULL,
`user_id`, `created_at`, `updated_at`, `deleted_at` NULL.

> Une dépense payée en espèces crée un `cash_movement` de type `expense_out` dans la même transaction.
> Une dépense « à crédit fournisseur » n'existe pas en V1 : elle passe par un achat.

---

## 11. Documents commerciaux

### `documents`
`id`, `type` (`invoice`,`quote`,`purchase_order`,`delivery_note`,`receipt`), `number` UNIQUE,
`status` (`draft`,`issued`,`cancelled`), `customer_id` NULL, `supplier_id` NULL,
`sale_id` NULL, `purchase_id` NULL, `issue_date`, `due_date` NULL,
`subtotal_centimes`, `discount_centimes`, `tax_centimes`, `total_centimes`,
`notes`, `footer`, `created_at`, `updated_at`, `user_id`, `cancelled_at`.

### `document_items`
`id`, `document_id` FK, `product_id` NULL, `description`, `qty_milli`, `unit_price_centimes`,
`discount_centimes`, `tax_rate_bp`, `line_total_centimes`, `position`.

> Les documents figent leurs lignes (un devis accepté puis transformé en facture garde l'historique).
> Le PDF est **régénéré à la demande** depuis la base (jamais stocké comme source de vérité ; un cache
> optionnel peut exister).

---

## 12. Utilisateurs, permissions, audit

### `users`
`id`, `full_name`, `username` (TEXT NULL UNIQUE), `pin_hash` (TEXT NOT NULL), `pin_salt` (TEXT),
`pin_iterations` (INTEGER), `role` (`admin`,`manager`,`cashier`,`employee`), `is_active`,
`must_change_pin`, `last_login_at`, `created_at`, `updated_at`, `deleted_at`.

### `role_permissions`
`role` TEXT, `permission` TEXT, `allowed` INTEGER, `PRIMARY KEY(role, permission)`.
Permissions : `sales.view/create/cancel`, `products.view/create/edit/delete`, `inventory.adjust`,
`purchases.view/create`, `customers.*`, `suppliers.*`, `payments.create`, `cash.open/close`,
`expenses.create`, `reports.view`, `settings.manage`, `users.manage`, `audit.view`, `backup.manage`.

### `audit_logs` (ajout seul)
`id`, `user_id` NULL, `action` (`sale.cancelled`, `product.price_changed`, `license.activated`,
`user.created`, `cash.closed`, …), `entity_type`, `entity_id`,
`before_json` TEXT NULL, `after_json` TEXT NULL, `occurred_at`, `device_id`.

> Le PIN n'est jamais stocké en clair : PBKDF2-HMAC-SHA256, sel aléatoire par utilisateur,
> 100 000 itérations minimum, comparé en temps constant. Le journal d'audit ne contient **aucun**
> secret.

---

## 13. Paramètres, licence, divers

### `shop_settings` (une seule ligne, `id = 1`)
`shop_name`, `shop_name_ar`, `logo_path`, `address`, `city`, `phone`, `email`,
`ice`, `rc`, `if_number`, `patente` (informations fiscales marocaines),
`currency_code` (`MAD`), `currency_symbol` (`DH`), `locale` (`fr`/`ar`),
`tax_enabled` (1), `default_tax_rate_id` FK, `prices_include_tax` (1),
`block_sale_when_no_stock` (0 par défaut), `allow_negative_stock` (1),
`stock_alerts_enabled` (1), `default_low_stock_threshold_milli` (5000),
`invoice_prefix`, `sale_prefix`, `purchase_prefix`, `receipt_footer`,
`number_decimal_digits` (2), `updated_at`.

### `licenses` (schema v8, voir ADR-25 / `docs/05-licence-v2.md`)
`id`, `key_masked`, `edition` (`standard`,`pro`), `product_version`, `issued_at`, `activated_at`,
`expires_at` (null = perpetuelle), `installation_id`, `payload_json`, `signature` (Ed25519, base64),
`status` (`active`,`expired`,`revoked`), `last_verified_at`, `schema_version` (1 ou 2),
`product` (`TADBIRI`), `country` (`MA`), `license_type` (`permanent`,`limited`), `max_devices` (1),
`purchased_at`, `updates_until` (informatif, ne bloque jamais l'usage), `app_version_min`,
`app_version_max`, `key_id`.

### `app_kv`
`key` TEXT PK, `value` TEXT, `updated_at`. Réglages techniques (dernière sauvegarde, diagnostics).

---

## 14. Index (les plus critiques)

```sql
CREATE INDEX idx_products_name           ON products(name);
CREATE INDEX idx_products_category       ON products(category_id);
CREATE UNIQUE INDEX ux_products_barcode  ON products(barcode) WHERE barcode IS NOT NULL;
CREATE INDEX idx_variants_product        ON product_variants(product_id);
CREATE INDEX idx_sales_business_date     ON sales(business_date);
CREATE INDEX idx_sales_customer          ON sales(customer_id, status);
CREATE INDEX idx_sales_status            ON sales(status);
CREATE INDEX idx_sale_items_sale         ON sale_items(sale_id);
CREATE INDEX idx_sale_items_product      ON sale_items(product_id);
CREATE INDEX idx_purchases_supplier      ON purchases(supplier_id, status);
CREATE INDEX idx_purchases_business_date ON purchases(business_date);
CREATE INDEX idx_stock_mv_variant        ON stock_movements(variant_id, occurred_at);
CREATE INDEX idx_stock_mv_ref            ON stock_movements(reference_type, reference_id);
CREATE INDEX idx_payments_sale           ON payments(sale_id);
CREATE INDEX idx_payments_customer       ON payments(customer_id, occurred_at);
CREATE INDEX idx_payments_purchase       ON payments(purchase_id);
CREATE INDEX idx_cash_mv_session         ON cash_movements(session_id, occurred_at);
CREATE INDEX idx_expenses_date           ON expenses(expense_date);
CREATE INDEX idx_audit_occurred          ON audit_logs(occurred_at);
CREATE UNIQUE INDEX ux_open_cash_session ON cash_sessions(status) WHERE status = 'open';
```

---

## 15. CUMP (coût unitaire moyen pondéré) — algorithme retenu

À chaque **réception d'achat** (ou retour client valorisé, ou entrée d'ajustement avec coût) :

```
nouveau CUMP = arrondi( (stock_actuel × CUMP_actuel + qty_entrée × coût_entrée)
                        / (stock_actuel + qty_entrée) )
```

Règles de bord, décidées explicitement :

- si `stock_actuel + qty_entrée = 0` → CUMP inchangé,
- si `stock_actuel <= 0` (stock négatif autorisé) → le CUMP est **remplacé** par le coût d'entrée
  (on ne pondère pas avec un stock négatif, cela produirait un coût absurde),
- une **sortie** (vente, perte) ne modifie jamais le CUMP ; elle fige `cost_unit_centimes` dans la ligne,
- une **annulation de vente** réintègre le stock au coût figé de la ligne d'origine (pas au CUMP courant),
- l'inventaire (perte/gain) ne change pas le CUMP (les pertes ne sont pas des achats).

Exemple chiffré :
1. Achat 10 × 100 DH → stock 10, CUMP 100.
2. Achat 10 × 140 DH → CUMP = (10×100 + 10×140)/20 = **120**.
3. Vente de 5 → coût figé 120 × 5 = 600 DH ; CUMP reste 120 ; stock 15.
4. Vente annulée → +5 au coût figé 120 ; CUMP reste 120.

Valeur du stock = `Σ (stock_variante × CUMP_produit)`, calculée, jamais stockée.

---

## 16. Workflow et statuts (résumé)

```
Vente :     draft ──validate──► validated ──cancel──► cancelled (+ mouvements compensatoires)
Achat :     draft ──order──► ordered ──receipt──► partially_received ──receipt──► received
                                              └──cancel──► cancelled
Caisse :    open ──close──► closed   (fermeture calcule l'écart : compté − attendu)
Document :  draft ──issue──► issued ──cancel──► cancelled
Inventaire: open ──close──► closed   (génère gains/pertes)
```

---

## 17. Migrations

- `schemaVersion` dans `AppDatabase` ; `MigrationStrategy.onUpgrade` composé d'étapes nommées
  (`m1_to_2`, `m2_to_3`, …), chacune idempotente et testée.
- `drift_dev schema dump` exporte chaque version dans `drift_schemas/` (versionné dans Git).
- Tests de migration : `SchemaVerifier` vérifie (a) que les anciennes bases migrent sans perte,
  (b) que le schéma généré correspond aux schémas exportés.
- Toute migration destructrice doit être justifiée et **précédée d'une sauvegarde automatique**.

---

## 18. Points restant à valider avec le client (non bloquants pour la Phase 1)

1. **Stock négatif** : autorisé par défaut (vente possible même si le stock est à 0), avec alerte ?
   → proposé : autorisé, alerte visible, option pour bloquer.
2. **Remise maximale par rôle** : un caissier peut-il accorder 100 % de remise ?
   → proposé : plafond configurable par rôle (défaut caissier 10 %, gérant 100 %).
3. **Arrondi du total** : arrondi à 2 décimales, ou au dirham pour les espèces ?
   → proposé : 2 décimales partout en V1.
4. **Numérotation** : par année (proposé) ou continue ?

---

## 19. Versions de schéma effectivement implémentées

| Version | Date | Contenu | Statut |
|---|---|---|---|
| **v1** | 05/11/2026 | `units`, `categories`, `tax_rates`, `payment_methods`, `expense_categories`, `numbering_sequences`, `shop_settings`, `app_kv`, `products`, `product_variants` | livrée |
| **v2** | 09/11/2026 | + `users`, `licenses`, `audit_logs` (sécurité, licence, audit) | livrée |
| **v3** | 09/11/2026 | + `stock_movements`, `inventory_sessions`, `inventory_entries` (catalogue et stock) | livrée |
| **v4** | 13/11/2026 | + opérations commerciales : tiers, ventes, achats, paiements | livrée |
| **v5** | 18/11/2026 | + caisse, dépenses et documents commerciaux | livrée |
| **v6** | 20/11/2026 | instantanés documentaires complets et index financiers | livrée |
| **v7** | 02/12/2026 | index de sécurité, audit, ventes, achats et paiements pour la Phase 6 | livrée |

**Migrations** : additives à chaque étape (création de tables + index, aucune colonne existante
modifiée), donc sans perte de données. Elles sont **testées automatiquement** :

- `drift_schemas/drift_schema_v1.json` à `_v7.json` sont versionnés dans Git : ils permettent
  de reconstituer une base d'ancienne version, ce qui est indispensable pour tester une migration ;
- `test/generated_migrations/` contient le vérificateur généré par `drift_dev schema generate` ;
- `test/database/migration_test.dart` vérifie qu'une base v1 à v6 atteint le schéma v7 et que les
  données existantes (unités, catégories, produits, prix, CUMP et stock) **survivent** aux migrations.

Commande de régénération après une nouvelle migration :

```powershell
dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
```

> Règle : toute nouvelle version incrémente `schemaVersion`, ajoute une étape nommée dans `onUpgrade`
> (`_migrateV2ToV3`, …), puis on régénère les deux artefacts ci-dessus. Une migration destructive exige
> une sauvegarde automatique préalable.

