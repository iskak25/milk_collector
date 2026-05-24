import '../database/app_database.dart';
import '../models/collector_list.dart';

class ListRepository {
  Future<List<CollectorList>> getAll() async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'collector_lists',
      orderBy: 'sort_order, name COLLATE NOCASE',
    );
    return rows.map(CollectorList.fromMap).toList();
  }

  Future<int> insert(String name) async {
    final db = await AppDatabase.instance.database;
    final maxOrder = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS n FROM collector_lists',
    );
    final order = (maxOrder.first['n'] as num).toInt();
    return db.insert('collector_lists', {
      'name': name.trim(),
      'sort_order': order,
    });
  }

  Future<CollectorList?> getById(int id) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'collector_lists',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CollectorList.fromMap(rows.first);
  }
}
