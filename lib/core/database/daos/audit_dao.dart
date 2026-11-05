import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../app_database.dart';
import '../tables/security_tables.dart';

part 'audit_dao.g.dart';

/// Journal d'audit : ajout seul, jamais de mise a jour ni de suppression.
@DriftAccessor(tables: [AuditLogs])
class AuditDao extends DatabaseAccessor<AppDatabase> with _$AuditDaoMixin {
  AuditDao(super.db);

  static const Uuid _uuid = Uuid();

  Future<void> record({
    required String action,
    String? userId,
    String? entityType,
    String? entityId,
    String? beforeJson,
    String? afterJson,
    String? deviceId,
  }) {
    return into(auditLogs).insert(
      AuditLogsCompanion.insert(
        id: _uuid.v7(),
        action: action,
        occurredAt: DateTime.now().millisecondsSinceEpoch,
        userId: Value(userId),
        entityType: Value(entityType),
        entityId: Value(entityId),
        beforeJson: Value(beforeJson),
        afterJson: Value(afterJson),
        deviceId: Value(deviceId),
      ),
    );
  }

  Future<List<AuditLog>> recent({int limit = 100}) {
    return (select(auditLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(limit))
        .get();
  }
}
