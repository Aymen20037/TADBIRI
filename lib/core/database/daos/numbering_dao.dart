import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../utils/dates.dart';
import '../app_database.dart';
import '../tables/reference_tables.dart';

part 'numbering_dao.g.dart';

/// Numerotation documentaire (`V-2026-000001`, `A-2026-000014`...).
///
/// Toujours appele **dans la transaction** du document : deux ventes simultanees
/// ne peuvent pas obtenir le meme numero.
@DriftAccessor(tables: [NumberingSequences])
class NumberingDao extends DatabaseAccessor<AppDatabase>
    with _$NumberingDaoMixin {
  NumberingDao(super.db);

  static const Uuid _uuid = Uuid();

  Future<String> nextNumber({
    required String docType,
    required String prefix,
    required int year,
  }) async {
    final existing =
        await (select(numberingSequences)..where(
              (t) =>
                  t.docType.equals(docType) &
                  t.year.equals(year) &
                  t.prefix.equals(prefix),
            ))
            .getSingleOrNull();

    final next = (existing?.lastValue ?? 0) + 1;

    if (existing == null) {
      await into(numberingSequences).insert(
        NumberingSequencesCompanion.insert(
          id: _uuid.v7(),
          docType: docType,
          year: year,
          prefix: prefix,
          lastValue: Value(next),
        ),
      );
    } else {
      await (update(numberingSequences)..where((t) => t.id.equals(existing.id)))
          .write(NumberingSequencesCompanion(lastValue: Value(next)));
    }

    return formatDocumentNumber(prefix, year, next);
  }
}
