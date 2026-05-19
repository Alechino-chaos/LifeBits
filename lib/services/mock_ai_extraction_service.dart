import '../models/extracted_info.dart';
import 'ai_extraction_service.dart';

class MockAiExtractionService implements AiExtractionService {
  static const _parcelKeywords = ['快递', '取件码', '驿站', '菜鸟'];
  static const _eventKeywords = ['会议', '组会', '开会', '面试', '上课'];
  static const _billKeywords = ['付款', '账单', '扣费', '会员', '订阅', '到期'];
  static const _timeKeywords = [
    '明天',
    '今天',
    '后天',
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
    '下午',
    '上午',
    '晚上',
  ];

  @override
  Future<ExtractedInfo> extract(String rawText) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final trimmedText = rawText.trim();
    final type = _inferType(trimmedText);
    final hasTimeExpression = _containsAny(trimmedText, _timeKeywords);

    return ExtractedInfo(
      title: _titleForType(type),
      type: type,
      note: hasTimeExpression ? '原文包含时间表达：$trimmedText' : trimmedText,
      eventTime: null,
      location: type == 'event' || type == 'parcel'
          ? _inferLocation(trimmedText)
          : null,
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

  String _titleForType(String type) {
    switch (type) {
      case 'parcel':
        return '取快递';
      case 'event':
        return '日程提醒';
      case 'bill':
        return '账单提醒';
      default:
        return '生活备忘';
    }
  }

  String? _inferLocation(String text) {
    final locationPatterns = [
      RegExp(r'在([^，。,.]+)'),
      RegExp(r'到([^，。,.]+)'),
    ];

    for (final pattern in locationPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        return match.group(1)?.trim();
      }
    }
    return null;
  }

  bool _containsAny(String text, List<String> keywords) {
    return keywords.any(text.contains);
  }
}
