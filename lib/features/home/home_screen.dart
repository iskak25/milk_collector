import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../milk/milk_entry_screen.dart';
import '../milk/milk_history_screen.dart';
import '../reports/reports_screen.dart';
import '../suppliers/suppliers_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  final _suppliersKey = GlobalKey<SuppliersScreenState>();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pages = [
      const MilkEntryScreen(),
      const MilkHistoryScreen(),
      SuppliersScreen(key: _suppliersKey),
      const ReportsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Milk Collector'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Text(
                auth.user?.name ?? '',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          if (_index == 2)
            IconButton(
              icon: const Icon(Icons.price_change),
              tooltip: 'Массовый тариф для всех',
              onPressed: () =>
                  _suppliersKey.currentState?.openMassTariff(),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => auth.logout(),
          ),
        ],
      ),
      body: pages[_index],
      floatingActionButton: _index == 2
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton(
                  heroTag: 'purchase',
                  onPressed: () =>
                      _suppliersKey.currentState?.openAddPurchase(),
                  tooltip: 'Покупка за счёт молока',
                  child: const Icon(Icons.add_shopping_cart),
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  heroTag: 'supplier',
                  onPressed: () => _suppliersKey.currentState?.openAddForm(),
                  tooltip: 'Новый сдатчик',
                  child: const Icon(Icons.person_add),
                ),
              ],
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            label: 'Сбор',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'История',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Сдатчики',
          ),
          NavigationDestination(
            icon: Icon(Icons.summarize_outlined),
            label: 'Отчёты',
          ),
        ],
      ),
    );
  }
}
