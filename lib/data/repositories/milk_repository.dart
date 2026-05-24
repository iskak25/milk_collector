import '../database/app_database.dart';
import '../models/milk_entry.dart';

class MilkRepository {
  Future<MilkEntry?> getBySupplierAndDate(int supplierId, DateTime date) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'milk_entries',
      where: 'supplier_id = ? AND date = ?',
      whereArgs: [supplierId, _dateKey(date)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MilkEntry.fromMap(rows.first);
  }

  Future<List<MilkEntry>> getByDate(DateTime date) async {
    final db = await AppDatabase.instance.database;
    final dateStr = _dateKey(date);
    final rows = await db.query(
      'milk_entries',
      where: 'date = ?',
      whereArgs: [dateStr],
      orderBy: 'id DESC',
    );
    return rows.map(MilkEntry.fromMap).toList();
  }

  Future<List<MilkEntry>> getBySupplier(int supplierId) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'milk_entries',
      where: 'supplier_id = ?',
      whereArgs: [supplierId],
      orderBy: 'date DESC',
    );
    return rows.map(MilkEntry.fromMap).toList();
  }

  Future<List<MilkEntry>> getInRange(DateTime start, DateTime end) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'milk_entries',
      where: 'date >= ? AND date <= ?',
      whereArgs: [_dateKey(start), _dateKey(end)],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(MilkEntry.fromMap).toList();
  }

  Future<int> insert(MilkEntry entry) async {
    final db = await AppDatabase.instance.database;
    return db.insert('milk_entries', entry.toMap()..remove('id'));
  }

  Future<void> update(MilkEntry entry) async {
    final db = await AppDatabase.instance.database;
    await db.update(
      'milk_entries',
      entry.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance.database;
    await db.delete('milk_entries', where: 'id = ?', whereArgs: [id]);
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
