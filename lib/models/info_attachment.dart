class InfoAttachment {
  const InfoAttachment({
    required this.id,
    required this.type,
    required this.path,
    required this.name,
    required this.createdAt,
    this.durationMillis,
  });

  final String id;
  final String type;
  final String path;
  final String name;
  final DateTime createdAt;
  final int? durationMillis;

  static const imageType = 'image';
  static const audioType = 'audio';

  bool get isImage => type == imageType;
  bool get isAudio => type == audioType;

  factory InfoAttachment.fromJson(Map<String, Object?> json) {
    return InfoAttachment(
      id: json['id'] as String,
      type: json['type'] as String,
      path: json['path'] as String,
      name: json['name'] as String? ?? '附件',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      durationMillis: json['durationMillis'] as int?,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'type': type,
      'path': path,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'durationMillis': durationMillis,
    };
  }

  InfoAttachment copyWith({
    String? id,
    String? type,
    String? path,
    String? name,
    DateTime? createdAt,
    int? durationMillis,
  }) {
    return InfoAttachment(
      id: id ?? this.id,
      type: type ?? this.type,
      path: path ?? this.path,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      durationMillis: durationMillis ?? this.durationMillis,
    );
  }
}
