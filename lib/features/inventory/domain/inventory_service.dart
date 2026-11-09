import 'package:drift/drift.dart' show Variable;

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/dates.dart';
import '../../../core/values/quantity.dart';
import '../data/inventory_dao.dart';
import 'inventory.dart';
import 'stock_movement.dart';
import 'stock_service.dart';

/// Gestion d'une session d'inventaire.
///
/// Principe : on fige le stock theorique, on saisit le compte physique, et la
/// cloture genere **un mouvement par ecart**. Aucune quantite n'est ecrasee en
/// silence : l'ecart reste consultable dans l'historique.
class InventoryService {
  InventoryService({
    required AppDatabase database,
    required InventoryDao inventoryDao,
    required StockService stockService,
    required AuditDao auditDao,
    String? userId,
  }) : _database = database,
       _inventoryDao = inventoryDao,
       _stockService = stockService,
       _auditDao = auditDao,
       _userId = userId;

  final AppDatabase _database;
  final InventoryDao _inventoryDao;
  final StockService _stockService;
  final AuditDao _auditDao;
  final String? _userId;

  Future<InventorySessionView?> currentSession() async {
    final session = await _inventoryDao.openSession();
    if (session == null) {
      return null;
    }
    final entries = await _inventoryDao.entries(session.id);
    return InventorySessionView(
      id: session.id,
      number: session.number,
      startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
      status: session.status,
      entries: entries,
    );
  }

  Future<String> start({String? note}) async {
    return _database.transaction(() async {
      final existing = await _inventoryDao.openSession();
      if (existing != null) {
        throw ConflictFailure(
          ConflictReason.cashSessionOpen,
          'Un inventaire est deja en cours',
        );
      }
      final now = DateTime.now();
      final count = await _sessionCountForYear(now.year);
      final number = formatDocumentNumber('INV', now.year, count + 1);
      final id = await _inventoryDao.createSession(
        number: number,
        userId: _userId,
        note: note,
      );
      await _inventoryDao.snapshotEntries(id);
      await _auditDao.record(
        action: 'inventory.started',
        userId: _userId,
        entityType: 'inventory',
        entityId: id,
        afterJson: '{"number":"$number"}',
      );
      return id;
    });
  }

  Future<void> saveCount(String entryId, Quantity? counted) {
    return _inventoryDao.updateCounted(entryId, counted?.milli);
  }

  /// Cloture l'inventaire et retourne le nombre de mouvements generes.
  Future<int> close() async {
    return _database.transaction(() async {
      final session = await _inventoryDao.openSession();
      if (session == null) {
        throw NotFoundFailure('inventory', 'Aucun inventaire en cours');
      }
      final entries = await _inventoryDao.entries(session.id);

      var movements = 0;
      for (final entry in entries) {
        final counted = entry.countedQtyMilli;
        if (counted == null) {
          continue;
        }
        final delta = counted - entry.systemQtyMilli;
        if (delta == 0) {
          continue;
        }
        final movement = await _stockService.applyMovement(
          variantId: entry.variantId,
          type: delta > 0
              ? StockMovementType.inventoryGain
              : StockMovementType.inventoryLoss,
          quantity: Quantity(delta.abs()),
          reason: 'Inventaire ${session.number}',
        );
        await _inventoryDao.attachMovement(entry.entryId, movement.id);
        movements++;
      }

      await _inventoryDao.closeSession(
        session.id,
        DateTime.now().millisecondsSinceEpoch,
      );
      await _auditDao.record(
        action: 'inventory.closed',
        userId: _userId,
        entityType: 'inventory',
        entityId: session.id,
        afterJson: '{"movements":$movements}',
      );
      return movements;
    });
  }

  Future<void> cancel() async {
    final session = await _inventoryDao.openSession();
    if (session == null) {
      return;
    }
    await _inventoryDao.cancelSession(session.id);
    await _auditDao.record(
      action: 'inventory.cancelled',
      userId: _userId,
      entityType: 'inventory',
      entityId: session.id,
    );
  }

  Future<int> _sessionCountForYear(int year) async {
    final start = DateTime(year).millisecondsSinceEpoch;
    final row = await _database
        .customSelect(
          'SELECT COUNT(*) AS c FROM inventory_sessions WHERE started_at >= ?',
          variables: [Variable<int>(start)],
          readsFrom: {_database.inventorySessions},
        )
        .getSingle();
    return row.read<int>('c');
  }
}
