import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:excel/excel.dart';

import '../../core/database/app_database.dart';
import '../../features/finance/data/finance_dao.dart';

final class ExportService {
  const ExportService(this._db, this._finance);
  final AppDatabase _db;
  final FinanceDao _finance;

  Future<Uint8List> buildWorkbook() async {
    final book = Excel.createExcel();
    book.rename('Sheet1', 'Ventes');
    await _querySheet(
      book,
      'Ventes',
      ['Numéro', 'Date', 'Statut', 'Client', 'Total', 'Payé', 'Reste'],
      '''SELECT s.number, s.business_date, s.status, COALESCE(c.name, ''),
      s.total_centimes / 100.0, s.paid_centimes / 100.0, s.due_centimes / 100.0
      FROM sales s LEFT JOIN customers c ON c.id=s.customer_id ORDER BY s.business_date DESC''',
    );
    await _querySheet(
      book,
      'Achats',
      [
        'Numéro',
        'Date',
        'Statut',
        'Fournisseur',
        'Total reçu',
        'Payé',
        'Dette',
      ],
      '''SELECT p.number, p.business_date, p.status, COALESCE(s.name, ''),
      p.received_total_centimes / 100.0, p.paid_centimes / 100.0, p.due_centimes / 100.0
      FROM purchases p LEFT JOIN suppliers s ON s.id=p.supplier_id ORDER BY p.business_date DESC''',
    );
    await _querySheet(
      book,
      'Dépenses',
      ['Numéro', 'Date', 'Catégorie', 'Description', 'Montant'],
      '''SELECT e.number, e.expense_date, c.name, COALESCE(e.description, ''),
      e.amount_centimes / 100.0 FROM expenses e JOIN expense_categories c ON c.id=e.category_id
      WHERE e.deleted_at IS NULL ORDER BY e.expense_date DESC''',
    );
    await _querySheet(
      book,
      'Produits',
      ['Produit', 'SKU', 'Catégorie', 'Prix', 'Coût moyen', 'Actif'],
      '''SELECT p.name, COALESCE(p.sku, ''), COALESCE(c.name, ''),
      p.price_retail_centimes / 100.0, p.cost_avg_centimes / 100.0, p.is_active
      FROM products p LEFT JOIN categories c ON c.id=p.category_id WHERE p.deleted_at IS NULL''',
    );
    await _querySheet(
      book,
      'Stock',
      ['Produit', 'Variante', 'Quantité', 'Valeur'],
      '''SELECT p.name, COALESCE(v.label, ''), v.stock_milli / 1000.0,
      (v.stock_milli * p.cost_avg_centimes) / 100000.0
      FROM product_variants v JOIN products p ON p.id=v.product_id
      WHERE p.deleted_at IS NULL AND v.is_active=1''',
    );
    await _querySheet(
      book,
      'Clients',
      ['Client', 'Téléphone', 'Ville', 'Solde'],
      '''SELECT c.name, COALESCE(c.phone, ''), COALESCE(c.city, ''),
      COALESCE((SELECT SUM(s.due_centimes) FROM sales s WHERE s.customer_id=c.id AND s.status='validated'),0)/100.0
      FROM customers c WHERE c.deleted_at IS NULL''',
    );
    await _querySheet(
      book,
      'Fournisseurs',
      ['Fournisseur', 'Téléphone', 'Ville', 'Solde'],
      '''SELECT s.name, COALESCE(s.phone, ''), COALESCE(s.city, ''),
      COALESCE((SELECT SUM(p.due_centimes) FROM purchases p WHERE p.supplier_id=s.id AND p.status<>'cancelled'),0)/100.0
      FROM suppliers s WHERE s.deleted_at IS NULL''',
    );

    final performance = await _finance.productPerformance(limit: 1000);
    _appendSheet(book, 'Top-Flop', [
      ['Produit', 'Quantité vendue', 'Chiffre d’affaires', 'Marge'],
      for (final item in performance)
        [
          item.productName,
          item.quantityMilli / 1000,
          item.revenueCentimes / 100,
          item.marginCentimes / 100,
        ],
    ]);
    final summary = await _finance.overview();
    _appendSheet(book, 'Synthèse', [
      ['Indicateur', 'Montant'],
      ['Ventes', summary.salesCentimes / 100],
      ['Achats reçus', summary.purchasesCentimes / 100],
      ['Dépenses', summary.expensesCentimes / 100],
      ['Marge brute', summary.grossProfitCentimes / 100],
      ['Créances', summary.receivablesCentimes / 100],
      ['Dettes', summary.payablesCentimes / 100],
    ]);
    final encoded = book.encode();
    if (encoded == null) {
      throw StateError('Impossible de générer le fichier XLSX.');
    }
    return Uint8List.fromList(encoded);
  }

  Future<void> _querySheet(
    Excel book,
    String name,
    List<String> headers,
    String sql,
  ) async {
    final rows = await _db.customSelect(sql).get();
    _appendSheet(book, name, [
      headers,
      for (final row in rows) row.data.values.toList(),
    ]);
  }

  void _appendSheet(Excel book, String name, List<List<Object?>> rows) {
    final sheet = book[name];
    for (final row in rows) {
      sheet.appendRow([for (final value in row) _cell(value)]);
    }
    for (final cell in sheet.rows.first) {
      cell?.cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.white,
        backgroundColorHex: ExcelColor.fromHexString('#334155'),
      );
    }
    for (var column = 0; column < rows.first.length; column++) {
      sheet.setColumnWidth(column, 20);
    }
  }

  CellValue _cell(Object? value) => switch (value) {
    final int v => IntCellValue(v),
    final double v => DoubleCellValue(v),
    final bool v => BoolCellValue(v),
    _ => TextCellValue(value?.toString() ?? ''),
  };
}
