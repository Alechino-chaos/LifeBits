import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const String tableName = 'info_items';
  static const String _databaseName = 'lifebits.db';
  static const int databaseVersion = 2;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, _databaseName);

    return openDatabase(
      path,
      version: databaseVersion,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        rawText TEXT NOT NULL,
        note TEXT NOT NULL,
        eventTime TEXT,
        location TEXT,
        remindBeforeMinutes INTEGER,
        tags TEXT NOT NULL DEFAULT '[]',
        attachments TEXT NOT NULL DEFAULT '[]',
        isPinned INTEGER NOT NULL DEFAULT 0,
        isArchived INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'active',
        completedAt TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await _createIndexes(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _addColumn(db, 'tags', "TEXT NOT NULL DEFAULT '[]'");
      await _addColumn(db, 'attachments', "TEXT NOT NULL DEFAULT '[]'");
      await _addColumn(db, 'isPinned', 'INTEGER NOT NULL DEFAULT 0');
      await _addColumn(db, 'isArchived', 'INTEGER NOT NULL DEFAULT 0');
      await _addColumn(db, 'status', "TEXT NOT NULL DEFAULT 'active'");
      await _addColumn(db, 'completedAt', 'TEXT');
    }

    await _createIndexes(db);
  }

  Future<void> _addColumn(
    Database db,
    String name,
    String definition,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableName)');
    final exists = columns.any((column) => column['name'] == name);
    if (!exists) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN $name $definition');
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${tableName}_createdAt '
      'ON $tableName(createdAt)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${tableName}_eventTime '
      'ON $tableName(eventTime)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${tableName}_status '
      'ON $tableName(status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_${tableName}_isArchived '
      'ON $tableName(isArchived)',
    );
  }
}
