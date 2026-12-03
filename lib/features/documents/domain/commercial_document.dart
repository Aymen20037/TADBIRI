enum CommercialDocumentType {
  invoice('invoice', 'FAC'),
  quote('quote', 'DEV'),
  purchaseOrder('purchase_order', 'BC'),
  deliveryNote('delivery_note', 'BL'),
  receipt('receipt', 'REC');

  const CommercialDocumentType(this.dbValue, this.prefix);
  final String dbValue;
  final String prefix;

  static CommercialDocumentType fromDb(String value) =>
      values.firstWhere((type) => type.dbValue == value, orElse: () => invoice);
}

final class CommercialDocumentItem {
  const CommercialDocumentItem({
    required this.description,
    required this.qtyMilli,
    required this.unitPriceCentimes,
    required this.discountCentimes,
    required this.taxRateBp,
    required this.lineTotalCentimes,
    this.productId,
    this.unitSymbol,
  });
  final String? productId;
  final String description;
  final String? unitSymbol;
  final int qtyMilli;
  final int unitPriceCentimes;
  final int discountCentimes;
  final int taxRateBp;
  final int lineTotalCentimes;
}

final class CommercialDocument {
  const CommercialDocument({
    required this.id,
    required this.type,
    required this.number,
    required this.status,
    required this.issueDate,
    required this.subtotalCentimes,
    required this.discountCentimes,
    required this.taxCentimes,
    required this.totalCentimes,
    required this.paidCentimes,
    required this.dueCentimes,
    required this.shopName,
    required this.currencySymbol,
    required this.items,
    this.partyName,
    this.partyAddress,
    this.partyPhone,
    this.partyTaxId,
    this.shopAddress,
    this.shopPhone,
    this.shopTaxId,
    this.notes,
    this.footer,
    this.saleId,
    this.purchaseId,
  });
  final String id;
  final CommercialDocumentType type;
  final String number;
  final String status;
  final int issueDate;
  final int subtotalCentimes;
  final int discountCentimes;
  final int taxCentimes;
  final int totalCentimes;
  final int paidCentimes;
  final int dueCentimes;
  final String shopName;
  final String currencySymbol;
  final String? partyName;
  final String? partyAddress;
  final String? partyPhone;
  final String? partyTaxId;
  final String? shopAddress;
  final String? shopPhone;
  final String? shopTaxId;
  final String? notes;
  final String? footer;
  final String? saleId;
  final String? purchaseId;
  final List<CommercialDocumentItem> items;
}

final class QuoteLineInput {
  const QuoteLineInput({
    required this.description,
    required this.qtyMilli,
    required this.unitPriceCentimes,
    this.productId,
    this.unitSymbol,
    this.discountCentimes = 0,
    this.taxRateBp = 0,
  });
  final String? productId;
  final String description;
  final String? unitSymbol;
  final int qtyMilli;
  final int unitPriceCentimes;
  final int discountCentimes;
  final int taxRateBp;
}
