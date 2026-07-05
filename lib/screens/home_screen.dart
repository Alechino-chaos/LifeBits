import 'package:flutter/material.dart';

import '../models/extracted_info.dart';
import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../services/ai_extraction_service.dart';
import '../services/notification_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_item_card.dart';
import 'detail_screen.dart';
import 'history_screen.dart';
import 'input_screen.dart';
import 'item_editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.repository,
    required this.aiExtractionService,
    required this.notificationService,
    super.key,
  });

  final InfoItemRepository repository;
  final AiExtractionService aiExtractionService;
  final NotificationService notificationService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<InfoItem> _recentItems = [];
  List<InfoItem> _pinnedItems = [];
  List<InfoItem> _upcomingItems = [];
  List<String> _tags = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRecentItems();
  }

  Future<void> _loadRecentItems() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _loading = true;
    });

    final recentItems = await widget.repository.getRecent(limit: 8);
    final pinnedItems = await widget.repository.getPinned(limit: 3);
    final upcomingItems =
        await widget.repository.getUpcomingReminders(limit: 5);
    final tags = await widget.repository.getAllTags();

    if (!mounted) {
      return;
    }

    setState(() {
      _recentItems = recentItems;
      _pinnedItems = pinnedItems;
      _upcomingItems = upcomingItems;
      _tags = tags;
      _loading = false;
    });
  }

  Future<void> _openManualEditor() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => ItemEditorScreen(
          extractedInfo: const ExtractedInfo(
            title: '新备忘',
            type: 'memo',
            note: '',
            tags: ['备忘'],
          ),
          repository: widget.repository,
          notificationService: widget.notificationService,
        ),
      ),
    );

    if (saved == true && mounted) {
      await _loadRecentItems();
    }
  }

  Future<void> _openInputScreen() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => InputScreen(
          repository: widget.repository,
          aiExtractionService: widget.aiExtractionService,
          notificationService: widget.notificationService,
        ),
      ),
    );

    if (saved == true) {
      if (!mounted) {
        return;
      }
      await _loadRecentItems();
    }
  }

  Future<void> _openHistoryScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HistoryScreen(
          repository: widget.repository,
          notificationService: widget.notificationService,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadRecentItems();
  }

  Future<void> _openHistoryWithTag(String tag) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HistoryScreen(
          repository: widget.repository,
          notificationService: widget.notificationService,
          initialTag: tag,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadRecentItems();
  }

  Future<void> _openDetailScreen(InfoItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DetailScreen(
          itemId: item.id,
          repository: widget.repository,
          notificationService: widget.notificationService,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadRecentItems();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadRecentItems,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '拾光',
                          style: Theme.of(context)
                              .textTheme
                              .headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'LifeBits',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '把零散信息，整理成清晰提醒',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Colors.black54,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _openHistoryScreen,
                    tooltip: '历史记录',
                    icon: const Icon(Icons.history_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _openManualEditor,
                      icon: const Icon(Icons.edit_note_outlined),
                      label: const Text('新建'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: _openInputScreen,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome_outlined),
                          SizedBox(width: 8),
                          Flexible(child: Text('智能整理')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                if (_pinnedItems.isNotEmpty) ...[
                  _SectionTitle(title: '置顶', onTap: _openHistoryScreen),
                  const SizedBox(height: 12),
                  for (final item in _pinnedItems)
                    InfoItemCard(
                      item: item,
                      onTap: () => _openDetailScreen(item),
                    ),
                  const SizedBox(height: 12),
                ],
                if (_upcomingItems.isNotEmpty) ...[
                  _SectionTitle(title: '即将提醒', onTap: _openHistoryScreen),
                  const SizedBox(height: 12),
                  for (final item in _upcomingItems)
                    InfoItemCard(
                      item: item,
                      dense: true,
                      onTap: () => _openDetailScreen(item),
                    ),
                  const SizedBox(height: 12),
                ],
                if (_tags.isNotEmpty) ...[
                  _SectionTitle(title: '标签', onTap: _openHistoryScreen),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final tag in _tags.take(12))
                        ActionChip(
                          label: Text(tag),
                          onPressed: () => _openHistoryWithTag(tag),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '最近记录',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openHistoryScreen,
                    icon: const Icon(Icons.search_outlined),
                    label: const Text('历史记录'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!_loading && _recentItems.isEmpty)
                const EmptyState(
                  message: '暂无记录',
                  description: '试着新建一条备忘，或整理聊天、通知和快递信息吧',
                )
              else if (!_loading)
                for (final item in _recentItems)
                  InfoItemCard(
                    item: item,
                    onTap: () => _openDetailScreen(item),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.onTap,
  });

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: const Text('查看全部'),
        ),
      ],
    );
  }
}
