import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'daos/app_settings_dao.dart';
import 'daos/audit_dao.dart';
import 'daos/licenses_dao.dart';
import 'daos/users_dao.dart';
// Les DAO du catalogue et du stock vivent dans leur feature (couche data) et
// sont declares ici uniquement pour la generation Drift. Le sens de dependance
// reste data -> database ; ces imports sont le point de jonction technique.
import '../../features/inventory/data/inventory_dao.dart';
import '../../features/inventory/data/stock_dao.dart';
import '../../features/finance/data/finance_dao.dart';
import '../../features/documents/data/documents_dao.dart';
import '../../features/products/data/products_dao.dart';
import '../../features/purchases/data/purchases_dao.dart';
import '../../features/sales/data/sales_dao.dart';
import 'daos/numbering_dao.dart';
import 'daos/parties_dao.dart';
import 'daos/payments_dao.dart';
import 'tables/catalog_tables.dart';
import 'tables/finance_tables.dart';
import 'tables/reference_tables.dart';
import 'tables/sales_tables.dart';
import 'tables/security_tables.dart';
import 'tables/stock_tables.dart';

part 'app_database.g.dart';

/// Base de donnees locale de TADBIRI : **source de verite** de l'installation.
///
/// Principes appliques ici :
/// - cles primaires TEXT (UUID) pour permettre une future synchronisation ;
/// - contraintes de cles etrangeres activees a chaque ouverture ;
/// - montants en centimes, quantites en milli-unites (aucun flottant) ;
/// - migrations versionnees et testees.
@DriftDatabase(
  tables: [
    Units,
    Categories,
    TaxRates,
    PaymentMethods,
    ExpenseCategories,
    NumberingSequences,
    ShopSettings,
    AppKv,
    Products,
    ProductVariants,
    Users,
    Licenses,
    AuditLogs,
    StockMovements,
    InventorySessions,
    InventoryEntries,
    Customers,
    Suppliers,
    Sales,
    SaleItems,
    Purchases,
    PurchaseItems,
    Payments,
    CashSessions,
    CashMovements,
    Expenses,
    Documents,
    DocumentItems,
  ],
  daos: [
    AppSettingsDao,
    UsersDao,
    LicensesDao,
    AuditDao,
    ProductsDao,
    StockDao,
    InventoryDao,
    NumberingDao,
    PartiesDao,
    SalesDao,
    PurchasesDao,
    PaymentsDao,
    FinanceDao,
    DocumentsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Base reelle de l'application (fichier `tadbiri.sqlite`).
  AppDatabase.defaults() : super(driftDatabase(name: 'tadbiri'));

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createCoreIndexes();
      await _createSecurityIndexes();
      await _createStockIndexes();
      await _createSalesIndexes();
      await _createSalesGuards();
      await _createFinanceIndexes();
      await _createPhase6Indexes();
      await _seedReferenceData();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Migrations pas-a-pas : chaque etape est nommee et testee
      // (voir test/database/migration_test.dart).
      if (from < 2 && to >= 2) {
        await _migrateV1ToV2(m);
      }
      if (from < 3 && to >= 3) {
        await _migrateV2ToV3(m);
      }
      if (from < 4 && to >= 4) {
        await _migrateV3ToV4(m);
      }
      if (from < 5 && to >= 5) {
        await _migrateV4ToV5(m);
      }
      // Les installations < v5 créent déjà `documents` avec la définition
      // courante pendant _migrateV4ToV5 ; seules les bases réellement v5 ont
      // besoin des ALTER TABLE ci-dessous.
      if (from == 5 && to >= 6) {
        await _migrateV5ToV6(m);
      }
      if (from < 7 && to >= 7) {
        await _migrateV6ToV7();
      }
      // Les bases v1 creent `licenses` avec la definition courante pendant
      // _migrateV1ToV2 ; seules les bases reellement v2..v7 ont besoin des
      // ALTER TABLE ci-dessous (comme pour documents en v5 -> v6).
      if (from > 1 && from < 8 && to >= 8) {
        await _migrateV7ToV8(m);
      }
      if (from > to) {
        throw StateError(
          'Retour arriere de schema non supporte ($from -> $to)',
        );
      }
    },
    beforeOpen: (details) async {
      // Sans ce pragma, les references ne sont pas verifiees par SQLite.
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );

  /// v1 -> v2 : comptes locaux, licences, journal d'audit.
  ///
  /// Aucune table existante n'est modifiee : la migration est purement additive,
  /// donc sans perte de donnees.
  Future<void> _migrateV1ToV2(Migrator m) async {
    await m.createTable(users);
    await m.createTable(licenses);
    await m.createTable(auditLogs);
    await _createSecurityIndexes();
  }

  Future<void> _createSecurityIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audit_occurred ON audit_logs(occurred_at)',
    );
  }

  /// v2 -> v3 : mouvements de stock et inventaire (phase 3).
  Future<void> _migrateV2ToV3(Migrator m) async {
    await m.createTable(stockMovements);
    await m.createTable(inventorySessions);
    await m.createTable(inventoryEntries);
    await _createStockIndexes();
  }

  Future<void> _createStockIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_mv_variant '
      'ON stock_movements(variant_id, occurred_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_mv_product '
      'ON stock_movements(product_id, occurred_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_stock_mv_ref '
      'ON stock_movements(reference_type, reference_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_inventory_entries_session '
      'ON inventory_entries(session_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_products_name ON products(name)',
    );
  }

  /// v3 -> v4 : ventes, achats, clients, fournisseurs, paiements (phase 4).
  Future<void> _migrateV3ToV4(Migrator m) async {
    await m.createTable(customers);
    await m.createTable(suppliers);
    await m.createTable(sales);
    await m.createTable(saleItems);
    await m.createTable(purchases);
    await m.createTable(purchaseItems);
    await m.createTable(payments);
    await _createSalesIndexes();
    await _createSalesGuards();
  }

  Future<void> _createSalesIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_business_date '
      'ON sales(business_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_customer '
      'ON sales(customer_id, status)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_status ON sales(status)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sale_items_sale ON sale_items(sale_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sale_items_product '
      'ON sale_items(product_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchases_supplier '
      'ON purchases(supplier_id, status)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchases_business_date '
      'ON purchases(business_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchase_items_purchase '
      'ON purchase_items(purchase_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_sale ON payments(sale_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_customer '
      'ON payments(customer_id, occurred_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_purchase '
      'ON payments(purchase_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_supplier '
      'ON payments(supplier_id, occurred_at)',
    );
  }

  Future<void> _createSalesGuards() async {
    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS trg_sales_immutable_totals
      BEFORE UPDATE ON sales
      WHEN OLD.status = 'validated' AND (
        NEW.subtotal_centimes <> OLD.subtotal_centimes OR
        NEW.line_discount_centimes <> OLD.line_discount_centimes OR
        NEW.discount_centimes <> OLD.discount_centimes OR
        NEW.tax_centimes <> OLD.tax_centimes OR
        NEW.total_centimes <> OLD.total_centimes OR
        NEW.cost_total_centimes <> OLD.cost_total_centimes OR
        NEW.sold_at <> OLD.sold_at
      )
      BEGIN
        SELECT RAISE(ABORT, 'validated sale totals are immutable');
      END
    ''');
  }

  /// v4 -> v5 : caisse, dépenses et documents commerciaux (phase 5).
  Future<void> _migrateV4ToV5(Migrator m) async {
    await m.createTable(cashSessions);
    await m.createTable(cashMovements);
    await m.createTable(expenses);
    await m.createTable(documents);
    await m.createTable(documentItems);
    await _createFinanceIndexes();
  }

  Future<void> _createFinanceIndexes() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS ux_cash_session_open '
      "ON cash_sessions(status) WHERE status = 'open'",
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_cash_movements_session '
      'ON cash_movements(session_id, occurred_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_expenses_date '
      'ON expenses(expense_date) WHERE deleted_at IS NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_documents_type_date '
      'ON documents(type, issue_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_document_items_document '
      'ON document_items(document_id)',
    );
  }

  /// v5 -> v6 : instantanés documentaires complets, sans modifier les ventes.
  Future<void> _migrateV5ToV6(Migrator m) async {
    await m.addColumn(documents, documents.partyName);
    await m.addColumn(documents, documents.partyAddress);
    await m.addColumn(documents, documents.partyPhone);
    await m.addColumn(documents, documents.partyTaxId);
    await m.addColumn(documents, documents.shopName);
    await m.addColumn(documents, documents.shopAddress);
    await m.addColumn(documents, documents.shopPhone);
    await m.addColumn(documents, documents.shopTaxId);
    await m.addColumn(documents, documents.currencySymbol);
    await m.addColumn(documents, documents.paidCentimes);
    await m.addColumn(documents, documents.dueCentimes);
    await m.addColumn(documentItems, documentItems.unitSymbol);
  }

  /// v7 -> v8 : champs du format de licence v2 (ADR-25).
  ///
  /// Purement additive : les colonnes ont toutes une valeur par defaut ou
  /// acceptent NULL, donc une licence v1 existante est conservee telle
  /// quelle, avec les valeurs derivees dans `LicensePayload` (produit
  /// TADBIRI, pays MA, type selon `expiresAt`, 1 appareil, `purchasedAt` =
  /// `issuedAt`). Aucune donnee n'est supprimee ni modifiee.
  Future<void> _migrateV7ToV8(Migrator m) async {
    await m.addColumn(licenses, licenses.schemaVersion);
    await m.addColumn(licenses, licenses.product);
    await m.addColumn(licenses, licenses.country);
    await m.addColumn(licenses, licenses.licenseType);
    await m.addColumn(licenses, licenses.maxDevices);
    await m.addColumn(licenses, licenses.purchasedAt);
    await m.addColumn(licenses, licenses.updatesUntil);
    await m.addColumn(licenses, licenses.appVersionMin);
    await m.addColumn(licenses, licenses.appVersionMax);
    await m.addColumn(licenses, licenses.keyId);
  }

  /// v6 -> v7 : index de sécurité et de performance uniquement.
  ///
  /// Aucune table ni donnée métier n'est modifiée. L'identifiant utilisateur
  /// devient unique lorsqu'il est renseigné, sans interdire plusieurs NULL.
  Future<void> _migrateV6ToV7() => _createPhase6Indexes();

  Future<void> _createPhase6Indexes() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS ux_users_username '
      'ON users(username) WHERE username IS NOT NULL AND deleted_at IS NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_users_active_role '
      'ON users(is_active, role) WHERE deleted_at IS NULL',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audit_action_date '
      'ON audit_logs(action, occurred_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_audit_entity '
      'ON audit_logs(entity_type, entity_id, occurred_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sales_status_date '
      'ON sales(status, business_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_purchases_status_date '
      'ON purchases(status, business_date)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_occurred '
      'ON payments(occurred_at)',
    );
  }

  Future<void> _createCoreIndexes() async {
    // Index partiels : refusent les doublons de code-barres sans interdire
    // plusieurs produits sans code-barres.
    await customStatement(
      'CREATE UNIQUE INDEX ux_products_barcode '
      'ON products(barcode) WHERE barcode IS NOT NULL',
    );
    await customStatement(
      'CREATE UNIQUE INDEX ux_variants_barcode '
      'ON product_variants(barcode) WHERE barcode IS NOT NULL',
    );
    await customStatement(
      'CREATE INDEX idx_products_category ON products(category_id)',
    );
    await customStatement(
      'CREATE INDEX idx_variants_product ON product_variants(product_id)',
    );
    await customStatement('CREATE INDEX idx_products_name ON products(name)');
  }

  /// Donnees de reference indispensables au fonctionnement.
  ///
  /// Ce ne sont **pas** des donnees de demonstration : sans unites, taux de TVA
  /// et modes de paiement, aucun produit ni paiement ne peut etre enregistre.
  /// Aucun produit, client ou vente fictif n'est cree.
  Future<void> _seedReferenceData() async {
    await batch((Batch b) {
      b.insertAll(units, [
        UnitsCompanion.insert(
          id: 'unit_piece',
          code: 'piece',
          nameFr: 'Pièce',
          nameAr: const Value('قطعة'),
          symbol: 'pcs',
          allowsDecimals: const Value(false),
          position: const Value(1),
        ),
        UnitsCompanion.insert(
          id: 'unit_kg',
          code: 'kg',
          nameFr: 'Kilogramme',
          nameAr: const Value('كيلوغرام'),
          symbol: 'kg',
          allowsDecimals: const Value(true),
          position: const Value(2),
        ),
        UnitsCompanion.insert(
          id: 'unit_g',
          code: 'g',
          nameFr: 'Gramme',
          nameAr: const Value('غرام'),
          symbol: 'g',
          allowsDecimals: const Value(true),
          position: const Value(3),
        ),
        UnitsCompanion.insert(
          id: 'unit_l',
          code: 'l',
          nameFr: 'Litre',
          nameAr: const Value('لتر'),
          symbol: 'L',
          allowsDecimals: const Value(true),
          position: const Value(4),
        ),
        UnitsCompanion.insert(
          id: 'unit_m',
          code: 'm',
          nameFr: 'Mètre',
          nameAr: const Value('متر'),
          symbol: 'm',
          allowsDecimals: const Value(true),
          position: const Value(5),
        ),
        UnitsCompanion.insert(
          id: 'unit_carton',
          code: 'carton',
          nameFr: 'Carton',
          nameAr: const Value('كرتون'),
          symbol: 'ctn',
          allowsDecimals: const Value(false),
          position: const Value(6),
        ),
        UnitsCompanion.insert(
          id: 'unit_pack',
          code: 'paquet',
          nameFr: 'Paquet',
          nameAr: const Value('حزمة'),
          symbol: 'pkt',
          allowsDecimals: const Value(false),
          position: const Value(7),
        ),
      ]);

      b.insertAll(taxRates, [
        TaxRatesCompanion.insert(
          id: 'tax_20',
          label: 'TVA 20 %',
          rateBp: 2000,
          isDefault: const Value(true),
        ),
        TaxRatesCompanion.insert(id: 'tax_0', label: 'Exonéré', rateBp: 0),
      ]);

      b.insertAll(paymentMethods, [
        PaymentMethodsCompanion.insert(
          id: 'pm_cash',
          code: 'cash',
          name: 'Espèces',
          nameAr: const Value('نقدا'),
          isCashDrawer: const Value(true),
          position: const Value(1),
        ),
        PaymentMethodsCompanion.insert(
          id: 'pm_card',
          code: 'card',
          name: 'Carte bancaire',
          nameAr: const Value('بطاقة بنكية'),
          position: const Value(2),
        ),
        PaymentMethodsCompanion.insert(
          id: 'pm_transfer',
          code: 'transfer',
          name: 'Virement',
          nameAr: const Value('تحويل بنكي'),
          position: const Value(3),
        ),
        PaymentMethodsCompanion.insert(
          id: 'pm_cheque',
          code: 'cheque',
          name: 'Chèque',
          nameAr: const Value('شيك'),
          position: const Value(4),
        ),
      ]);

      b.insertAll(expenseCategories, [
        ExpenseCategoriesCompanion.insert(
          id: 'exp_rent',
          name: 'Loyer',
          nameAr: const Value('الكراء'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_transport',
          name: 'Transport',
          nameAr: const Value('النقل'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_electricity',
          name: 'Électricité',
          nameAr: const Value('الكهرباء'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_water',
          name: 'Eau',
          nameAr: const Value('الماء'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_phone',
          name: 'Téléphone',
          nameAr: const Value('الهاتف'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_salary',
          name: 'Salaires',
          nameAr: const Value('الأجور'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_fuel',
          name: 'Carburant',
          nameAr: const Value('المحروقات'),
          isSystem: const Value(true),
        ),
        ExpenseCategoriesCompanion.insert(
          id: 'exp_other',
          name: 'Autres',
          nameAr: const Value('أخرى'),
          isSystem: const Value(true),
        ),
      ]);

      b.insert(
        shopSettings,
        ShopSettingsCompanion.insert(
          id: const Value(1),
          defaultTaxRateId: const Value('tax_20'),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    });
  }
}
