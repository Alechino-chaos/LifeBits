import 'dart:io';

import 'package:lifebits/models/info_attachment.dart';
import 'package:lifebits/models/info_item.dart';
import 'package:lifebits/services/mock_ai_extraction_service.dart';

Future<void> main() async {
  final createdAt = DateTime(2026, 7, 5, 9);
  final attachment = InfoAttachment(
    id: 'audio-1',
    type: InfoAttachment.audioType,
    path: '/local/audio.m4a',
    name: 'voice memo',
    createdAt: createdAt,
    durationMillis: 12000,
  );
  final item = InfoItem(
    id: 'item-1',
    title: 'Buy fruit',
    type: 'reminder',
    rawText: 'remind me to buy fruit',
    note: 'apples and bananas',
    eventTime: createdAt.add(const Duration(days: 1)),
    remindBeforeMinutes: 30,
    tags: const ['home', 'shopping'],
    attachments: [attachment],
    isPinned: true,
    createdAt: createdAt,
    updatedAt: createdAt,
  );

  final restored = InfoItem.fromMap(item.toMap());
  _check(restored.tags.length == 2, 'tags should round-trip');
  _check(restored.attachments.single.isAudio, 'attachment should round-trip');
  _check(restored.isPinned, 'pin state should round-trip');
  _check(restored.hasReminder, 'reminder state should round-trip');

  final legacy = InfoItem.fromMap({
    'id': 'legacy-1',
    'title': 'Legacy',
    'type': 'memo',
    'rawText': 'old raw',
    'note': 'old note',
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': createdAt.toIso8601String(),
  });
  _check(legacy.tags.isEmpty, 'legacy tags should default empty');
  _check(
      legacy.status == InfoItem.activeStatus, 'legacy status should default');

  final extracted = await MockAiExtractionService().extract(
    '明天下午三点在图书馆开组会，记得带电脑',
  );
  _check(extracted.type == 'event', 'mock extraction should infer event');
  _check(extracted.location == '图书馆', 'mock extraction should infer location');
  _check(extracted.tags.contains('学校'), 'mock extraction should infer tags');

  stdout.writeln('LifeBits model smoke checks passed.');
}

void _check(bool condition, String message) {
  if (!condition) {
    throw StateError(message);
  }
}
