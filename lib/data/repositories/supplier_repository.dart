import '../database/app_database.dart';
import '../models/supplier.dart';

class SupplierRepository {
  Future<List<Supplier>> getAll({
    bool activeOnly = false,
    int? listId,
  }) async {
    final db = await AppDatabase.instance.database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (activeOnly) {
      conditions.add('is_active = 1');
    }
    if (listId != null) {
      conditions.add('list_id = ?');
      args.add(listId);
    }
    final rows = await db.query(
      'suppliers',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(Supplier.fromMap).toList();
  }

  Future<List<Supplier>> search(String query, {int? listId}) async {
    final q = '%${query.trim()}%';
    final db = await AppDatabase.instance.database;
    final conditions = [
      '(full_name LIKE ? OR phone LIKE ? OR address LIKE ?)',
    ];
    final args = <Object?>[q, q, q];
    if (listId != null) {
      conditions.add('list_id = ?');
      args.add(listId);
    }
    final rows = await db.query(
      'suppliers',
      where: conditions.join(' AND '),
      whereArgs: args,
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(Supplier.fromMap).toList();
  }

  Future<Supplier?> getById(int id) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query('suppliers', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Supplier.fromMap(rows.first);
  }

  Future<int> insert(Supplier supplier) async {
    final db = await AppDatabase.instance.database;
    return db.insert('suppliers', supplier.toMap()..remove('id'));
  }

  Future<void> update(Supplier supplier) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      'suppliers',
      supplier.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [supplier.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;
    await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
  }

  /// Массовое обновление тарифа для всех сдатчиков листа.
  Future<int> updateTariffForList(int listId, double tariff) async {
    final db = await AppDatabase.instance.database;
    return db.update(
      'suppliers',
      {'tariff': tariff},
      where: 'list_id = ?',
      whereArgs: [listId],
    );
  }

  /// Массовое обновление тарифа для всех сдатчиков.
  Future<int> updateTariffForAll(double tariff) async {
    final db = await AppDatabase.instance.database;
    return db.update('suppliers', {'tariff': tariff});
  }
}
