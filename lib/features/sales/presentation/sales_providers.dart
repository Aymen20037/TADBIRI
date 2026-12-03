import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/daos/numbering_dao.dart';
import '../../../core/database/daos/parties_dao.dart';
import '../../../core/database/daos/payments_dao.dart';
import '../../../core/database/database_providers.dart';
import '../../products/presentation/products_providers.dart';
import '../../parties/domain/party.dart';
import '../../payments/domain/payment.dart';
import '../../products/domain/product.dart';
import '../data/sales_dao.dart';
import '../domain/sale.dart';
import '../domain/sales_service.dart';

final Provider<NumberingDao> numberingDaoProvider = Provider<NumberingDao>(
  (ref) => NumberingDao(ref.watch(appDatabaseProvider)),
);

final Provider<PartiesDao> partiesDaoProvider = Provider<PartiesDao>(
  (ref) => PartiesDao(ref.watch(appDatabaseProvider)),
);

final Provider<PaymentsDao> paymentsDaoProvider = Provider<PaymentsDao>(
  (ref) => PaymentsDao(ref.watch(appDatabaseProvider)),
);

final Provider<SalesDao> salesDaoProvider = Provider<SalesDao>(
  (ref) => SalesDao(ref.watch(appDatabaseProvider)),
);

final Provider<SalesService> salesServiceProvider = Provider<SalesService>(
  (ref) => SalesService(
    database: ref.watch(appDatabaseProvider),
    salesDao: ref.watch(salesDaoProvider),
    stockService: ref.watch(stockServiceProvider),
    productsDao: ref.watch(productsDaoProvider),
    numberingDao: ref.watch(numberingDaoProvider),
    paymentsDao: ref.watch(paymentsDaoProvider),
    partiesDao: ref.watch(partiesDaoProvider),
    auditDao: ref.watch(auditDaoProvider),
  ),
);

final FutureProvider<List<Sale>> salesListProvider = FutureProvider<List<Sale>>(
  (ref) => ref.watch(salesServiceProvider).list(),
);

final saleDetailProvider = FutureProvider.family<Sale?, String>(
  (ref, id) => ref.watch(salesServiceProvider).findById(id),
);

final posProductsProvider = FutureProvider.family<List<Product>, String>(
  (ref, query) => ref.watch(productServiceProvider).search(query: query),
);

final FutureProvider<List<Customer>> customersProvider =
    FutureProvider<List<Customer>>(
      (ref) => ref.watch(partiesDaoProvider).listCustomers(),
    );

final FutureProvider<List<PaymentMethodOption>> paymentMethodsProvider =
    FutureProvider<List<PaymentMethodOption>>(
      (ref) => ref.watch(paymentsDaoProvider).activeMethods(),
    );

void invalidateSalesViews(WidgetRef ref) {
  ref.invalidate(salesListProvider);
  ref.invalidate(saleDetailProvider);
}
