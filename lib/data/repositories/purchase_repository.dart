import '../database/app_database.dart';
import '../models/supplier_purchase.dart';

class PurchaseRepository {
  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<List<SupplierPurchase>> getInRange(
    DateTime start,
    DateTime end, {
    int? supplierId,
  }) async {
    final db = await AppDatabase.instance.database;
    final conditions = ['date >= ?', 'date <= ?'];
    final args = <Object?>[_dateKey(start), _dateKey(end)];
    if (supplierId != null) {
      conditions.add('supplier_id = ?');
      args.add(supplierId);
    }
    final rows = await db.query(
      'supplier_purchases',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'date DESC',
    );
    return rows.map(SupplierPurchase.fromMap).toList();
  }

  Future<List<SupplierPurchase>> getBySupplier(int supplierId) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'supplier_purchases',
      where: 'supplier_id = ?',
      whereArgs: [supplierId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(SupplierPurchase.fromMap).toList();
  }

  Future<Map<int, double>> getTotalsInRange(
    List<int> supplierIds,
    DateTime start,
    DateTime end,
  ) async {
    if (supplierIds.isEmpty) return {};
    final db = await AppDatabase.instance.database;
    final placeholders = List.filled(supplierIds.length, '?').join(',');
    final rows = await db.rawQuery(
      '''
      SELECT supplier_id, SUM(amount) AS total
      FROM supplier_purchases
      WHERE supplier_id IN ($placeholders)
        AND date >= ? AND date <= ?
      GROUP BY supplier_id
      ''',
      [...supplierIds, _dateKey(start), _dateKey(end)],
    );
    return {
      for (final r in rows)
        r['supplier_id'] as int: (r['total'] as num).toDouble(),
    };
  }

  Future<double> getTotalForSupplierInRange(
    int supplierId,
    DateTime start,
    DateTime end,
  ) async {
    final map = await getTotalsInRange([supplierId], start, end);
    return map[supplierId] ?? 0;
  }

  Future<int> insert(SupplierPurchase purchase) async {
    final db = await AppDatabase.instance.database;
    return db.insert('supplier_purchases', purchase.toMap()..remove('id'));
  }

  Future<void> update(SupplierPurchase purchase) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      'supplier_purchases',
      purchase.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [purchase.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;
    await db.delete('supplier_purchases', where: 'id = ?', whereArgs: [id]);
  }
}
