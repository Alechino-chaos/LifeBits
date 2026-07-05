import 'package:flutter_test/flutter_test.dart';
import 'package:lifebits/models/info_attachment.dart';
import 'package:lifebits/models/info_item.dart';

void main() {
  group('InfoItem', () {
    test('round-trips v2 fields through SQLite map format', () {
      final createdAt = DateTime(2026, 7, 5, 9);
      final eventTime = DateTime(2026, 7, 6, 18, 30);
      final attachment = InfoAttachment(
        id: 'att-1',
        type: InfoAttachment.audioType,
        path: '/local/audio.m4a',
        name: '语音备忘',
        createdAt: createdAt,
        durationMillis: 12000,
      );
      final item = InfoItem(
        id: 'item-1',
        title: '晚上提醒',
        type: 'reminder',
        rawText: '明晚提醒我买水果',
        note: '买苹果和香蕉',
        eventTime: eventTime,
        location: '超市',
        remindBeforeMinutes: 30,
        tags: const ['家庭', '购物'],
        attachments: [attachment],
        isPinned: true,
        status: InfoItem.completedStatus,
        completedAt: createdAt.add(const Duration(hours: 1)),
        createdAt: createdAt,
        updatedAt: createdAt.add(const Duration(minutes: 5)),
      );

      final restored = InfoItem.fromMap(item.toMap());

      expect(restored.id, item.id);
      expect(restored.tags, ['家庭', '购物']);
      expect(restored.attachments.single.id, 'att-1');
      expect(restored.isPinned, isTrue);
      expect(restored.isArchived, isFalse);
      expect(restored.isCompleted, isTrue);
      expect(restored.hasReminder, isTrue);
      expect(restored.hasAttachments, isTrue);
      expect(restored.eventTime, eventTime);
    });

    test('loads legacy v1 rows with v2 defaults', () {
      final createdAt = DateTime(2026, 7, 5, 9);
      final item = InfoItem.fromMap({
        'id': 'legacy-1',
        'title': '旧记录',
        'type': 'memo',
        'rawText': '旧版本内容',
        'note': '旧版本备注',
        'eventTime': null,
        'location': null,
        'remindBeforeMinutes': null,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': createdAt.toIso8601String(),
      });

      expect(item.tags, isEmpty);
      expect(item.attachments, isEmpty);
      expect(item.isPinned, isFalse);
      expect(item.isArchived, isFalse);
      expect(item.status, InfoItem.activeStatus);
      expect(item.completedAt, isNull);
    });

    test('copyWith can clear nullable scheduling fields', () {
      final now = DateTime(2026, 7, 5, 9);
      final item = InfoItem(
        id: 'item-1',
        title: '提醒',
        type: 'reminder',
        rawText: 'raw',
        note: 'note',
        eventTime: now.add(const Duration(hours: 1)),
        location: '办公室',
        remindBeforeMinutes: 10,
        createdAt: now,
        updatedAt: now,
      );

      final cleared = item.copyWith(
        eventTime: null,
        location: null,
        remindBeforeMinutes: null,
        completedAt: null,
      );

      expect(cleared.eventTime, isNull);
      expect(cleared.location, isNull);
      expect(cleared.remindBeforeMinutes, isNull);
      expect(cleared.completedAt, isNull);
      expect(cleared.hasReminder, isFalse);
    });

    test('ignores malformed tag and attachment JSON', () {
      final now = DateTime(2026, 7, 5, 9);
      final item = InfoItem.fromMap({
        'id': 'broken-json',
        'title': '坏 JSON',
        'type': 'memo',
        'rawText': 'raw',
        'note': 'note',
        'tags': '{',
        'attachments': '{',
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });

      expect(item.tags, isEmpty);
      expect(item.attachments, isEmpty);
    });
  });
}
