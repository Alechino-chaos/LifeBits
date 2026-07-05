const Object _unset = Object();

class ExtractedInfo {
  const ExtractedInfo({
    required this.title,
    required this.type,
    required this.note,
    this.tags = const [],
    this.eventTime,
    this.location,
    this.remindBeforeMinutes,
  });

  final String title;
  final String type;
  final String note;
  final List<String> tags;
  final DateTime? eventTime;
  final String? location;
  final int? remindBeforeMinutes;

  ExtractedInfo copyWith({
    String? title,
    String? type,
    String? note,
    List<String>? tags,
    Object? eventTime = _unset,
    Object? location = _unset,
    Object? remindBeforeMinutes = _unset,
  }) {
    return ExtractedInfo(
      title: title ?? this.title,
      type: type ?? this.type,
      note: note ?? this.note,
      tags: tags ?? this.tags,
      eventTime: identical(eventTime, _unset)
          ? this.eventTime
          : eventTime as DateTime?,
      location:
          identical(location, _unset) ? this.location : location as String?,
      remindBeforeMinutes: identical(remindBeforeMinutes, _unset)
          ? this.remindBeforeMinutes
          : remindBeforeMinutes as int?,
    );
  }
}
