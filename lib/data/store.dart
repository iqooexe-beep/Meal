import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class Store {
  Store._();
  static final instance = Store._();

  late Database db;

  static const String _databaseName = 'mms_database.db';
  static const int _databaseVersion = 7;

  Future<String> _databasePath() async {
    return p.join(await getDatabasesPath(), _databaseName);
  }

  Future<void> init() async {
    final path = await _databasePath();
    db = await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: (d, v) async {
        await d.execute(
          'CREATE TABLE members(id INTEGER PRIMARY KEY AUTOINCREMENT, month_key TEXT NOT NULL, name TEXT NOT NULL)',
        );
        await d.execute(
          "CREATE TABLE entries(id INTEGER PRIMARY KEY AUTOINCREMENT, month_key TEXT NOT NULL, kind TEXT NOT NULL, member_id INTEGER, title TEXT NOT NULL, amount REAL NOT NULL, date TEXT NOT NULL, purchaser TEXT NOT NULL DEFAULT '')",
        );
        await d.execute('CREATE INDEX idx_entries_month ON entries(month_key)');
        await d.execute("CREATE TABLE monthly_settings(month_key TEXT PRIMARY KEY, manager_name TEXT NOT NULL DEFAULT '')");
        await d.execute("ALTER TABLE entries ADD COLUMN image_path TEXT NOT NULL DEFAULT ''");
        await d.execute("ALTER TABLE entries ADD COLUMN accompanied TEXT NOT NULL DEFAULT ''");
        await d.execute("CREATE TABLE settlement_transactions(id INTEGER PRIMARY KEY AUTOINCREMENT, month_key TEXT NOT NULL, member_id INTEGER NOT NULL, action TEXT NOT NULL, amount REAL NOT NULL, date TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT '')");
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute(
            'CREATE INDEX IF NOT EXISTS idx_members_month ON members(month_key)',
          );
          await d.execute(
            'CREATE INDEX IF NOT EXISTS idx_entries_member_kind ON entries(member_id,kind)',
          );
        }
        if (oldVersion < 3) {
          await d.execute(
            "ALTER TABLE entries ADD COLUMN purchaser TEXT NOT NULL DEFAULT ''",
          );
        }
        if (oldVersion < 4) {
          await d.execute("ALTER TABLE entries ADD COLUMN image_path TEXT NOT NULL DEFAULT ''");
          await d.execute("CREATE TABLE monthly_settings(month_key TEXT PRIMARY KEY, manager_name TEXT NOT NULL DEFAULT '')");
        }
        if (oldVersion < 5) {
          await d.execute("ALTER TABLE entries ADD COLUMN accompanied TEXT NOT NULL DEFAULT ''");
        }
        if (oldVersion < 6) {
          await d.execute("CREATE TABLE settlement_transactions(id INTEGER PRIMARY KEY AUTOINCREMENT, month_key TEXT NOT NULL, member_id INTEGER NOT NULL, action TEXT NOT NULL, amount REAL NOT NULL, date TEXT NOT NULL)");
        }
        if (oldVersion < 7) {
          await d.execute(
            "ALTER TABLE settlement_transactions ADD COLUMN created_at TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
  }

  /// Creates a standalone, shareable copy of the complete SQLite database.
  Future<String> createBackupFile() async {
    // Checkpoint WAL data before copying the main database file.
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');

    final source = File(await _databasePath());
    if (!await source.exists()) {
      throw Exception('The app database was not found.');
    }

    final tempDir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final backup = File(p.join(tempDir.path, 'mms_backup_$stamp.db'));

    if (await backup.exists()) {
      await backup.delete();
    }
    await source.copy(backup.path);
    return backup.path;
  }

  /// Validates and restores a database backup, keeping a rollback copy until
  /// the restored database has opened successfully.
  Future<void> restoreFromBackup(String backupPath) async {
    final backupFile = File(backupPath);
    if (!await backupFile.exists() || await backupFile.length() == 0) {
      throw Exception('The selected backup file is empty or missing.');
    }

    // Open the selected file read-only and verify that it is an MMS database.
    final checkDb = await openDatabase(backupPath, readOnly: true);
    try {
      final tables = await checkDb.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('members','entries')",
      );
      final tableNames = tables.map((row) => row['name']).toSet();
      if (!tableNames.contains('members') || !tableNames.contains('entries')) {
        throw Exception('This file is not a valid MMS backup.');
      }

      final versionRows = await checkDb.rawQuery('PRAGMA user_version');
      final version = (versionRows.first['user_version'] as num?)?.toInt() ?? 0;
      if (version > _databaseVersion) {
        throw Exception('This backup was created by a newer version of MMS.');
      }

      // Check required columns before replacing the current database.
      final memberColumns = await checkDb.rawQuery('PRAGMA table_info(members)');
      final entryColumns = await checkDb.rawQuery('PRAGMA table_info(entries)');
      final memberNames = memberColumns.map((r) => r['name']).toSet();
      final entryNames = entryColumns.map((r) => r['name']).toSet();
      if (!memberNames.containsAll({'id', 'month_key', 'name'}) ||
          !entryNames.containsAll({
            'id', 'month_key', 'kind', 'member_id', 'title', 'amount', 'date'
          })) {
        throw Exception('The selected database does not have the expected MMS structure.');
      }
    } finally {
      await checkDb.close();
    }

    final destinationPath = await _databasePath();
    final destination = File(destinationPath);
    final previous = File('$destinationPath.restore_previous');

    // Flush and close the live connection before replacing its database file.
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
    await db.close();

    try {
      if (await previous.exists()) await previous.delete();
      if (await destination.exists()) await destination.copy(previous.path);

      // Remove SQLite sidecar files so no old journal is applied to the new DB.
      for (final suffix in ['-wal', '-shm', '-journal']) {
        final sidecar = File('$destinationPath$suffix');
        if (await sidecar.exists()) await sidecar.delete();
      }

      await backupFile.copy(destinationPath);
      await init();

      if (await previous.exists()) await previous.delete();
    } catch (error) {
      // Restore the original database if opening the imported one fails.
      try {
        await db.close();
      } catch (_) {}
      if (await destination.exists()) await destination.delete();
      if (await previous.exists()) {
        await previous.copy(destinationPath);
      }
      await init();
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> members(String m) =>
      db.query('members', where: 'month_key=?', whereArgs: [m], orderBy: 'name COLLATE NOCASE');

  Future<List<Map<String, dynamic>>> entries(String m, [String? kind]) =>
      db.query(
        'entries',
        where: kind == null ? 'month_key=?' : 'month_key=? AND kind=?',
        whereArgs: kind == null ? [m] : [m, kind],
        orderBy: 'date DESC,id DESC',
      );

  Future<void> addMember(String m, String n) async {
    await db.insert('members', {'month_key': m, 'name': n.trim()});
  }

  Future<void> updateMember(int id, String name) async {
    await db.update('members', {'name': name.trim()}, where: 'id=?', whereArgs: [id]);
  }

  Future<void> deleteMember(int id) async {
    await db.delete('entries', where: 'member_id=?', whereArgs: [id]);
    await db.delete('members', where: 'id=?', whereArgs: [id]);
  }

  Future<void> addEntry(
    String m,
    String kind,
    String title,
    double amount,
    String date, {
    int? memberId,
    String purchaser = '',
    String imagePath = '',
    String accompanied = '',
  }) async {
    await db.insert('entries', {
      'month_key': m,
      'kind': kind,
      'member_id': memberId,
      'title': title.trim(),
      'amount': amount,
      'date': date,
      'purchaser': purchaser.trim(),
      'image_path': imagePath,
      'accompanied': accompanied.trim(),
    });
  }

  Future<void> updateEntry(
    int id,
    String title,
    double amount,
    String date, {
    String? purchaser,
    String? imagePath,
    String? accompanied,
  }) async {
    await db.update(
      'entries',
      {
        'title': title.trim(),
        'amount': amount,
        'date': date,
        'purchaser': purchaser ?? '',
        if (imagePath != null) 'image_path': imagePath,
        if (accompanied != null) 'accompanied': accompanied.trim(),
      },
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<double> memberMealTotal(String month, int memberId) async {
    final r = await db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) total FROM entries WHERE month_key=? AND member_id=? AND kind='meal'",
      [month, memberId],
    );
    return (r.first['total'] as num).toDouble();
  }

  Future<void> saveMealSession(
    String month,
    String date,
    String session,
    Map<int, double> quantities,
  ) async {
    await db.transaction((t) async {
      for (final item in quantities.entries) {
        final existing = await t.query(
          'entries',
          where: "month_key=? AND date=? AND member_id=? AND kind='meal' AND title=?",
          whereArgs: [month, date, item.key, session],
        );
        final legacy = existing.isEmpty
            ? await t.query(
                'entries',
                where: "month_key=? AND date=? AND member_id=? AND kind='meal' AND title='Meal'",
                whereArgs: [month, date, item.key],
              )
            : <Map<String, Object?>>[];
        if (existing.isNotEmpty) {
          await t.update(
            'entries',
            {'amount': item.value},
            where: 'id=?',
            whereArgs: [existing.first['id']],
          );
        } else if (legacy.isNotEmpty) {
          await t.update(
            'entries',
            {'title': session, 'amount': item.value},
            where: 'id=?',
            whereArgs: [legacy.first['id']],
          );
        } else if (item.value > 0) {
          await t.insert('entries', {
            'month_key': month,
            'kind': 'meal',
            'member_id': item.key,
            'title': session,
            'amount': item.value,
            'date': date,
          });
        }
      }
    });
  }

  Future<void> deleteEntry(int id) async {
    await db.delete('entries', where: 'id=?', whereArgs: [id]);
  }

  Future<String> managerName(String month) async {
    final rows = await db.query('monthly_settings', where: 'month_key=?', whereArgs: [month], limit: 1);
    return rows.isEmpty ? '' : (rows.first['manager_name'] ?? '').toString();
  }

  Future<void> setManagerName(String month, String name) async {
    await db.insert('monthly_settings', {'month_key': month, 'manager_name': name.trim()}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> settlementTransactions(String month) =>
      db.query('settlement_transactions', where: 'month_key=?', whereArgs: [month], orderBy: 'date DESC,id DESC');

  Future<void> addSettlementTransaction(
    String month,
    int memberId,
    String action,
    double amount,
    String date,
  ) async {
    if (action != 'collect' && action != 'pay') {
      throw ArgumentError.value(action, 'action', 'Expected collect or pay.');
    }
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'Amount must be greater than zero.');
    }

    await db.transaction((txn) async {
      await txn.insert('settlement_transactions', {
        'month_key': month,
        'member_id': memberId,
        'action': action,
        'amount': amount,
        'date': date,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> deleteSettlementTransaction(int id) async {
    await db.transaction((txn) async {
      await txn.delete(
        'settlement_transactions',
        where: 'id=?',
        whereArgs: [id],
      );
    });
  }

  Future<void> reset(String m) async {
    await db.transaction((t) async {
      await t.delete('entries', where: 'month_key=?', whereArgs: [m]);
      await t.delete('members', where: 'month_key=?', whereArgs: [m]);
      await t.delete('monthly_settings', where: 'month_key=?', whereArgs: [m]);
      await t.delete('settlement_transactions', where: 'month_key=?', whereArgs: [m]);
    });
  }
}
