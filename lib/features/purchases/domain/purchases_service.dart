import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/database/daos/numbering_dao.dart';
import '../../../core/database/daos/payments_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/dates.dart';
import '../../../core/values/quantity.dart';
import '../../../core/values/rounding.dart';
import '../../inventory/data/stock_dao.dart';
import '../../inventory/domain/stock_movement.dart';
import '../../inventory/domain/stock_service.dart';
import '../../products/data/products_dao.dart';
import '../data/purchases_dao.dart';
import 'purchase.dart';

/// Ligne d'achat saisie (commande ou reception directe).
class PurchaseLineInput {
  const PurchaseLineInput({
    required this.productId,
    required this.variantId,
    required this.qtyMilli,
    required this.unitCostCentimes,
  });

  final String productId;
  final String variantId;
  final int qtyMilli;
  final int unitCostCentimes;
}

/// Achats, receptions et dettes fournisseurs.
///
/// La reception est l'evenement comptable : c'est elle qui cree les mouvements
/// de stock et recalcule le **CUMP**. Une commande non recue ne touche a rien.
class PurchasesService {
  PurchasesService({
    required AppDatabase database,
    required PurchasesDao purchasesDao,
    required StockService stockService,
    required StockDao stockDao,
    required ProductsDao productsDao,
    required NumberingDao numberingDao,
    required PaymentsDao paymentsDao,
    required AuditDao auditDao,
    String? userId,
  }) : _database = database,
       _purchasesDao = purchasesDao,
       _stockService = stockService,
       _stockDao = stockDao,
       _productsDao = productsDao,
       _numberingDao = numberingDao,
       _paymentsDao = paymentsDao,
       _auditDao = auditDao,
       _userId = userId;

  final AppDatabase _database;
  final PurchasesDao _purchasesDao;
  final StockService _stockService;
  final StockDao _stockDao;
  final ProductsDao _productsDao;
  final NumberingDao _numberingDao;
  final PaymentsDao _paymentsDao;
  final AuditDao _auditDao;
  final String? _userId;

  static const Uuid _uuid = Uuid();

  Future<List<Purchase>> list({int limit = 100}) =>
      _purchasesDao.list(limit: limit);

  Future<Purchase?> findById(String id) => _purchasesDao.findById(id);

  Future<Purchase> createPurchase({
    required List<PurchaseLineInput> lines,
    String? supplierId,
    String? note,
  }) async {
    if (lines.isEmpty) {
      throw ValidationFailure(
        ValidationField.other,
        'Un achat doit contenir au moins une ligne',
      );
    }
    for (final line in lines) {
      if (line.qtyMilli <= 0) {
        throw ValidationFailure(ValidationField.quantity, 'Quantite invalide');
      }
      if (line.unitCostCentimes < 0) {
        throw ValidationFailure(ValidationField.price, 'Cout negatif');
      }
      final product = await _productsDao.findById(line.productId);
      if (product == null || !product.isActive) {
        throw NotFoundFailure(
          'product',
          'Produit introuvable ou archive: ${line.productId}',
        );
      }
      if (!product.variants.any((variant) => variant.id == line.variantId)) {
        throw ValidationFailure(
          ValidationField.other,
          'La variante ${line.variantId} n appartient pas au produit ${line.productId}',
        );
      }
    }

    var subtotal = 0;
    for (final line in lines) {
      subtotal += divideRoundInt(line.qtyMilli * line.unitCostCentimes, 1000);
    }

    final purchaseId = _uuid.v7();
    final now = DateTime.now();

    await _database.transaction(() async {
      final number = await _numberingDao.nextNumber(
        docType: 'purchase',
        prefix: 'A',
        year: now.year,
      );
      await _purchasesDao.insertPurchase(
        PurchasesCompanion.insert(
          id: purchaseId,
          number: number,
          supplierId: Value(supplierId),
          userId: Value(_userId),
          status: const Value('ordered'),
          subtotalCentimes: Value(subtotal),
          totalCentimes: Value(subtotal),
          // La dette nait a la reception, pas a la commande.
          dueCentimes: const Value(0),
          note: Value(note),
          orderedAt: now.millisecondsSinceEpoch,
          businessDate: businessDateOf(now),
          createdAt: Value(now.millisecondsSinceEpoch),
          updatedAt: Value(now.millisecondsSinceEpoch),
        ),
      );
      await _purchasesDao.insertItems([
        for (var i = 0; i < lines.length; i++)
          PurchaseItemsCompanion.insert(
            id: _uuid.v7(),
            purchaseId: purchaseId,
            productId: lines[i].productId,
            variantId: lines[i].variantId,
            qtyOrderedMilli: lines[i].qtyMilli,
            unitCostCentimes: lines[i].unitCostCentimes,
            lineTotalCentimes: divideRoundInt(
              lines[i].qtyMilli * lines[i].unitCostCentimes,
              1000,
            ),
            position: Value(i),
          ),
      ]);
      await _auditDao.record(
        action: 'purchase.created',
        userId: _userId,
        entityType: 'purchase',
        entityId: purchaseId,
        afterJson: '{"number":"$number","total":$subtotal}',
      );
    });

    return (await _purchasesDao.findById(purchaseId))!;
  }

  /// Receptionne des quantites. Les lignes non fournies sont considerees comme
  /// non recues : une reception partielle laisse le statut `partially_received`.
  Future<Purchase> receive({
    required String purchaseId,
    required Map<String, int> receivedByItemId,
  }) async {
    final now = DateTime.now();
    return _database.transaction(() async {
      final purchase = await _purchasesDao.findById(purchaseId);
      if (purchase == null) {
        throw NotFoundFailure('purchase', 'Achat introuvable: $purchaseId');
      }
      if (purchase.status.isCancelled) {
        throw ConflictFailure(
          ConflictReason.other,
          'Impossible de recevoir un achat annule',
        );
      }
      if (!purchase.status.canReceive) {
        throw ConflictFailure(
          ConflictReason.other,
          'Cet achat est deja completement recu',
        );
      }

      for (final item in purchase.items) {
        final requested = receivedByItemId[item.id] ?? 0;
        if (requested <= 0) {
          continue;
        }
        final qty = requested.clamp(0, item.remainingMilli);
        if (qty == 0) {
          continue;
        }

        // CUMP : calcule AVANT le mouvement, a partir du stock et du cout actuels.
        final currentStock = await _stockDao.productStockMilli(item.productId);
        final product = await _productsDao.findById(item.productId);
        final currentCost = product?.costAvgCentimes ?? 0;

        await _stockService.applyMovement(
          variantId: item.variantId,
          type: StockMovementType.purchaseIn,
          quantity: Quantity(qty),
          reason: 'Reception ${purchase.number}',
          unitCostCentimes: item.unitCostCentimes,
          referenceType: 'purchase',
          referenceId: purchaseId,
        );

        final newCost = _weightedAverageCost(
          currentStockMilli: currentStock,
          currentCostCentimes: currentCost,
          incomingMilli: qty,
          incomingCostCentimes: item.unitCostCentimes,
        );
        await _productsDao.updateCost(item.productId, newCost);

        await _purchasesDao.updateItemReceived(
          itemId: item.id,
          qtyReceivedMilli: item.qtyReceivedMilli + qty,
        );
      }

      final refreshed = await _purchasesDao.findById(purchaseId);
      final fullyReceived =
          refreshed != null &&
          refreshed.items.every((item) => item.isFullyReceived);
      final receivedTotal =
          refreshed?.items.fold<int>(
            0,
            (sum, item) =>
                sum +
                divideRoundInt(
                  item.qtyReceivedMilli * item.unitCostCentimes,
                  1000,
                ),
          ) ??
          0;
      final paid = refreshed?.paidCentimes ?? 0;
      final due = (receivedTotal - paid).clamp(0, receivedTotal);
      if (due > 0 && refreshed?.supplierId == null) {
        throw ValidationFailure(
          ValidationField.required_,
          'Une reception non payee exige un fournisseur',
        );
      }
      await _purchasesDao.updateReceptionState(
        purchaseId: purchaseId,
        status: fullyReceived ? 'received' : 'partially_received',
        receivedTotalCentimes: receivedTotal,
        dueCentimes: due,
        receivedAt: fullyReceived ? now.millisecondsSinceEpoch : null,
      );

      await _auditDao.record(
        action: 'purchase.received',
        userId: _userId,
        entityType: 'purchase',
        entityId: purchaseId,
        afterJson:
            '{"status":"${fullyReceived ? 'received' : 'partially_received'}"}',
      );
      return (await _purchasesDao.findById(purchaseId))!;
    });
  }

  /// Reglement d'un achat (total ou partiel).
  Future<Purchase> addPayment({
    required String purchaseId,
    required int amountCentimes,
    required String methodId,
    String? reference,
  }) async {
    if (amountCentimes <= 0) {
      throw ValidationFailure(
        ValidationField.amount,
        'Le montant doit etre superieur a zero',
      );
    }
    final now = DateTime.now();
    return _database.transaction(() async {
      final purchase = await _purchasesDao.findById(purchaseId);
      if (purchase == null) {
        throw NotFoundFailure('purchase', 'Achat introuvable');
      }
      if (purchase.status.isCancelled) {
        throw ConflictFailure(
          ConflictReason.other,
          'Impossible de payer un achat annule',
        );
      }
      if (purchase.supplierId == null) {
        throw ValidationFailure(
          ValidationField.required_,
          'Un paiement fournisseur exige un fournisseur',
        );
      }
      if (amountCentimes > purchase.totalCentimes - purchase.paidCentimes) {
        throw ValidationFailure(
          ValidationField.amount,
          'Le montant depasse le solde de la commande',
        );
      }

      final number = await _numberingDao.nextNumber(
        docType: 'payment',
        prefix: 'P',
        year: now.year,
      );
      await _paymentsDao.insert(
        PaymentsCompanion.insert(
          id: _uuid.v7(),
          number: number,
          direction: 'out',
          methodId: methodId,
          amountCentimes: amountCentimes,
          purchaseId: Value(purchaseId),
          supplierId: Value(purchase.supplierId),
          reference: Value(reference),
          occurredAt: now.millisecondsSinceEpoch,
          businessDate: businessDateOf(now),
          userId: Value(_userId),
          createdAt: Value(now.millisecondsSinceEpoch),
        ),
      );
      await _purchasesDao.updatePaymentState(
        purchaseId: purchaseId,
        paidCentimes: purchase.paidCentimes + amountCentimes,
        dueCentimes:
            (purchase.receivedTotalCentimes -
                    purchase.paidCentimes -
                    amountCentimes)
                .clamp(0, purchase.receivedTotalCentimes),
      );
      await _auditDao.record(
        action: 'purchase.payment',
        userId: _userId,
        entityType: 'purchase',
        entityId: purchaseId,
        afterJson: '{"amount":$amountCentimes,"number":"$number"}',
      );
      return (await _purchasesDao.findById(purchaseId))!;
    });
  }

  /// Annulation : refusee si des quantites ont deja ete receptionnees (il
  /// faudrait alors une procedure de retour fournisseur, hors phase 4).
  Future<Purchase> cancel({
    required String purchaseId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ValidationFailure(
        ValidationField.required_,
        'Un motif d annulation est obligatoire',
      );
    }
    return _database.transaction(() async {
      final purchase = await _purchasesDao.findById(purchaseId);
      if (purchase == null) {
        throw NotFoundFailure('purchase', 'Achat introuvable');
      }
      if (purchase.status.isCancelled) {
        throw ConflictFailure(ConflictReason.other, 'Achat deja annule');
      }
      if (purchase.receivedUnitsMilli > 0) {
        throw ConflictFailure(
          ConflictReason.other,
          'Un achat deja receptionne ne peut pas etre annule',
        );
      }

      final originalPayments = await _paymentsDao.forPurchase(purchaseId);
      final now = DateTime.now();
      for (final payment in originalPayments.where(
        (payment) => !payment.isInbound,
      )) {
        final number = await _numberingDao.nextNumber(
          docType: 'payment',
          prefix: 'P',
          year: now.year,
        );
        await _paymentsDao.insert(
          PaymentsCompanion.insert(
            id: _uuid.v7(),
            number: number,
            direction: 'in',
            methodId: payment.methodId,
            amountCentimes: payment.amountCentimes,
            purchaseId: Value(purchaseId),
            supplierId: Value(purchase.supplierId),
            reference: Value(payment.reference),
            note: Value('Remboursement avance ${purchase.number}'),
            occurredAt: now.millisecondsSinceEpoch,
            businessDate: businessDateOf(now),
            userId: Value(_userId),
            createdAt: Value(now.millisecondsSinceEpoch),
          ),
        );
      }

      await _purchasesDao.markCancelled(
        purchaseId: purchaseId,
        cancelledAt: now.millisecondsSinceEpoch,
        userId: _userId,
        reason: reason,
      );
      await _auditDao.record(
        action: 'purchase.cancelled',
        userId: _userId,
        entityType: 'purchase',
        entityId: purchaseId,
      );
      return (await _purchasesDao.findById(purchaseId))!;
    });
  }

  /// CUMP : moyenne ponderee du stock existant et de l'entree.
  ///
  /// Regles de bord (documentees dans docs/02 §15) : un stock nul ou negatif est
  /// remplace par le cout d'entree, car ponderer avec un stock negatif donnerait
  /// un cout absurde.
  int _weightedAverageCost({
    required int currentStockMilli,
    required int currentCostCentimes,
    required int incomingMilli,
    required int incomingCostCentimes,
  }) {
    if (currentStockMilli <= 0) {
      return incomingCostCentimes;
    }
    final numerator =
        currentStockMilli * currentCostCentimes +
        incomingMilli * incomingCostCentimes;
    final denominator = currentStockMilli + incomingMilli;
    if (denominator == 0) {
      return incomingCostCentimes;
    }
    return divideRoundInt(numerator, denominator);
  }
}
