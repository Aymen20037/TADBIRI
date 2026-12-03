import 'package:drift/drift.dart';

import 'reference_tables.dart';
import 'catalog_tables.dart';
import 'sales_tables.dart';
import 'security_tables.dart';

@DataClassName('CashSessionRow')
class CashSessions extends Table {
  TextColumn get id => text()();
  TextColumn get number => text().unique()();
  TextColumn get userId => text().nullable().references(Users, #id)();
  TextColumn get status => text()();
  IntColumn get openedAt => integer()();
  IntColumn get closedAt => integer().nullable()();
  IntColumn get openingCentimes => integer()();
  IntColumn get countedClosingCentimes => integer().nullable()();
  IntColumn get expectedClosingCentimes => integer().nullable()();
  IntColumn get differenceCentimes => integer().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (status IN ('open', 'closed'))",
    'CHECK (opening_centimes >= 0)',
  ];
}

@DataClassName('CashMovementRow')
class CashMovements extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(CashSessions, #id)();
  TextColumn get type => text()();
  IntColumn get amountCentimes => integer()();
  TextColumn get paymentId => text().nullable().references(Payments, #id)();
  TextColumn get referenceType => text().nullable()();
  TextColumn get referenceId => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get occurredAt => integer()();
  TextColumn get userId => text().nullable().references(Users, #id)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (type IN ('sale_in','customer_in','purchase_out','supplier_out',"
        "'expense_out','deposit_in','withdrawal_out','adjustment'))",
    'CHECK (amount_centimes <> 0)',
  ];
}

@DataClassName('ExpenseRow')
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get number => text().unique()();
  TextColumn get categoryId => text().references(ExpenseCategories, #id)();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
  IntColumn get amountCentimes => integer()();
  IntColumn get taxCentimes => integer().withDefault(const Constant(0))();
  TextColumn get methodId =>
      text().nullable().references(PaymentMethods, #id)();
  TextColumn get cashSessionId =>
      text().nullable().references(CashSessions, #id)();
  IntColumn get expenseDate => integer()();
  TextColumn get description => text().nullable()();
  TextColumn get attachmentPath => text().nullable()();
  TextColumn get userId => text().nullable().references(Users, #id)();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (amount_centimes > 0)',
    'CHECK (tax_centimes >= 0)',
    'CHECK (tax_centimes <= amount_centimes)',
  ];
}

@DataClassName('DocumentRow')
class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get number => text().unique()();
  TextColumn get status => text()();
  TextColumn get customerId => text().nullable().references(Customers, #id)();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
  TextColumn get saleId => text().nullable().references(Sales, #id)();
  TextColumn get purchaseId => text().nullable().references(Purchases, #id)();
  IntColumn get issueDate => integer()();
  IntColumn get dueDate => integer().nullable()();
  IntColumn get subtotalCentimes => integer()();
  IntColumn get discountCentimes => integer().withDefault(const Constant(0))();
  IntColumn get taxCentimes => integer().withDefault(const Constant(0))();
  IntColumn get totalCentimes => integer()();
  TextColumn get notes => text().nullable()();
  TextColumn get footer => text().nullable()();
  TextColumn get partyName => text().nullable()();
  TextColumn get partyAddress => text().nullable()();
  TextColumn get partyPhone => text().nullable()();
  TextColumn get partyTaxId => text().nullable()();
  TextColumn get shopName => text().withDefault(const Constant(''))();
  TextColumn get shopAddress => text().nullable()();
  TextColumn get shopPhone => text().nullable()();
  TextColumn get shopTaxId => text().nullable()();
  TextColumn get currencySymbol => text().withDefault(const Constant('DH'))();
  IntColumn get paidCentimes => integer().withDefault(const Constant(0))();
  IntColumn get dueCentimes => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get userId => text().nullable().references(Users, #id)();
  IntColumn get cancelledAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (type IN ('invoice','quote','purchase_order','delivery_note','receipt'))",
    "CHECK (status IN ('draft','issued','cancelled'))",
    'CHECK (subtotal_centimes >= 0)',
    'CHECK (discount_centimes >= 0)',
    'CHECK (tax_centimes >= 0)',
    'CHECK (total_centimes >= 0)',
  ];
}

@DataClassName('DocumentItemRow')
class DocumentItems extends Table {
  TextColumn get id => text()();
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text().nullable().references(Products, #id)();
  TextColumn get description => text()();
  IntColumn get qtyMilli => integer()();
  IntColumn get unitPriceCentimes => integer()();
  IntColumn get discountCentimes => integer().withDefault(const Constant(0))();
  IntColumn get taxRateBp => integer().withDefault(const Constant(0))();
  IntColumn get lineTotalCentimes => integer()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  TextColumn get unitSymbol => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (qty_milli > 0)',
    'CHECK (unit_price_centimes >= 0)',
    'CHECK (discount_centimes >= 0)',
    'CHECK (tax_rate_bp >= 0)',
    'CHECK (line_total_centimes >= 0)',
  ];
}
