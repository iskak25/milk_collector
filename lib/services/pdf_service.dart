import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/constants/currency.dart';
import 'report_service.dart';

/// Печать отчёта в формате чека (58 мм, термопринтер).
class PdfService {
  PdfPageFormat receiptFormat(int rowCount, int extraLines) {
    // Высота чека: строки + разделители между сдатчиками
    final separators = rowCount > 1 ? rowCount - 1 : 0;
    final heightMm = 50.0 +
        rowCount * 16.0 +
        extraLines * 5.0 +
        separators * 4.0 +
        20.0;
    return PdfPageFormat(
      58 * PdfPageFormat.mm,
      heightMm * PdfPageFormat.mm,
      marginLeft: 2 * PdfPageFormat.mm,
      marginRight: 2 * PdfPageFormat.mm,
      marginTop: 3 * PdfPageFormat.mm,
      marginBottom: 3 * PdfPageFormat.mm,
    );
  }

  Future<void> printReceipt({
    required String periodLabel,
    required String monthLabel,
    required List<SupplierPeriodSummary> rows,
  }) async {
    final doc = await buildReceiptDocument(periodLabel, monthLabel, rows);
    final extraLines = rows.where((r) => r.purchases > 0).length;
    final format = receiptFormat(rows.length, extraLines);
    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      format: format,
    );
  }

  /// Сразу на принтер (без предпросмотра).
  Future<void> printReceiptDirect({
    required String periodLabel,
    required String monthLabel,
    required List<SupplierPeriodSummary> rows,
  }) async {
    final doc = await buildReceiptDocument(periodLabel, monthLabel, rows);
    final extraLines = rows.where((r) => r.purchases > 0).length;
    final format = receiptFormat(rows.length, extraLines);
    final printers = await Printing.listPrinters();
    if (printers.isEmpty) {
      await Printing.layoutPdf(
        onLayout: (_) async => doc.save(),
        format: format,
      );
      return;
    }
    await Printing.directPrintPdf(
      printer: printers.first,
      onLayout: (_) async => doc.save(),
      format: format,
    );
  }

  Future<pw.Document> buildReceiptDocument(
    String periodLabel,
    String monthLabel,
    List<SupplierPeriodSummary> rows,
  ) async {
    final font = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();
    final small = pw.TextStyle(font: font, fontSize: 8);
    final normal = pw.TextStyle(font: font, fontSize: 9);
    final header = pw.TextStyle(font: bold, fontSize: 11);

    final totalLiters = rows.fold<double>(0, (s, r) => s + r.liters);
    final totalGross = rows.fold<double>(0, (s, r) => s + r.grossPayment);
    final totalPurchases = rows.fold<double>(0, (s, r) => s + r.purchases);
    final totalNet = rows.fold<double>(0, (s, r) => s + r.netPayment);

    final extraLines = rows.where((r) => r.purchases > 0).length;
    final pageFormat = receiptFormat(rows.length, extraLines);

    final lines = <pw.Widget>[
      pw.Text('Milk Collector', style: header, textAlign: pw.TextAlign.center),
      pw.SizedBox(height: 4),
      pw.Text(periodLabel, style: normal, textAlign: pw.TextAlign.center),
      pw.Text(monthLabel, style: normal, textAlign: pw.TextAlign.center),
      pw.SizedBox(height: 6),
      pw.Divider(thickness: 0.5),
      pw.SizedBox(height: 4),
    ];

    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final tariff = r.supplier.tariff;
      if (i > 0) {
        lines.addAll([
          pw.SizedBox(height: 2),
          pw.Divider(thickness: 0.3),
          pw.SizedBox(height: 4),
        ]);
      }
      lines.addAll([
        pw.Text('${i + 1}. ${r.supplier.fullName}', style: normal),
        pw.Text(
          '  ${r.liters.toStringAsFixed(1)} л × '
          '${tariff.toStringAsFixed(0)} = '
          '${formatMoneyInt(r.grossPayment)}',
          style: small,
        ),
        if (r.purchases > 0) ...[
          pw.Text(
            '  покупки: ${formatMoneyInt(r.purchases)}',
            style: small,
          ),
          pw.Text(
            '  к выплате: ${formatMoneyInt(r.netPayment)}',
            style: small,
          ),
        ],
        pw.SizedBox(height: 6),
      ]);
    }

    lines.addAll([
      pw.SizedBox(height: 4),
      pw.Divider(thickness: 0.5),
      pw.SizedBox(height: 4),
      pw.Text(
        'Итого: ${totalLiters.toStringAsFixed(1)} л',
        style: normal,
      ),
      pw.Text('Начислено: ${formatMoney(totalGross)}', style: small),
      if (totalPurchases > 0)
        pw.Text('Покупки: ${formatMoney(totalPurchases)}', style: small),
      pw.Text(
        'К выплате: ${formatMoney(totalNet)}',
        style: header,
      ),
    ]);

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: lines,
        ),
      ),
    );
    return doc;
  }
}
