import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/extracted_info.dart';
import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';

class ConfirmScreen extends StatefulWidget {
  const ConfirmScreen({
    required this.rawText,
    required this.extractedInfo,
    required this.repository,
    super.key,
  });

  final String rawText;
  final ExtractedInfo extractedInfo;
  final InfoItemRepository repository;

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  final _titleController = TextEditingController();
  final _eventTimeController = TextEditingController();
  final _locationController = TextEditingController();
  final _noteController = TextEditingController();
  final _remindBeforeController = TextEditingController();
  bool _saving = false;
  late String _type;

  @override
  void initState() {
    super.initState();
    final info = widget.extractedInfo;
    _titleController.text = info.title;
    _type = InfoItem.allowedTypes.contains(info.type) ? info.type : 'other';
    _eventTimeController.text = info.eventTime == null
        ? ''
        : DateFormat('yyyy-MM-dd HH:mm').format(info.eventTime!);
    _locationController.text = info.location ?? '';
    _noteController.text = info.note;
    _remindBeforeController.text = info.remindBeforeMinutes?.toString() ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _eventTimeController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    _remindBeforeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnackBar('标题不能为空');
      return;
    }

    final eventTime = _parseEventTime(_eventTimeController.text);
    if (_eventTimeController.text.trim().isNotEmpty && eventTime == null) {
      _showSnackBar('时间格式建议使用 2026-05-18 15:00');
      return;
    }

    final remindBeforeMinutes = _parseRemindBefore();
    if (_remindBeforeController.text.trim().isNotEmpty &&
        remindBeforeMinutes == null) {
      _showSnackBar('提前提醒请输入非负整数分钟');
      return;
    }

    setState(() {
      _saving = true;
    });

    final now = DateTime.now();
    final item = InfoItem(
      id: const Uuid().v4(),
      title: title,
      type: _type,
      rawText: widget.rawText,
      note: _noteController.text.trim(),
      eventTime: eventTime,
      location: _emptyToNull(_locationController.text),
      remindBeforeMinutes: remindBeforeMinutes,
      createdAt: now,
      updatedAt: now,
    );

    await widget.repository.save(item);

    if (!mounted) {
      return;
    }

    setState(() {
      _saving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已保存')),
    );
    Navigator.of(context).pop(true);
  }

  DateTime? _parseEventTime(String value) {
    final text = value.trim();
    if (text.isEmpty) {
      return null;
    }

    final isoResult = DateTime.tryParse(text);
    if (isoResult != null) {
      return isoResult;
    }

    final patterns = [
      'yyyy-MM-dd HH:mm',
      'yyyy/M/d HH:mm',
      'yyyy年M月d日 HH:mm',
    ];

    for (final pattern in patterns) {
      try {
        return DateFormat(pattern).parseStrict(text);
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  int? _parseRemindBefore() {
    final text = _remindBeforeController.text.trim();
    if (text.isEmpty) {
      return null;
    }

    final value = int.tryParse(text);
    if (value == null || value < 0) {
      return null;
    }
    return value;
  }

  String? _emptyToNull(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('确认整理结果')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            _SectionCard(
              title: '原始信息',
              child: Text(
                widget.rawText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      height: 1.55,
                    ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: '整理结果',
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
                    controller: _eventTimeController,
                    decoration: const InputDecoration(
                      labelText: '时间',
                      hintText: '可留空，例如 2026-05-18 15:00',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _locationController,
                    decoration: const InputDecoration(labelText: '地点'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _remindBeforeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '提前提醒',
                      hintText: '可留空，单位：分钟',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    minLines: 4,
                    maxLines: 8,
                    decoration: const InputDecoration(labelText: '备注'),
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
              label: Text(_saving ? '保存中' : '保存'),
            ),
          ],
        ),
      ),
    );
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
