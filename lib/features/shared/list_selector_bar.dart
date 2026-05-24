import 'package:flutter/material.dart';

import '../../data/models/collector_list.dart';
import '../../data/repositories/list_repository.dart';

class ListSelectorBar extends StatefulWidget {
  const ListSelectorBar({
    super.key,
    required this.selectedListId,
    required this.onSelected,
  });

  final int? selectedListId;
  final ValueChanged<int?> onSelected;

  @override
  State<ListSelectorBar> createState() => ListSelectorBarState();
}

class ListSelectorBarState extends State<ListSelectorBar> {
  final _repo = ListRepository();
  List<CollectorList> _lists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final lists = await _repo.getAll();
      if (!mounted) return;
      setState(() {
        _lists = lists;
        _loading = false;
      });
      if (lists.isNotEmpty &&
          widget.selectedListId == null &&
          lists.first.id != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onSelected(lists.first.id);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки листов: $e')),
      );
    }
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
          decoration: const InputDecoration(
            labelText: 'Название листа',
            hintText: 'Например: Утро, Маршрут 1',
          ),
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
      final id = await _repo.insert(name);
      await reload();
      if (mounted) {
        widget.onSelected(id);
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
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_lists.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: OutlinedButton.icon(
          onPressed: _addList,
          icon: const Icon(Icons.add),
          label: const Text('Создать первый лист'),
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: _lists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final list = _lists[i];
                final selected = widget.selectedListId == list.id;
                return FilterChip(
                  label: Text(list.name),
                  selected: selected,
                  onSelected: (_) => widget.onSelected(list.id),
                );
              },
            ),
          ),
          IconButton(
            tooltip: 'Новый лист',
            onPressed: _addList,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
