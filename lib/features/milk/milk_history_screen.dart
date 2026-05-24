import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/currency.dart';
import '../../core/utils/period_utils.dart';
import '../../data/models/milk_entry.dart';
import '../../data/models/supplier.dart';
import '../../data/repositories/milk_repository.dart';
import '../../data/repositories/supplier_repository.dart';

class MilkHistoryScreen extends StatefulWidget {
  const MilkHistoryScreen({super.key});

  @override
  State<MilkHistoryScreen> createState() => _MilkHistoryScreenState();
}

class _MilkHistoryScreenState extends State<MilkHistoryScreen> {
  final _milkRepo = MilkRepository();
  final _supplierRepo = SupplierRepository();
  DateTime _date = DateTime.now();
  List<MilkEntry> _entries = [];
  Map<int, Supplier> _suppliers = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final entries = await _milkRepo.getByDate(_date);
    final all = await _supplierRepo.getAll();
    if (mounted) {
      setState(() {
        _entries = entries;
        _suppliers = {for (final s in all) s.id!: s};
        _loading = false;
      });
    }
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

  Future<void> _editEntry(MilkEntry entry) async {
    final supplier = _suppliers[entry.supplierId];
    if (supplier == null) return;
    final litersCtrl = TextEditingController(text: entry.liters.toString());
    final commentCtrl = TextEditingController(text: entry.comment);
  final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(supplier.fullName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: litersCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Литры'),
            ),
            TextField(
              controller: commentCtrl,
              decoration: const InputDecoration(labelText: 'Комментарий'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Сохранить')),
        ],
      ),
    );
    if (ok == true) {
      final liters = double.tryParse(litersCtrl.text.replaceAll(',', '.'));
      if (liters != null && liters > 0) {
        await _milkRepo.update(entry.copyWith(
          liters: liters,
          comment: commentCtrl.text.trim(),
        ));
        _load();
      }
    }
    litersCtrl.dispose();
    commentCtrl.dispose();
  }

  Future<void> _deleteEntry(MilkEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить запись?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
        ],
      ),
    );
    if (ok == true && entry.id != null) {
      await _milkRepo.delete(entry.id!);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalLiters = 0;
    double totalPay = 0;
    for (final e in _entries) {
      totalLiters += e.liters;
      final t = _suppliers[e.supplierId]?.tariff ?? 0;
      totalPay += calculatePayment(e.liters, t);
    }

    return Column(
      children: [
        ListTile(
          title: const Text('Дата'),
          subtitle: Text(formatDate(_date)),
          trailing: const Icon(Icons.calendar_today),
          onTap: _pickDate,
        ),
        if (_entries.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Итого за день: ${totalLiters.toStringAsFixed(2)} л · '
              '${formatMoney(totalPay)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _entries.isEmpty
                  ? const Center(child: Text('Нет записей за этот день'))
                  : ListView.builder(
                      itemCount: _entries.length,
                      itemBuilder: (ctx, i) {
                        final e = _entries[i];
                        final s = _suppliers[e.supplierId];
                        final pay = calculatePayment(
                          e.liters,
                          s?.tariff ?? 0,
                        );
                        return Dismissible(
                          key: ValueKey(e.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          confirmDismiss: (_) async {
                            await _deleteEntry(e);
                            return false;
                          },
                          child: ListTile(
                            title: Text(s?.fullName ?? 'Сдатчик #${e.supplierId}'),
                            subtitle: Text(
                              '${e.liters.toStringAsFixed(2)} л · '
                              '${formatMoney(pay)}'
                              '${e.comment.isNotEmpty ? '\n${e.comment}' : ''}',
                            ),
                            onTap: () => _editEntry(e),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
