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
    this.eventTime,
    this.location,
    this.remindBeforeMinutes,
  });

  final String id;
  final String title;
  final String type;
  final String rawText;
  final String note;
  final DateTime? eventTime;
  final String? location;
  final int? remindBeforeMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;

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
      location: identical(location, _unset) ? this.location : location as String?,
      remindBeforeMinutes: identical(remindBeforeMinutes, _unset)
          ? this.remindBeforeMinutes
          : remindBeforeMinutes as int?,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseNullableDateTime(Object? value) {
    if (value == null) {
      return null;
    }
    return DateTime.tryParse(value as String);
  }
}
