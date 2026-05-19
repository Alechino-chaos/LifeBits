import 'package:flutter/material.dart';

import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../utils/date_format_utils.dart';
import '../widgets/empty_state.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    required this.itemId,
    required this.repository,
    super.key,
  });

  final String itemId;
  final InfoItemRepository repository;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  InfoItem? _item;
  bool _loading = true;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _loadItem();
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

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop(true);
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
                              value:
                                  DateFormatUtils.formatDateTime(item.eventTime),
                            ),
                            _InfoRow(
                              label: '地点',
                              value: item.location?.isNotEmpty == true
                                  ? item.location!
                                  : '未设置',
                            ),
                            _InfoRow(
                              label: '提前提醒',
                              value: item.remindBeforeMinutes == null
                                  ? '未设置'
                                  : '${item.remindBeforeMinutes} 分钟',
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
                      const SizedBox(height: 20),
                      const Divider(height: 28),
                      OutlinedButton.icon(
                        onPressed: _deleting ? null : _confirmDelete,
                        icon: _deleting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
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
