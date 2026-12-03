import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/tables/finance_tables.dart';
import '../domain/commercial_document.dart';

part 'documents_dao.g.dart';

@DriftAccessor(tables: [Documents, DocumentItems])
class DocumentsDao extends DatabaseAccessor<AppDatabase>
    with _$DocumentsDaoMixin {
  DocumentsDao(super.db);

  Future<List<CommercialDocument>> list({int limit = 100}) async {
    final rows =
        await (select(documents)
              ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
              ..limit(limit))
            .get();
    return Future.wait(rows.map(_map));
  }

  Future<CommercialDocument?> findById(String id) async {
    final row = await (select(
      documents,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<CommercialDocument> _map(DocumentRow row) async {
    final lines =
        await (select(documentItems)
              ..where((t) => t.documentId.equals(row.id))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get();
    return CommercialDocument(
      id: row.id,
      type: CommercialDocumentType.fromDb(row.type),
      number: row.number,
      status: row.status,
      issueDate: row.issueDate,
      subtotalCentimes: row.subtotalCentimes,
      discountCentimes: row.discountCentimes,
      taxCentimes: row.taxCentimes,
      totalCentimes: row.totalCentimes,
      paidCentimes: row.paidCentimes,
      dueCentimes: row.dueCentimes,
      shopName: row.shopName,
      currencySymbol: row.currencySymbol,
      partyName: row.partyName,
      partyAddress: row.partyAddress,
      partyPhone: row.partyPhone,
      partyTaxId: row.partyTaxId,
      shopAddress: row.shopAddress,
      shopPhone: row.shopPhone,
      shopTaxId: row.shopTaxId,
      notes: row.notes,
      footer: row.footer,
      saleId: row.saleId,
      purchaseId: row.purchaseId,
      items: [
        for (final line in lines)
          CommercialDocumentItem(
            productId: line.productId,
            description: line.description,
            unitSymbol: line.unitSymbol,
            qtyMilli: line.qtyMilli,
            unitPriceCentimes: line.unitPriceCentimes,
            discountCentimes: line.discountCentimes,
            taxRateBp: line.taxRateBp,
            lineTotalCentimes: line.lineTotalCentimes,
          ),
      ],
    );
  }
}
