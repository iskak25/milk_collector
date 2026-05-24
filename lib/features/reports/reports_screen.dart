import 'package:flutter/material.dart';
import '../../core/constants/currency.dart';
import '../../core/utils/period_utils.dart';
import '../../data/models/supplier.dart';
import '../../data/repositories/supplier_repository.dart';
import '../../services/pdf_service.dart';
import '../../services/report_service.dart';
import 'receipt_preview_screen.dart';

enum ReportKind { period, month, daily }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _reportService = ReportService();
  final _pdfService = PdfService();
  final _supplierRepo = SupplierRepository();

  ReportKind _kind = ReportKind.period;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  PaymentPeriod _period = PaymentPeriod.forDate(DateTime.now());
  Supplier? _filterSupplier;
  List<Supplier> _suppliers = [];
  List<SupplierPeriodSummary>? _periodRows;
  List<DaySummary>? _dayRows;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    _suppliers = await _supplierRepo.getAll(activeOnly: true);
    if (mounted) setState(() {});
  }

  Future<void> _buildReport() async {
    setState(() => _loading = true);
    final sid = _filterSupplier?.id;
    if (_kind == ReportKind.daily) {
      _dayRows = await _reportService.dailyReport(_month, supplierId: sid);
      _periodRows = null;
    } else {
      _periodRows = _kind == ReportKind.month
          ? await _reportService.monthReport(_month, supplierId: sid)
          : await _reportService.periodReport(
              _month,
              _period,
              supplierId: sid,
            );
      _dayRows = null;
    }
    if (mounted) setState(() => _loading = false);
  }

  String _monthLabel() {
    const months = [
      'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
      'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
    ];
    return '${months[_month.month - 1]} ${_month.year}';
  }

  String get _periodLabelForPrint {
    switch (_kind) {
      case ReportKind.period:
        return _period.label;
      case ReportKind.month:
        return 'За месяц';
      case ReportKind.daily:
        return 'По дням';
    }
  }

  bool get _canPrint =>
      _periodRows != null && _periodRows!.isNotEmpty && _kind != ReportKind.daily;

  void _previewReceipt() {
    if (!_canPrint) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала сформируйте отчёт')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptPreviewScreen(
          periodLabel: _periodLabelForPrint,
          monthLabel: _monthLabel(),
          rows: _periodRows!,
          pdfService: _pdfService,
        ),
      ),
    );
  }

  Future<void> _printDirect() async {
    if (!_canPrint) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала сформируйте отчёт')),
      );
      return;
    }
    try {
      await _pdfService.printReceiptDirect(
        periodLabel: _periodLabelForPrint,
        monthLabel: _monthLabel(),
        rows: _periodRows!,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Печать: $e')),
      );
    }
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: 'Выберите месяц',
    );
    if (picked != null) {
      setState(() {
        _month = DateTime(picked.year, picked.month);
        _period = PaymentPeriod.forDate(DateTime.now());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalLiters = _periodRows?.fold<double>(0, (s, r) => s + r.liters) ?? 0;
    final totalPay = _periodRows?.fold<double>(0, (s, r) => s + r.payment) ?? 0;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              SegmentedButton<ReportKind>(
                segments: const [
                  ButtonSegment(value: ReportKind.period, label: Text('Период')),
                  ButtonSegment(value: ReportKind.month, label: Text('Месяц')),
                  ButtonSegment(value: ReportKind.daily, label: Text('По дням')),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Месяц'),
                subtitle: Text(_monthLabel()),
                trailing: const Icon(Icons.calendar_month),
                onTap: _pickMonth,
              ),
              if (_kind == ReportKind.period)
                DropdownButtonFormField<PaymentPeriod>(
                  value: _period,
                  decoration: const InputDecoration(labelText: 'Период'),
                  items: PaymentPeriod.values
                      .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                      .toList(),
                  onChanged: (p) {
                    if (p != null) setState(() => _period = p);
                  },
                ),
              DropdownButtonFormField<Supplier?>(
                value: _filterSupplier,
                decoration: const InputDecoration(labelText: 'Сдатчик (все)'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Все сдатчики')),
                  ..._suppliers.map(
                    (s) => DropdownMenuItem(value: s, child: Text(s.fullName)),
                  ),
                ],
                onChanged: (s) => setState(() => _filterSupplier = s),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _loading ? null : _buildReport,
                icon: const Icon(Icons.analytics),
                label: _loading
                    ? const Text('Загрузка...')
                    : const Text('Сформировать'),
              ),
              if (_periodRows != null && _kind != ReportKind.daily) ...[
                const SizedBox(height: 12),
                Text(
                  'Итого: ${totalLiters.toStringAsFixed(2)} л · '
                  '${formatMoney(totalPay)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _previewReceipt,
                        icon: const Icon(Icons.visibility),
                        label: const Text('Просмотр'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _printDirect,
                        icon: const Icon(Icons.print),
                        label: const Text('На печать'),
                      ),
                    ),
                  ],
                ),
              ],
              if (_periodRows != null)
                ..._periodRows!.map(
                  (r) => Card(
                    child: ListTile(
                      title: Text(r.supplier.fullName),
                      subtitle: Text(
                        '${r.entryCount} зап. · ${r.liters.toStringAsFixed(1)} л · '
                        'начисл. ${formatMoneyInt(r.grossPayment)}'
                        '${r.purchases > 0 ? ' · покупки ${formatMoneyInt(r.purchases)}' : ''}',
                      ),
                      trailing: Text(
                        'к выплате\n${formatMoneyInt(r.netPayment)}',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              if (_dayRows != null)
                ..._dayRows!.map(
                  (d) => Card(
                    child: ListTile(
                      title: Text(formatDate(d.date)),
                      trailing: Text(
                        '${d.liters.toStringAsFixed(1)} л · '
                        '${formatMoneyInt(d.payment)}',
                      ),
                      subtitle: Text('${d.entryCount} записей'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
