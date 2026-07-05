import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../models/info_attachment.dart';
import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../services/attachment_service.dart';
import '../services/notification_service.dart';
import '../utils/date_format_utils.dart';
import '../widgets/empty_state.dart';
import 'item_editor_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    required this.itemId,
    required this.repository,
    required this.notificationService,
    super.key,
  });

  final String itemId;
  final InfoItemRepository repository;
  final NotificationService notificationService;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  InfoItem? _item;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _loading = true;
  bool _deleting = false;
  bool _busy = false;
  String? _playingAttachmentId;

  @override
  void initState() {
    super.initState();
    _loadItem();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playingAttachmentId = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadItem() async {
    final item = await widget.repository.getById(widget.itemId);

    if (!mounted) {
      return;
    }

    setState(() {
      _item = item;
      _loading = false;
    });
  }

  Future<void> _confirmDelete() async {
    final item = _item;
    if (item == null) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除记录'),
        content: const Text('删除后无法恢复，确认删除这条记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _deleting = true;
    });

    await widget.repository.delete(item.id);
    await widget.notificationService.cancelInfoItemReminder(item.id);
    for (final attachment in item.attachments) {
      await AttachmentService.instance.deleteAttachment(attachment);
    }

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop(true);
  }

  Future<void> _openEditor() async {
    final item = _item;
    if (item == null) {
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => ItemEditorScreen(
          existingItem: item,
          rawText: item.rawText,
          repository: widget.repository,
          notificationService: widget.notificationService,
        ),
      ),
    );

    if (saved == true && mounted) {
      await _loadItem();
    }
  }

  Future<void> _togglePinned() async {
    final item = _item;
    if (item == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
    });
    await widget.repository.setPinned(item.id, pinned: !item.isPinned);
    await _loadItem();
    if (mounted) {
      setState(() {
        _busy = false;
      });
    }
  }

  Future<void> _toggleCompleted() async {
    final item = _item;
    if (item == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
    });
    await widget.repository.setCompleted(item.id, completed: !item.isCompleted);
    if (!item.isCompleted) {
      await widget.notificationService.cancelInfoItemReminder(item.id);
    }
    await _loadItem();
    if (mounted) {
      setState(() {
        _busy = false;
      });
    }
  }

  Future<void> _archiveItem() async {
    final item = _item;
    if (item == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
    });
    await widget.repository.archive(item.id, archived: !item.isArchived);
    if (!item.isArchived) {
      await widget.notificationService.cancelInfoItemReminder(item.id);
    }
    await _loadItem();
    if (mounted) {
      setState(() {
        _busy = false;
      });
    }
  }

  Future<void> _playAudio(InfoAttachment attachment) async {
    if (_playingAttachmentId == attachment.id) {
      await _audioPlayer.stop();
      setState(() {
        _playingAttachmentId = null;
      });
      return;
    }

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(DeviceFileSource(attachment.path));
      if (mounted) {
        setState(() {
          _playingAttachmentId = attachment.id;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('语音播放失败')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;

    return Scaffold(
      appBar: AppBar(
        title: const Text('记录详情'),
        actions: [
          if (item != null)
            IconButton(
              onPressed: _busy ? null : _openEditor,
              tooltip: '编辑',
              icon: const Icon(Icons.edit_outlined),
            ),
          if (item != null)
            IconButton(
              onPressed: _deleting ? null : _confirmDelete,
              tooltip: '删除',
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : item == null
                ? const EmptyState(message: '记录不存在')
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      _DetailCard(
                        title: '原始信息',
                        child: Text(
                          item.rawText,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    height: 1.55,
                                  ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _DetailCard(
                        title: '整理结果',
                        child: Column(
                          children: [
                            _InfoRow(label: '标题', value: item.title),
                            _InfoRow(
                              label: '类型',
                              value: InfoItem.typeLabel(item.type),
                            ),
                            _InfoRow(
                              label: '时间',
                              value: DateFormatUtils.formatDateTime(
                                  item.eventTime),
                            ),
                            _InfoRow(
                              label: '地点',
                              value: item.location?.isNotEmpty == true
                                  ? item.location!
                                  : '未设置',
                            ),
                            _InfoRow(
                              label: '提前提醒',
                              value: _reminderLabel(item.remindBeforeMinutes),
                            ),
                            _InfoRow(
                              label: '标签',
                              value: item.tags.isEmpty
                                  ? '未设置'
                                  : item.tags.join('、'),
                            ),
                            _InfoRow(
                              label: '状态',
                              value: item.isCompleted ? '已完成' : '进行中',
                            ),
                            _InfoRow(
                              label: '置顶',
                              value: item.isPinned ? '是' : '否',
                            ),
                            _InfoRow(
                              label: '归档',
                              value: item.isArchived ? '是' : '否',
                            ),
                            _InfoRow(label: '备注', value: item.note),
                            _InfoRow(
                              label: '创建时间',
                              value: DateFormatUtils.formatDateTime(
                                item.createdAt,
                              ),
                            ),
                            _InfoRow(
                              label: '更新时间',
                              value: DateFormatUtils.formatDateTime(
                                item.updatedAt,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.attachments.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _DetailCard(
                          title: '附件',
                          child: Column(
                            children: [
                              for (final attachment in item.attachments)
                                _AttachmentPreview(
                                  attachment: attachment,
                                  playing:
                                      _playingAttachmentId == attachment.id,
                                  onPlayAudio: attachment.isAudio
                                      ? () => _playAudio(attachment)
                                      : null,
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _togglePinned,
                            icon: Icon(
                              item.isPinned
                                  ? Icons.push_pin
                                  : Icons.push_pin_outlined,
                            ),
                            label: Text(item.isPinned ? '取消置顶' : '置顶'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _toggleCompleted,
                            icon: Icon(
                              item.isCompleted
                                  ? Icons.radio_button_unchecked
                                  : Icons.check_circle_outline,
                            ),
                            label: Text(item.isCompleted ? '标记未完成' : '完成'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _archiveItem,
                            icon: Icon(
                              item.isArchived
                                  ? Icons.unarchive_outlined
                                  : Icons.archive_outlined,
                            ),
                            label: Text(item.isArchived ? '取消归档' : '归档'),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      OutlinedButton.icon(
                        onPressed: _deleting ? null : _confirmDelete,
                        icon: _deleting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.delete_outline),
                        label: Text(_deleting ? '删除中' : '删除这条记录'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade200),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  String _reminderLabel(int? minutes) {
    if (minutes == null) {
      return '不提醒';
    }
    if (minutes == 0) {
      return '准时';
    }
    if (minutes == 60) {
      return '提前 1 小时';
    }
    if (minutes == 1440) {
      return '提前 1 天';
    }
    return '提前 $minutes 分钟';
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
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

class _AttachmentPreview extends StatelessWidget {
  const _AttachmentPreview({
    required this.attachment,
    required this.playing,
    this.onPlayAudio,
  });

  final InfoAttachment attachment;
  final bool playing;
  final VoidCallback? onPlayAudio;

  @override
  Widget build(BuildContext context) {
    if (attachment.isImage) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.file(
            File(attachment.path),
            width: double.infinity,
            height: 220,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const _MissingAttachment(message: '图片文件不存在');
            },
          ),
        ),
      );
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.graphic_eq_outlined),
      title: Text(attachment.name),
      subtitle: Text(_durationLabel(attachment.durationMillis)),
      trailing: IconButton.filledTonal(
        onPressed: onPlayAudio,
        tooltip: playing ? '停止播放' : '播放语音',
        icon: Icon(playing ? Icons.stop_outlined : Icons.play_arrow_outlined),
      ),
    );
  }

  String _durationLabel(int? millis) {
    if (millis == null) {
      return '语音附件';
    }
    final duration = Duration(milliseconds: millis);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _MissingAttachment extends StatelessWidget {
  const _MissingAttachment({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: SizedBox(
        height: 120,
        child: Center(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.black54,
                ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black54,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '未设置' : value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black87,
                    height: 1.45,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
