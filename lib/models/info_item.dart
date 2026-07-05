import 'dart:convert';

import 'info_attachment.dart';

const Object _unset = Object();

class InfoItem {
  const InfoItem({
    required this.id,
    required this.title,
    required this.type,
    required this.rawText,
    required this.note,
    required this.createdAt,
    required this.updatedAt,
    this.tags = const [],
    this.attachments = const [],
    this.isPinned = false,
    this.isArchived = false,
    this.status = activeStatus,
    this.eventTime,
    this.location,
    this.remindBeforeMinutes,
    this.completedAt,
  });

  final String id;
  final String title;
  final String type;
  final String rawText;
  final String note;
  final DateTime? eventTime;
  final String? location;
  final int? remindBeforeMinutes;
  final List<String> tags;
  final List<InfoAttachment> attachments;
  final bool isPinned;
  final bool isArchived;
  final String status;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const activeStatus = 'active';
  static const completedStatus = 'completed';

  static const List<String> allowedTypes = [
    'reminder',
    'memo',
    'event',
    'parcel',
    'bill',
    'other',
  ];

  static String typeLabel(String type) {
    switch (type) {
      case 'reminder':
        return '提醒';
      case 'memo':
        return '备忘';
      case 'event':
        return '日程';
      case 'parcel':
        return '快递';
      case 'bill':
        return '账单';
      case 'other':
        return '其他';
      default:
        return '其他';
    }
  }

  factory InfoItem.fromMap(Map<String, Object?> map) {
    return InfoItem(
      id: map['id'] as String,
      title: map['title'] as String,
      type: map['type'] as String,
      rawText: map['rawText'] as String,
      note: map['note'] as String,
      eventTime: _parseNullableDateTime(map['eventTime']),
      location: map['location'] as String?,
      remindBeforeMinutes: map['remindBeforeMinutes'] as int?,
      tags: _parseTags(map['tags']),
      attachments: _parseAttachments(map['attachments']),
      isPinned: _parseBool(map['isPinned']),
      isArchived: _parseBool(map['isArchived']),
      status: map['status'] as String? ?? activeStatus,
      completedAt: _parseNullableDateTime(map['completedAt']),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'rawText': rawText,
      'note': note,
      'eventTime': eventTime?.toIso8601String(),
      'location': location,
      'remindBeforeMinutes': remindBeforeMinutes,
      'tags': jsonEncode(tags),
      'attachments': jsonEncode(
        attachments.map((attachment) => attachment.toJson()).toList(),
      ),
      'isPinned': isPinned ? 1 : 0,
      'isArchived': isArchived ? 1 : 0,
      'status': status,
      'completedAt': completedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  InfoItem copyWith({
    String? id,
    String? title,
    String? type,
    String? rawText,
    String? note,
    Object? eventTime = _unset,
    Object? location = _unset,
    Object? remindBeforeMinutes = _unset,
    List<String>? tags,
    List<InfoAttachment>? attachments,
    bool? isPinned,
    bool? isArchived,
    String? status,
    Object? completedAt = _unset,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InfoItem(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      rawText: rawText ?? this.rawText,
      note: note ?? this.note,
      eventTime: identical(eventTime, _unset)
          ? this.eventTime
          : eventTime as DateTime?,
      location:
          identical(location, _unset) ? this.location : location as String?,
      remindBeforeMinutes: identical(remindBeforeMinutes, _unset)
          ? this.remindBeforeMinutes
          : remindBeforeMinutes as int?,
      tags: tags ?? this.tags,
      attachments: attachments ?? this.attachments,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      status: status ?? this.status,
      completedAt: identical(completedAt, _unset)
          ? this.completedAt
          : completedAt as DateTime?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  bool get isCompleted => status == completedStatus;

  bool get hasReminder => eventTime != null && remindBeforeMinutes != null;

  bool get hasAttachments => attachments.isNotEmpty;

  static DateTime? _parseNullableDateTime(Object? value) {
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value as String);
  }

  static bool _parseBool(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is int) {
      return value == 1;
    }
    return false;
  }

  static List<String> _parseTags(Object? value) {
    if (value == null) {
      return const [];
    }

    try {
      final decoded = jsonDecode(value as String);
      if (decoded is List) {
        return decoded
            .whereType<String>()
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toList();
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }

  static List<InfoAttachment> _parseAttachments(Object? value) {
    if (value == null) {
      return const [];
    }

    try {
      final decoded = jsonDecode(value as String);
      if (decoded is List) {
        return decoded.whereType<Map>().map((attachment) {
          return InfoAttachment.fromJson(
            Map<String, Object?>.from(attachment),
          );
        }).toList();
      }
    } on FormatException {
      return const [];
    }
    return const [];
  }
}
