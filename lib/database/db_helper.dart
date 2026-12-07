import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/work.dart';
import '../models/daily_log.dart';
import '../models/settings_model.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  Database? _db;

  Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'contractor.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (db, v) async {
        await db.execute('''
        CREATE TABLE settings (
          id INTEGER PRIMARY KEY,
          tar_per_sqm REAL,
          cement_per_sqm REAL,
          metal_per_sqm REAL,
          interlock_per_sqm REAL
        )
      ''');
        await db.execute('''
        CREATE TABLE works (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT,
          length REAL,
          width REAL,
          work_type TEXT,
          material_type TEXT,
          image_path TEXT,
          units_data TEXT,
          actual_units_data TEXT,
          status TEXT,
          initial_workers INTEGER,
          created_at TEXT
        )
      ''');
        await db.execute('''
        CREATE TABLE daily_logs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          work_id INTEGER,
          date TEXT,
          workers_count INTEGER
        )
      ''');
        await db.insert('settings', AppSettings().toMap());
      },
      onUpgrade: (db, oldV, newV) async {
        // Simplest migration: drop & recreate works table
        await db.execute('DROP TABLE IF EXISTS works');
        await db.execute('''
        CREATE TABLE works (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT,
          length REAL,
          width REAL,
          work_type TEXT,
          material_type TEXT,
          image_path TEXT,
          units_data TEXT,
          actual_units_data TEXT,
          status TEXT,
          initial_workers INTEGER,
          created_at TEXT
        )
      ''');
      },
    );
  }

  // ---------- SETTINGS ----------
  Future<AppSettings> getSettings() async {
    final d = await db;
    final r = await d.query('settings', where: 'id = 1');
    if (r.isEmpty) return AppSettings();
    return AppSettings.fromMap(r.first);
  }

  Future<void> saveSettings(AppSettings s) async {
    final d = await db;
    await d.update('settings', s.toMap(), where: 'id = 1');
  }

  // ---------- WORKS ----------
  Future<int> insertWork(Work w) async {
    final d = await db;
    return d.insert('works', w.toMap());
  }

  Future<void> updateWork(Work w) async {
    final d = await db;
    await d.update('works', w.toMap(), where: 'id = ?', whereArgs: [w.id]);
  }

  Future<void> deleteWork(int id) async {
    final d = await db;
    await d.delete('works', where: 'id = ?', whereArgs: [id]);
    await d.delete('daily_logs', where: 'work_id = ?', whereArgs: [id]);
  }

  Future<List<Work>> getWorks() async {
    final d = await db;
    final r = await d.query('works', orderBy: 'id DESC');
    return r.map((e) => Work.fromMap(e)).toList();
  }

  Future<List<Work>> getRunningWorks() async {
    final d = await db;
    final r = await d.query('works', where: 'status = ?', whereArgs: ['Running'], orderBy: 'id DESC');
    return r.map((e) => Work.fromMap(e)).toList();
  }

  Future<List<Work>> getHistoryWorks() async {
    final d = await db;
    final r = await d.query('works', where: 'status != ?', whereArgs: ['Running'], orderBy: 'id DESC');
    return r.map((e) => Work.fromMap(e)).toList();
  }

  Future<Work?> getWork(int id) async {
    final d = await db;
    final r = await d.query('works', where: 'id = ?', whereArgs: [id]);
    if (r.isEmpty) return null;
    return Work.fromMap(r.first);
  }

  // ---------- DAILY LOGS ----------
  Future<int> insertLog(DailyLog log) async {
    final d = await db;
    // Unique per (work_id, date): replace if exists
    final existing = await d.query('daily_logs',
        where: 'work_id = ? AND date = ?', whereArgs: [log.workId, log.date]);
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as int;
      await d.update('daily_logs',
          {'workers_count': log.workersCount}, where: 'id = ?', whereArgs: [id]);
      return id;
    }
    return d.insert('daily_logs', log.toMap());
  }

  Future<List<DailyLog>> getLogsForWork(int workId) async {
    final d = await db;
    final r = await d.query('daily_logs',
        where: 'work_id = ?', whereArgs: [workId], orderBy: 'date DESC');
    return r.map((e) => DailyLog.fromMap(e)).toList();
  }

  Future<List<DailyLog>> getLogsForDate(String date) async {
    final d = await db;
    final r = await d.query('daily_logs',
        where: 'date = ?', whereArgs: [date]);
    return r.map((e) => DailyLog.fromMap(e)).toList();
  }

  // ---------- SEARCH / FILTER ----------
  Future<List<Work>> searchWorks({String? query, String? status, String? material}) async {
    final d = await db;
    final where = <String>[];
    final args = <dynamic>[];
    if (query != null && query.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${query.trim()}%');
    }
    if (status != null && status.isNotEmpty) {
      where.add('status = ?');
      args.add(status);
    }
    if (material != null && material.isNotEmpty) {
      where.add('material_type = ?');
      args.add(material);
    }
    final r = await d.query(
      'works',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id DESC',
    );
    return r.map((e) => Work.fromMap(e)).toList();
  }


  Future<void> deleteLog(int id) async {
    final d = await db;
    await d.delete('daily_logs', where: 'id = ?', whereArgs: [id]);
  }



}