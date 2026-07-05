import 'dart:convert';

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

  Future<void> update(InfoItem item) async {
    final db = await _databaseService.database;
    await db.update(
      DatabaseService.tableName,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<List<InfoItem>> getRecent({int limit = 5}) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      DatabaseService.tableName,
      where: 'isArchived = ?',
      whereArgs: [0],
      orderBy: 'isPinned DESC, createdAt DESC',
      limit: limit,
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<List<InfoItem>> getAll({
    String keyword = '',
    String? type,
    String? tag,
    bool includeArchived = false,
    bool? hasAttachment,
    bool? hasReminder,
    String? status,
  }) async {
    final db = await _databaseService.database;
    final normalizedKeyword = keyword.trim();
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (!includeArchived) {
      whereParts.add('isArchived = ?');
      whereArgs.add(0);
    }
    if (type != null && type.isNotEmpty) {
      whereParts.add('type = ?');
      whereArgs.add(type);
    }
    if (tag != null && tag.isNotEmpty) {
      whereParts.add("tags LIKE ? ESCAPE '\\'");
      whereArgs.add('%${_escapeLikePattern(jsonEncode(tag))}%');
    }
    if (status != null && status.isNotEmpty) {
      whereParts.add('status = ?');
      whereArgs.add(status);
    }
    if (hasAttachment != null) {
      whereParts.add(
        hasAttachment ? "attachments != '[]'" : "attachments = '[]'",
      );
    }
    if (hasReminder != null) {
      whereParts.add(
        hasReminder
            ? 'eventTime IS NOT NULL AND remindBeforeMinutes IS NOT NULL'
            : '(eventTime IS NULL OR remindBeforeMinutes IS NULL)',
      );
    }

    if (normalizedKeyword.isNotEmpty) {
      final likeKeyword = '%$normalizedKeyword%';
      whereParts.add(
        '(title LIKE ? OR rawText LIKE ? OR note LIKE ? OR '
        'location LIKE ? OR tags LIKE ?)',
      );
      whereArgs.addAll([
        likeKeyword,
        likeKeyword,
        likeKeyword,
        likeKeyword,
        likeKeyword,
      ]);
    }

    final rows = await db.query(
      DatabaseService.tableName,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'isPinned DESC, createdAt DESC',
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<List<InfoItem>> getPinned({int limit = 5}) async {
    final db = await _databaseService.database;
    final rows = await db.query(
      DatabaseService.tableName,
      where: 'isPinned = ? AND isArchived = ?',
      whereArgs: [1, 0],
      orderBy: 'updatedAt DESC',
      limit: limit,
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<List<InfoItem>> getUpcomingReminders({int limit = 5}) async {
    final now = DateTime.now().toIso8601String();
    final db = await _databaseService.database;
    final rows = await db.query(
      DatabaseService.tableName,
      where:
          'isArchived = ? AND status != ? AND eventTime IS NOT NULL AND eventTime >= ?',
      whereArgs: [0, InfoItem.completedStatus, now],
      orderBy: 'eventTime ASC',
      limit: limit,
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<List<InfoItem>> getOverdueReminders({int limit = 10}) async {
    final now = DateTime.now().toIso8601String();
    final db = await _databaseService.database;
    final rows = await db.query(
      DatabaseService.tableName,
      where:
          'isArchived = ? AND status != ? AND eventTime IS NOT NULL AND eventTime < ?',
      whereArgs: [0, InfoItem.completedStatus, now],
      orderBy: 'eventTime DESC',
      limit: limit,
    );

    return rows.map(InfoItem.fromMap).toList();
  }

  Future<List<String>> getAllTags() async {
    final items = await getAll(includeArchived: true);
    final tags = <String>{};
    for (final item in items) {
      tags.addAll(item.tags);
    }
    final sortedTags = tags.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sortedTags;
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

  Future<void> archive(String id, {required bool archived}) async {
    final item = await getById(id);
    if (item == null) {
      return;
    }
    await update(
      item.copyWith(
        isArchived: archived,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> setPinned(String id, {required bool pinned}) async {
    final item = await getById(id);
    if (item == null) {
      return;
    }
    await update(
      item.copyWith(
        isPinned: pinned,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> setCompleted(String id, {required bool completed}) async {
    final item = await getById(id);
    if (item == null) {
      return;
    }
    await update(
      item.copyWith(
        status: completed ? InfoItem.completedStatus : InfoItem.activeStatus,
        completedAt: completed ? DateTime.now() : null,
        updatedAt: DateTime.now(),
      ),
    );
  }

  String _escapeLikePattern(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}
