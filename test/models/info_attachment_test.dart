import 'package:flutter_test/flutter_test.dart';
import 'package:lifebits/models/info_attachment.dart';

void main() {
  group('InfoAttachment', () {
    test('serializes image metadata', () {
      final createdAt = DateTime(2026, 7, 5, 9, 30);
      final attachment = InfoAttachment(
        id: 'image-1',
        type: InfoAttachment.imageType,
        path: '/local/image.jpg',
        name: '相册图片',
        createdAt: createdAt,
      );

      final json = attachment.toJson();
      final restored = InfoAttachment.fromJson(json);

      expect(restored.id, 'image-1');
      expect(restored.isImage, isTrue);
      expect(restored.isAudio, isFalse);
      expect(restored.path, '/local/image.jpg');
      expect(restored.name, '相册图片');
      expect(restored.createdAt, createdAt);
    });

    test('keeps audio duration when copying', () {
      final attachment = InfoAttachment(
        id: 'audio-1',
        type: InfoAttachment.audioType,
        path: '/local/audio.m4a',
        name: '语音备忘',
        createdAt: DateTime(2026, 7, 5, 9, 30),
        durationMillis: 42000,
      );

      final copied = attachment.copyWith(name: '补充语音');

      expect(copied.isAudio, isTrue);
      expect(copied.name, '补充语音');
      expect(copied.durationMillis, 42000);
    });
  });
}
