import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/database/daos/numbering_dao.dart';
import '../data/finance_dao.dart';
import '../domain/finance.dart';
import '../domain/finance_service.dart';

final financeDaoProvider = Provider<FinanceDao>(
  (ref) => FinanceDao(ref.watch(appDatabaseProvider)),
);

final financeServiceProvider = Provider<FinanceService>(
  (ref) => FinanceService(
    database: ref.watch(appDatabaseProvider),
    dao: ref.watch(financeDaoProvider),
    numberingDao: NumberingDao(ref.watch(appDatabaseProvider)),
    auditDao: ref.watch(auditDaoProvider),
  ),
);

final openCashSessionProvider = FutureProvider<CashSessionSummary?>(
  (ref) => ref.watch(financeServiceProvider).openSession(),
);

final cashSessionsProvider = FutureProvider<List<CashSessionSummary>>(
  (ref) => ref.watch(financeServiceProvider).recentSessions(),
);

final expensesProvider = FutureProvider<List<ExpenseSummary>>(
  (ref) => ref.watch(financeServiceProvider).expenses(),
);

final expenseCategoriesProvider = FutureProvider<List<ExpenseCategoryOption>>(
  (ref) => ref.watch(financeServiceProvider).categories(),
);

final financeMethodsProvider = FutureProvider(
  (ref) => ref.watch(financeServiceProvider).methods(),
);

final financeOverviewProvider = FutureProvider<FinanceOverview>(
  (ref) => ref.watch(financeServiceProvider).overview(),
);

void invalidateFinance(Ref ref) {
  ref.invalidate(openCashSessionProvider);
  ref.invalidate(cashSessionsProvider);
  ref.invalidate(expensesProvider);
  ref.invalidate(financeOverviewProvider);
}
