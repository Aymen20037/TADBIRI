import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/database/daos/numbering_dao.dart';
import '../../../core/database/daos/parties_dao.dart';
import '../../../core/database/daos/payments_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/dates.dart';
import '../../../core/values/price_tier.dart';
import '../../../core/values/quantity.dart';
import '../../inventory/domain/stock_movement.dart';
import '../../inventory/domain/stock_service.dart';
import '../../products/data/products_dao.dart';
import '../data/sales_dao.dart';
import 'sale.dart';

/// Ligne saisie au point de vente.
class SaleLineInput {
  const SaleLineInput({
    required this.productId,
    required this.variantId,
    required this.qtyMilli,
    required this.unitPriceCentimes,
    this.lineDiscountCentimes = 0,
    this.taxRateBp = 0,
  });

  final String productId;
  final String variantId;
  final int qtyMilli;
  final int unitPriceCentimes;
  final int lineDiscountCentimes;
  final int taxRateBp;
}

/// Paiement encaisse au moment de la vente (0, un ou plusieurs modes).
class SalePaymentInput {
  const SalePaymentInput({
    required this.amountCentimes,
    required this.methodId,
    this.reference,
  });

  final int amountCentimes;
  final String methodId;
  final String? reference;
}

/// Creation, encaissement et annulation des ventes.
///
/// Regle centrale : vente + lignes + mouvements de stock + paiements sont ecrits
/// dans **une seule transaction**. Une panne au milieu ne laisse jamais une
/// vente sans stock ni un stock sans vente.
class SalesService {
  SalesService({
    required AppDatabase database,
    required SalesDao salesDao,
    required StockService stockService,
    required ProductsDao productsDao,
    required NumberingDao numberingDao,
    required PaymentsDao paymentsDao,
    required PartiesDao partiesDao,
    required AuditDao auditDao,
    String? userId,
  }) : _database = database,
       _salesDao = salesDao,
       _stockService = stockService,
       _productsDao = productsDao,
       _numberingDao = numberingDao,
       _paymentsDao = paymentsDao,
       _partiesDao = partiesDao,
       _auditDao = auditDao,
       _userId = userId;

  final AppDatabase _database;
  final SalesDao _salesDao;
  final StockService _stockService;
  final ProductsDao _productsDao;
  final NumberingDao _numberingDao;
  final PaymentsDao _paymentsDao;
  final PartiesDao _partiesDao;
  final AuditDao _auditDao;
  final String? _userId;

  static const Uuid _uuid = Uuid();

  Future<List<Sale>> list({
    DateTime? from,
    DateTime? to,
    String? customerId,
    int limit = 100,
  }) {
    return _salesDao.list(
      from: from,
      to: to,
      customerId: customerId,
      limit: limit,
    );
  }

  Future<Sale?> findById(String id) => _salesDao.findById(id);

  /// Valide une vente.
  ///
  /// [allowNegativeStock] vient des parametres du commerce : une epicerie peut
  /// vouloir vendre avant d'avoir saisi la livraison, un autre commerce non.
  Future<Sale> createSale({
    required List<SaleLineInput> lines,
    String? customerId,
    PriceTier priceTier = PriceTier.retail,
    String? discountType,
    int? discountValue,
    List<SalePaymentInput> payments = const [],
    String? note,
    bool allowNegativeStock = true,
    bool enforceCreditLimit = true,
  }) async {
    if (lines.isEmpty) {
      throw ValidationFailure(
        ValidationField.other,
        'Une vente doit contenir au moins une ligne',
      );
    }
    for (final line in lines) {
      if (line.qtyMilli <= 0) {
        throw ValidationFailure(
          ValidationField.quantity,
          'Quantite invalide pour le produit ${line.productId}',
        );
      }
      if (line.unitPriceCentimes < 0) {
        throw ValidationFailure(
          ValidationField.price,
          'Prix negatif pour le produit ${line.productId}',
        );
      }
      if (line.taxRateBp < 0) {
        throw ValidationFailure(
          ValidationField.other,
          'Taux de taxe negatif pour le produit ${line.productId}',
        );
      }
    }
    for (final payment in payments) {
      if (payment.amountCentimes <= 0) {
        throw ValidationFailure(
          ValidationField.amount,
          'Un paiement doit etre superieur a zero',
        );
      }
    }

    return _database.transaction(() async {
      final resolvedLines = <_ResolvedSaleLine>[];
      for (final line in lines) {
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
        resolvedLines.add(
          _ResolvedSaleLine(
            input: line,
            productName: product.name,
            unitSymbol: product.unitSymbol,
            costUnitCentimes: product.costAvgCentimes,
          ),
        );
      }

      final totals = SaleTotals.compute(
        lines: [
          for (final line in resolvedLines)
            SaleTotalsLine(
              qtyMilli: line.input.qtyMilli,
              unitPriceCentimes: line.input.unitPriceCentimes,
              costUnitCentimes: line.costUnitCentimes,
              discountCentimes: line.input.lineDiscountCentimes,
              taxRateBp: line.input.taxRateBp,
            ),
        ],
        discountType: discountType,
        discountValue: discountValue,
      );

      final paid = payments.fold<int>(
        0,
        (sum, payment) => sum + payment.amountCentimes,
      );
      if (paid > totals.totalCentimes) {
        throw ValidationFailure(
          ValidationField.amount,
          'Le montant encaisse depasse le total de la vente',
        );
      }
      final due = totals.totalCentimes - paid;

      // Une vente a credit doit etre rattachee a un client, sinon la creance est
      // orpheline et devient impossible a recouvrer.
      if (due > 0 && (customerId == null || customerId.isEmpty)) {
        throw ValidationFailure(
          ValidationField.required_,
          'Une vente a credit exige un client',
        );
      }

      if (due > 0 && enforceCreditLimit && customerId != null) {
        final customer = await _partiesDao.customer(customerId);
        if (customer != null &&
            customer.creditLimitCentimes > 0 &&
            customer.balanceCentimes + due > customer.creditLimitCentimes) {
          throw ConflictFailure(
            ConflictReason.other,
            'Limite de credit depassee pour ${customer.name}',
          );
        }
      }

      final saleId = _uuid.v7();
      final now = DateTime.now();

      final number = await _numberingDao.nextNumber(
        docType: 'sale',
        prefix: 'V',
        year: now.year,
      );

      await _salesDao.insertSale(
        SalesCompanion.insert(
          id: saleId,
          number: number,
          customerId: Value(customerId),
          userId: Value(_userId),
          status: const Value('validated'),
          priceTier: Value(priceTier.dbValue),
          subtotalCentimes: Value(totals.subtotalCentimes),
          lineDiscountCentimes: Value(
            totals.lineDiscounts.fold<int>(0, (sum, value) => sum + value),
          ),
          discountType: Value(discountType),
          discountValue: Value(discountValue),
          discountCentimes: Value(totals.discountCentimes),
          taxCentimes: Value(totals.taxCentimes),
          totalCentimes: Value(totals.totalCentimes),
          costTotalCentimes: Value(totals.costTotalCentimes),
          // Le solde est renseigne apres l'insertion des paiements.
          paidCentimes: const Value(0),
          dueCentimes: Value(totals.totalCentimes),
          note: Value(note),
          soldAt: now.millisecondsSinceEpoch,
          businessDate: businessDateOf(now),
          createdAt: Value(now.millisecondsSinceEpoch),
          updatedAt: Value(now.millisecondsSinceEpoch),
        ),
      );

      await _salesDao.insertItems([
        for (var i = 0; i < resolvedLines.length; i++)
          SaleItemsCompanion.insert(
            id: _uuid.v7(),
            saleId: saleId,
            productId: resolvedLines[i].input.productId,
            variantId: resolvedLines[i].input.variantId,
            productNameSnapshot: resolvedLines[i].productName,
            unitSymbolSnapshot: Value(resolvedLines[i].unitSymbol),
            qtyMilli: resolvedLines[i].input.qtyMilli,
            unitPriceCentimes: resolvedLines[i].input.unitPriceCentimes,
            discountType: const Value(null),
            discountValue: totals.lineDiscounts[i] > 0
                ? Value(totals.lineDiscounts[i])
                : const Value(null),
            discountCentimes: Value(totals.lineDiscounts[i]),
            taxRateBp: Value(resolvedLines[i].input.taxRateBp),
            lineTotalCentimes: totals.lineTotals[i],
            costUnitCentimes: Value(resolvedLines[i].costUnitCentimes),
            position: Value(i),
          ),
      ]);

      // Sortie de stock : chaque ligne genere un mouvement historise.
      for (final line in resolvedLines) {
        await _stockService.applyMovement(
          variantId: line.input.variantId,
          type: StockMovementType.saleOut,
          quantity: Quantity(line.input.qtyMilli),
          reason: 'Vente $number',
          referenceType: 'sale',
          referenceId: saleId,
          allowNegative: allowNegativeStock,
        );
      }

      // Paiements encaisses.
      for (final payment in payments) {
        final paymentNumber = await _numberingDao.nextNumber(
          docType: 'payment',
          prefix: 'P',
          year: now.year,
        );
        await _paymentsDao.insert(
          PaymentsCompanion.insert(
            id: _uuid.v7(),
            number: paymentNumber,
            direction: 'in',
            methodId: payment.methodId,
            amountCentimes: payment.amountCentimes,
            saleId: Value(saleId),
            customerId: Value(customerId),
            reference: Value(payment.reference),
            occurredAt: now.millisecondsSinceEpoch,
            businessDate: businessDateOf(now),
            userId: Value(_userId),
            createdAt: Value(now.millisecondsSinceEpoch),
          ),
        );
      }

      await _salesDao.updatePaymentState(
        saleId: saleId,
        paidCentimes: paid,
        dueCentimes: due,
      );

      await _auditDao.record(
        action: 'sale.created',
        userId: _userId,
        entityType: 'sale',
        entityId: saleId,
        afterJson:
            '{"number":"$number","total":${totals.totalCentimes},'
            '"paid":$paid,"due":$due}',
      );
      return (await _salesDao.findById(saleId))!;
    });
  }

  /// Encaisse un reglement sur une vente a credit.
  Future<Sale> addPayment({
    required String saleId,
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
      final sale = await _salesDao.findById(saleId);
      if (sale == null) {
        throw NotFoundFailure('sale', 'Vente introuvable: $saleId');
      }
      if (sale.isCancelled) {
        throw ConflictFailure(
          ConflictReason.immutableSale,
          'Impossible d encaisser une vente annulee',
        );
      }
      if (amountCentimes > sale.dueCentimes) {
        throw ValidationFailure(
          ValidationField.amount,
          'Le montant depasse le reste du',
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
          direction: 'in',
          methodId: methodId,
          amountCentimes: amountCentimes,
          saleId: Value(saleId),
          customerId: Value(sale.customerId),
          reference: Value(reference),
          occurredAt: now.millisecondsSinceEpoch,
          businessDate: businessDateOf(now),
          userId: Value(_userId),
          createdAt: Value(now.millisecondsSinceEpoch),
        ),
      );
      await _salesDao.updatePaymentState(
        saleId: saleId,
        paidCentimes: sale.paidCentimes + amountCentimes,
        dueCentimes: sale.dueCentimes - amountCentimes,
      );
      await _auditDao.record(
        action: 'sale.payment',
        userId: _userId,
        entityType: 'sale',
        entityId: saleId,
        afterJson: '{"amount":$amountCentimes,"number":"$number"}',
      );
      return (await _salesDao.findById(saleId))!;
    });
  }

  /// Annule une vente : mouvements de stock compensatoires, remboursement
  /// eventuel, statut `cancelled`. Aucune ligne n'est supprimee.
  Future<Sale> cancelSale({
    required String saleId,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      throw ValidationFailure(
        ValidationField.required_,
        'Un motif d annulation est obligatoire',
      );
    }
    final now = DateTime.now();
    return _database.transaction(() async {
      final sale = await _salesDao.findById(saleId);
      if (sale == null) {
        throw NotFoundFailure('sale', 'Vente introuvable: $saleId');
      }
      if (sale.isCancelled) {
        throw ConflictFailure(
          ConflictReason.immutableSale,
          'Cette vente est deja annulee',
        );
      }

      for (final item in sale.items) {
        await _stockService.applyMovement(
          variantId: item.variantId,
          type: StockMovementType.saleReturnIn,
          quantity: Quantity(item.qtyMilli),
          reason: 'Annulation ${sale.number}',
          referenceType: 'sale',
          referenceId: saleId,
        );
      }

      final originalPayments = await _paymentsDao.forSale(saleId);
      for (final payment in originalPayments.where(
        (payment) => payment.isInbound,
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
            direction: 'out',
            methodId: payment.methodId,
            amountCentimes: payment.amountCentimes,
            saleId: Value(saleId),
            customerId: Value(sale.customerId),
            reference: Value(payment.reference),
            note: Value('Remboursement ${sale.number} / ${payment.number}'),
            occurredAt: now.millisecondsSinceEpoch,
            businessDate: businessDateOf(now),
            userId: Value(_userId),
            createdAt: Value(now.millisecondsSinceEpoch),
          ),
        );
      }

      await _salesDao.markCancelled(
        saleId: saleId,
        cancelledAt: now.millisecondsSinceEpoch,
        userId: _userId,
        reason: reason,
      );

      await _auditDao.record(
        action: 'sale.cancelled',
        userId: _userId,
        entityType: 'sale',
        entityId: saleId,
        afterJson: '{"reason":"${reason.replaceAll('"', "'")}"}',
      );
      return (await _salesDao.findById(saleId))!;
    });
  }
}

class _ResolvedSaleLine {
  const _ResolvedSaleLine({
    required this.input,
    required this.productName,
    required this.unitSymbol,
    required this.costUnitCentimes,
  });

  final SaleLineInput input;
  final String productName;
  final String unitSymbol;
  final int costUnitCentimes;
}
