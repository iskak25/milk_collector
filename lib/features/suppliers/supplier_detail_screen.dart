import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/constants/currency.dart';
import '../../core/utils/period_utils.dart';
import '../../data/models/supplier.dart';
import '../../data/models/supplier_purchase.dart';
import '../../data/models/milk_entry.dart';
import '../../data/repositories/milk_repository.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../services/supplier_receipt_service.dart';
import 'purchase_sheet.dart';
import 'supplier_form_screen.dart';

class SupplierDetailScreen extends StatefulWidget {
  const SupplierDetailScreen({super.key, required this.supplier});

  final Supplier supplier;

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen> {
  final _milkRepo = MilkRepository();
  final _purchaseRepo = PurchaseRepository();
  final _receiptService = SupplierReceiptService();
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<MilkEntry> _milkEntries = [];
  List<SupplierPurchase> _purchases = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final start = DateTime(_month.year, _month.month, 1);
    final end = DateTime(_month.year, _month.month + 1, 0, 23, 59, 59);
    final allMilk = await _milkRepo.getBySupplier(widget.supplier.id!);
    final milkInMonth = allMilk
        .where((e) => !e.date.isBefore(start) && !e.date.isAfter(end))
        .toList();
    final allPurchases = await _purchaseRepo.getBySupplier(widget.supplier.id!);
    final purchasesInMonth = allPurchases
        .where((p) => !p.date.isBefore(start) && !p.date.isAfter(end))
        .toList();

    if (mounted) {
      setState(() {
        _milkEntries = milkInMonth;
        _purchases = purchasesInMonth;
        _loading = false;
      });
    }
  }

  String _monthLabel() {
    const months = [
      'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
      'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
    ];
    return '${months[_month.month - 1]} ${_month.year}';
  }

  double get _totalLiters =>
      _milkEntries.fold<double>(0, (sum, e) => sum + e.liters);

  double get _gross =>
      calculatePayment(_totalLiters, widget.supplier.tariff);

  double get _purchaseSum =>
      _purchases.fold<double>(0, (sum, p) => sum + p.amount);

  double get _net => _gross - _purchaseSum;

  Future<void> _editSupplier() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierFormScreen(supplier: widget.supplier),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _addPurchase() async {
    final saved = await showPurchaseSheet(
      context,
      suppliers: [widget.supplier],
      supplier: widget.supplier,
    );
    if (saved == true) _load();
  }

  Future<void> _previewReceipt() async {
    final doc = await _receiptService.buildDocument(
      supplier: widget.supplier,
      monthLabel: _monthLabel(),
      totalLiters: _totalLiters,
      gross: _gross,
      purchases: _purchaseSum,
      net: _net,
      milkEntries: _milkEntries,
      purchaseList: _purchases,
    );
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: const Text('Чек сдатчика'),
            actions: [
              IconButton(
                icon: const Icon(Icons.print),
                onPressed: () => _receiptService.printPreview(
                  supplier: widget.supplier,
                  monthLabel: _monthLabel(),
                  totalLiters: _totalLiters,
                  gross: _gross,
                  purchases: _purchaseSum,
                  net: _net,
                  milkEntries: _milkEntries,
                  purchaseList: _purchases,
                ),
              ),
            ],
          ),
          body: PdfPreview(
            maxPageWidth: 200,
            build: (_) async => doc.save(),
          ),
        ),
      ),
    );
  }

  Future<void> _printDirect() async {
    try {
      await _receiptService.printDirect(
        supplier: widget.supplier,
        monthLabel: _monthLabel(),
        totalLiters: _totalLiters,
        gross: _gross,
        purchases: _purchaseSum,
        net: _net,
        milkEntries: _milkEntries,
        purchaseList: _purchases,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Печать: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.supplier;

    return Scaffold(
      appBar: AppBar(
        title: _loading
            ? Text(s.fullName)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.fullName,
                    style: const TextStyle(fontSize: 18),
                  ),
                  Text(
                    '${_monthLabel()} · ${formatMoney(_net)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Печать чека',
            onPressed: _loading ? null : _previewReceipt,
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Изменить',
            onPressed: _editSupplier,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Баланс за период',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium,
                              ),
                              Text(
                                _monthLabel(),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatMoney(_net),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _previewReceipt,
                        icon: const Icon(Icons.visibility, size: 18),
                        label: const Text('Просмотр чека'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _printDirect,
                        icon: const Icon(Icons.print, size: 18),
                        label: const Text('На печать'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Месяц'),
                  subtitle: Text(_monthLabel()),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _month,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setState(() {
                        _month = DateTime(picked.year, picked.month);
                      });
                      _load();
                    }
                  },
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Тариф: ${formatTariff(s.tariff)}'),
                        if (s.phone.isNotEmpty) Text('Тел: ${s.phone}'),
                        if (s.address.isNotEmpty) Text('Адрес: ${s.address}'),
                        const Divider(height: 24),
                        Text(
                          'Молоко: ${_totalLiters.toStringAsFixed(2)} л',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text('Начислено: ${formatMoney(_gross)}'),
                        Text('Покупки: ${formatMoney(_purchaseSum)}'),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Text(
                      'Сдача молока',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    Text('${_milkEntries.length} записей'),
                  ],
                ),
                const SizedBox(height: 8),
                if (_milkEntries.isEmpty)
                  const Card(
                    child: ListTile(title: Text('Нет записей за месяц')),
                  )
                else
                  ..._milkEntries.map(
                    (e) => Card(
                      child: ListTile(
                        title: Text(formatDate(e.date)),
                        subtitle: e.comment.isNotEmpty ? Text(e.comment) : null,
                        trailing: Text(
                          '${e.liters.toStringAsFixed(2)} л × '
                          '${s.tariff.toStringAsFixed(0)} = '
                          '${formatMoney(calculatePayment(e.liters, s.tariff))}',
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Покупки за счёт молока',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _addPurchase,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Добавить'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_purchases.isEmpty)
                  const Card(
                    child: ListTile(title: Text('Нет покупок за месяц')),
                  )
                else
                  ..._purchases.map(
                    (p) => Card(
                      child: ListTile(
                        title: Text(formatDate(p.date)),
                        subtitle: p.description.isNotEmpty
                            ? Text(p.description)
                            : null,
                        trailing: Text(
                          formatMoney(p.amount),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
