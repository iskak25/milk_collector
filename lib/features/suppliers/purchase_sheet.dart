import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/currency.dart';
import '../../core/utils/period_utils.dart';
import '../../data/models/supplier.dart';
import '../../data/models/supplier_purchase.dart';
import '../../data/repositories/purchase_repository.dart';

Future<bool?> showPurchaseSheet(
  BuildContext context, {
  required List<Supplier> suppliers,
  Supplier? supplier,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _PurchaseSheet(
      suppliers: suppliers,
      initialSupplier: supplier,
    ),
  );
}

class _PurchaseSheet extends StatefulWidget {
  const _PurchaseSheet({
    required this.suppliers,
    this.initialSupplier,
  });

  final List<Supplier> suppliers;
  final Supplier? initialSupplier;

  @override
  State<_PurchaseSheet> createState() => _PurchaseSheetState();
}

class _PurchaseSheetState extends State<_PurchaseSheet> {
  final _repo = PurchaseRepository();
  late Supplier? _selected;
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSupplier ??
        (widget.suppliers.length == 1 ? widget.suppliers.first : null);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите сдатчика')),
      );
      return;
    }
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Укажите сумму покупки')),
      );
      return;
    }
    await _repo.insert(SupplierPurchase(
      supplierId: _selected!.id!,
      amount: amount,
      date: _date,
      description: _descCtrl.text.trim(),
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Покупка за счёт молока',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Сумма будет вычтена при расчёте оплаты',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (widget.initialSupplier == null)
            DropdownButtonFormField<Supplier>(
              initialValue: _selected,
              decoration: const InputDecoration(labelText: 'Сдатчик *'),
              items: widget.suppliers
                  .map((s) => DropdownMenuItem(value: s, child: Text(s.fullName)))
                  .toList(),
              onChanged: (v) => setState(() => _selected = v),
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_selected!.fullName),
              subtitle: const Text('Сдатчик'),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            autofocus: widget.initialSupplier != null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
            ],
            decoration: const InputDecoration(
              labelText: 'Сумма покупки',
              suffixText: currencyUnit,
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Дата'),
            subtitle: Text(formatDate(_date)),
            trailing: const Icon(Icons.calendar_today),
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            decoration: const InputDecoration(
              labelText: 'Что купили (необязательно)',
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.shopping_cart),
            label: const Text('Сохранить покупку'),
          ),
        ],
      ),
    );
  }
}
