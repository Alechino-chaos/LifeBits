import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../models/info_attachment.dart';

class AttachmentService {
  AttachmentService._();

  static final AttachmentService instance = AttachmentService._();

  final ImagePicker _imagePicker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  final Uuid _uuid = const Uuid();

  String? _recordingPath;
  DateTime? _recordingStartedAt;

  Future<InfoAttachment?> pickImage({required ImageSource source}) async {
    final image = await _imagePicker.pickImage(
      source: source,
      imageQuality: 88,
      maxWidth: 2200,
    );
    if (image == null) {
      return null;
    }

    final now = DateTime.now();
    final attachmentId = _uuid.v4();
    final extension =
        p.extension(image.path).isEmpty ? '.jpg' : p.extension(image.path);
    final targetPath = await _attachmentPath(
      '$attachmentId$extension',
      type: InfoAttachment.imageType,
    );
    await File(image.path).copy(targetPath);

    return InfoAttachment(
      id: attachmentId,
      type: InfoAttachment.imageType,
      path: targetPath,
      name: source == ImageSource.camera ? '拍照图片' : '相册图片',
      createdAt: now,
    );
  }

  Future<bool> startRecording() async {
    if (await _audioRecorder.isRecording()) {
      return true;
    }
    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      return false;
    }

    final attachmentId = _uuid.v4();
    final targetPath = await _attachmentPath(
      '$attachmentId.m4a',
      type: InfoAttachment.audioType,
    );
    _recordingPath = targetPath;
    _recordingStartedAt = DateTime.now();

    await _audioRecorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        numChannels: 1,
      ),
      path: targetPath,
    );
    return true;
  }

  Future<InfoAttachment?> stopRecording() async {
    if (!await _audioRecorder.isRecording()) {
      return null;
    }

    final path = await _audioRecorder.stop() ?? _recordingPath;
    final startedAt = _recordingStartedAt;
    _recordingPath = null;
    _recordingStartedAt = null;

    if (path == null || !File(path).existsSync()) {
      return null;
    }

    final now = DateTime.now();
    final duration = startedAt == null ? null : now.difference(startedAt);

    return InfoAttachment(
      id: p.basenameWithoutExtension(path),
      type: InfoAttachment.audioType,
      path: path,
      name: '语音备忘',
      createdAt: now,
      durationMillis: duration?.inMilliseconds,
    );
  }

  Future<void> cancelRecording() async {
    if (await _audioRecorder.isRecording()) {
      await _audioRecorder.stop();
    }
    final path = _recordingPath;
    _recordingPath = null;
    _recordingStartedAt = null;
    if (path != null) {
      await deletePath(path);
    }
  }

  Future<bool> get isRecording => _audioRecorder.isRecording();

  Future<void> deleteAttachment(InfoAttachment attachment) async {
    await deletePath(attachment.path);
  }

  Future<void> deletePath(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> _attachmentPath(String fileName,
      {required String type}) async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final dir = Directory(
      p.join(documentsDir.path, 'lifebits_attachments', type),
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return p.join(dir.path, fileName);
  }
}
