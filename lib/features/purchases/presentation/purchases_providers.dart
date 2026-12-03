import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../products/presentation/products_providers.dart';
import '../../sales/presentation/sales_providers.dart';
import '../data/purchases_dao.dart';
import '../domain/purchase.dart';
import '../domain/purchases_service.dart';

final purchasesDaoProvider = Provider<PurchasesDao>(
  (ref) => PurchasesDao(ref.watch(appDatabaseProvider)),
);

final purchasesServiceProvider = Provider<PurchasesService>(
  (ref) => PurchasesService(
    database: ref.watch(appDatabaseProvider),
    purchasesDao: ref.watch(purchasesDaoProvider),
    stockService: ref.watch(stockServiceProvider),
    stockDao: ref.watch(stockDaoProvider),
    productsDao: ref.watch(productsDaoProvider),
    numberingDao: ref.watch(numberingDaoProvider),
    paymentsDao: ref.watch(paymentsDaoProvider),
    auditDao: ref.watch(auditDaoProvider),
  ),
);

final purchasesListProvider = FutureProvider<List<Purchase>>(
  (ref) => ref.watch(purchasesServiceProvider).list(),
);
