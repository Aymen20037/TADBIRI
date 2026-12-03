import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../payments/domain/payment.dart';
import '../../purchases/domain/purchase.dart';
import '../../purchases/presentation/purchases_providers.dart';
import '../../sales/domain/sale.dart';
import '../../sales/presentation/sales_providers.dart';
import '../domain/party.dart';

final customerSearchProvider = NotifierProvider<CustomerSearch, String>(
  CustomerSearch.new,
);

class CustomerSearch extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String value) => state = value;
}

final supplierSearchProvider = NotifierProvider<SupplierSearch, String>(
  SupplierSearch.new,
);

class SupplierSearch extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String value) => state = value;
}

final customersListProvider = FutureProvider<List<Customer>>(
  (ref) => ref
      .watch(partiesDaoProvider)
      .listCustomers(query: ref.watch(customerSearchProvider)),
);

final suppliersListProvider = FutureProvider<List<Supplier>>(
  (ref) => ref
      .watch(partiesDaoProvider)
      .listSuppliers(query: ref.watch(supplierSearchProvider)),
);

final customerSalesProvider = FutureProvider.family<List<Sale>, String>(
  (ref, id) => ref.watch(salesServiceProvider).list(customerId: id),
);

final customerPaymentsProvider = FutureProvider.family<List<Payment>, String>(
  (ref, id) => ref.watch(paymentsDaoProvider).forCustomer(id),
);

final supplierPurchasesProvider = FutureProvider.family<List<Purchase>, String>(
  (ref, id) async {
    final items = await ref.watch(purchasesServiceProvider).list();
    return items.where((item) => item.supplierId == id).toList();
  },
);

final supplierPaymentsProvider = FutureProvider.family<List<Payment>, String>(
  (ref, id) => ref.watch(paymentsDaoProvider).forSupplier(id),
);
