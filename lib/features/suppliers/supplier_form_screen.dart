import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/currency.dart';
import '../../data/models/collector_list.dart';
import '../../data/models/supplier.dart';
import '../../data/repositories/list_repository.dart';
import '../../data/repositories/supplier_repository.dart';

class SupplierFormScreen extends StatefulWidget {
  const SupplierFormScreen({
    super.key,
    this.supplier,
    this.initialListId,
  });

  final Supplier? supplier;
  final int? initialListId;

  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends State<SupplierFormScreen> {
  final _repo = SupplierRepository();
  final _listRepo = ListRepository();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _tariffCtrl;
  late bool _active;
  List<CollectorList> _lists = [];
  int? _listId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.supplier;
    _nameCtrl = TextEditingController(text: s?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: s?.phone ?? '');
    _addressCtrl = TextEditingController(text: s?.address ?? '');
    _tariffCtrl = TextEditingController(
      text: s?.tariff.toString() ?? '31',
    );
    _active = s?.isActive ?? true;
    _listId = s?.listId ?? widget.initialListId;
    _loadLists();
  }

  Future<void> _loadLists() async {
    final lists = await _listRepo.getAll();
    if (!mounted) return;
    setState(() {
      _lists = lists;
      _listId ??= lists.isNotEmpty ? lists.first.id : null;
    });
  }

  Future<void> _addList() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новый лист'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Название'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty) return;
    try {
      final id = await _listRepo.insert(name);
      await _loadLists();
      setState(() => _listId = id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Лист «$name» добавлен')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось добавить лист: $e')),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _tariffCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_listId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите лист')),
      );
      return;
    }
    setState(() => _saving = true);
    final supplier = Supplier(
      id: widget.supplier?.id,
      fullName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      tariff: double.parse(_tariffCtrl.text.replaceAll(',', '.')),
      isActive: _active,
      listId: _listId,
    );
    if (supplier.id == null) {
      await _repo.insert(supplier);
    } else {
      await _repo.update(supplier);
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.supplier != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Редактировать' : 'Новый сдатчик')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _listId,
                    decoration: const InputDecoration(labelText: 'Лист *'),
                    items: _lists
                        .map(
                          (l) => DropdownMenuItem(
                            value: l.id,
                            child: Text(l.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _listId = v),
                    validator: (v) => v == null ? 'Выберите лист' : null,
                  ),
                ),
                IconButton(
                  onPressed: _addList,
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'Новый лист',
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'ФИО *'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Укажите ФИО' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Телефон'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressCtrl,
              decoration: const InputDecoration(labelText: 'Адрес'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tariffCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Тариф ($currencyUnit/л) *',
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Укажите тариф';
                final n = double.tryParse(v.replaceAll(',', '.'));
                if (n == null || n < 0) return 'Некорректный тариф';
                return null;
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Активен'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(isEdit ? 'Сохранить' : 'Добавить'),
            ),
          ],
        ),
      ),
    );
  }
}
