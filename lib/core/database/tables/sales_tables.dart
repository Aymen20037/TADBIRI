import 'package:drift/drift.dart';

import 'catalog_tables.dart';
import 'reference_tables.dart';

/// Clients du commerce.
///
/// Les soldes ne sont **jamais** stockes : ils se calculent a partir des ventes
/// validees et des paiements. Un solde stocke finit toujours par deriver.
@DataClassName('CustomerRow')
class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameAr => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get phone2 => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get city => text().nullable()();

  /// Niveau de prix applique par defaut : `retail`, `semi_wholesale`,
  /// `wholesale`, `carton`.
  TextColumn get priceTier => text().withDefault(const Constant('retail'))();

  /// 0 = pas de limite de credit.
  IntColumn get creditLimitCentimes =>
      integer().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (price_tier IN ('retail', 'semi_wholesale', 'wholesale', 'carton'))",
    'CHECK (credit_limit_centimes >= 0)',
  ];
}

/// Fournisseurs.
@DataClassName('SupplierRow')
class Suppliers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameAr => text().nullable()();
  TextColumn get companyName => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get phone2 => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get city => text().nullable()();
  TextColumn get ice => text().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Ventes.
///
/// Une vente `validated` n'est jamais modifiee dans ses montants : la correction
/// passe par une annulation tracee (mouvements compensatoires + statut).
@DataClassName('SaleRow')
class Sales extends Table {
  TextColumn get id => text()();
  TextColumn get number => text().unique()();
  TextColumn get customerId => text().nullable().references(Customers, #id)();
  TextColumn get userId => text().nullable()();

  /// `validated`, `cancelled`. (Le brouillon n'est pas persiste : le panier vit
  /// en memoire jusqu'a la validation.)
  TextColumn get status => text().withDefault(const Constant('validated'))();

  TextColumn get priceTier => text().withDefault(const Constant('retail'))();

  IntColumn get subtotalCentimes => integer().withDefault(const Constant(0))();
  IntColumn get lineDiscountCentimes =>
      integer().withDefault(const Constant(0))();
  TextColumn get discountType => text().nullable()();
  IntColumn get discountValue => integer().nullable()();
  IntColumn get discountCentimes => integer().withDefault(const Constant(0))();
  IntColumn get taxCentimes => integer().withDefault(const Constant(0))();
  IntColumn get totalCentimes => integer().withDefault(const Constant(0))();
  IntColumn get costTotalCentimes => integer().withDefault(const Constant(0))();
  IntColumn get paidCentimes => integer().withDefault(const Constant(0))();
  IntColumn get dueCentimes => integer().withDefault(const Constant(0))();

  TextColumn get note => text().nullable()();
  IntColumn get soldAt => integer()();
  IntColumn get businessDate => integer()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  IntColumn get cancelledAt => integer().nullable()();
  TextColumn get cancelledBy => text().nullable()();
  TextColumn get cancelReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (status IN ('validated', 'cancelled'))",
    "CHECK (price_tier IN ('retail', 'semi_wholesale', 'wholesale', 'carton'))",
    'CHECK (subtotal_centimes >= 0)',
    'CHECK (line_discount_centimes >= 0)',
    'CHECK (discount_centimes >= 0)',
    'CHECK (tax_centimes >= 0)',
    'CHECK (total_centimes >= 0)',
    'CHECK (cost_total_centimes >= 0)',
    'CHECK (paid_centimes >= 0)',
    'CHECK (due_centimes >= 0)',
    "CHECK (status = 'cancelled' OR paid_centimes + due_centimes = total_centimes)",
  ];
}

/// Lignes de vente : nom, unite et cout sont **figes** au moment de la vente.
@DataClassName('SaleItemRow')
class SaleItems extends Table {
  TextColumn get id => text()();
  TextColumn get saleId =>
      text().references(Sales, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get variantId => text().references(ProductVariants, #id)();
  TextColumn get productNameSnapshot => text()();
  TextColumn get unitSymbolSnapshot => text().nullable()();

  IntColumn get qtyMilli => integer()();
  IntColumn get unitPriceCentimes => integer()();
  TextColumn get discountType => text().nullable()();
  IntColumn get discountValue => integer().nullable()();
  IntColumn get discountCentimes => integer().withDefault(const Constant(0))();
  IntColumn get taxRateBp => integer().withDefault(const Constant(0))();
  IntColumn get lineTotalCentimes => integer()();
  IntColumn get costUnitCentimes => integer().withDefault(const Constant(0))();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (qty_milli > 0)',
    'CHECK (unit_price_centimes >= 0)',
    'CHECK (discount_centimes >= 0)',
    'CHECK (tax_rate_bp >= 0)',
    'CHECK (line_total_centimes >= 0)',
    'CHECK (cost_unit_centimes >= 0)',
  ];
}

/// Achats (commandes et receptions).
@DataClassName('PurchaseRow')
class Purchases extends Table {
  TextColumn get id => text()();
  TextColumn get number => text().unique()();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
  TextColumn get userId => text().nullable()();

  /// `ordered`, `partially_received`, `received`, `cancelled`.
  TextColumn get status => text().withDefault(const Constant('ordered'))();

  IntColumn get subtotalCentimes => integer().withDefault(const Constant(0))();
  IntColumn get discountCentimes => integer().withDefault(const Constant(0))();
  IntColumn get totalCentimes => integer().withDefault(const Constant(0))();
  IntColumn get receivedTotalCentimes =>
      integer().withDefault(const Constant(0))();
  IntColumn get paidCentimes => integer().withDefault(const Constant(0))();
  IntColumn get dueCentimes => integer().withDefault(const Constant(0))();

  TextColumn get note => text().nullable()();
  IntColumn get orderedAt => integer()();
  IntColumn get receivedAt => integer().nullable()();
  IntColumn get businessDate => integer()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  IntColumn get cancelledAt => integer().nullable()();
  TextColumn get cancelledBy => text().nullable()();
  TextColumn get cancelReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (status IN ('ordered', 'partially_received', 'received', 'cancelled'))",
    'CHECK (subtotal_centimes >= 0)',
    'CHECK (discount_centimes >= 0)',
    'CHECK (total_centimes >= 0)',
    'CHECK (received_total_centimes >= 0)',
    'CHECK (received_total_centimes <= total_centimes)',
    'CHECK (paid_centimes >= 0)',
    'CHECK (paid_centimes <= total_centimes)',
    'CHECK (due_centimes >= 0)',
    "CHECK (status = 'cancelled' OR due_centimes = CASE "
        'WHEN received_total_centimes > paid_centimes '
        'THEN received_total_centimes - paid_centimes ELSE 0 END)',
  ];
}

@DataClassName('PurchaseItemRow')
class PurchaseItems extends Table {
  TextColumn get id => text()();
  TextColumn get purchaseId =>
      text().references(Purchases, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text().references(Products, #id)();
  TextColumn get variantId => text().references(ProductVariants, #id)();

  IntColumn get qtyOrderedMilli => integer()();
  IntColumn get qtyReceivedMilli => integer().withDefault(const Constant(0))();
  IntColumn get unitCostCentimes => integer()();
  IntColumn get lineTotalCentimes => integer()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (qty_ordered_milli > 0)',
    'CHECK (qty_received_milli >= 0)',
    'CHECK (qty_received_milli <= qty_ordered_milli)',
    'CHECK (unit_cost_centimes >= 0)',
    'CHECK (line_total_centimes >= 0)',
  ];
}

/// Paiements, encaissements et decaissements (un seul tableau, deux sens).
@DataClassName('PaymentRow')
class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get number => text().unique()();

  /// `in` (encaissement client) ou `out` (reglement fournisseur).
  TextColumn get direction => text()();
  TextColumn get methodId => text().references(PaymentMethods, #id)();
  IntColumn get amountCentimes => integer()();

  TextColumn get saleId => text().nullable().references(Sales, #id)();
  TextColumn get purchaseId => text().nullable().references(Purchases, #id)();
  TextColumn get customerId => text().nullable().references(Customers, #id)();
  TextColumn get supplierId => text().nullable().references(Suppliers, #id)();
  TextColumn get cashSessionId => text().nullable()();

  TextColumn get reference => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get occurredAt => integer()();
  IntColumn get businessDate => integer()();
  TextColumn get userId => text().nullable()();
  IntColumn get createdAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (direction IN ('in', 'out'))",
    'CHECK (amount_centimes > 0)',
  ];
}
