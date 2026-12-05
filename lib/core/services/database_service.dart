import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:task/core/models/device_owner.dart';
import 'package:task/core/models/feedback_entry.dart';
import 'package:task/core/models/feedback_media_item.dart';

/// Dedicated database service contract for all local SQLite operations.
abstract class DatabaseService {
  Future<void> initialize();

  Future<void> upsertDeviceOwner(DeviceOwner owner);

  Future<DeviceOwner?> getCurrentOwner();

  Future<void> clearCurrentOwner();

  Future<int> insertFeedbackEntry(FeedbackEntry entry);

  Future<List<FeedbackEntry>> getFeedbackEntriesByOwner(String ownerUid);

  Future<int> getFeedbackCountByOwner(String ownerUid);

  Future<void> close();
}

/// SQLite implementation of [DatabaseService] powered by `sqflite`.
class AppDatabaseService implements DatabaseService {
  AppDatabaseService({
    this._databaseFactory,
    this._customDbPath,
  });

  final DatabaseFactory? _databaseFactory;
  final String? _customDbPath;

  Database? _database;

  static const String _dbName = 'pulse_feedback.db';
  static const int _dbVersion = 1;

  Future<Database> get _db async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    await initialize();
    return _database!;
  }

  @override
  Future<void> initialize() async {
    if (_database != null && _database!.isOpen) {
      return;
    }

    final factory = _databaseFactory ?? databaseFactory;
    final dbPath =
        _customDbPath ?? p.join(await factory.getDatabasesPath(), _dbName);

    _database = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE device_owners (
        uid TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        photo_url TEXT,
        is_demo INTEGER NOT NULL DEFAULT 0,
        last_login_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE feedback_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_uid TEXT NOT NULL,
        owner_name TEXT NOT NULL,
        owner_email TEXT NOT NULL,
        user_name TEXT NOT NULL,
        user_email TEXT NOT NULL,
        user_contact TEXT NOT NULL,
        bug_title TEXT NOT NULL,
        bug_category TEXT NOT NULL,
        bug_severity TEXT NOT NULL,
        bug_description TEXT NOT NULL,
        user_device TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE feedback_media (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        feedback_id INTEGER NOT NULL,
        file_name TEXT NOT NULL,
        media_type TEXT NOT NULL,
        local_path TEXT NOT NULL,
        scoped_uri TEXT NOT NULL,
        display_path TEXT NOT NULL,
        size_bytes INTEGER,
        created_at TEXT NOT NULL,
        FOREIGN KEY (feedback_id) REFERENCES feedback_entries(id) ON DELETE CASCADE
      )
    ''');
  }

  @override
  Future<void> upsertDeviceOwner(DeviceOwner owner) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('device_owners');
      await txn.insert(
        'device_owners',
        owner.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<DeviceOwner?> getCurrentOwner() async {
    final db = await _db;
    final rows = await db.query(
      'device_owners',
      orderBy: 'last_login_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return DeviceOwner.fromMap(rows.first);
  }

  @override
  Future<void> clearCurrentOwner() async {
    final db = await _db;
    await db.delete('device_owners');
  }

  @override
  Future<int> insertFeedbackEntry(FeedbackEntry entry) async {
    final db = await _db;
    return db.transaction((txn) async {
      final feedbackId = await txn.insert('feedback_entries', entry.toMap());
      for (final media in entry.mediaItems) {
        await txn.insert(
          'feedback_media',
          media.toMap(feedbackId: feedbackId),
        );
      }
      return feedbackId;
    });
  }

  @override
  Future<List<FeedbackEntry>> getFeedbackEntriesByOwner(String ownerUid) async {
    final db = await _db;
    final entryRows = await db.query(
      'feedback_entries',
      where: 'owner_uid = ?',
      whereArgs: <Object?>[ownerUid],
      orderBy: 'created_at DESC, id DESC',
    );

    if (entryRows.isEmpty) {
      return const <FeedbackEntry>[];
    }

    final ids = entryRows.map((row) => row['id'] as int).toList();
    final placeholders = List<String>.filled(ids.length, '?').join(', ');
    final mediaRows = await db.query(
      'feedback_media',
      where: 'feedback_id IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'id ASC',
    );

    final mediaByFeedbackId = <int, List<FeedbackMediaItem>>{};
    for (final row in mediaRows) {
      final feedbackId = row['feedback_id'] as int;
      mediaByFeedbackId
          .putIfAbsent(feedbackId, () => <FeedbackMediaItem>[])
          .add(FeedbackMediaItem.fromMap(row));
    }

    return entryRows.map((row) {
      final id = row['id'] as int;
      return FeedbackEntry.fromMap(
        row,
        mediaItems: mediaByFeedbackId[id] ?? const <FeedbackMediaItem>[],
      );
    }).toList();
  }

  @override
  Future<int> getFeedbackCountByOwner(String ownerUid) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM feedback_entries WHERE owner_uid = ?',
      <Object?>[ownerUid],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  @override
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
