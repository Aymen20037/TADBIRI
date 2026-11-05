import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../data/dashboard_dao.dart';
import '../domain/catalog_summary.dart';

final Provider<DashboardDao> dashboardDaoProvider = Provider<DashboardDao>(
  (ref) => DashboardDao(ref.watch(appDatabaseProvider)),
);

/// Indicateurs reels du catalogue et du stock.
final FutureProvider<CatalogSummary> catalogSummaryProvider =
    FutureProvider<CatalogSummary>(
      (ref) => ref.watch(dashboardDaoProvider).catalogSummary(),
    );
