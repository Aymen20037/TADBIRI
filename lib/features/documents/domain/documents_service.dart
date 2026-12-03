import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/app_settings_dao.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/database/daos/numbering_dao.dart';
import '../../../core/database/daos/parties_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/dates.dart';
import '../../../core/values/rounding.dart';
import '../../purchases/data/purchases_dao.dart';
import '../../sales/data/sales_dao.dart';
import '../data/documents_dao.dart';
import 'commercial_document.dart';

final class DocumentsService {
  DocumentsService({
    required AppDatabase database,
    required DocumentsDao documentsDao,
    required SalesDao salesDao,
    required PurchasesDao purchasesDao,
    required PartiesDao partiesDao,
    required AppSettingsDao settingsDao,
    required NumberingDao numberingDao,
    required AuditDao auditDao,
  }) : _db = database,
       _documents = documentsDao,
       _sales = salesDao,
       _purchases = purchasesDao,
       _parties = partiesDao,
       _settings = settingsDao,
       _numbering = numberingDao,
       _audit = auditDao;

  final AppDatabase _db;
  final DocumentsDao _documents;
  final SalesDao _sales;
  final PurchasesDao _purchases;
  final PartiesDao _parties;
  final AppSettingsDao _settings;
  final NumberingDao _numbering;
  final AuditDao _audit;
  static const Uuid _uuid = Uuid();

  Future<List<CommercialDocument>> list() => _documents.list();
  Future<CommercialDocument?> findById(String id) => _documents.findById(id);

  Future<String> createFromSale({
    required String saleId,
    required CommercialDocumentType type,
    String? notes,
  }) async {
    if (type != CommercialDocumentType.invoice &&
        type != CommercialDocumentType.deliveryNote &&
        type != CommercialDocumentType.receipt) {
      throw ValidationFailure(
        ValidationField.other,
        'Type incompatible avec une vente.',
      );
    }
    final sale = await _sales.findById(saleId);
    if (sale == null) throw NotFoundFailure('sale', 'Vente introuvable.');
    if (sale.isCancelled) {
      throw ConflictFailure(
        ConflictReason.immutableSale,
        'La vente est annulée.',
      );
    }
    final customer = sale.customerId == null
        ? null
        : await _parties.customer(sale.customerId!);
    return _insert(
      type: type,
      customerId: sale.customerId,
      saleId: sale.id,
      partyName: customer?.name ?? sale.customerName,
      partyAddress: _address(customer?.address, customer?.city),
      partyPhone: customer?.phone,
      subtotal: sale.subtotalCentimes,
      discount: sale.discountCentimes,
      tax: sale.taxCentimes,
      total: sale.totalCentimes,
      paid: sale.paidCentimes,
      due: sale.dueCentimes,
      notes: notes ?? sale.note,
      lines: [
        for (final item in sale.items)
          QuoteLineInput(
            productId: item.productId,
            description: item.productName,
            unitSymbol: item.unitSymbol,
            qtyMilli: item.qtyMilli,
            unitPriceCentimes: item.unitPriceCentimes,
            discountCentimes: item.discountCentimes,
          ),
      ],
    );
  }

  Future<String> createFromPurchase(String purchaseId) async {
    final purchase = await _purchases.findById(purchaseId);
    if (purchase == null) {
      throw NotFoundFailure('purchase', 'Achat introuvable.');
    }
    if (purchase.status.isCancelled) {
      throw ConflictFailure(ConflictReason.other, 'La commande est annulée.');
    }
    final supplier = purchase.supplierId == null
        ? null
        : await _parties.supplier(purchase.supplierId!);
    return _insert(
      type: CommercialDocumentType.purchaseOrder,
      supplierId: purchase.supplierId,
      purchaseId: purchase.id,
      partyName:
          supplier?.companyName ?? supplier?.name ?? purchase.supplierName,
      partyAddress: _address(supplier?.address, supplier?.city),
      partyPhone: supplier?.phone,
      partyTaxId: supplier?.ice,
      subtotal: purchase.subtotalCentimes,
      discount: purchase.discountCentimes,
      tax: 0,
      total: purchase.totalCentimes,
      paid: purchase.paidCentimes,
      due: purchase.dueCentimes,
      notes: purchase.note,
      lines: [
        for (final item in purchase.items)
          QuoteLineInput(
            productId: item.productId,
            description: item.productName,
            unitSymbol: item.unitSymbol,
            qtyMilli: item.qtyOrderedMilli,
            unitPriceCentimes: item.unitCostCentimes,
          ),
      ],
    );
  }

  Future<String> createQuote({
    String? customerId,
    required List<QuoteLineInput> lines,
    String? notes,
  }) async {
    if (lines.isEmpty) {
      throw ValidationFailure(
        ValidationField.required_,
        'Le devis doit contenir une ligne.',
      );
    }
    final customer = customerId == null
        ? null
        : await _parties.customer(customerId);
    var subtotal = 0;
    for (final line in lines) {
      if (line.qtyMilli <= 0 ||
          line.unitPriceCentimes < 0 ||
          line.description.trim().isEmpty) {
        throw ValidationFailure(
          ValidationField.other,
          'Ligne de devis invalide.',
        );
      }
      subtotal += _lineTotal(line);
    }
    return _insert(
      type: CommercialDocumentType.quote,
      customerId: customerId,
      partyName: customer?.name,
      partyAddress: _address(customer?.address, customer?.city),
      partyPhone: customer?.phone,
      subtotal: subtotal,
      discount: 0,
      tax: 0,
      total: subtotal,
      paid: 0,
      due: subtotal,
      notes: notes,
      lines: lines,
    );
  }

  Future<String> _insert({
    required CommercialDocumentType type,
    required int subtotal,
    required int discount,
    required int tax,
    required int total,
    required int paid,
    required int due,
    required List<QuoteLineInput> lines,
    String? customerId,
    String? supplierId,
    String? saleId,
    String? purchaseId,
    String? partyName,
    String? partyAddress,
    String? partyPhone,
    String? partyTaxId,
    String? notes,
  }) async {
    final shop = await _settings.ensureShopSettings();
    final now = DateTime.now();
    return _db.transaction(() async {
      final id = _uuid.v7();
      final number = await _numbering.nextNumber(
        docType: type.dbValue,
        prefix: type.prefix,
        year: now.year,
      );
      await _db
          .into(_db.documents)
          .insert(
            DocumentsCompanion.insert(
              id: id,
              type: type.dbValue,
              number: number,
              status: 'issued',
              customerId: Value(customerId),
              supplierId: Value(supplierId),
              saleId: Value(saleId),
              purchaseId: Value(purchaseId),
              issueDate: businessDateOf(now),
              subtotalCentimes: subtotal,
              discountCentimes: Value(discount),
              taxCentimes: Value(tax),
              totalCentimes: total,
              paidCentimes: Value(paid),
              dueCentimes: Value(due),
              partyName: Value(partyName),
              partyAddress: Value(partyAddress),
              partyPhone: Value(partyPhone),
              partyTaxId: Value(partyTaxId),
              shopName: Value(shop.shopName),
              shopAddress: Value(_address(shop.address, shop.city)),
              shopPhone: Value(shop.phone),
              shopTaxId: Value(shop.ice),
              currencySymbol: Value(shop.currencySymbol),
              notes: Value(notes),
              createdAt: now.millisecondsSinceEpoch,
              updatedAt: now.millisecondsSinceEpoch,
            ),
          );
      await _db.batch((batch) {
        batch.insertAll(_db.documentItems, [
          for (var index = 0; index < lines.length; index++)
            DocumentItemsCompanion.insert(
              id: _uuid.v7(),
              documentId: id,
              productId: Value(lines[index].productId),
              description: lines[index].description.trim(),
              qtyMilli: lines[index].qtyMilli,
              unitPriceCentimes: lines[index].unitPriceCentimes,
              discountCentimes: Value(lines[index].discountCentimes),
              taxRateBp: Value(lines[index].taxRateBp),
              lineTotalCentimes: _lineTotal(lines[index]),
              unitSymbol: Value(lines[index].unitSymbol),
              position: Value(index),
            ),
        ]);
      });
      await _audit.record(
        action: 'document.issued',
        entityType: 'document',
        entityId: id,
      );
      return id;
    });
  }

  int _lineTotal(QuoteLineInput line) =>
      divideRoundInt(line.qtyMilli * line.unitPriceCentimes, 1000) -
      line.discountCentimes;

  String? _address(String? address, String? city) => [address, city]
      .whereType<String>()
      .where((v) => v.trim().isNotEmpty)
      .join(', ')
      .nullIfEmpty;
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
