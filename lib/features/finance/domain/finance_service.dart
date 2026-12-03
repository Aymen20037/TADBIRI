import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/audit_dao.dart';
import '../../../core/database/daos/numbering_dao.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/dates.dart';
import '../../payments/domain/payment.dart';
import '../data/finance_dao.dart';
import 'finance.dart';

final class FinanceService {
  FinanceService({
    required AppDatabase database,
    required FinanceDao dao,
    required NumberingDao numberingDao,
    required AuditDao auditDao,
  }) : _db = database,
       _dao = dao,
       _numbering = numberingDao,
       _audit = auditDao;

  final AppDatabase _db;
  final FinanceDao _dao;
  final NumberingDao _numbering;
  final AuditDao _audit;
  static const Uuid _uuid = Uuid();

  Future<CashSessionSummary?> openSession() => _dao.openSession();
  Future<List<CashSessionSummary>> recentSessions() => _dao.recentSessions();
  Future<List<ExpenseSummary>> expenses() => _dao.expensesList();
  Future<List<ExpenseCategoryOption>> categories() => _dao.activeCategories();
  Future<List<PaymentMethodOption>> methods() => _dao.activeMethods();
  Future<FinanceOverview> overview() => _dao.overview();
  Future<List<ProductPerformance>> productPerformance({
    int? fromDate,
    int? toDate,
    String? categoryId,
    bool ascending = false,
  }) => _dao.productPerformance(
    fromDate: fromDate,
    toDate: toDate,
    categoryId: categoryId,
    ascending: ascending,
  );

  Future<String> openCash({
    required int openingCentimes,
    String? note,
    String? userId,
    DateTime? now,
  }) async {
    if (openingCentimes < 0) {
      throw ValidationFailure(
        ValidationField.amount,
        'Le fond de caisse ne peut pas être négatif.',
      );
    }
    final moment = now ?? DateTime.now();
    return _db.transaction(() async {
      if (await _dao.openSessionRow() != null) {
        throw ConflictFailure(
          ConflictReason.cashSessionOpen,
          'Une session de caisse est déjà ouverte.',
        );
      }
      final id = _uuid.v7();
      final number = await _numbering.nextNumber(
        docType: 'cash_session',
        prefix: 'C',
        year: moment.year,
      );
      await _db
          .into(_db.cashSessions)
          .insert(
            CashSessionsCompanion.insert(
              id: id,
              number: number,
              status: 'open',
              openedAt: moment.millisecondsSinceEpoch,
              openingCentimes: openingCentimes,
              userId: Value(userId),
              note: Value(_optional(note)),
            ),
          );
      await _audit.record(
        action: 'cash.opened',
        entityType: 'cash_session',
        entityId: id,
        userId: userId,
      );
      return id;
    });
  }

  Future<void> addCashMovement({
    required String type,
    required int amountCentimes,
    String? note,
    String? userId,
    DateTime? now,
  }) async {
    if (amountCentimes == 0) {
      throw ValidationFailure(
        ValidationField.amount,
        'Le montant doit être différent de zéro.',
      );
    }
    final allowed = type == 'deposit_in' || type == 'withdrawal_out';
    if (!allowed) {
      throw ValidationFailure(
        ValidationField.other,
        'Type de mouvement manuel invalide.',
      );
    }
    final signed = type == 'withdrawal_out'
        ? -amountCentimes.abs()
        : amountCentimes.abs();
    final session = await _dao.openSessionRow();
    if (session == null) {
      throw ConflictFailure(
        ConflictReason.noOpenCashSession,
        'Ouvrez la caisse avant un mouvement.',
      );
    }
    final moment = now ?? DateTime.now();
    await _db
        .into(_db.cashMovements)
        .insert(
          CashMovementsCompanion.insert(
            id: _uuid.v7(),
            sessionId: session.id,
            type: type,
            amountCentimes: signed,
            occurredAt: moment.millisecondsSinceEpoch,
            createdAt: moment.millisecondsSinceEpoch,
            note: Value(_optional(note)),
            userId: Value(userId),
            referenceType: const Value('manual'),
          ),
        );
  }

  Future<void> closeCash({
    required int countedCentimes,
    String? note,
    String? userId,
    DateTime? now,
  }) async {
    if (countedCentimes < 0) {
      throw ValidationFailure(
        ValidationField.amount,
        'Le comptage ne peut pas être négatif.',
      );
    }
    final moment = now ?? DateTime.now();
    await _db.transaction(() async {
      final session = await _dao.openSessionRow();
      if (session == null) {
        throw ConflictFailure(
          ConflictReason.noOpenCashSession,
          'Aucune session de caisse ouverte.',
        );
      }
      final expected =
          session.openingCentimes + await _dao.movementTotal(session.id);
      await (_db.update(
        _db.cashSessions,
      )..where((t) => t.id.equals(session.id))).write(
        CashSessionsCompanion(
          status: const Value('closed'),
          closedAt: Value(moment.millisecondsSinceEpoch),
          countedClosingCentimes: Value(countedCentimes),
          expectedClosingCentimes: Value(expected),
          differenceCentimes: Value(countedCentimes - expected),
          note: Value(_optional(note) ?? session.note),
        ),
      );
      await _audit.record(
        action: 'cash.closed',
        entityType: 'cash_session',
        entityId: session.id,
        userId: userId,
      );
    });
  }

  Future<String> createExpense({
    required String categoryId,
    required String methodId,
    required int amountCentimes,
    int taxCentimes = 0,
    String? description,
    String? userId,
    DateTime? now,
  }) async {
    if (amountCentimes <= 0) {
      throw ValidationFailure(
        ValidationField.amount,
        'Le montant doit être supérieur à zéro.',
      );
    }
    if (taxCentimes < 0 || taxCentimes > amountCentimes) {
      throw ValidationFailure(
        ValidationField.amount,
        'Le montant de TVA est invalide.',
      );
    }
    final methods = await _dao.activeMethods();
    PaymentMethodOption? method;
    for (final item in methods) {
      if (item.id == methodId) method = item;
    }
    if (method == null) {
      throw ValidationFailure(
        ValidationField.required_,
        'Mode de paiement invalide.',
      );
    }
    final selectedMethod = method;
    final moment = now ?? DateTime.now();
    return _db.transaction(() async {
      final session = selectedMethod.isCashDrawer
          ? await _dao.openSessionRow()
          : null;
      if (selectedMethod.isCashDrawer && session == null) {
        throw ConflictFailure(
          ConflictReason.noOpenCashSession,
          'Ouvrez la caisse avant une dépense en espèces.',
        );
      }
      final id = _uuid.v7();
      final number = await _numbering.nextNumber(
        docType: 'expense',
        prefix: 'D',
        year: moment.year,
      );
      await _db
          .into(_db.expenses)
          .insert(
            ExpensesCompanion.insert(
              id: id,
              number: number,
              categoryId: categoryId,
              amountCentimes: amountCentimes,
              taxCentimes: Value(taxCentimes),
              methodId: Value(methodId),
              cashSessionId: Value(session?.id),
              expenseDate: businessDateOf(moment),
              description: Value(_optional(description)),
              userId: Value(userId),
              createdAt: moment.millisecondsSinceEpoch,
              updatedAt: moment.millisecondsSinceEpoch,
            ),
          );
      if (session != null) {
        await _db
            .into(_db.cashMovements)
            .insert(
              CashMovementsCompanion.insert(
                id: _uuid.v7(),
                sessionId: session.id,
                type: 'expense_out',
                amountCentimes: -amountCentimes,
                referenceType: const Value('expense'),
                referenceId: Value(id),
                note: Value(_optional(description)),
                occurredAt: moment.millisecondsSinceEpoch,
                userId: Value(userId),
                createdAt: moment.millisecondsSinceEpoch,
              ),
            );
      }
      await _audit.record(
        action: 'expense.created',
        entityType: 'expense',
        entityId: id,
        userId: userId,
      );
      return id;
    });
  }

  String? _optional(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
