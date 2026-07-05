import 'package:flutter_test/flutter_test.dart';
import 'package:lifebits/services/mock_ai_extraction_service.dart';

void main() {
  group('MockAiExtractionService', () {
    test('extracts parcel pickup code and tags', () async {
      final result = await MockAiExtractionService().extract(
        '菜鸟驿站快递到了，取件码 A12-9',
      );

      expect(result.type, 'parcel');
      expect(result.title, '取快递');
      expect(result.note, contains('取件码'));
      expect(result.tags, contains('快递'));
    });

    test('extracts event location and reminder suggestion', () async {
      final result = await MockAiExtractionService().extract(
        '明天下午三点在图书馆开组会，记得带电脑',
      );

      expect(result.type, 'event');
      expect(result.title, '组会');
      expect(result.location, '图书馆');
      expect(result.remindBeforeMinutes, 30);
      expect(result.note, contains('原文包含时间表达'));
      expect(result.tags, contains('学校'));
    });

    test('falls back to memo for ordinary text', () async {
      final result = await MockAiExtractionService().extract('买一袋咖啡豆');

      expect(result.type, 'memo');
      expect(result.title, '生活备忘');
      expect(result.note, '买一袋咖啡豆');
      expect(result.tags, contains('备忘'));
    });
  });
}
