import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  static const _version = 4;
  bool _schemaChecked = false;

  Future<Database> get database async {
    _db ??= await _open();
    if (!_schemaChecked) {
      await _ensureV2Schema(_db!);
      await _ensureV3Schema(_db!);
      await _ensureV4Schema(_db!);
      _schemaChecked = true;
    }
    return _db!;
  }

  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
      _schemaChecked = false;
    }
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'milk_collector.db');
    return openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await _ensureV2Schema(db);
        await _ensureV3Schema(db);
        await _ensureV4Schema(db);
      },
    );
  }

  Future<void> _ensureV4Schema(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(users)');
    if (!cols.any((c) => c['name'] == 'google_id')) {
      await db.execute('ALTER TABLE users ADD COLUMN google_id TEXT');
    }
    if (!cols.any((c) => c['name'] == 'email')) {
      await db.execute('ALTER TABLE users ADD COLUMN email TEXT');
    }
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_users_google_id '
      'ON users(google_id) WHERE google_id IS NOT NULL',
    );
  }

  Future<void> _ensureV3Schema(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='supplier_purchases'",
    );
    if (tables.isNotEmpty) return;
    await _createPurchases(db);
  }

  /// Создаёт таблицы листов, если БД была создана до обновления.
  Future<void> _ensureV2Schema(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='collector_lists'",
    );
    if (tables.isNotEmpty) return;

    await _createLists(db);
    await _seedDefaultList(db);

    final cols = await db.rawQuery('PRAGMA table_info(suppliers)');
    final hasListId = cols.any((c) => c['name'] == 'list_id');
    if (!hasListId) {
      await db.execute('ALTER TABLE suppliers ADD COLUMN list_id INTEGER');
    }

    final lists = await db.query('collector_lists', limit: 1);
    if (lists.isNotEmpty) {
      final listId = lists.first['id'] as int;
      await db.execute(
        'UPDATE suppliers SET list_id = ? WHERE list_id IS NULL',
        [listId],
      );
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createUsers(db);
    await _createLists(db);
    await _createSuppliers(db);
    await _createMilkEntries(db);
    await _createPurchases(db);
    await _seedUsers(db);
    await _seedDefaultList(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _ensureV2Schema(db);
    if (oldVersion < 3) await _ensureV3Schema(db);
    if (oldVersion < 4) await _ensureV4Schema(db);
  }

  Future<void> _createUsers(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        login TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL DEFAULT '',
        pin TEXT,
        name TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'collector',
        google_id TEXT,
        email TEXT
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX idx_users_google_id ON users(google_id) '
      'WHERE google_id IS NOT NULL',
    );
  }

  Future<void> _createLists(Database db) async {
    await db.execute('''
      CREATE TABLE collector_lists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _createSuppliers(Database db) async {
    await db.execute('''
      CREATE TABLE suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        phone TEXT DEFAULT '',
        address TEXT DEFAULT '',
        tariff REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        list_id INTEGER,
        FOREIGN KEY (list_id) REFERENCES collector_lists (id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_suppliers_list ON suppliers(list_id)',
    );
  }

  Future<void> _createMilkEntries(Database db) async {
    await db.execute('''
      CREATE TABLE milk_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL,
        liters REAL NOT NULL,
        date TEXT NOT NULL,
        comment TEXT DEFAULT '',
        FOREIGN KEY (supplier_id) REFERENCES suppliers (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_milk_date ON milk_entries(date)',
    );
    await db.execute(
      'CREATE INDEX idx_milk_supplier ON milk_entries(supplier_id)',
    );
  }

  Future<void> _seedUsers(Database db) async {
    await db.insert('users', {
      'login': 'collector',
      'password_hash':
          '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a9',
      'pin': '1234',
      'name': 'Сборщик',
      'role': 'collector',
    });
    await db.insert('users', {
      'login': 'admin',
      'password_hash':
          '8c6976e5b5410415bde908bd4dee15dfb167a27cacd38c8ae8d9e16adf45a61',
      'pin': '1234',
      'name': 'Администратор',
      'role': 'admin',
    });
  }

  Future<void> _createPurchases(Database db) async {
    await db.execute('''
      CREATE TABLE supplier_purchases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        description TEXT DEFAULT '',
        FOREIGN KEY (supplier_id) REFERENCES suppliers (id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_purchase_supplier ON supplier_purchases(supplier_id)',
    );
    await db.execute(
      'CREATE INDEX idx_purchase_date ON supplier_purchases(date)',
    );
  }

  Future<void> _seedDefaultList(Database db) async {
    final count =
        await db.rawQuery('SELECT COUNT(*) AS c FROM collector_lists');
    final n = count.first['c'];
    if ((n is int ? n : int.parse(n.toString())) == 0) {
      await db.insert('collector_lists', {
        'name': 'Лист 1',
        'sort_order': 0,
      });
    }
  }
}
