import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/dates.dart';
import '../../../core/values/quantity.dart';
import '../data/stock_dao.dart';
import '../domain/stock_movement.dart';

/// Ecriture des mouvements de stock.
///
/// Regle centrale : un mouvement et la mise a jour du cache de stock se font
/// dans la **meme transaction**. Si l'un echoue, aucun des deux n'est ecrit.
class StockService {
  StockService({
    required AppDatabase database,
    required StockDao stockDao,
    required AuditDao auditDao,
    String? userId,
  }) : _database = database,
       _stockDao = stockDao,
       _auditDao = auditDao,
       _userId = userId;

  final AppDatabase _database;
  final StockDao _stockDao;
  final AuditDao _auditDao;
  final String? _userId;

  static const Uuid _uuid = Uuid();

  /// Enregistre un mouvement dans sa propre transaction.
  Future<StockMovement> record({
    required String variantId,
    required StockMovementType type,
    required Quantity quantity,
    String? reason,
    String? note,
    int? unitCostCentimes,
    bool allowNegative = true,
  }) {
    return _database.transaction(
      () => applyMovement(
        variantId: variantId,
        type: type,
        quantity: quantity,
        reason: reason,
        note: note,
        unitCostCentimes: unitCostCentimes,
        allowNegative: allowNegative,
      ),
    );
  }

  /// Enregistre un mouvement **dans une transaction deja ouverte**.
  ///
  /// Utilise par l'inventaire, qui doit cloturer toutes les lignes d'un coup.
  /// Ne pas appeler hors transaction : le cache et le grand livre pourraient
  /// diverger.
  Future<StockMovement> applyMovement({
    required String variantId,
    required StockMovementType type,
    required Quantity quantity,
    String? reason,
    String? note,
    int? unitCostCentimes,
    bool allowNegative = true,
    String? referenceType,
    String? referenceId,
  }) async {
    final magnitude = quantity.milli.abs();
    if (magnitude == 0) {
      throw ValidationFailure(
        ValidationField.quantity,
        'La quantite doit etre differente de zero',
      );
    }
    if (type.requiresReason && (reason == null || reason.trim().isEmpty)) {
      throw ValidationFailure(
        ValidationField.required_,
        'Un motif est obligatoire pour ce type de mouvement',
      );
    }

    final context = await _stockDao.variantContext(variantId);
    if (context == null) {
      throw NotFoundFailure('variant', 'Variante introuvable: $variantId');
    }
    if (!context.trackStock) {
      throw ConflictFailure(
        ConflictReason.other,
        'Ce produit ne suit pas son stock',
      );
    }

    final delta = type.sign * magnitude;
    final newStock = context.stockMilli + delta;
    if (newStock < 0 && !allowNegative) {
      throw ConflictFailure(
        ConflictReason.insufficientStock,
        'Stock insuffisant: ${context.stockMilli} milli disponible',
      );
    }

    final now = DateTime.now();
    final movementId = _uuid.v7();

    await _stockDao.insertMovement(
      StockMovementsCompanion.insert(
        id: movementId,
        productId: context.productId,
        variantId: variantId,
        type: type.dbValue,
        qtyDeltaMilli: delta,
        occurredAt: now.millisecondsSinceEpoch,
        businessDate: businessDateOf(now),
        createdAt: now.millisecondsSinceEpoch,
        unitCostCentimes: Value(unitCostCentimes),
        reason: Value(reason),
        note: Value(note),
        referenceType: Value(referenceType),
        referenceId: Value(referenceId),
        userId: Value(_userId),
      ),
    );
    await _stockDao.setVariantStock(variantId, newStock);

    await _auditDao.record(
      action: 'stock.${type.dbValue}',
      userId: _userId,
      entityType: 'product',
      entityId: context.productId,
      afterJson:
          '{"variant":"$variantId","delta_milli":$delta,"stock_milli":$newStock}',
    );

    return StockMovement(
      id: movementId,
      productId: context.productId,
      productName: context.productName,
      variantId: variantId,
      type: type,
      qtyDeltaMilli: delta,
      occurredAt: now,
      reason: reason,
      note: note,
    );
  }

  /// Ajuste le stock pour qu'il corresponde a la quantite comptee.
  ///
  /// Retourne `null` si le stock est deja correct : on n'ecrit pas de mouvement
  /// inutile dans le grand livre.
  Future<StockMovement?> adjustToCounted({
    required String variantId,
    required Quantity counted,
    required String reason,
  }) async {
    return _database.transaction(() async {
      final current = await _stockDao.variantStock(variantId);
      if (current == null) {
        throw NotFoundFailure('variant', 'Variante introuvable: $variantId');
      }
      final delta = counted.milli - current;
      if (delta == 0) {
        return null;
      }
      return applyMovement(
        variantId: variantId,
        type: delta > 0
            ? StockMovementType.adjustmentIn
            : StockMovementType.adjustmentOut,
        quantity: Quantity(delta.abs()),
        reason: reason,
      );
    });
  }
}
