import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/values/price_tier.dart';
import '../../../features/parties/domain/party.dart';
import '../app_database.dart';
import '../tables/sales_tables.dart';

part 'parties_dao.g.dart';

/// Acces aux clients et fournisseurs.
///
/// Les soldes sont calcules par agregation (somme des restes dus), jamais
/// stockes : c'est la seule facon de garantir qu'ils restent justes.
@DriftAccessor(tables: [Customers, Suppliers, Sales, Purchases])
class PartiesDao extends DatabaseAccessor<AppDatabase> with _$PartiesDaoMixin {
  PartiesDao(super.db);

  static const Uuid _uuid = Uuid();

  // --- Clients -------------------------------------------------------------

  Future<List<Customer>> listCustomers({String? query}) async {
    final statement = select(customers)..where((t) => t.deletedAt.isNull());
    final trimmed = query?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final term = '%$trimmed%';
      statement.where((t) => t.name.like(term) | t.phone.like(term));
    }
    statement.orderBy([(t) => OrderingTerm.asc(t.name)]);
    final rows = await statement.get();

    final balances = await _customerBalances();
    return rows
        .map(
          (row) => Customer(
            id: row.id,
            name: row.name,
            nameAr: row.nameAr,
            phone: row.phone,
            email: row.email,
            address: row.address,
            city: row.city,
            priceTier: PriceTier.fromDb(row.priceTier),
            creditLimitCentimes: row.creditLimitCentimes,
            balanceCentimes: balances[row.id] ?? 0,
          ),
        )
        .toList();
  }

  Future<Customer?> customer(String id) async {
    final row = await (select(
      customers,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return Customer(
      id: row.id,
      name: row.name,
      nameAr: row.nameAr,
      phone: row.phone,
      email: row.email,
      address: row.address,
      city: row.city,
      priceTier: PriceTier.fromDb(row.priceTier),
      creditLimitCentimes: row.creditLimitCentimes,
      balanceCentimes: await customerBalance(id),
    );
  }

  Future<String> createCustomer({
    required String name,
    String? nameAr,
    String? phone,
    String? email,
    String? address,
    String? city,
    PriceTier priceTier = PriceTier.retail,
    int creditLimitCentimes = 0,
  }) async {
    final id = _uuid.v7();
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(customers).insert(
      CustomersCompanion.insert(
        id: id,
        name: name.trim(),
        nameAr: Value(_emptyToNull(nameAr)),
        phone: Value(_emptyToNull(phone)),
        email: Value(_emptyToNull(email)),
        address: Value(_emptyToNull(address)),
        city: Value(_emptyToNull(city)),
        priceTier: Value(priceTier.dbValue),
        creditLimitCentimes: Value(creditLimitCentimes),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  Future<void> updateCustomer({
    required String id,
    required String name,
    String? nameAr,
    String? phone,
    String? email,
    String? address,
    String? city,
    PriceTier? priceTier,
    int? creditLimitCentimes,
  }) async {
    await (update(customers)..where((t) => t.id.equals(id))).write(
      CustomersCompanion(
        name: Value(name.trim()),
        nameAr: Value(_emptyToNull(nameAr)),
        phone: Value(_emptyToNull(phone)),
        email: Value(_emptyToNull(email)),
        address: Value(_emptyToNull(address)),
        city: Value(_emptyToNull(city)),
        priceTier: priceTier == null
            ? const Value.absent()
            : Value(priceTier.dbValue),
        creditLimitCentimes: creditLimitCentimes == null
            ? const Value.absent()
            : Value(creditLimitCentimes),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> archiveCustomer(String id) async {
    await (update(customers)..where((t) => t.id.equals(id))).write(
      CustomersCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
        isActive: const Value(false),
      ),
    );
  }

  Future<int> customerBalance(String customerId) async {
    final balances = await _customerBalances();
    return balances[customerId] ?? 0;
  }

  Future<Map<String, int>> _customerBalances() async {
    final rows = await customSelect(
      'SELECT customer_id, COALESCE(SUM(due_centimes), 0) AS due '
      "FROM sales WHERE status = 'validated' AND customer_id IS NOT NULL "
      'GROUP BY customer_id',
      readsFrom: {sales},
    ).get();
    return {
      for (final row in rows)
        row.read<String>('customer_id'): row.read<int>('due'),
    };
  }

  // --- Fournisseurs --------------------------------------------------------

  Future<List<Supplier>> listSuppliers({String? query}) async {
    final statement = select(suppliers)..where((t) => t.deletedAt.isNull());
    final trimmed = query?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final term = '%$trimmed%';
      statement.where((t) => t.name.like(term) | t.phone.like(term));
    }
    statement.orderBy([(t) => OrderingTerm.asc(t.name)]);
    final rows = await statement.get();

    final balances = await _supplierBalances();
    return rows
        .map(
          (row) => Supplier(
            id: row.id,
            name: row.name,
            nameAr: row.nameAr,
            companyName: row.companyName,
            phone: row.phone,
            email: row.email,
            address: row.address,
            city: row.city,
            ice: row.ice,
            balanceCentimes: balances[row.id] ?? 0,
          ),
        )
        .toList();
  }

  Future<Supplier?> supplier(String id) async {
    final row = await (select(
      suppliers,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return Supplier(
      id: row.id,
      name: row.name,
      nameAr: row.nameAr,
      companyName: row.companyName,
      phone: row.phone,
      email: row.email,
      address: row.address,
      city: row.city,
      ice: row.ice,
      balanceCentimes: await supplierBalance(id),
    );
  }

  Future<String> createSupplier({
    required String name,
    String? nameAr,
    String? companyName,
    String? phone,
    String? email,
    String? address,
    String? city,
    String? ice,
  }) async {
    final id = _uuid.v7();
    final now = DateTime.now().millisecondsSinceEpoch;
    await into(suppliers).insert(
      SuppliersCompanion.insert(
        id: id,
        name: name.trim(),
        nameAr: Value(_emptyToNull(nameAr)),
        companyName: Value(_emptyToNull(companyName)),
        phone: Value(_emptyToNull(phone)),
        email: Value(_emptyToNull(email)),
        address: Value(_emptyToNull(address)),
        city: Value(_emptyToNull(city)),
        ice: Value(_emptyToNull(ice)),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  Future<void> updateSupplier({
    required String id,
    required String name,
    String? nameAr,
    String? companyName,
    String? phone,
    String? email,
    String? address,
    String? city,
    String? ice,
  }) async {
    await (update(suppliers)..where((t) => t.id.equals(id))).write(
      SuppliersCompanion(
        name: Value(name.trim()),
        nameAr: Value(_emptyToNull(nameAr)),
        companyName: Value(_emptyToNull(companyName)),
        phone: Value(_emptyToNull(phone)),
        email: Value(_emptyToNull(email)),
        address: Value(_emptyToNull(address)),
        city: Value(_emptyToNull(city)),
        ice: Value(_emptyToNull(ice)),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> archiveSupplier(String id) async {
    await (update(suppliers)..where((t) => t.id.equals(id))).write(
      SuppliersCompanion(
        deletedAt: Value(DateTime.now().millisecondsSinceEpoch),
        isActive: const Value(false),
      ),
    );
  }

  Future<int> supplierBalance(String supplierId) async {
    final balances = await _supplierBalances();
    return balances[supplierId] ?? 0;
  }

  Future<Map<String, int>> _supplierBalances() async {
    final rows = await customSelect(
      'SELECT supplier_id, '
      'COALESCE(SUM(received_total_centimes - paid_centimes), 0) AS due '
      'FROM purchases WHERE status <> \'cancelled\' AND supplier_id IS NOT NULL '
      'GROUP BY supplier_id',
      readsFrom: {purchases},
    ).get();
    return {
      for (final row in rows)
        row.read<String>('supplier_id'): row.read<int>('due'),
    };
  }

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
