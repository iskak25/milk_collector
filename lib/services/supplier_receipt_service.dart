import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/constants/currency.dart';
import '../core/utils/period_utils.dart';
import '../data/models/milk_entry.dart';
import '../data/models/supplier.dart';
import '../data/models/supplier_purchase.dart';

/// Чек по кабинету одного сдатчика.
class SupplierReceiptService {
  PdfPageFormat _format(int milkCount, int purchaseCount) {
    final lines = 12 + milkCount * 2 + purchaseCount * 2;
    return PdfPageFormat(
      58 * PdfPageFormat.mm,
      (40.0 + lines * 5.0) * PdfPageFormat.mm,
      marginLeft: 2 * PdfPageFormat.mm,
      marginRight: 2 * PdfPageFormat.mm,
      marginTop: 3 * PdfPageFormat.mm,
      marginBottom: 3 * PdfPageFormat.mm,
    );
  }

  Future<pw.Document> buildDocument({
    required Supplier supplier,
    required String monthLabel,
    required double totalLiters,
    required double gross,
    required double purchases,
    required double net,
    required List<MilkEntry> milkEntries,
    required List<SupplierPurchase> purchaseList,
  }) {
    return _build(
      supplier: supplier,
      monthLabel: monthLabel,
      totalLiters: totalLiters,
      gross: gross,
      purchases: purchases,
      net: net,
      milkEntries: milkEntries,
      purchaseList: purchaseList,
    );
  }

  Future<void> printPreview({
    required Supplier supplier,
    required String monthLabel,
    required double totalLiters,
    required double gross,
    required double purchases,
    required double net,
    required List<MilkEntry> milkEntries,
    required List<SupplierPurchase> purchaseList,
  }) async {
    final doc = await _build(
      supplier: supplier,
      monthLabel: monthLabel,
      totalLiters: totalLiters,
      gross: gross,
      purchases: purchases,
      net: net,
      milkEntries: milkEntries,
      purchaseList: purchaseList,
    );
    final format = _format(milkEntries.length, purchaseList.length);
    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      format: format,
    );
  }

  Future<void> printDirect({
    required Supplier supplier,
    required String monthLabel,
    required double totalLiters,
    required double gross,
    required double purchases,
    required double net,
    required List<MilkEntry> milkEntries,
    required List<SupplierPurchase> purchaseList,
  }) async {
    final doc = await _build(
      supplier: supplier,
      monthLabel: monthLabel,
      totalLiters: totalLiters,
      gross: gross,
      purchases: purchases,
      net: net,
      milkEntries: milkEntries,
      purchaseList: purchaseList,
    );
    final format = _format(milkEntries.length, purchaseList.length);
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

  Future<pw.Document> _build({
    required Supplier supplier,
    required String monthLabel,
    required double totalLiters,
    required double gross,
    required double purchases,
    required double net,
    required List<MilkEntry> milkEntries,
    required List<SupplierPurchase> purchaseList,
  }) async {
    final font = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();
    final small = pw.TextStyle(font: font, fontSize: 8);
    final normal = pw.TextStyle(font: font, fontSize: 9);
    final header = pw.TextStyle(font: bold, fontSize: 11);
    final tariff = supplier.tariff;

    final lines = <pw.Widget>[
      pw.Text('Milk Collector', style: header, textAlign: pw.TextAlign.center),
      pw.SizedBox(height: 4),
      pw.Text(supplier.fullName, style: header, textAlign: pw.TextAlign.center),
      pw.Text(monthLabel, style: normal, textAlign: pw.TextAlign.center),
      pw.SizedBox(height: 4),
      pw.Text(
        'Баланс: ${formatMoney(net)}',
        style: header,
        textAlign: pw.TextAlign.center,
      ),
      pw.SizedBox(height: 6),
      pw.Divider(thickness: 0.5),
      pw.SizedBox(height: 4),
      pw.Text('Молоко', style: normal),
    ];

    for (final e in milkEntries) {
      final pay = calculatePayment(e.liters, tariff);
      lines.addAll([
        pw.Text('  ${formatDate(e.date)}', style: small),
        pw.Text(
          '  ${e.liters.toStringAsFixed(1)} л × ${tariff.toStringAsFixed(0)} = '
          '${formatMoneyInt(pay)}',
          style: small,
        ),
      ]);
    }
    if (milkEntries.isEmpty) {
      lines.add(pw.Text('  нет записей', style: small));
    }

    lines.addAll([
      pw.SizedBox(height: 4),
      pw.Text(
        '  ${totalLiters.toStringAsFixed(1)} л = ${formatMoney(gross)}',
        style: normal,
      ),
      pw.SizedBox(height: 4),
      pw.Text('Покупки', style: normal),
    ]);

    for (final p in purchaseList) {
      lines.addAll([
        pw.Text('  ${formatDate(p.date)}', style: small),
        pw.Text('  ${formatMoney(p.amount)}', style: small),
      ]);
    }
    if (purchaseList.isEmpty) {
      lines.add(pw.Text('  нет', style: small));
    }

    lines.addAll([
      pw.SizedBox(height: 6),
      pw.Divider(thickness: 0.5),
      pw.SizedBox(height: 4),
      pw.Text('К выплате: ${formatMoney(net)}', style: header),
    ]);

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: _format(milkEntries.length, purchaseList.length),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: lines,
        ),
      ),
    );
    return doc;
  }
}
