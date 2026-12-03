import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/core/database/daos/app_settings_dao.dart';
import 'package:tadbiri/core/database/daos/audit_dao.dart';
import 'package:tadbiri/core/database/daos/numbering_dao.dart';
import 'package:tadbiri/core/database/daos/parties_dao.dart';
import 'package:tadbiri/features/documents/data/documents_dao.dart';
import 'package:tadbiri/features/documents/domain/commercial_document.dart';
import 'package:tadbiri/features/documents/domain/documents_service.dart';
import 'package:tadbiri/features/purchases/data/purchases_dao.dart';
import 'package:tadbiri/features/sales/data/sales_dao.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late PartiesDao parties;
  late DocumentsService service;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
    parties = PartiesDao(database);
    service = DocumentsService(
      database: database,
      documentsDao: DocumentsDao(database),
      salesDao: SalesDao(database),
      purchasesDao: PurchasesDao(database),
      partiesDao: parties,
      settingsDao: AppSettingsDao(database),
      numberingDao: NumberingDao(database),
      auditDao: AuditDao(database),
    );
    await AppSettingsDao(database).updateShopSettings(
      const ShopSettingsCompanion(
        shopName: Value('TADBIRI Test'),
        address: Value('Casablanca'),
        ice: Value('001122334455667'),
      ),
    );
    await database
        .into(database.products)
        .insert(
          ProductsCompanion.insert(
            id: 'product_1',
            name: 'زيت Olive / Huile',
            unitId: 'unit_l',
            priceRetailCentimes: const Value(1500),
            costAvgCentimes: const Value(900),
          ),
        );
    await database
        .into(database.productVariants)
        .insert(
          ProductVariantsCompanion.insert(
            id: 'variant_1',
            productId: 'product_1',
            stockMilli: const Value(10000),
          ),
        );
  });

  tearDown(() => database.close());

  Future<String> insertSale() async {
    final customerId = await parties.createCustomer(
      name: 'Client Historique',
      address: 'Rue initiale',
      city: 'Rabat',
      phone: '0600000000',
    );
    await database
        .into(database.sales)
        .insert(
          SalesCompanion.insert(
            id: 'sale_1',
            number: 'V-2026-000001',
            status: const Value('validated'),
            customerId: Value(customerId),
            subtotalCentimes: const Value(3000),
            taxCentimes: const Value(500),
            totalCentimes: const Value(3000),
            costTotalCentimes: const Value(1800),
            paidCentimes: const Value(2000),
            dueCentimes: const Value(1000),
            soldAt: 1,
            businessDate: 20261119,
          ),
        );
    await database
        .into(database.saleItems)
        .insert(
          SaleItemsCompanion.insert(
            id: 'sale_item_1',
            saleId: 'sale_1',
            productId: 'product_1',
            variantId: 'variant_1',
            productNameSnapshot: 'زيت Olive / Huile',
            unitSymbolSnapshot: const Value('L'),
            qtyMilli: 2000,
            unitPriceCentimes: 1500,
            costUnitCentimes: const Value(900),
            lineTotalCentimes: 3000,
          ),
        );
    return customerId;
  }

  test('facture fige lignes, tiers, commerce et montants', () async {
    final customerId = await insertSale();
    final id = await service.createFromSale(
      saleId: 'sale_1',
      type: CommercialDocumentType.invoice,
    );
    await parties.updateCustomer(id: customerId, name: 'Client Modifié');
    await AppSettingsDao(database).updateShopSettings(
      const ShopSettingsCompanion(shopName: Value('Nouveau nom')),
    );

    final document = await service.findById(id);
    expect(document!.number, 'FAC-2026-000001');
    expect(document.partyName, 'Client Historique');
    expect(document.shopName, 'TADBIRI Test');
    expect(document.items.single.description, 'زيت Olive / Huile');
    expect(document.items.single.unitSymbol, 'L');
    expect(document.paidCentimes, 2000);
    expect(document.dueCentimes, 1000);
  });

  test('facture, livraison et reçu ont des séquences séparées', () async {
    await insertSale();
    for (final type in [
      CommercialDocumentType.invoice,
      CommercialDocumentType.deliveryNote,
      CommercialDocumentType.receipt,
    ]) {
      await service.createFromSale(saleId: 'sale_1', type: type);
    }
    final docs = await service.list();
    expect(
      docs.map((d) => d.number),
      containsAll(['FAC-2026-000001', 'BL-2026-000001', 'REC-2026-000001']),
    );
  });

  test('devis manuel calcule et fige ses lignes', () async {
    final id = await service.createQuote(
      lines: const [
        QuoteLineInput(
          description: 'خدمة / Service',
          qtyMilli: 2500,
          unitPriceCentimes: 1000,
        ),
      ],
    );
    final document = await service.findById(id);
    expect(document!.number, 'DEV-2026-000001');
    expect(document.totalCentimes, 2500);
    expect(document.items.single.qtyMilli, 2500);
  });

  test('bon de commande reprend la commande fournisseur', () async {
    final supplierId = await parties.createSupplier(
      name: 'Fournisseur Test',
      ice: '9988',
    );
    await database
        .into(database.purchases)
        .insert(
          PurchasesCompanion.insert(
            id: 'purchase_1',
            number: 'A-2026-000001',
            status: const Value('ordered'),
            supplierId: Value(supplierId),
            subtotalCentimes: const Value(4500),
            totalCentimes: const Value(4500),
            orderedAt: 1,
            businessDate: 20261119,
          ),
        );
    await database
        .into(database.purchaseItems)
        .insert(
          PurchaseItemsCompanion.insert(
            id: 'purchase_item_1',
            purchaseId: 'purchase_1',
            productId: 'product_1',
            variantId: 'variant_1',
            qtyOrderedMilli: 3000,
            unitCostCentimes: 1500,
            lineTotalCentimes: 4500,
          ),
        );
    final id = await service.createFromPurchase('purchase_1');
    final document = await service.findById(id);
    expect(document!.number, 'BC-2026-000001');
    expect(document.partyName, 'Fournisseur Test');
    expect(document.partyTaxId, '9988');
    expect(document.items.single.lineTotalCentimes, 4500);
  });
}
