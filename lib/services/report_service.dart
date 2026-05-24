import '../core/utils/period_utils.dart';
import '../data/models/milk_entry.dart';
import '../data/models/supplier.dart';
import '../data/repositories/milk_repository.dart';
import '../data/repositories/purchase_repository.dart';
import '../data/repositories/supplier_repository.dart';

class SupplierPeriodSummary {
  const SupplierPeriodSummary({
    required this.supplier,
    required this.liters,
    required this.grossPayment,
    required this.purchases,
    required this.netPayment,
    required this.entryCount,
  });

  final Supplier supplier;
  final double liters;
  final double grossPayment;
  final double purchases;
  final double netPayment;
  final int entryCount;

  double get payment => netPayment;
}

class DaySummary {
  const DaySummary({
    required this.date,
    required this.liters,
    required this.grossPayment,
    required this.purchases,
    required this.netPayment,
    required this.entryCount,
  });

  final DateTime date;
  final double liters;
  final double grossPayment;
  final double purchases;
  final double netPayment;
  final int entryCount;

  double get payment => netPayment;
}

class ReportService {
  ReportService({
    MilkRepository? milkRepo,
    SupplierRepository? supplierRepo,
    PurchaseRepository? purchaseRepo,
  })  : _milk = milkRepo ?? MilkRepository(),
        _suppliers = supplierRepo ?? SupplierRepository(),
        _purchases = purchaseRepo ?? PurchaseRepository();

  final MilkRepository _milk;
  final SupplierRepository _suppliers;
  final PurchaseRepository _purchases;

  Future<List<SupplierPeriodSummary>> periodReport(
    DateTime month,
    PaymentPeriod period, {
    int? supplierId,
  }) async {
    final start = period.rangeStart(month);
    final end = period.rangeEnd(month);
    return _summarize(
      await _milk.getInRange(start, end),
      start,
      end,
      supplierId,
    );
  }

  Future<List<SupplierPeriodSummary>> monthReport(
    DateTime month, {
    int? supplierId,
  }) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    return _summarize(
      await _milk.getInRange(start, end),
      start,
      end,
      supplierId,
    );
  }

  Future<List<DaySummary>> dailyReport(
    DateTime month, {
    int? supplierId,
  }) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final entries = await _milk.getInRange(start, end);
    final filtered = supplierId == null
        ? entries
        : entries.where((e) => e.supplierId == supplierId).toList();
    final supplierMap = await _supplierMap();
    final allPurchases =
        await _purchases.getInRange(start, end, supplierId: supplierId);
    final purchasesByDay = <String, double>{};
    for (final p in allPurchases) {
      final key = formatDate(p.date);
      purchasesByDay[key] = (purchasesByDay[key] ?? 0) + p.amount;
    }
    final byDay = <String, List<MilkEntry>>{};
    for (final e in filtered) {
      final key = formatDate(e.date);
      byDay.putIfAbsent(key, () => []).add(e);
    }
    final days = <DaySummary>[];
    for (final entry in byDay.entries) {
      double liters = 0;
      double gross = 0;
      for (final e in entry.value) {
        liters += e.liters;
        final tariff = supplierMap[e.supplierId]?.tariff ?? 0;
        gross += calculatePayment(e.liters, tariff);
      }
      final dayKey = formatDate(entry.value.first.date);
      final purchases = purchasesByDay[dayKey] ?? 0;
      days.add(DaySummary(
        date: entry.value.first.date,
        liters: liters,
        grossPayment: gross,
        purchases: purchases,
        netPayment: gross - purchases,
        entryCount: entry.value.length,
      ));
    }
    days.sort((a, b) => b.date.compareTo(a.date));
    return days;
  }

  Future<List<SupplierPeriodSummary>> _summarize(
    List<MilkEntry> entries,
    DateTime start,
    DateTime end,
    int? supplierId,
  ) async {
    final filtered = supplierId == null
        ? entries
        : entries.where((e) => e.supplierId == supplierId).toList();
    final supplierMap = await _supplierMap();
    final totals = <int, double>{};
    final counts = <int, int>{};
    for (final e in filtered) {
      totals[e.supplierId] = (totals[e.supplierId] ?? 0) + e.liters;
      counts[e.supplierId] = (counts[e.supplierId] ?? 0) + 1;
    }
    final supplierIds = totals.keys.toList();
    final purchaseMap =
        await _purchases.getTotalsInRange(supplierIds, start, end);

    final result = <SupplierPeriodSummary>[];
    for (final id in supplierIds) {
      final supplier = supplierMap[id];
      if (supplier == null) continue;
      final liters = totals[id]!;
      final gross = calculatePayment(liters, supplier.tariff);
      final purchases = purchaseMap[id] ?? 0;
      result.add(SupplierPeriodSummary(
        supplier: supplier,
        liters: liters,
        grossPayment: gross,
        purchases: purchases,
        netPayment: gross - purchases,
        entryCount: counts[id] ?? 0,
      ));
    }
    result.sort((a, b) => a.supplier.fullName.compareTo(b.supplier.fullName));
    return result;
  }

  Future<Map<int, Supplier>> _supplierMap() async {
    final list = await _suppliers.getAll();
    return {for (final s in list) s.id!: s};
  }
}
