import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../features/documents/domain/commercial_document.dart';

final class CommercialPdfService {
  const CommercialPdfService();

  Future<Uint8List> generate(
    CommercialDocument document, {
    required bool arabic,
  }) async {
    final latinRegularData = await rootBundle.load(
      'assets/fonts/Inter-Regular.ttf',
    );
    final latinBoldData = await rootBundle.load('assets/fonts/Inter-Bold.ttf');
    final arabicRegularData = await rootBundle.load(
      'assets/fonts/NotoSansArabic-Regular.ttf',
    );
    final arabicBoldData = await rootBundle.load(
      'assets/fonts/NotoSansArabic-Bold.ttf',
    );
    final logoData = await rootBundle.load('assets/images/logo.png');
    final latinRegular = pw.Font.ttf(latinRegularData);
    final latinBold = pw.Font.ttf(latinBoldData);
    final arabicRegular = pw.Font.ttf(arabicRegularData);
    final arabicBold = pw.Font.ttf(arabicBoldData);
    final regular = arabic ? arabicRegular : latinRegular;
    final bold = arabic ? arabicBold : latinBold;
    final logo = pw.MemoryImage(logoData.buffer.asUint8List());
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regular,
        bold: bold,
        fontFallback: [arabicRegular, latinRegular],
      ),
      title: '${_typeLabel(document.type, arabic)} ${document.number}',
      author: document.shopName,
    );
    final direction = arabic ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    final format = document.type == CommercialDocumentType.receipt
        ? PdfPageFormat.a5
        : PdfPageFormat.a4;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(32),
        textDirection: direction,
        header: (_) {
          final logoWidget = pw.SizedBox(
            width: 72,
            height: 52,
            child: pw.Image(logo, fit: pw.BoxFit.contain),
          );
          final shopWidget = pw.Column(
            crossAxisAlignment: arabic
                ? pw.CrossAxisAlignment.end
                : pw.CrossAxisAlignment.start,
            children: [
              _mixedText(
                document.shopName,
                arabic,
                style: pw.TextStyle(font: bold, fontSize: 16),
              ),
              if (document.shopAddress != null)
                _mixedText(document.shopAddress!, arabic),
              if (document.shopPhone != null) _ltrText(document.shopPhone!),
              if (document.shopTaxId != null)
                _ltrText('ICE: ${document.shopTaxId}'),
            ],
          );
          return pw.Directionality(
            textDirection: pw.TextDirection.ltr,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: arabic
                  ? [shopWidget, logoWidget]
                  : [logoWidget, shopWidget],
            ),
          );
        },
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (_) => [
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 12),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.blueGrey700, width: 2),
              ),
            ),
            child: pw.Directionality(
              textDirection: pw.TextDirection.ltr,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: arabic
                    ? [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            _ltrText(
                              document.number,
                              style: pw.TextStyle(font: bold),
                            ),
                            _ltrText(_date(document.issueDate)),
                          ],
                        ),
                        pw.Text(
                          _typeLabel(document.type, arabic),
                          textDirection: pw.TextDirection.rtl,
                          style: pw.TextStyle(
                            font: bold,
                            fontSize: 22,
                            color: PdfColors.blueGrey800,
                          ),
                        ),
                      ]
                    : [
                        pw.Text(
                          _typeLabel(document.type, arabic),
                          style: pw.TextStyle(
                            font: bold,
                            fontSize: 22,
                            color: PdfColors.blueGrey800,
                          ),
                        ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            _ltrText(
                              document.number,
                              style: pw.TextStyle(font: bold),
                            ),
                            _ltrText(_date(document.issueDate)),
                          ],
                        ),
                      ],
              ),
            ),
          ),
          if (document.partyName != null) ...[
            pw.SizedBox(height: 16),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              color: PdfColors.grey100,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    arabic ? 'الطرف التجاري' : 'Tiers',
                    style: pw.TextStyle(font: bold),
                  ),
                  _mixedText(document.partyName!, arabic),
                  if (document.partyAddress != null)
                    _mixedText(document.partyAddress!, arabic),
                  if (document.partyPhone != null)
                    _ltrText(document.partyPhone!),
                  if (document.partyTaxId != null)
                    _ltrText('ICE: ${document.partyTaxId}'),
                ],
              ),
            ),
          ],
          pw.SizedBox(height: 18),
          _itemsTable(document, arabic, bold),
          pw.SizedBox(height: 16),
          pw.Align(
            alignment: arabic
                ? pw.Alignment.centerLeft
                : pw.Alignment.centerRight,
            child: pw.SizedBox(
              width: 230,
              child: pw.Column(
                children: [
                  _total(
                    arabic ? 'المجموع قبل الخصم' : 'Sous-total',
                    document.subtotalCentimes,
                    document,
                    bold,
                  ),
                  _total(
                    arabic ? 'الخصم' : 'Remise',
                    document.discountCentimes,
                    document,
                    bold,
                  ),
                  _total(
                    arabic ? 'الضريبة' : 'TVA',
                    document.taxCentimes,
                    document,
                    bold,
                  ),
                  pw.Divider(),
                  _total(
                    arabic ? 'المجموع' : 'Total',
                    document.totalCentimes,
                    document,
                    bold,
                    strong: true,
                  ),
                  _total(
                    arabic ? 'المؤدى' : 'Payé',
                    document.paidCentimes,
                    document,
                    bold,
                  ),
                  _total(
                    arabic ? 'الباقي' : 'Reste',
                    document.dueCentimes,
                    document,
                    bold,
                  ),
                ],
              ),
            ),
          ),
          if (document.notes != null) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              arabic ? 'ملاحظات' : 'Notes',
              style: pw.TextStyle(font: bold),
            ),
            pw.Text(document.notes!),
          ],
          if (document.footer != null) ...[
            pw.SizedBox(height: 14),
            pw.Text(
              document.footer!,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
        ],
      ),
    );
    return pdf.save();
  }

  pw.Widget _total(
    String label,
    int value,
    CommercialDocument document,
    pw.Font bold, {
    bool strong = false,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 3),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: strong ? pw.TextStyle(font: bold) : null),
        _ltrText(
          _money(value, document.currencySymbol),
          style: strong ? pw.TextStyle(font: bold) : null,
        ),
      ],
    ),
  );

  String _money(int value, String symbol) =>
      '${(value / 100).toStringAsFixed(2)} $symbol';
  String _quantity(int milli, String? unit) =>
      '${(milli / 1000).toStringAsFixed(milli % 1000 == 0 ? 0 : 3)}${unit == null ? '' : ' $unit'}';
  String _date(int value) =>
      DateFormat('dd/MM/yyyy')
          .format(DateTime(value ~/ 10000, (value ~/ 100) % 100, value % 100));
  String _typeLabel(CommercialDocumentType type, bool arabic) => switch (type) {
    CommercialDocumentType.invoice => arabic ? 'فاتورة' : 'FACTURE',
    CommercialDocumentType.quote => arabic ? 'عرض سعر' : 'DEVIS',
    CommercialDocumentType.purchaseOrder =>
      arabic ? 'طلب شراء' : 'BON DE COMMANDE',
    CommercialDocumentType.deliveryNote =>
      arabic ? 'وصل تسليم' : 'BON DE LIVRAISON',
    CommercialDocumentType.receipt => arabic ? 'وصل أداء' : 'REÇU DE PAIEMENT',
  };

  pw.Widget _ltrText(String value, {pw.TextStyle? style}) =>
      pw.Text(value, style: style, textDirection: pw.TextDirection.ltr);

  pw.Widget _mixedText(String value, bool arabic, {pw.TextStyle? style}) {
    final parts =
        RegExp(r'[\u0600-\u06FF]+(?:\s+[\u0600-\u06FF]+)*|[^\u0600-\u06FF]+')
            .allMatches(value)
            .map((match) => match.group(0)!)
            .where((part) => part.isNotEmpty)
            .toList();
    if (parts.length == 1) {
      final rtl = RegExp(r'[\u0600-\u06FF]').hasMatch(value);
      return pw.Text(
        value,
        style: style,
        textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      );
    }
    final visual = arabic ? parts.reversed : parts;
    return pw.Directionality(
      textDirection: pw.TextDirection.ltr,
      child: pw.Wrap(
        spacing: 3,
        children: [
          for (var index = 0; index < visual.length; index++) ...[
            pw.Text(
              visual.elementAt(index).trim(),
              style: style,
              textDirection:
                  RegExp(r'[\u0600-\u06FF]').hasMatch(visual.elementAt(index))
                  ? pw.TextDirection.rtl
                  : pw.TextDirection.ltr,
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _itemsTable(
    CommercialDocument document,
    bool arabic,
    pw.Font bold,
  ) {
    final headers = arabic
        ? ['المجموع', 'الخصم', 'السعر', 'الكمية', 'البيان']
        : ['Désignation', 'Qté', 'Prix', 'Remise', 'Total'];
    List<pw.Widget> values(CommercialDocumentItem item) => arabic
        ? [
            _ltrText(_money(item.lineTotalCentimes, document.currencySymbol)),
            _ltrText(_money(item.discountCentimes, document.currencySymbol)),
            _ltrText(_money(item.unitPriceCentimes, document.currencySymbol)),
            _ltrText(_quantity(item.qtyMilli, item.unitSymbol)),
            _mixedText(item.description, true),
          ]
        : [
            _mixedText(item.description, false),
            _ltrText(_quantity(item.qtyMilli, item.unitSymbol)),
            _ltrText(_money(item.unitPriceCentimes, document.currencySymbol)),
            _ltrText(_money(item.discountCentimes, document.currencySymbol)),
            _ltrText(_money(item.lineTotalCentimes, document.currencySymbol)),
          ];
    return pw.Table(
      border: pw.TableBorder.all(),
      columnWidths: {
        0: pw.FlexColumnWidth(arabic ? 1.2 : 2.4),
        1: const pw.FlexColumnWidth(1),
        2: const pw.FlexColumnWidth(1.2),
        3: const pw.FlexColumnWidth(1.2),
        4: pw.FlexColumnWidth(arabic ? 2.4 : 1.2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blueGrey700),
          children: [
            for (final header in headers)
              pw.Padding(
                padding: const pw.EdgeInsets.all(7),
                child: pw.Text(
                  header,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: bold, color: PdfColors.white),
                ),
              ),
          ],
        ),
        for (final item in document.items)
          pw.TableRow(
            children: [
              for (final value in values(item))
                pw.Padding(padding: const pw.EdgeInsets.all(7), child: value),
            ],
          ),
      ],
    );
  }
}
