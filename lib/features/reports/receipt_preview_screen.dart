import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../services/pdf_service.dart';
import '../../services/report_service.dart';

class ReceiptPreviewScreen extends StatelessWidget {
  const ReceiptPreviewScreen({
    super.key,
    required this.periodLabel,
    required this.monthLabel,
    required this.rows,
    required this.pdfService,
  });

  final String periodLabel;
  final String monthLabel;
  final List<SupplierPeriodSummary> rows;
  final PdfService pdfService;

  @override
  Widget build(BuildContext context) {
    final extraLines = rows.where((r) => r.purchases > 0).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Просмотр чека'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'На печать',
            onPressed: () => pdfService.printReceipt(
              periodLabel: periodLabel,
              monthLabel: monthLabel,
              rows: rows,
            ),
          ),
        ],
      ),
      body: PdfPreview(
        maxPageWidth: 200,
        pageFormats: {
          'Чек 58мм': pdfService.receiptFormat(rows.length, extraLines),
        },
        build: (format) async {
          final doc = await pdfService.buildReceiptDocument(
            periodLabel,
            monthLabel,
            rows,
          );
          return doc.save();
        },
      ),
    );
  }
}
