import 'package:sqflite/sqflite.dart';

import '../models/scan_document.dart';

/// Lưu metadata tài liệu và cài đặt bằng SQLite.
class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final path = '${await getDatabasesPath()}/quet_van_ban.db';
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE documents(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            code TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            kind TEXT NOT NULL,
            folder TEXT NOT NULL,
            pages TEXT NOT NULL DEFAULT '[]',
            page_count INTEGER NOT NULL DEFAULT 0,
            paper TEXT NOT NULL DEFAULT 'autoA4',
            ocr_text TEXT NOT NULL DEFAULT '',
            has_docx INTEGER NOT NULL DEFAULT 0,
            has_txt INTEGER NOT NULL DEFAULT 0
          )''');
        await db.execute(
            'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
      },
    );
    return _db!;
  }

  Future<List<ScanDocument>> allDocuments() async {
    final rows = await (await db).query('documents', orderBy: 'created_at DESC');
    return rows.map(ScanDocument.fromMap).toList();
  }

  Future<ScanDocument?> document(int id) async {
    final rows =
        await (await db).query('documents', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : ScanDocument.fromMap(rows.first);
  }

  Future<ScanDocument> insert(ScanDocument d) async {
    final id = await (await db).insert('documents', d.toMap());
    return d.copyWith(id: id);
  }

  Future<void> update(ScanDocument d) async {
    await (await db)
        .update('documents', d.toMap(), where: 'id = ?', whereArgs: [d.id]);
  }

  Future<void> delete(int id) async {
    await (await db).delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  Future<Set<String>> allNames() async {
    final rows = await (await db).query('documents', columns: ['name']);
    return rows.map((r) => (r['name'] as String).toLowerCase()).toSet();
  }

  Future<Map<String, String>> readSettings() async {
    final rows = await (await db).query('settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  Future<void> writeSettings(Map<String, String> kv) async {
    final d = await db;
    final batch = d.batch();
    kv.forEach((k, v) => batch.insert('settings', {'key': k, 'value': v},
        conflictAlgorithm: ConflictAlgorithm.replace));
    await batch.commit(noResult: true);
  }
}
