import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/extracted_info.dart';
import '../models/info_attachment.dart';
import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../services/attachment_service.dart';
import '../services/notification_service.dart';

class ItemEditorScreen extends StatefulWidget {
  const ItemEditorScreen({
    required this.repository,
    required this.notificationService,
    this.rawText = '',
    this.extractedInfo,
    this.existingItem,
    this.initialAttachments = const [],
    super.key,
  });

  final String rawText;
  final ExtractedInfo? extractedInfo;
  final InfoItem? existingItem;
  final List<InfoAttachment> initialAttachments;
  final InfoItemRepository repository;
  final NotificationService notificationService;

  @override
  State<ItemEditorScreen> createState() => _ItemEditorScreenState();
}

class _ItemEditorScreenState extends State<ItemEditorScreen> {
  final _titleController = TextEditingController();
  final _eventTimeController = TextEditingController();
  final _locationController = TextEditingController();
  final _noteController = TextEditingController();
  final _tagController = TextEditingController();

  static const _noReminderValue = -1;
  static const _reminderOptions = [
    _ReminderOption(label: '不提醒', value: _noReminderValue),
    _ReminderOption(label: '准时', value: 0),
    _ReminderOption(label: '提前 10 分钟', value: 10),
    _ReminderOption(label: '提前 30 分钟', value: 30),
    _ReminderOption(label: '提前 1 小时', value: 60),
    _ReminderOption(label: '提前 1 天', value: 1440),
  ];

  bool _saving = false;
  bool _busyWithMedia = false;
  bool _recording = false;
  bool _isPinned = false;
  bool _isCompleted = false;
  late String _type;
  DateTime? _eventTime;
  late int _reminderOptionValue;
  List<String> _tags = [];
  List<InfoAttachment> _attachments = [];
  List<InfoAttachment> _removedAttachments = [];

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    final info = widget.extractedInfo;

    _titleController.text = item?.title ?? info?.title ?? '新备忘';
    _type = InfoItem.allowedTypes.contains(item?.type ?? info?.type)
        ? item?.type ?? info?.type ?? 'memo'
        : 'other';
    _eventTime = item?.eventTime ?? info?.eventTime;
    _syncEventTimeText();
    _locationController.text = item?.location ?? info?.location ?? '';
    _noteController.text = item?.note ?? info?.note ?? '';
    _reminderOptionValue = _normalizeReminderValue(
      item?.remindBeforeMinutes ?? info?.remindBeforeMinutes,
    );
    _tags = _normalizeTags([
      ...?info?.tags,
      ...?item?.tags,
    ]);
    _attachments = [
      ...?item?.attachments,
      ...widget.initialAttachments,
    ];
    _isPinned = item?.isPinned ?? false;
    _isCompleted = item?.isCompleted ?? false;
  }

  @override
  void dispose() {
    if (_recording) {
      AttachmentService.instance.cancelRecording();
    }
    _titleController.dispose();
    _eventTimeController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnackBar('标题不能为空');
      return;
    }

    final remindBeforeMinutes =
        _reminderOptionValue == _noReminderValue ? null : _reminderOptionValue;

    setState(() {
      _saving = true;
    });

    final now = DateTime.now();
    final existingItem = widget.existingItem;
    final baseItem = existingItem ??
        InfoItem(
          id: const Uuid().v4(),
          title: title,
          type: _type,
          rawText: widget.rawText.trim(),
          note: _noteController.text.trim(),
          createdAt: now,
          updatedAt: now,
        );
    final item = baseItem.copyWith(
      title: title,
      type: _type,
      rawText: widget.rawText.trim().isEmpty
          ? baseItem.rawText.trim().isEmpty
              ? _noteController.text.trim()
              : baseItem.rawText
          : widget.rawText.trim(),
      note: _noteController.text.trim(),
      eventTime: _eventTime,
      location: _emptyToNull(_locationController.text),
      remindBeforeMinutes: remindBeforeMinutes,
      tags: _tags,
      attachments: _attachments,
      isPinned: _isPinned,
      status: _isCompleted ? InfoItem.completedStatus : InfoItem.activeStatus,
      completedAt: _isCompleted ? baseItem.completedAt ?? now : null,
      updatedAt: now,
    );

    if (_isEditing) {
      await widget.repository.update(item);
      await widget.notificationService.cancelInfoItemReminder(item.id);
    } else {
      await widget.repository.save(item);
    }

    final shouldScheduleReminder = _canScheduleReminder(item);
    var reminderScheduled = false;
    if (shouldScheduleReminder) {
      reminderScheduled =
          await widget.notificationService.scheduleInfoItemReminder(item);
    }
    for (final attachment in _removedAttachments) {
      await AttachmentService.instance.deleteAttachment(attachment);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_saveMessage(shouldScheduleReminder, reminderScheduled)),
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _pickEventTime() async {
    final now = DateTime.now();
    final initialDateTime = _eventTime ?? now.add(const Duration(hours: 1));
    final initialDate = initialDateTime.isBefore(DateTime(now.year - 1))
        ? now
        : initialDateTime;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      helpText: '选择日期',
      cancelText: '取消',
      confirmText: '下一步',
    );

    if (selectedDate == null || !mounted) {
      return;
    }

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDateTime),
      helpText: '选择时间',
      cancelText: '取消',
      confirmText: '确定',
    );

    if (selectedTime == null || !mounted) {
      return;
    }

    setState(() {
      _eventTime = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
      _syncEventTimeText();
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _busyWithMedia = true;
    });
    try {
      final attachment =
          await AttachmentService.instance.pickImage(source: source);
      if (attachment != null && mounted) {
        setState(() {
          _attachments = [..._attachments, attachment];
        });
      }
    } catch (_) {
      if (mounted) {
        _showSnackBar('添加图片失败，请检查权限后重试');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busyWithMedia = false;
        });
      }
    }
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      final attachment = await AttachmentService.instance.stopRecording();
      if (!mounted) {
        return;
      }
      setState(() {
        _recording = false;
        if (attachment != null) {
          _attachments = [..._attachments, attachment];
        }
      });
      if (attachment == null) {
        _showSnackBar('录音保存失败');
      }
      return;
    }

    final started = await AttachmentService.instance.startRecording();
    if (!mounted) {
      return;
    }
    if (!started) {
      _showSnackBar('无法开始录音，请允许麦克风权限');
      return;
    }
    setState(() {
      _recording = true;
    });
  }

  void _clearEventTime() {
    setState(() {
      _eventTime = null;
      _syncEventTimeText();
    });
  }

  void _syncEventTimeText() {
    _eventTimeController.text = _eventTime == null
        ? ''
        : DateFormat('yyyy-MM-dd HH:mm').format(_eventTime!);
  }

  void _addTag() {
    final tag = _tagController.text.trim();
    if (tag.isEmpty || _tags.contains(tag)) {
      _tagController.clear();
      return;
    }
    setState(() {
      _tags = [..._tags, tag];
      _tagController.clear();
    });
  }

  void _removeTag(String tag) {
    setState(() {
      _tags = _tags.where((item) => item != tag).toList();
    });
  }

  Future<void> _removeAttachment(InfoAttachment attachment) async {
    setState(() {
      _attachments =
          _attachments.where((item) => item.id != attachment.id).toList();
      _removedAttachments = [..._removedAttachments, attachment];
    });
  }

  int _normalizeReminderValue(int? value) {
    if (value == null) {
      return _noReminderValue;
    }
    return _reminderOptions.any((option) => option.value == value) ? value : 30;
  }

  bool _canScheduleReminder(InfoItem item) {
    final eventTime = item.eventTime;
    final remindBeforeMinutes = item.remindBeforeMinutes;
    if (item.isArchived ||
        item.isCompleted ||
        eventTime == null ||
        remindBeforeMinutes == null) {
      return false;
    }

    return eventTime
        .subtract(Duration(minutes: remindBeforeMinutes))
        .isAfter(DateTime.now());
  }

  String _saveMessage(bool shouldScheduleReminder, bool reminderScheduled) {
    if (reminderScheduled) {
      return _isEditing ? '已更新，提醒已重排' : '已保存，已设置提醒';
    }
    if (shouldScheduleReminder) {
      return _isEditing ? '已更新，提醒设置失败' : '已保存，提醒设置失败';
    }
    return _isEditing ? '已更新' : '已保存为备忘';
  }

  String? _emptyToNull(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  List<String> _normalizeTags(List<String> tags) {
    final normalized = <String>[];
    for (final tag in tags.map((tag) => tag.trim())) {
      if (tag.isNotEmpty && !normalized.contains(tag)) {
        normalized.add(tag);
      }
    }
    return normalized;
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rawText = widget.rawText.trim();

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? '编辑备忘' : '编辑新备忘')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            if (rawText.isNotEmpty) ...[
              _SectionCard(
                title: '原始信息',
                child: Text(
                  rawText,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.55,
                      ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            _SectionCard(
              title: '备忘内容',
              child: Column(
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: '标题'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: '类型'),
                    items: [
                      for (final type in InfoItem.allowedTypes)
                        DropdownMenuItem(
                          value: type,
                          child: Text(InfoItem.typeLabel(type)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _type = value;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    minLines: 5,
                    maxLines: 10,
                    decoration: const InputDecoration(labelText: '备注'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(labelText: '地点'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: '标签与状态',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tagController,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _addTag(),
                          decoration: const InputDecoration(labelText: '添加标签'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: _addTag,
                        tooltip: '添加标签',
                        icon: const Icon(Icons.add_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_tags.isEmpty)
                          Text(
                            '暂无标签',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Colors.black54,
                                ),
                          )
                        else
                          for (final tag in _tags)
                            InputChip(
                              label: Text(tag),
                              onDeleted: () => _removeTag(tag),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isPinned,
                    onChanged: (value) {
                      setState(() {
                        _isPinned = value;
                      });
                    },
                    title: const Text('置顶'),
                    secondary: const Icon(Icons.push_pin_outlined),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isCompleted,
                    onChanged: (value) {
                      setState(() {
                        _isCompleted = value;
                      });
                    },
                    title: const Text('标记完成'),
                    secondary: const Icon(Icons.check_circle_outline),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: '提醒',
              child: Column(
                children: [
                  TextField(
                    controller: _eventTimeController,
                    readOnly: true,
                    onTap: _pickEventTime,
                    decoration: InputDecoration(
                      labelText: '提醒时间',
                      hintText: '时间未设置',
                      suffixIcon: _eventTime == null
                          ? const Icon(Icons.event_outlined)
                          : IconButton(
                              onPressed: _clearEventTime,
                              tooltip: '清除时间',
                              icon: const Icon(Icons.close_outlined),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _reminderOptionValue,
                    decoration: const InputDecoration(labelText: '提醒'),
                    items: [
                      for (final option in _reminderOptions)
                        DropdownMenuItem(
                          value: option.value,
                          child: Text(option.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _reminderOptionValue = value;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: '附件',
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busyWithMedia
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('相册'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busyWithMedia
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('拍照'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _toggleRecording,
                        icon: Icon(
                          _recording
                              ? Icons.stop_circle_outlined
                              : Icons.mic_none_outlined,
                        ),
                        label: Text(_recording ? '停止录音' : '录音'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_attachments.isEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '暂无附件',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.black54,
                            ),
                      ),
                    )
                  else
                    for (final attachment in _attachments)
                      _AttachmentTile(
                        attachment: attachment,
                        onRemove: () => _removeAttachment(attachment),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving
                  ? '保存中'
                  : _isEditing
                      ? '保存修改'
                      : '保存'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.attachment,
    required this.onRemove,
  });

  final InfoAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        attachment.isImage ? Icons.image_outlined : Icons.graphic_eq_outlined,
      ),
      title: Text(attachment.name),
      subtitle: Text(
        attachment.isAudio && attachment.durationMillis != null
            ? _formatDuration(attachment.durationMillis!)
            : attachment.path,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        onPressed: onRemove,
        tooltip: '移除附件',
        icon: const Icon(Icons.close_outlined),
      ),
    );
  }

  String _formatDuration(int millis) {
    final duration = Duration(milliseconds: millis);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _ReminderOption {
  const _ReminderOption({
    required this.label,
    required this.value,
  });

  final String label;
  final int value;
}
