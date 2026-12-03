import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/database/daos/numbering_dao.dart';
import '../../../core/database/daos/parties_dao.dart';
import '../../../features/purchases/data/purchases_dao.dart';
import '../../../features/sales/data/sales_dao.dart';
import '../../../shared/services/commercial_pdf_service.dart';
import '../../../shared/services/export_service.dart';
import '../../finance/presentation/finance_providers.dart';
import '../data/documents_dao.dart';
import '../domain/commercial_document.dart';
import '../domain/documents_service.dart';

final documentsDaoProvider = Provider<DocumentsDao>(
  (ref) => DocumentsDao(ref.watch(appDatabaseProvider)),
);

final documentsServiceProvider = Provider<DocumentsService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DocumentsService(
    database: db,
    documentsDao: ref.watch(documentsDaoProvider),
    salesDao: SalesDao(db),
    purchasesDao: PurchasesDao(db),
    partiesDao: PartiesDao(db),
    settingsDao: ref.watch(appSettingsDaoProvider),
    numberingDao: NumberingDao(db),
    auditDao: ref.watch(auditDaoProvider),
  );
});

final documentsListProvider = FutureProvider<List<CommercialDocument>>(
  (ref) => ref.watch(documentsServiceProvider).list(),
);

final documentProvider = FutureProvider.family<CommercialDocument?, String>(
  (ref, id) => ref.watch(documentsServiceProvider).findById(id),
);

final commercialPdfServiceProvider = Provider<CommercialPdfService>(
  (_) => const CommercialPdfService(),
);

final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService(
    ref.watch(appDatabaseProvider),
    ref.watch(financeDaoProvider),
  );
});
