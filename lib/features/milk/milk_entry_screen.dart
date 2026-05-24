import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/currency.dart';
import '../../core/utils/period_utils.dart';
import '../../data/models/milk_entry.dart';
import '../../data/models/supplier.dart';
import '../../data/repositories/milk_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../shared/list_selector_bar.dart';

class MilkEntryScreen extends StatefulWidget {
  const MilkEntryScreen({super.key});

  @override
  State<MilkEntryScreen> createState() => _MilkEntryScreenState();
}

class _MilkEntryScreenState extends State<MilkEntryScreen> {
  final _supplierRepo = SupplierRepository();
  final _milkRepo = MilkRepository();
  List<Supplier> _suppliers = [];
  Map<int, MilkEntry> _todayEntries = {};
  DateTime _date = DateTime.now();
  int? _selectedListId;
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_selectedListId == null) {
      setState(() {
        _loading = false;
        _suppliers = [];
        _todayEntries = {};
      });
      return;
    }
    setState(() => _loading = true);
    final suppliers = await _supplierRepo.getAll(
      activeOnly: true,
      listId: _selectedListId,
    );
    final entries = await _milkRepo.getByDate(_date);
    final supplierIds = suppliers.map((s) => s.id).toSet();
    final map = <int, MilkEntry>{};
    for (final e in entries) {
      if (supplierIds.contains(e.supplierId)) {
        map.putIfAbsent(e.supplierId, () => e);
      }
    }
    if (mounted) {
      setState(() {
        _suppliers = suppliers;
        _todayEntries = map;
        _loading = false;
      });
    }
  }

  void _onListSelected(int? listId) {
    setState(() => _selectedListId = listId);
    _load();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _load();
    }
  }

  List<Supplier> get _filteredSuppliers {
    if (_search.trim().isEmpty) return _suppliers;
    final q = _search.trim().toLowerCase();
    return _suppliers
        .where(
          (s) =>
              s.fullName.toLowerCase().contains(q) ||
              s.phone.contains(q) ||
              s.address.toLowerCase().contains(q),
        )
        .toList();
  }

  double get _totalLiters => _todayEntries.values.fold(0.0, (s, e) => s + e.liters);

  double get _totalPayment {
    var sum = 0.0;
    for (final e in _todayEntries.values) {
      final i = _suppliers.indexWhere((s) => s.id == e.supplierId);
      final tariff = i >= 0 ? _suppliers[i].tariff : 0.0;
      sum += calculatePayment(e.liters, tariff);
    }
    return sum;
  }

  Future<void> _openEntrySheet(Supplier supplier, {MilkEntry? entry}) async {
    final litersCtrl = TextEditingController(
      text: entry != null ? entry.liters.toString() : '',
    );
    final commentCtrl = TextEditingController(text: entry?.comment ?? '');
    final isEdit = entry != null;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              final liters =
                  double.tryParse(litersCtrl.text.replaceAll(',', '.')) ?? 0;
              final payment = calculatePayment(liters, supplier.tariff);

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    supplier.fullName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    '${formatTariff(supplier.tariff)} · ${formatDate(_date)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: litersCtrl,
                    autofocus: true,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Литры',
                      suffixText: 'л',
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentCtrl,
                    decoration: const InputDecoration(labelText: 'Комментарий'),
                    maxLines: 2,
                  ),
                  if (liters > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Оплата: ${liters.toStringAsFixed(2)} × '
                      '${supplier.tariff.toStringAsFixed(2)} = '
                      '${formatMoney(payment)}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () async {
                      final l =
                          double.tryParse(litersCtrl.text.replaceAll(',', '.'));
                      if (l == null || l <= 0) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Укажите литры')),
                        );
                        return;
                      }
                      if (isEdit && entry != null) {
                        await _milkRepo.update(entry.copyWith(
                          liters: l,
                          comment: commentCtrl.text.trim(),
                        ));
                      } else {
                        await _milkRepo.insert(MilkEntry(
                          supplierId: supplier.id!,
                          liters: l,
                          date: _date,
                          comment: commentCtrl.text.trim(),
                        ));
                      }
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    icon: const Icon(Icons.save),
                    label: Text(isEdit ? 'Сохранить' : 'Добавить'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );

    litersCtrl.dispose();
    commentCtrl.dispose();

    if (saved == true) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'Запись обновлена' : 'Запись добавлена'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSuppliers;
    final period = PaymentPeriod.forDate(_date);

    return Column(
      children: [
        ListSelectorBar(
          selectedListId: _selectedListId,
          onSelected: _onListSelected,
        ),
        if (_selectedListId == null)
          const Expanded(
            child: Center(child: Text('Выберите лист')),
          )
        else if (_loading)
          const Expanded(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_suppliers.isEmpty)
          const Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'В этом листе нет сдатчиков.\nДобавьте во вкладке «Сдатчики»',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else ...[
        Material(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    formatDate(_date),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: Text(period.label),
                  trailing: IconButton(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: _pickDate,
                  ),
                  onTap: _pickDate,
                ),
                if (_todayEntries.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Сегодня: ${_totalLiters.toStringAsFixed(1)} л · '
                      '${formatMoneyInt(_totalPayment)} · '
                      '${_todayEntries.length} из ${_suppliers.length}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  ),
                const SizedBox(height: 4),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Поиск сдатчика',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Никого не найдено'))
              : ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final supplier = filtered[index];
                    final entry = _todayEntries[supplier.id];
                    final hasEntry = entry != null;
                    final payment = hasEntry
                        ? calculatePayment(entry.liters, supplier.tariff)
                        : 0.0;

                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: hasEntry
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).colorScheme.surfaceContainerHighest,
                          child: Text(
                            supplier.fullName.isNotEmpty
                                ? supplier.fullName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: hasEntry
                                  ? Theme.of(context).colorScheme.onPrimaryContainer
                                  : null,
                            ),
                          ),
                        ),
                        title: Text(
                          supplier.fullName,
                          style: TextStyle(
                            fontWeight:
                                hasEntry ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          hasEntry
                              ? '${entry.liters.toStringAsFixed(2)} л · '
                                  '${formatMoney(payment)} · '
                                  '${formatTariff(supplier.tariff)}'
                              : '${formatTariff(supplier.tariff)} · нет записи',
                        ),
                        trailing: IconButton(
                          tooltip: hasEntry ? 'Изменить' : 'Добавить',
                          icon: Icon(
                            hasEntry ? Icons.edit : Icons.add_circle,
                            color: hasEntry
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.tertiary,
                            size: 28,
                          ),
                          onPressed: () => _openEntrySheet(
                            supplier,
                            entry: entry,
                          ),
                        ),
                        onTap: () => _openEntrySheet(
                          supplier,
                          entry: entry,
                        ),
                      ),
                    );
                  },
                ),
        ),
        ],
      ],
    );
  }
}
