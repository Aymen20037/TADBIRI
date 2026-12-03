import 'dart:io';

import 'package:excel/excel.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:tadbiri/core/database/app_database.dart';
import 'package:tadbiri/features/documents/domain/commercial_document.dart';
import 'package:tadbiri/features/finance/data/finance_dao.dart';
import 'package:tadbiri/shared/services/commercial_pdf_service.dart';
import 'package:tadbiri/shared/services/export_service.dart';

import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase database;

  setUp(() async {
    database = createTestDatabase();
    await database.customSelect('SELECT 1').get();
  });
  tearDown(() => database.close());

  const document = CommercialDocument(
    id: 'doc',
    type: CommercialDocumentType.invoice,
    number: 'FAC-2026-000001',
    status: 'issued',
    issueDate: 20261119,
    subtotalCentimes: 3000,
    discountCentimes: 0,
    taxCentimes: 500,
    totalCentimes: 3000,
    paidCentimes: 2000,
    dueCentimes: 1000,
    shopName: 'متجر TADBIRI',
    shopAddress: 'الدار البيضاء / Casablanca',
    currencySymbol: 'DH',
    partyName: 'عميل / Client',
    items: [
      CommercialDocumentItem(
        description: 'زيت الزيتون / Huile olive',
        qtyMilli: 2000,
        unitSymbol: 'L',
        unitPriceCentimes: 1500,
        discountCentimes: 0,
        taxRateBp: 2000,
        lineTotalCentimes: 3000,
      ),
    ],
  );

  test('génère des PDF français et arabe avec polices embarquées', () async {
    const service = CommercialPdfService();
    final french = await service.generate(document, arabic: false);
    final arabic = await service.generate(document, arabic: true);
    expect(french.take(4), [0x25, 0x50, 0x44, 0x46]);
    expect(arabic.take(4), [0x25, 0x50, 0x44, 0x46]);
    expect(french.length, greaterThan(20000));
    expect(arabic.length, greaterThan(20000));
    expect(arabic, isNot(equals(french)));
    final directory = Directory('output/pdf')..createSync(recursive: true);
    File('${directory.path}/facture-test-fr.pdf').writeAsBytesSync(french);
    File('${directory.path}/facture-test-ar.pdf').writeAsBytesSync(arabic);
  });

  test(
    'export XLSX contient les feuilles et conserve arabe/français',
    () async {
      await database
          .into(database.products)
          .insert(
            ProductsCompanion.insert(
              id: 'p1',
              name: 'زيت / Huile',
              unitId: 'unit_l',
              priceRetailCentimes: const Value(1500),
            ),
          );
      final bytes = await ExportService(
        database,
        FinanceDao(database),
      ).buildWorkbook();
      final workbook = Excel.decodeBytes(bytes);
      expect(
        workbook.tables.keys,
        containsAll([
          'Ventes',
          'Achats',
          'Dépenses',
          'Produits',
          'Stock',
          'Clients',
          'Fournisseurs',
          'Top-Flop',
          'Synthèse',
        ]),
      );
      final values = workbook.tables['Produits']!.rows
          .expand((row) => row)
          .map((cell) => cell?.value?.toString())
          .toList();
      expect(values, contains('زيت / Huile'));
    },
  );
}
