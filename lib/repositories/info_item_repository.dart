import 'package:sqflite/sqflite.dart';

import '../models/info_item.dart';
import '../services/database_service.dart';

class InfoItemRepository {
  const InfoItemRepository(this._databaseService);

  final DatabaseService _databaseService;

  Future<void> save(InfoItem item) async {
    final db = await _databaseService.database;
    await db.insert(
      DatabaseService.tableName,
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<InfoItem>> getRecent({int limit = 5}) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      DatabaseService.tableName,
      orderBy: 'createdAt DESC',
      limit: limit,
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<List<InfoItem>> getAll({String keyword = ''}) async {
    final db = await _databaseService.database;
    final normalizedKeyword = keyword.trim();

    if (normalizedKeyword.isEmpty) {
      final rows = await db.query(
        DatabaseService.tableName,
        orderBy: 'createdAt DESC',
      );
      return rows.map(InfoItem.fromMap).toList();
    }

    final likeKeyword = '%$normalizedKeyword%';
    final rows = await db.query(
      DatabaseService.tableName,
      where:
          'title LIKE ? OR rawText LIKE ? OR note LIKE ? OR location LIKE ?',
      whereArgs: [
        likeKeyword,
        likeKeyword,
        likeKeyword,
        likeKeyword,
      ],
      orderBy: 'createdAt DESC',
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<InfoItem?> getById(String id) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      DatabaseService.tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }
    return InfoItem.fromMap(rows.first);
  }

  Future<void> delete(String id) async {
    final db = await _databaseService.database;
    await db.delete(
      DatabaseService.tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
