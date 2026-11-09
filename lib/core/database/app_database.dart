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
import '../../features/products/data/products_dao.dart';
import 'tables/catalog_tables.dart';
import 'tables/reference_tables.dart';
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
  ],
  daos: [
    AppSettingsDao,
    UsersDao,
    LicensesDao,
    AuditDao,
    ProductsDao,
    StockDao,
    InventoryDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Base reelle de l'application (fichier `tadbiri.sqlite`).
  AppDatabase.defaults() : super(driftDatabase(name: 'tadbiri'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createCoreIndexes();
      await _createSecurityIndexes();
      await _createStockIndexes();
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
