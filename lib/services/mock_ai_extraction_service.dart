import '../models/extracted_info.dart';
import 'ai_extraction_service.dart';

class MockAiExtractionService implements AiExtractionService {
  static const _parcelKeywords = ['快递', '取件码', '驿站', '菜鸟'];
  static const _eventKeywords = [
    '会议',
    '组会',
    '开会',
    '面试',
    '上课',
    '聚餐',
    '约饭',
  ];
  static const _billKeywords = ['付款', '账单', '扣费', '会员', '订阅', '到期'];

  @override
  Future<ExtractedInfo> extract(String rawText) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final trimmedText = rawText.trim();
    final type = _inferType(trimmedText);
    final timeExpression = _extractTimeExpression(trimmedText);

    return ExtractedInfo(
      title: _titleForType(type, trimmedText),
      type: type,
      note: _buildNote(
        text: trimmedText,
        type: type,
        timeExpression: timeExpression,
      ),
      tags: _inferTags(trimmedText, type),
      eventTime: null,
      location: _inferLocation(trimmedText, type),
      remindBeforeMinutes: type == 'event' || type == 'bill' ? 30 : null,
    );
  }

  String _inferType(String text) {
    if (_containsAny(text, _parcelKeywords)) {
      return 'parcel';
    }
    if (_containsAny(text, _eventKeywords)) {
      return 'event';
    }
    if (_containsAny(text, _billKeywords)) {
      return 'bill';
    }
    return 'memo';
  }

  String _titleForType(String type, String text) {
    switch (type) {
      case 'parcel':
        return '取快递';
      case 'event':
        if (text.contains('组会')) {
          return '组会';
        }
        if (text.contains('面试')) {
          return '面试';
        }
        if (text.contains('上课')) {
          return '上课';
        }
        if (text.contains('聚餐') || text.contains('约饭')) {
          return '聚餐';
        }
        return '日程提醒';
      case 'bill':
        return '账单提醒';
      default:
        return '生活备忘';
    }
  }

  String _buildNote({
    required String text,
    required String type,
    required String? timeExpression,
  }) {
    final parts = <String>[];
    final reminderNote = _extractReminderNote(text);
    final pickupCode = _extractPickupCode(text);

    if (reminderNote != null) {
      parts.add(reminderNote);
    } else if (type == 'parcel' && pickupCode != null) {
      parts.add('取件码：$pickupCode');
    }

    if (timeExpression != null) {
      parts.add('原文包含时间表达：$timeExpression');
    }

    if (parts.isNotEmpty) {
      return parts.join('\n');
    }
    return text;
  }

  String? _inferLocation(String text, String type) {
    final eventPatterns = [
      RegExp(r'在(.+?)(?:开组会|开会|会议|见|上课|聚餐|约饭|面试)'),
      RegExp(r'到(.+?)(?:开组会|开会|会议|见|上课|聚餐|约饭|面试)'),
    ];
    final parcelPatterns = [
      RegExp(r'在(.+?)(?:取快递|拿快递|取件|取包裹)'),
      RegExp(r'到(.+?)(?:取快递|拿快递|取件|取包裹)'),
    ];
    final locationPatterns = switch (type) {
      'event' => eventPatterns,
      'parcel' => parcelPatterns,
      _ => const <RegExp>[],
    };

    for (final pattern in locationPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final location = _cleanLocation(match.group(1));
        if (location != null) {
          return location;
        }
      }
    }
    return null;
  }

  String? _extractReminderNote(String text) {
    final match = RegExp(r'记得([^，。,.；;]*)').firstMatch(text);
    final content = match?.group(1)?.trim();
    if (content == null || content.isEmpty) {
      return null;
    }
    return '记得$content';
  }

  String? _extractPickupCode(String text) {
    final match = RegExp(r'取件码[：:\s]*([A-Za-z0-9\-]+)').firstMatch(text);
    return match?.group(1)?.trim();
  }

  String? _extractTimeExpression(String text) {
    final patterns = [
      RegExp(
        r'((?:今天|明天|后天|今晚|周[一二三四五六日天]|星期[一二三四五六日天])?'
        r'(?:上午|下午|晚上|中午|早上)?'
        r'(?:[零一二两三四五六七八九十0-9]{1,3}点(?:半|[零一二三四五六七八九十0-9]{1,3}分?)?|\d{1,2}[:：]\d{2}))',
      ),
      RegExp(
        r'((?:今天|明天|后天|今晚|周[一二三四五六日天]|星期[一二三四五六日天])'
        r'(?:上午|下午|晚上|中午|早上)?)',
      ),
      RegExp(r'(上午|下午|晚上|中午|早上)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      final expression = match?.group(1)?.trim();
      if (expression != null && expression.isNotEmpty) {
        return expression;
      }
    }
    return null;
  }

  String? _cleanLocation(String? value) {
    final location = value?.trim();
    if (location == null || location.isEmpty) {
      return null;
    }

    return location.replaceAll(RegExp(r'^[，。,.；;\s]+|[，。,.；;\s]+$'), '');
  }

  bool _containsAny(String text, List<String> keywords) {
    return keywords.any(text.contains);
  }

  List<String> _inferTags(String text, String type) {
    final tags = <String>{InfoItemTagDefaults.labelForType(type)};

    if (text.contains('学校') ||
        text.contains('上课') ||
        text.contains('组会') ||
        text.contains('图书馆')) {
      tags.add('学校');
    }
    if (text.contains('快递') || text.contains('取件')) {
      tags.add('快递');
    }
    if (text.contains('账单') ||
        text.contains('付款') ||
        text.contains('扣费') ||
        text.contains('订阅')) {
      tags.add('账单');
    }
    if (text.contains('面试') || text.contains('会议') || text.contains('开会')) {
      tags.add('日程');
    }

    return tags.where((tag) => tag.isNotEmpty).toList();
  }
}

class InfoItemTagDefaults {
  const InfoItemTagDefaults._();

  static String labelForType(String type) {
    switch (type) {
      case 'parcel':
        return '快递';
      case 'event':
        return '日程';
      case 'bill':
        return '账单';
      case 'reminder':
        return '提醒';
      case 'memo':
        return '备忘';
      default:
        return '生活';
    }
  }
}
