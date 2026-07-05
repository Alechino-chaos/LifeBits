import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/info_item.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const _channel = AndroidNotificationChannel(
    'lifebits_reminders',
    '拾光提醒',
    description: 'LifeBits local reminder notifications',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  Future<bool>? _initializing;

  Future<bool> initialize() async {
    if (_initialized) {
      return true;
    }
    if (_initializing != null) {
      return _initializing!;
    }

    _initializing = _initializeSafely();
    try {
      return await _initializing!;
    } finally {
      _initializing = null;
    }
  }

  Future<bool> _initializeSafely() async {
    try {
      tz_data.initializeTimeZones();

      const initializationSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      final pluginInitialized = await _readPlatformCall(
        _plugin.initialize(initializationSettings),
        operation: 'initialize plugin',
      );
      if (pluginInitialized != true) {
        return false;
      }

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final channelCreated = await _runPlatformCall(
          androidPlugin.createNotificationChannel(_channel),
          operation: 'create notification channel',
        );
        if (!channelCreated) {
          return false;
        }
      }

      _initialized = true;
      return true;
    } catch (error, stackTrace) {
      debugPrint('Notification initialize failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> requestPermissionsIfNeeded() async {
    try {
      final initialized = await initialize();
      if (!initialized) {
        return false;
      }

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) {
        return true;
      }

      final granted = await _readPlatformCall(
        androidPlugin.requestNotificationsPermission(),
        operation: 'request notification permission',
      );
      return granted ?? false;
    } catch (error, stackTrace) {
      debugPrint('Notification permission request failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> scheduleInfoItemReminder(InfoItem item) async {
    final eventTime = item.eventTime;
    if (eventTime == null) {
      return false;
    }

    final remindBeforeMinutes = item.remindBeforeMinutes ?? 30;
    final reminderTime = eventTime.subtract(
      Duration(minutes: remindBeforeMinutes),
    );

    if (!reminderTime.isAfter(DateTime.now())) {
      return false;
    }

    try {
      final hasPermission = await requestPermissionsIfNeeded();
      if (!hasPermission) {
        return false;
      }

      final scheduled = await _runPlatformCall(
        _plugin.zonedSchedule(
          _notificationId(item.id),
          '拾光提醒：${item.title}',
          _notificationBody(item),
          tz.TZDateTime.from(reminderTime, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDescription,
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        ),
        operation: 'schedule reminder',
      );
      return scheduled;
    } catch (error, stackTrace) {
      debugPrint('Schedule reminder failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> cancelInfoItemReminder(String itemId) async {
    try {
      final initialized = await initialize();
      if (!initialized) {
        return;
      }
      await _runPlatformCall(
        _plugin.cancel(_notificationId(itemId)),
        operation: 'cancel reminder',
      );
    } catch (error, stackTrace) {
      debugPrint('Cancel reminder failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static const _channelId = 'lifebits_reminders';
  static const _channelName = '拾光提醒';
  static const _channelDescription = 'LifeBits local reminder notifications';
  static const _platformCallTimeout = Duration(seconds: 3);

  Future<bool> _runPlatformCall(
    Future<void> future, {
    required String operation,
  }) async {
    try {
      await future.timeout(_platformCallTimeout);
      return true;
    } on TimeoutException {
      debugPrint('Notification $operation timed out');
      return false;
    }
  }

  Future<T?> _readPlatformCall<T>(
    Future<T?> future, {
    required String operation,
  }) async {
    try {
      return await future.timeout(_platformCallTimeout);
    } on TimeoutException {
      debugPrint('Notification $operation timed out');
      return null;
    }
  }

  int _notificationId(String itemId) {
    var hash = 0x811c9dc5;
    for (final codeUnit in itemId.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  String _notificationBody(InfoItem item) {
    final location = item.location?.trim();
    final note = _notificationNote(item);
    final cleanNote = _preview(note);

    if (location != null && location.isNotEmpty && cleanNote.isNotEmpty) {
      return '$location｜$cleanNote';
    }
    if (cleanNote.isNotEmpty) {
      return cleanNote;
    }
    return _preview(item.rawText);
  }

  String _notificationNote(InfoItem item) {
    final noteLines = item.note
        .split('\n')
        .map((line) => line.trim())
        .where(
          (line) => line.isNotEmpty && !line.startsWith('原文包含时间表达：'),
        )
        .toList();

    if (noteLines.isNotEmpty) {
      return noteLines.join(' ');
    }
    return _preview(item.rawText);
  }

  String _preview(String text) {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= 80) {
      return compact;
    }
    return '${compact.substring(0, 80)}...';
  }
}
