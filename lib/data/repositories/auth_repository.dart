import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/user.dart';

class AuthRepository {
  static const _sessionKey = 'session_user_id';

  String _hash(String value) {
    return sha256.convert(utf8.encode(value)).toString();
  }

  Future<AppUser?> login(String login, String password) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'users',
      where: 'login = ? AND password_hash = ?',
      whereArgs: [login.trim(), _hash(password)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<AppUser?> loginWithPin(String pin) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'users',
      where: 'pin = ?',
      whereArgs: [pin],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<void> saveSession(AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, user.id);
  }

  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_sessionKey);
    if (id == null) return null;
    final db = await AppDatabase.instance.database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<AppUser?> findByGoogleId(String googleId) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'users',
      where: 'google_id = ?',
      whereArgs: [googleId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  /// Вход или регистрация через Google (локальная БД).
  Future<AppUser> loginOrRegisterGoogle({
    required String googleId,
    required String email,
    required String name,
  }) async {
    final existing = await findByGoogleId(googleId);
    if (existing != null) {
      final db = await AppDatabase.instance.database;
      await db.update(
        'users',
        {
          'name': name,
          'email': email,
        },
        where: 'id = ?',
        whereArgs: [existing.id],
      );
      return (await findByGoogleId(googleId))!;
    }

    final db = await AppDatabase.instance.database;
    final login = await _uniqueLoginFromGoogle(db, email, googleId);
    final id = await db.insert('users', {
      'login': login,
      'password_hash': '',
      'name': name,
      'email': email,
      'google_id': googleId,
      'role': 'collector',
    });
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return AppUser.fromMap(rows.first);
  }

  Future<String> _uniqueLoginFromGoogle(
    Database db,
    String email,
    String googleId,
  ) async {
    var base = 'google_${googleId.substring(0, 8)}';
    if (email.isNotEmpty) {
      final part = email.split('@').first.trim();
      if (part.isNotEmpty) base = part;
    }
    var login = base;
    var n = 0;
    while (true) {
      final rows = await db.query(
        'users',
        columns: ['id'],
        where: 'login = ?',
        whereArgs: [login],
        limit: 1,
      );
      if (rows.isEmpty) return login;
      n++;
      login = '${base}_$n';
    }
  }

  Future<bool> setPin(int userId, String pin) async {
    if (pin.length < 4) return false;
    final db = await AppDatabase.instance.database;
    await db.update(
      'users',
      {'pin': pin},
      where: 'id = ?',
      whereArgs: [userId],
    );
    return true;
  }
}
