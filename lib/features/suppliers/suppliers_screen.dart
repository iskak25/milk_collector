import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../../core/constants/currency.dart';
import '../../data/models/supplier.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../data/repositories/supplier_repository.dart';
import '../shared/list_selector_bar.dart';
import 'purchase_sheet.dart';
import 'supplier_detail_screen.dart';
import 'supplier_form_screen.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => SuppliersScreenState();
}

class SuppliersScreenState extends State<SuppliersScreen> {
  void openAddForm() => _openForm();
  void openAddPurchase() => _openPurchase();
  void openMassTariff() => _massUpdateTariff();

  final _repo = SupplierRepository();
  final _purchaseRepo = PurchaseRepository();
  final _searchCtrl = TextEditingController();
  final _listBarKey = GlobalKey<ListSelectorBarState>();
  List<Supplier> _list = [];
  Map<int, double> _monthPurchases = {};
  int? _selectedListId;
  bool _loading = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load([String? query]) async {
    if (_selectedListId == null) return;
    setState(() => _loading = true);
    final data = query != null && query.isNotEmpty
        ? await _repo.search(query, listId: _selectedListId)
        : await _repo.getAll(listId: _selectedListId);

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0);
    final purchases = data.isEmpty
        ? <int, double>{}
        : await _purchaseRepo.getTotalsInRange(
            data.map((s) => s.id!).toList(),
            start,
            end,
          );

    if (mounted) {
      setState(() {
        _list = data;
        _monthPurchases = purchases;
        _loading = false;
      });
    }
  }

  void _onListSelected(int? listId) {
    setState(() => _selectedListId = listId);
    _load(_searchCtrl.text);
  }

  Future<void> _openDetail(Supplier supplier) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierDetailScreen(supplier: supplier),
      ),
    );
    if (saved == true) _load(_searchCtrl.text);
  }

  Future<void> _openForm([Supplier? supplier]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierFormScreen(
          supplier: supplier,
          initialListId: _selectedListId,
        ),
      ),
    );
    if (saved == true) {
      await _listBarKey.currentState?.reload();
      _load(_searchCtrl.text);
    }
  }

  Future<void> _openPurchase([Supplier? supplier]) async {
    if (_list.isEmpty && supplier == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте сдатчика')),
      );
      return;
    }
    final saved = await showPurchaseSheet(
      context,
      suppliers: _list,
      supplier: supplier,
    );
    if (saved == true) {
      _load(_searchCtrl.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Покупка сохранена')),
        );
      }
    }
  }

  Future<void> _massUpdateTariff() async {
    final allSuppliers = await _repo.getAll();
    if (allSuppliers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет сдатчиков')),
      );
      return;
    }

    final avgTariff = allSuppliers.fold<double>(0, (s, e) => s + e.tariff) /
        allSuppliers.length;
    final ctrl = TextEditingController(text: avgTariff.toStringAsFixed(2));

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Массовый тариф'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Для всех сдатчиков (все листы)\n'
              'Будет изменено: ${allSuppliers.length} сдатчик(ов)',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Новый тариф ($currencyUnit/л)',
                suffixText: '$currencyUnit/л',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Применить'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) {
      ctrl.dispose();
      return;
    }

    final tariff = double.tryParse(ctrl.text.replaceAll(',', '.'));
    ctrl.dispose();
    if (tariff == null || tariff < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Некорректный тариф')),
      );
      return;
    }

    final count = await _repo.updateTariffForAll(tariff);
    _load(_searchCtrl.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Тариф ${formatTariff(tariff)} установлен для $count сдатчик(ов)',
          ),
        ),
      );
    }
  }

  Future<void> _delete(Supplier s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить сдатчика?'),
        content: Text(s.fullName),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true && s.id != null) {
      await _repo.delete(s.id!);
      _load(_searchCtrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListSelectorBar(
          key: _listBarKey,
          selectedListId: _selectedListId,
          onSelected: _onListSelected,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Поиск по ФИО, телефону, адресу',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchCtrl.clear();
                  _load();
                },
              ),
            ),
            onSubmitted: _load,
            onChanged: (v) {
              if (v.isEmpty) _load();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: OutlinedButton.icon(
            onPressed: _massUpdateTariff,
            icon: const Icon(Icons.price_change, size: 20),
            label: const Text('Массовый тариф для всех'),
          ),
        ),
        Expanded(
          child: _selectedListId == null
              ? const Center(child: Text('Выберите лист'))
              : _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _list.isEmpty
                      ? const Center(child: Text('Нет сдатчиков в этом листе'))
                      : ListView.builder(
                          itemCount: _list.length,
                          itemBuilder: (ctx, i) {
                            final s = _list[i];
                            final purchases = _monthPurchases[s.id] ?? 0;
                            return ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  s.fullName.isNotEmpty ? s.fullName[0] : '?',
                                ),
                              ),
                              title: Text(s.fullName),
                              subtitle: Text(
                                '${formatTariff(s.tariff)}'
                                '${purchases > 0 ? ' · покупки за месяц: ${formatMoneyInt(purchases)}' : ''}'
                                '${s.phone.isNotEmpty ? '\n${s.phone}' : ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (!s.isActive)
                                    const Padding(
                                      padding: EdgeInsets.only(right: 4),
                                      child: Chip(label: Text('неактивен')),
                                    ),
                                  IconButton(
                                    tooltip: 'Изменить',
                                    icon: Icon(
                                      Icons.edit,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                    onPressed: () => _openForm(s),
                                  ),
                                  IconButton(
                                    tooltip: 'Покупка',
                                    icon: Icon(
                                      Icons.add_shopping_cart,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .tertiary,
                                    ),
                                    onPressed: () => _openPurchase(s),
                                  ),
                                ],
                              ),
                              onTap: () => _openDetail(s),
                              onLongPress: () => _delete(s),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}
